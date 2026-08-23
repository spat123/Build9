class_name SideRunnerStage
extends Control
## Persistent side-view world: run, stop, fight on the same road, then run again.

const HERO_RUN_POS := Vector2(96, 318)
const HERO_FIGHT_POS := Vector2(140, 318)
const ENEMY_FIGHT_POS := Vector2(686, 286)
const APPROACH_SECONDS := 8.0
const APPROACH_METERS := 180.0
const LOOT_SECONDS := 6.0
const LOOT_METERS := 120.0

var built_backdrop_path: String = ""
var session: GameSession
var on_choose_path: Callable
var on_finish_approach: Callable
var on_finish_return: Callable

var stage: Control
var world_layer: Control
var path_hud_layer: Control
var combat_layer: Control
var dust_layer: Control
var road_line_a: ColorRect
var road_line_b: ColorRect
var hero: Control
var hero_shadow: ColorRect
var hero_shell: Control
var hero_tag: Label
var enemy_actor: Control
var enemy_art: TextureRect
var intent_chip: PanelContainer
var hero_t: float = 0.0
var hero_base_y: float = 318.0
var world_scrolling: bool = true
var transition_started: bool = false
var return_started: bool = false
var approach_active: bool = false
var approach_engaged: bool = false
var approach_left: float = 0.0
var approach_panel: PanelContainer
var approach_distance_label: Label
var approach_warn_label: Label
var loot_active: bool = false
var loot_picking: bool = false
var loot_left: float = 0.0
var loot_panel: PanelContainer
var loot_distance_label: Label
var loot_warn_label: Label
var signposts: Array[Control] = []
var aim_arrow: CombatAimArrow


func configure(
		p_session: GameSession,
		p_on_choose_path: Callable,
		p_on_finish_approach: Callable = Callable(),
		p_on_finish_return: Callable = Callable()
) -> void:
	session = p_session
	on_choose_path = p_on_choose_path
	on_finish_approach = p_on_finish_approach
	on_finish_return = p_on_finish_return
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_process(true)
	if is_inside_tree():
		_build()


func _ready() -> void:
	if session != null and stage == null:
		_build()


func can_reuse_world() -> bool:
	if session == null:
		return false
	var path := session.scene_backdrop_path
	if path == "":
		path = ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	return path == built_backdrop_path


func sync_from_session() -> void:
	if session == null or stage == null:
		return
	match session.ui_mode:
		"intro", "choose_one", "boom":
			_show_intro_mode()
		"path":
			_show_path_mode()
		"approach", "path_transition":
			_show_approach_mode()
		"combat":
			_show_combat_mode()
		"loot":
			_show_loot_mode()
		"combat_return_transition":
			if not return_started:
				_begin_return_transition()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	signposts.clear()
	hero_t = 0.0
	transition_started = false
	return_started = false
	approach_active = false
	approach_engaged = false
	approach_left = 0.0
	approach_panel = null
	approach_distance_label = null
	approach_warn_label = null
	loot_active = false
	loot_picking = false
	loot_left = 0.0
	loot_panel = null
	loot_distance_label = null
	loot_warn_label = null
	enemy_actor = null
	enemy_art = null
	intent_chip = null

	if session != null:
		built_backdrop_path = session.scene_backdrop_path if session.scene_backdrop_path != "" else ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	stage = SceneStageBuilder.add_backdrop(self, built_backdrop_path, Color(0.05, 0.05, 0.08, 0.18))

	world_layer = Control.new()
	world_layer.set_anchors_preset(PRESET_FULL_RECT)
	world_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(world_layer)

	_build_parallax(world_layer)
	_build_road(world_layer)
	_build_runner(stage)

	path_hud_layer = Control.new()
	path_hud_layer.set_anchors_preset(PRESET_FULL_RECT)
	path_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	path_hud_layer.z_index = 120
	stage.add_child(path_hud_layer)

	combat_layer = Control.new()
	combat_layer.set_anchors_preset(PRESET_FULL_RECT)
	combat_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat_layer.z_index = 280
	stage.add_child(combat_layer)

	aim_arrow = CombatAimArrow.new()
	aim_arrow.visible = false
	add_child(aim_arrow)

	sync_from_session()


func _process(delta: float) -> void:
	if session == null:
		return
	hero_t += delta
	_animate_runner()
	_animate_world()
	_tick_approach(delta)
	_tick_loot(delta)


func _show_intro_mode() -> void:
	transition_started = false
	return_started = false
	approach_active = false
	approach_engaged = false
	loot_active = false
	loot_picking = false
	world_scrolling = false
	_clear_combat_overlay()
	_clear_enemy()
	_reset_hero_run_layout()
	_set_hero_tag("WAIT")
	_hide_signposts()
	_rebuild_intro_hud()


func _rebuild_intro_hud() -> void:
	_clear_path_hud()
	if path_hud_layer == null or session == null:
		return
	path_hud_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var mode := session.ui_mode
	if mode == "choose_one":
		_rebuild_choose_one_hud()
		return
	if mode == "boom":
		_rebuild_boom_hud()
		return
	var panel := PanelContainer.new()
	panel.position = Vector2(220, 118)
	panel.size = Vector2(840, 220)
	UiKit.style_panel(panel, Color(0.08, 0.09, 0.13, 0.92), UiKit.C_ACCENT)
	path_hud_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(UiKit.label(session.stake_line, 12, UiKit.C_MUTED, false))
	box.add_child(UiKit.label(session.narrator_line, 18, UiKit.C_TEXT))
	var next_btn := UiKit.button("Дальше", true)
	next_btn.custom_minimum_size = Vector2(0, 40)
	next_btn.pressed.connect(func() -> void:
		session.advance_prologue()
	)
	box.add_child(next_btn)


func _rebuild_choose_one_hud() -> void:
	var title := PanelContainer.new()
	title.position = Vector2(220, 72)
	title.size = Vector2(840, 72)
	UiKit.style_panel(title, Color(0.08, 0.09, 0.13, 0.92), UiKit.C_ACCENT)
	path_hud_layer.add_child(title)
	var tv := VBoxContainer.new()
	title.add_child(tv)
	tv.add_child(UiKit.label("Выбери одну. Что внутри — после.", 16, UiKit.C_ACCENT, false))
	tv.add_child(UiKit.label(session.narrator_line, 13, UiKit.C_TEXT))
	var row := HBoxContainer.new()
	row.position = Vector2(200, 168)
	row.size = Vector2(880, 280)
	row.add_theme_constant_override("separation", 16)
	path_hud_layer.add_child(row)
	for cid in session.offer:
		var card_id := str(cid)
		row.add_child(ChoiceCardBuilder.make_card_panel(
			session,
			card_id,
			"prologue",
			func(picked_id: String, picked_panel: Control) -> void:
				_confirm_prologue_pick(picked_id, picked_panel, row)
		))


func _confirm_prologue_pick(card_id: String, picked: Control, row: Control) -> void:
	if session == null:
		return
	if row.has_meta("picking") and bool(row.get_meta("picking")):
		return
	row.set_meta("picking", true)
	var tween := create_tween()
	tween.set_parallel(true)
	for child in row.get_children():
		if child == picked:
			continue
		tween.tween_property(child, "modulate:a", 0.0, 0.32)
		tween.tween_property(child, "scale", Vector2(0.78, 0.78), 0.32)
	tween.chain().tween_interval(0.22)
	tween.tween_callback(func() -> void:
		if session != null:
			session.pick_prologue_class(card_id)
	)


func _rebuild_boom_hud() -> void:
	var flash := ColorRect.new()
	flash.set_anchors_preset(PRESET_FULL_RECT)
	flash.color = Color(0.95, 0.82, 0.35, 0.55)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	path_hud_layer.add_child(flash)
	var flash_tween := create_tween()
	flash_tween.tween_property(flash, "color:a", 0.08, 0.55)

	var panel := PanelContainer.new()
	panel.position = Vector2(168, 88)
	panel.size = Vector2(620, 360)
	UiKit.style_panel(panel, Color(0.16, 0.06, 0.06, 0.94), UiKit.C_BAD)
	path_hud_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(UiKit.label("COMPILE ERROR", 22, UiKit.C_BAD, false))
	box.add_child(UiKit.label("Класс перезаписан: Лучник", 20, UiKit.C_ACCENT, false))
	box.add_child(UiKit.label(session.narrator_line, 15, UiKit.C_TEXT))
	var next_btn := UiKit.button("Это не то, но ладно", true)
	next_btn.custom_minimum_size = Vector2(0, 40)
	next_btn.pressed.connect(func() -> void:
		session.advance_prologue()
	)
	box.add_child(next_btn)

	var role_card := ChoiceCardBuilder.make_card_panel(session, "role_archer", "display")
	role_card.position = Vector2(820, 96)
	role_card.size = Vector2(220, 300)
	role_card.custom_minimum_size = Vector2(220, 300)
	role_card.modulate.a = 0.0
	role_card.scale = Vector2(0.86, 0.86)
	path_hud_layer.add_child(role_card)
	var card_tween := create_tween()
	card_tween.tween_interval(0.18)
	card_tween.tween_property(role_card, "modulate:a", 1.0, 0.28)
	card_tween.parallel().tween_property(role_card, "scale", Vector2(1.0, 1.0), 0.28)


func _show_path_mode() -> void:
	transition_started = false
	return_started = false
	approach_active = false
	approach_engaged = false
	loot_active = false
	loot_picking = false
	world_scrolling = true
	_clear_combat_overlay()
	_clear_enemy()
	_reset_hero_run_layout()
	_rebuild_signposts()
	_rebuild_path_hud()


func _show_combat_mode() -> void:
	return_started = false
	approach_active = false
	approach_engaged = false
	loot_active = false
	loot_picking = false
	world_scrolling = false
	_hide_signposts()
	_clear_path_hud()
	_ensure_enemy_actor()
	if transition_started:
		transition_started = false
	elif hero == null or absf(hero.position.x - HERO_FIGHT_POS.x) > 12.0:
		_snap_fight_layout()
	_set_hero_tag("HOLD")
	_rebuild_combat_overlay()
	_refresh_enemy_chrome()


func _show_approach_mode() -> void:
	world_scrolling = true
	transition_started = false
	return_started = false
	loot_active = false
	loot_picking = false
	_hide_signposts()
	_clear_combat_overlay()
	_clear_enemy()
	_reset_hero_run_layout()
	_set_hero_tag("RUN")
	if not approach_active:
		approach_active = true
		approach_engaged = false
		approach_left = APPROACH_SECONDS
		_build_approach_hud()
	_update_approach_visuals()


func _show_loot_mode() -> void:
	world_scrolling = true
	transition_started = false
	return_started = false
	approach_active = false
	approach_engaged = false
	_hide_signposts()
	_clear_combat_overlay()
	_clear_enemy()
	_reset_hero_run_layout()
	_set_hero_tag("RUN")
	if loot_picking:
		return
	if not loot_active:
		loot_active = true
		loot_picking = false
		loot_left = LOOT_SECONDS
		_build_loot_run_hud()
	_update_loot_visuals()


func _rebuild_combat_overlay() -> void:
	combat_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	CombatScreenBuilder.build_overlay(
		combat_layer,
		session,
		func(card_id: String) -> void:
			session.play_from_hand(card_id),
		func() -> void:
			session.end_player_turn(),
		func(card_id: String, card_panel: Control) -> void:
			_begin_card_aim(card_id, card_panel)
	)


func _begin_card_aim(card_id: String, card_panel: Control) -> void:
	if aim_arrow == null or enemy_actor == null:
		session.play_from_hand(card_id)
		return
	var from_pos: Vector2 = card_panel.get_global_rect().get_center()
	var enemy_area := enemy_actor.get_global_rect()
	aim_arrow.begin_aim(
		from_pos,
		enemy_area,
		func() -> void:
			session.play_from_hand(card_id),
		func() -> void:
			pass
	)


func _clear_combat_overlay() -> void:
	if combat_layer == null:
		return
	for child in combat_layer.get_children():
		child.queue_free()
	combat_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_parallax(host: Control) -> void:
	var haze_far := ColorRect.new()
	haze_far.position = Vector2(0, 236)
	haze_far.size = Vector2(1280, 124)
	haze_far.color = Color(0.17, 0.16, 0.20, 0.10)
	haze_far.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(haze_far)

	var haze_mid := ColorRect.new()
	haze_mid.position = Vector2(0, 392)
	haze_mid.size = Vector2(1280, 98)
	haze_mid.color = Color(0.08, 0.08, 0.10, 0.12)
	haze_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(haze_mid)

	for i in range(4):
		var streak := ColorRect.new()
		streak.position = Vector2(80 + i * 290, 320 + i % 2 * 34)
		streak.size = Vector2(170, 4)
		streak.color = Color(1, 1, 1, 0.035)
		streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
		streak.name = "streak_%d" % i
		host.add_child(streak)


func _build_road(host: Control) -> void:
	var road := ColorRect.new()
	road.position = Vector2(0, 560)
	road.size = Vector2(1280, 110)
	road.color = Color(0.15, 0.10, 0.07, 0.34)
	road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(road)

	road_line_a = ColorRect.new()
	road_line_a.position = Vector2(0, 612)
	road_line_a.size = Vector2(220, 6)
	road_line_a.color = Color(0.86, 0.72, 0.42, 0.30)
	road_line_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(road_line_a)

	road_line_b = ColorRect.new()
	road_line_b.position = Vector2(420, 612)
	road_line_b.size = Vector2(220, 6)
	road_line_b.color = Color(0.86, 0.72, 0.42, 0.24)
	road_line_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(road_line_b)

	dust_layer = Control.new()
	dust_layer.set_anchors_preset(PRESET_FULL_RECT)
	dust_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(dust_layer)
	for i in range(6):
		var puff := ColorRect.new()
		puff.position = Vector2(150 + i * 56, 604 + (i % 2) * 8)
		puff.size = Vector2(28 + i * 3, 8)
		puff.color = Color(0.92, 0.82, 0.60, 0.08)
		puff.name = "dust_%d" % i
		dust_layer.add_child(puff)


func _build_runner(host: Control) -> void:
	hero = SceneStageBuilder.add_hero_foreground(host, HERO_RUN_POS, 1.08)
	hero_shadow = hero.get_child(0) as ColorRect
	hero_shell = hero.get_child(1) as Control
	hero_base_y = hero.position.y
	hero_tag = UiKit.label("RUN", 12, UiKit.C_ACCENT, false)
	hero_tag.position = Vector2(52, 4)
	hero_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(hero_tag)


func _hero_anim() -> HeroAnimSprite:
	if hero == null or not hero.has_meta("anim"):
		return null
	return hero.get_meta("anim") as HeroAnimSprite


func _set_hero_anim(mode: String) -> void:
	var anim := _hero_anim()
	if anim != null:
		anim.set_mode(mode)


func _set_hero_tag(text: String) -> void:
	if hero_tag != null:
		hero_tag.text = text
	if text == "HOLD":
		_set_hero_anim("combat")
	elif text == "WAIT":
		_set_hero_anim("idle")
	else:
		_set_hero_anim("run")


func _reset_hero_run_layout() -> void:
	if hero != null:
		hero.position = HERO_RUN_POS
		hero.scale = Vector2(1.08, 1.08)
		hero_base_y = HERO_RUN_POS.y
	if world_layer != null:
		world_layer.position.x = 0.0
	_set_hero_tag("RUN")


func _snap_fight_layout() -> void:
	if hero != null:
		hero.position = HERO_FIGHT_POS
		hero.scale = Vector2(1.12, 1.12)
		hero_base_y = HERO_FIGHT_POS.y
	if world_layer != null:
		world_layer.position.x = 0.0
	if enemy_actor != null:
		enemy_actor.position = ENEMY_FIGHT_POS
		enemy_actor.modulate.a = 1.0


func _rebuild_signposts() -> void:
	_hide_signposts()
	if session == null or world_layer == null:
		return
	var base_x := 584.0
	var y_offsets := [418.0, 392.0, 432.0]
	for i in range(session.path_options.size()):
		var kind := str(session.path_options[i])
		var signpost := _make_signpost(kind)
		signpost.position = Vector2(base_x + i * 222.0, y_offsets[i % y_offsets.size()])
		signpost.set_meta("base_position", signpost.position)
		world_layer.add_child(signpost)
		signposts.append(signpost)


func _hide_signposts() -> void:
	for signpost in signposts:
		if is_instance_valid(signpost):
			signpost.queue_free()
	signposts.clear()


func _make_signpost(path_kind: String) -> Control:
	var meta: Dictionary = ContentDB.path_labels.get(path_kind, {})
	var node := Control.new()
	node.custom_minimum_size = Vector2(198, 182)

	var post := ColorRect.new()
	post.position = Vector2(82, 76)
	post.size = Vector2(14, 98)
	post.color = Color(0.27, 0.18, 0.10, 0.74)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(post)

	var panel := PanelContainer.new()
	panel.position = Vector2(0, 0)
	panel.size = Vector2(198, 96)
	UiKit.style_panel(
		panel,
		Color(0.18, 0.14, 0.10, 0.82),
		UiKit.C_GOLD if path_kind == "shop" else UiKit.C_ACCENT if path_kind == "quest" else UiKit.C_LINE
	)
	node.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)
	var icon := UiKit.texture_rect_from_path(ContentDB.path_asset_path(path_kind), 28, 28)
	if icon != null:
		top.add_child(icon)
	else:
		top.add_child(UiKit.label(str(meta.get("icon", ">")), 22, UiKit.C_ACCENT, false))
	var title := UiKit.label(str(meta.get("name", path_kind)), 16, UiKit.C_TEXT, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	var hint := UiKit.label(str(meta.get("hint", "")), 11, UiKit.C_MUTED)
	box.add_child(hint)

	var button := UiKit.button("Войти", true)
	button.custom_minimum_size = Vector2(0, 30)
	button.pressed.connect(func() -> void:
		if on_choose_path.is_valid():
			on_choose_path.call(path_kind)
	)
	box.add_child(button)
	return node


func _rebuild_path_hud() -> void:
	_clear_path_hud()
	if session == null or path_hud_layer == null:
		return
	path_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SceneStageBuilder.add_header(
		path_hud_layer,
		str(session.current_zone.get("name", "Зона")),
		"Выбери следующий сектор."
	)
	SceneStageBuilder.add_actor_plate(
		path_hud_layer,
		"Рассказчик",
		session.narrator_line if session.narrator_line != "" else "Впереди несколько направлений.",
		Vector2(842, 78)
	)


func _clear_path_hud() -> void:
	if path_hud_layer == null:
		return
	for child in path_hud_layer.get_children():
		child.queue_free()
	path_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	approach_panel = null
	approach_distance_label = null
	approach_warn_label = null
	loot_panel = null
	loot_distance_label = null
	loot_warn_label = null


func _build_approach_hud() -> void:
	_clear_path_hud()
	if path_hud_layer == null or session == null:
		return
	path_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	approach_panel = PanelContainer.new()
	approach_panel.position = Vector2(1008, 132)
	approach_panel.custom_minimum_size = Vector2(248, 0)
	approach_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	UiKit.style_panel(approach_panel, Color(0.16, 0.07, 0.07, 0.94), UiKit.C_BAD)
	path_hud_layer.add_child(approach_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	approach_panel.add_child(box)

	approach_warn_label = UiKit.label("⚠ СКОРО БОЙ", 16, UiKit.C_BAD, false)
	box.add_child(approach_warn_label)
	approach_distance_label = UiKit.label("180 м", 22, UiKit.C_ACCENT, false)
	box.add_child(approach_distance_label)
	box.add_child(UiKit.label("Переложи карманы или бей сразу.", 11, UiKit.C_MUTED))

	var fight_btn := UiKit.button("В бой", true)
	fight_btn.custom_minimum_size = Vector2(0, 40)
	fight_btn.pressed.connect(engage_now)
	box.add_child(fight_btn)


func _tick_approach(delta: float) -> void:
	if session == null or not approach_active or approach_engaged:
		return
	if session.ui_mode != "approach" and session.ui_mode != "path_transition":
		return
	approach_left = maxf(0.0, approach_left - delta)
	_update_approach_visuals()
	if approach_left <= 0.0:
		engage_now()


func _update_approach_visuals() -> void:
	var meters: int = 0
	if APPROACH_SECONDS > 0.0:
		meters = maxi(0, int(approach_left / APPROACH_SECONDS * APPROACH_METERS + 0.99))
	if approach_distance_label != null:
		approach_distance_label.text = "%d м" % meters
	if approach_warn_label != null:
		var pulse: float = absf(sin(hero_t * 7.0))
		approach_warn_label.modulate = Color(1, 0.45 + pulse * 0.55, 0.45 + pulse * 0.2, 1)
	if approach_panel != null:
		var blink: float = 0.78 + absf(sin(hero_t * 6.2)) * 0.22
		approach_panel.modulate = Color(1, blink, blink, 1)


func engage_now() -> void:
	if approach_engaged:
		return
	approach_engaged = true
	approach_active = false
	if on_finish_approach.is_valid():
		on_finish_approach.call()


func _build_loot_run_hud() -> void:
	_clear_path_hud()
	if path_hud_layer == null or session == null:
		return
	path_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loot_panel = PanelContainer.new()
	loot_panel.position = Vector2(1008, 132)
	loot_panel.custom_minimum_size = Vector2(248, 0)
	loot_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	UiKit.style_panel(loot_panel, Color(0.12, 0.11, 0.06, 0.94), UiKit.C_GOLD)
	path_hud_layer.add_child(loot_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	loot_panel.add_child(box)

	loot_warn_label = UiKit.label("ЛУТ ВПЕРЕДИ", 16, UiKit.C_GOLD, false)
	box.add_child(loot_warn_label)
	loot_distance_label = UiKit.label("120 м", 22, UiKit.C_ACCENT, false)
	box.add_child(loot_distance_label)
	box.add_child(UiKit.label("Схватить карту или пробежать мимо.", 11, UiKit.C_MUTED))

	var take_btn := UiKit.button("Взять", true)
	take_btn.custom_minimum_size = Vector2(0, 40)
	take_btn.pressed.connect(_open_loot_pick)
	box.add_child(take_btn)

	var skip_btn := UiKit.button("Пробежать", false)
	skip_btn.custom_minimum_size = Vector2(0, 36)
	skip_btn.pressed.connect(_skip_loot)
	box.add_child(skip_btn)


func _build_loot_pick_hud() -> void:
	_clear_path_hud()
	if path_hud_layer == null or session == null:
		return
	path_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loot_panel = PanelContainer.new()
	loot_panel.position = Vector2(848, 118)
	loot_panel.custom_minimum_size = Vector2(408, 0)
	loot_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	UiKit.style_panel(loot_panel, Color(0.12, 0.11, 0.06, 0.94), UiKit.C_GOLD)
	path_hud_layer.add_child(loot_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	loot_panel.add_child(box)
	box.add_child(UiKit.label("Выбери одну из трёх в колоду", 16, UiKit.C_GOLD, false))

	for cid in session.loot_offer:
		var card_id := str(cid)
		var card: Dictionary = ContentDB.get_card(card_id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		var text_box := VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.add_theme_constant_override("separation", 2)
		row.add_child(text_box)
		text_box.add_child(UiKit.label(str(card.get("name", card_id)), 13, UiKit.C_TEXT, false))
		text_box.add_child(UiKit.label(str(card.get("text", "")), 11, UiKit.C_MUTED))
		var pick_btn := UiKit.button("Взять", true)
		pick_btn.custom_minimum_size = Vector2(72, 36)
		pick_btn.pressed.connect(_take_loot_card.bind(card_id))
		row.add_child(pick_btn)


func _tick_loot(delta: float) -> void:
	if session == null or not loot_active or loot_picking:
		return
	if session.ui_mode != "loot":
		return
	loot_left = maxf(0.0, loot_left - delta)
	_update_loot_visuals()
	if loot_left <= 0.0:
		_open_loot_pick()


func _update_loot_visuals() -> void:
	var meters: int = 0
	if LOOT_SECONDS > 0.0:
		meters = maxi(0, int(loot_left / LOOT_SECONDS * LOOT_METERS + 0.99))
	if loot_distance_label != null:
		loot_distance_label.text = "%d м" % meters
	if loot_warn_label != null:
		var pulse: float = absf(sin(hero_t * 6.4))
		loot_warn_label.modulate = Color(1, 0.85 + pulse * 0.15, 0.45 + pulse * 0.2, 1)
	if loot_panel != null and not loot_picking:
		var blink: float = 0.80 + absf(sin(hero_t * 5.4)) * 0.20
		loot_panel.modulate = Color(blink, blink, 1, 1)


func _open_loot_pick() -> void:
	if loot_picking:
		return
	loot_picking = true
	loot_active = false
	_build_loot_pick_hud()


func _skip_loot() -> void:
	if session == null:
		return
	loot_active = false
	loot_picking = false
	session.skip_road_loot()


func _take_loot_card(card_id: String) -> void:
	if session == null:
		return
	session.take_road_loot(card_id)


func _animate_runner() -> void:
	if hero == null:
		return
	var speed := 8.0 if world_scrolling else 2.4
	var bob := sin(hero_t * speed) * (2.0 if world_scrolling else 1.0)
	hero.position.y = hero_base_y + bob
	if hero_shadow != null:
		hero_shadow.scale.x = 1.0 + sin(hero_t * speed) * (0.05 if world_scrolling else 0.02)
		hero_shadow.modulate.a = 0.26 + sin(hero_t * speed) * 0.02
	if hero_shell != null:
		hero_shell.rotation = deg_to_rad(sin(hero_t * speed) * (1.2 if world_scrolling else 0.4))


func _animate_world() -> void:
	if not world_scrolling or transition_started or return_started:
		return
	var dt := get_process_delta_time()
	if road_line_a != null:
		road_line_a.position.x -= 220.0 * dt
		if road_line_a.position.x < -240.0:
			road_line_a.position.x = 1280.0
	if road_line_b != null:
		road_line_b.position.x -= 220.0 * dt
		if road_line_b.position.x < -240.0:
			road_line_b.position.x = 1280.0
	if dust_layer != null:
		dust_layer.modulate.a = 1.0
		for i in range(dust_layer.get_child_count()):
			var puff := dust_layer.get_child(i) as ColorRect
			if puff == null:
				continue
			puff.position.x -= (70.0 + i * 14.0) * dt
			if puff.position.x < 96.0:
				puff.position.x = 312.0 + i * 18.0
	for i in range(signposts.size()):
		var signpost := signposts[i]
		if not is_instance_valid(signpost):
			continue
		var base: Vector2 = signpost.get_meta("base_position", signpost.position)
		signpost.position.y = base.y + sin(hero_t * 2.6 + i * 0.7) * 4.0


func _enemy_id() -> String:
	if session == null:
		return ""
	if session.combat != null:
		return session.combat.enemy_id
	if not session.pending_enemy.is_empty():
		return str(session.pending_enemy.get("id", ""))
	return ""


func _ensure_enemy_actor() -> void:
	var eid := _enemy_id()
	if eid == "":
		return
	if enemy_actor != null and is_instance_valid(enemy_actor):
		_refresh_enemy_chrome()
		return

	enemy_actor = Control.new()
	enemy_actor.position = ENEMY_FIGHT_POS
	enemy_actor.size = Vector2(320, 280)
	enemy_actor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_actor.z_index = 80
	world_layer.add_child(enemy_actor)

	enemy_art = UiKit.texture_rect_from_path(ContentDB.enemy_asset_path(eid), 300, 260)
	if enemy_art != null:
		enemy_art.position = Vector2(10, 20)
		enemy_art.size = Vector2(300, 260)
		enemy_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		enemy_actor.add_child(enemy_art)
	_refresh_enemy_chrome()


func _refresh_enemy_chrome() -> void:
	if enemy_actor == null or session == null:
		return
	if intent_chip != null and is_instance_valid(intent_chip):
		intent_chip.queue_free()
		intent_chip = null
	if session.combat == null:
		return

	intent_chip = PanelContainer.new()
	intent_chip.position = Vector2(24, -8)
	intent_chip.size = Vector2(272, 78)
	UiKit.style_panel(
		intent_chip,
		Color(0.10, 0.11, 0.16, 0.90),
		UiKit.C_ACCENT if session.combat.intent_revealed else UiKit.C_INFO
	)
	enemy_actor.add_child(intent_chip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	intent_chip.add_child(row)
	var intent_icon := UiKit.texture_rect_from_path(
		ContentDB.intent_asset_path(str(session.combat.current_intent.get("kind", "attack")), session.combat.intent_revealed),
		40,
		40
	)
	if intent_icon != null:
		row.add_child(intent_icon)
	var iv := VBoxContainer.new()
	iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iv.add_theme_constant_override("separation", 2)
	row.add_child(iv)
	iv.add_child(UiKit.label(session.combat.enemy_name, 13, UiKit.C_TEXT, false))
	iv.add_child(UiKit.label("HP %d/%d" % [session.combat.enemy_hp, session.combat.enemy_max_hp], 11, UiKit.C_BAD, false))
	iv.add_child(UiKit.label(session.combat.telemetry_line(), 11, UiKit.C_MUTED))


func _clear_enemy() -> void:
	if enemy_actor != null and is_instance_valid(enemy_actor):
		enemy_actor.queue_free()
	enemy_actor = null
	enemy_art = null
	intent_chip = null


func _begin_combat_transition() -> void:
	if transition_started:
		return
	transition_started = true
	world_scrolling = false
	_clear_path_hud()
	_set_hero_tag("HOLD")
	_ensure_enemy_actor()
	if enemy_actor != null:
		enemy_actor.position = Vector2(1180, ENEMY_FIGHT_POS.y)
		enemy_actor.modulate.a = 0.0

	var tween := create_tween()
	tween.set_parallel(true)
	if hero != null:
		tween.tween_property(hero, "position:x", HERO_FIGHT_POS.x, 0.46).from(hero.position.x)
	if enemy_actor != null:
		tween.tween_property(enemy_actor, "position", ENEMY_FIGHT_POS, 0.46)
		tween.tween_property(enemy_actor, "modulate:a", 1.0, 0.36)
	for i in range(signposts.size()):
		var signpost := signposts[i]
		if not is_instance_valid(signpost):
			continue
		tween.tween_property(signpost, "position:x", signpost.position.x - 420.0 - i * 28.0, 0.42)
		tween.tween_property(signpost, "modulate:a", 0.0, 0.36)

	var chained := tween.chain()
	chained.set_parallel(false)
	chained.tween_interval(0.06)
	chained.tween_callback(func() -> void:
		_hide_signposts()
		if on_finish_approach.is_valid():
			on_finish_approach.call()
	)


func _begin_return_transition() -> void:
	if return_started:
		return
	return_started = true
	_clear_combat_overlay()
	_set_hero_tag("RUN")
	var tween := create_tween()
	tween.set_parallel(true)
	if hero != null:
		tween.tween_property(hero, "position:x", HERO_RUN_POS.x, 0.44).from(hero.position.x)
	if enemy_actor != null:
		tween.tween_property(enemy_actor, "position:x", 1180.0, 0.44)
		tween.tween_property(enemy_actor, "modulate:a", 0.0, 0.36)

	var chained := tween.chain()
	chained.tween_interval(0.08)
	chained.tween_callback(func() -> void:
		_clear_enemy()
		world_scrolling = true
		if on_finish_return.is_valid():
			on_finish_return.call()
	)
