class_name SideRunnerStage
extends Control
## Persistent side-view world for encounters, route choices, and rewards.

const HERO_IDLE_POS := Vector2(96, 316)
const HERO_FIGHT_POS := Vector2(140, 316)
const ENEMY_FIGHT_POS := Vector2(686, 286)
const ENEMY_PREP_POS := Vector2(528, 286)
const BATTLE_PLAN_VIEW := preload("res://scripts/ui/BattlePlan.gd")

var built_backdrop_path: String = ""
var session: GameSession
var on_choose_path: Callable
var on_finish_approach: Callable
var on_finish_return: Callable

var stage: Control
var world_layer: Control
var path_hud_layer: Control
var combat_layer: Control
var hero: Control
var hero_shadow: ColorRect
var enemy_actor: Control
var _enemy_art_id := ""
var enemy_art: TextureRect
var true_enemy_art: TextureRect
var weak_point: Control
var weak_point_forecast: Label
var intent_chip: PanelContainer
var hero_t: float = 0.0
var ready_picker_open := false
var preparation_panel: PanelContainer
var loot_panel: PanelContainer
var signposts: Array[Control] = []
var aim_arrow: CombatAimArrow
var quiet_bell_picking: bool = false
var parallax: PixelParallax
var _seen_mode := ""
var _plan_cards: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray()]
var _plan_slot := 0
var _plan_step_queued := false
# что было на экране в прошлый раз — по разнице видно, кто кого ударил (эффект + звук, CLAUDE.md «Гибрид» п. 6)
var _seen_enemy_id := ""
var _seen_enemy_hp := -1
var _seen_stability := -1
var _seen_weak_point_used := false
const HERO_FEET := Vector2(224, 552)       # низ-центр Мави в бою (эффекты hero_bottom)
const HERO_BODY := Vector2(224, 500)       # середина Мави
const ENEMY_BODY := Vector2(846, 446)      # середина чудовища (эффекты target_center)
const BELL_ROPE_CUT := Vector2(1000, 504)
const DRAGON_AXIS_JAM := Vector2(840, 484)
# атака чудовища: эффект и где его опорная точка (fx/<имя>.json → meta.pixelfx.anchor)
const HIT_FX := {
	"cucumber": ["cucumber", Vector2(120, 552)],   # хлопок за спиной Мави — Гад «возник за спиной»
	"laser_dot": ["laser", Vector2(224, 500)],     # точка прыгает на Мави
	"doorbell": ["doorbell", Vector2(776, 432)],   # раструб колокола, кольца летят влево
	"robo_vacuum": ["robovac", Vector2(744, 552)], # пол под щёткой жука
}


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
	if parallax != null:
		parallax.dim_foreground(session.ui_mode == "combat")
		if _seen_mode != "" and _seen_mode != session.ui_mode and session.ui_mode in ["path", "approach", "combat", "loot"]:
			parallax.glide(84.0)
	_seen_mode = session.ui_mode
	if not session.is_preparing_battle():
		ready_picker_open = false
	if not session.uses_battle_plan():
		_plan_cards.assign([PackedStringArray(), PackedStringArray()])
		_plan_slot = 0
	_react_to_changes()
	match session.ui_mode:
		"intro", "choose_one", "boom":
			_show_intro_mode()
		"path":
			_show_path_mode()
		"approach", "path_transition":
			_show_preparation()
		"combat":
			_show_combat_mode()
		"loot":
			_show_loot_mode()
		"combat_return_transition":
			if on_finish_return.is_valid():
				on_finish_return.call_deferred()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	signposts.clear()
	hero_t = 0.0
	ready_picker_open = false
	preparation_panel = null
	loot_panel = null
	enemy_actor = null
	_enemy_art_id = ""
	enemy_art = null
	true_enemy_art = null
	weak_point = null
	weak_point_forecast = null
	intent_chip = null

	if session != null:
		built_backdrop_path = session.scene_backdrop_path if session.scene_backdrop_path != "" else ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	stage = SceneStageBuilder.add_backdrop(self, built_backdrop_path, Color(0.05, 0.05, 0.08, 0.18))
	parallax = null
	var layers: Array = ContentDB.zone_layers(str(session.current_zone.get("id", ""))) if session != null else []
	if not layers.is_empty():
		parallax = PixelParallax.new()
		parallax.setup(layers, get_viewport_rect().size.x)
		stage.add_child(parallax)

	world_layer = Control.new()
	world_layer.set_anchors_preset(PRESET_FULL_RECT)
	world_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(world_layer)

	if parallax == null:  # заглушки Build9 (дымка, полосы дороги) — только если у зоны нет пиксельного фона
		_build_parallax(world_layer)
		_build_road(world_layer)
	_build_runner(stage)

	path_hud_layer = Control.new()
	path_hud_layer.set_anchors_preset(PRESET_FULL_RECT)
	path_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	path_hud_layer.z_index = 270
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
	_animate_hero()


func _show_intro_mode() -> void:
	_clear_combat_overlay()
	_clear_enemy()
	_snap_idle_layout()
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
	box.add_child(UiKit.label("КОТ ПЕРЕДУМАЛ", 22, UiKit.C_BAD, false))
	box.add_child(UiKit.label("Повадка: %s" % TagLexicon.role_name("archer"), 20, UiKit.C_ACCENT, false))
	box.add_child(UiKit.label(session.narrator_line, 15, UiKit.C_TEXT))
	var next_btn := UiKit.button("Так и задумано", true)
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
	_clear_combat_overlay()
	_clear_enemy()
	_snap_idle_layout()
	_rebuild_signposts()
	_clear_path_hud()


func _show_combat_mode() -> void:
	quiet_bell_picking = false
	_hide_signposts()
	_clear_path_hud()
	_ensure_enemy_actor()
	_snap_fight_layout()
	_set_hero_anim("combat")
	_rebuild_combat_overlay()
	_refresh_enemy_chrome()
	_refresh_true_form()
	if session.battle_plan_in_progress() and not _plan_step_queued:
		_plan_step_queued = true
		var playback := create_tween()
		playback.tween_interval(0.7)
		playback.tween_callback(_finish_battle_plan)


func _show_preparation() -> void:
	if session.is_moonroad():
		engage_now.call_deferred()
		return
	_hide_signposts()
	_clear_combat_overlay()
	_ensure_enemy_actor()
	_snap_fight_layout()
	_set_hero_anim("idle")
	if enemy_actor != null:
		enemy_actor.position = ENEMY_PREP_POS
	_build_preparation_hud()


func _show_loot_mode() -> void:
	_hide_signposts()
	_clear_combat_overlay()
	_clear_enemy()
	_snap_idle_layout()
	_build_loot_pick_hud()


func _rebuild_combat_overlay() -> void:
	if aim_arrow != null and aim_arrow.active:
		aim_arrow.stop_aim()
	combat_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	if session.uses_battle_plan():
		BATTLE_PLAN_VIEW.build(combat_layer, session, _plan_cards, _plan_slot,
			_select_plan_slot, _select_plan_card, _remove_plan_card, _play_battle_plan)
		return
	CombatScreenBuilder.build_overlay(
		combat_layer,
		session,
		func(card_id: String) -> void:
			session.play_from_hand(card_id),
		func() -> void:
			session.end_player_turn(),
		func(card_id: String, card_panel: Control) -> void:
			_begin_card_aim(card_id, card_panel),
		_toggle_quiet_bell,
		quiet_bell_picking
	)
	if session.allows_battle_plan():
		var planning := BattleUi.button("План на два хода")
		planning.position = Vector2(1038, 506)
		planning.size = Vector2(224, 40)
		planning.pressed.connect(session.set_battle_planning.bind(true))
		combat_layer.add_child(planning)


func _select_plan_slot(slot: int) -> void:
	_plan_slot = slot
	_rebuild_combat_overlay()


func _select_plan_card(card_id: String) -> void:
	if session.battle_plan_in_progress():
		return
	var limit := session.plan_card_limit()
	var turn := _plan_cards[_plan_slot]
	if card_id.is_empty() or limit == 1:
		turn.clear()
	if not card_id.is_empty() and turn.size() < limit:
		turn.append(card_id)
	_plan_cards[_plan_slot] = turn
	if _plan_slot == 0 and (card_id.is_empty() or turn.size() == limit):
		_plan_slot = 1
	_rebuild_combat_overlay()


func _remove_plan_card(turn_index: int, card_index: int) -> void:
	var turn := _plan_cards[turn_index]
	turn.remove_at(card_index)
	_plan_cards[turn_index] = turn
	_select_plan_slot(turn_index)


func _play_battle_plan() -> void:
	var plan := _plan_cards.duplicate()
	var selected_slot := _plan_slot
	_plan_slot = 0
	_plan_cards.assign([PackedStringArray(), PackedStringArray()])
	if not session.play_battle_plan_cards(plan):
		_plan_cards = plan
		_select_plan_slot(selected_slot)


func _finish_battle_plan() -> void:
	_plan_step_queued = false
	session.finish_battle_plan()


func _toggle_quiet_bell() -> void:
	quiet_bell_picking = not quiet_bell_picking
	_rebuild_combat_overlay()


func _begin_card_aim(card_id: String, card_panel: Control) -> void:
	if aim_arrow == null or enemy_actor == null:
		session.play_from_hand(card_id)
		return
	var from_pos: Vector2 = card_panel.get_global_rect().get_center()
	var enemy_area := enemy_art.get_global_rect() if is_instance_valid(enemy_art) else enemy_actor.get_global_rect()
	var dragon := session.combat.enemy_id == "dragon"
	if true_enemy_art != null and true_enemy_art.visible:
		var origin := true_enemy_art.get_global_rect().position
		enemy_area = Rect2(origin + Vector2(30, 16), Vector2(128, 76)) if dragon else Rect2(origin + Vector2(130, 42), Vector2(188, 220))
	var secondary_area := Rect2()
	var hint := ""
	if card_id == CombatState.WEAK_POINT_CARD and weak_point != null and weak_point.visible:
		secondary_area = weak_point.get_global_rect()
		hint = "Выбери флюгер или ось. ПКМ — отмена." if dragon else "Выбери колокол или верёвку. ПКМ — отмена."
	aim_arrow.begin_aim(
		from_pos,
		enemy_area,
		func() -> void:
			session.play_from_hand(card_id),
		Callable(),
		secondary_area,
		func() -> void:
			session.play_from_hand(card_id, true),
		hint
	)


func _clear_combat_overlay() -> void:
	if aim_arrow != null and aim_arrow.active:
		aim_arrow.stop_aim()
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

	var road_line_a := ColorRect.new()
	road_line_a.position = Vector2(0, 612)
	road_line_a.size = Vector2(220, 6)
	road_line_a.color = Color(0.86, 0.72, 0.42, 0.30)
	road_line_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(road_line_a)

	var road_line_b := ColorRect.new()
	road_line_b.position = Vector2(420, 612)
	road_line_b.size = Vector2(220, 6)
	road_line_b.color = Color(0.86, 0.72, 0.42, 0.24)
	road_line_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(road_line_b)

	var dust_layer := Control.new()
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
	hero = SceneStageBuilder.add_hero_foreground(host, HERO_IDLE_POS, 1.08)
	hero_shadow = hero.get_child(0) as ColorRect


func _react_to_changes() -> void:
	var st: int = session.state.stability
	var eid := ""
	var ehp := -1
	if session.combat != null:
		eid = str(session.combat.enemy_id)
		ehp = int(session.combat.enemy_hp)
	var action := session.enemy_action
	session.enemy_action = ""
	var echo := session.claw_echo
	session.claw_echo = false
	var animated_enemy := enemy_art as PixelSheetSprite
	var weak_point_used := session.combat != null and (session.combat.bell_rope_cut or session.combat.dragon_axis_jammed)
	if eid != "" and eid == _seen_enemy_id and _seen_enemy_hp >= 0 and ehp < _seen_enemy_hp:
		_hero_play_once("attack")
		if animated_enemy != null:
			animated_enemy.play_once("hurt")
		if ehp > 0:
			PixelFx.burst(stage, "claw", ENEMY_BODY)
		else:
			Sfx.play("claw")
	elif weak_point_used and not _seen_weak_point_used and eid == _seen_enemy_id:
		_hero_play_once("attack")
		PixelFx.burst(stage, "claw", DRAGON_AXIS_JAM if eid == "dragon" else BELL_ROPE_CUT)
	elif _seen_enemy_id != "" and eid == "":
		Sfx.play("claw")  # добивающий удар: бой уже закрыт, сверху «взгляд хозяина»
	if echo and session.combat != null and ehp > 0:
		var battle := session.combat
		var followup := create_tween()
		followup.tween_interval(0.16)
		followup.tween_callback(func() -> void:
			if session.combat == battle:
				PixelFx.burst(stage, "claw", ENEMY_BODY + Vector2(20, -12))
		)
	if animated_enemy != null and action != "":
		animated_enemy.play_once("guard" if action in ["prepare", "defend"] else "attack")
	if eid != "" and _seen_stability >= 0 and st < _seen_stability:
		_hero_play_once("hurt")
		var hit: Array = HIT_FX.get(eid, [])
		if not hit.is_empty():
			PixelFx.burst(stage, str(hit[0]), hit[1])
		PixelFx.burst(stage, "hurt", HERO_FEET)
	elif eid != "" and action == "attack":
		_hero_play_once("guard")
	elif _seen_stability >= 0 and st > _seen_stability:
		PixelFx.burst(stage, "purr", HERO_FEET)
	_seen_enemy_id = eid
	_seen_enemy_hp = ehp
	_seen_stability = st
	_seen_weak_point_used = weak_point_used


func _hero_play_once(tag: String) -> void:
	var anim := _hero_anim()
	if anim != null:
		anim.play_once(tag)


func _hero_anim() -> HeroAnimSprite:
	if hero == null or not hero.has_meta("anim"):
		return null
	return hero.get_meta("anim") as HeroAnimSprite


func _set_hero_anim(mode: String) -> void:
	var anim := _hero_anim()
	if anim != null:
		anim.set_mode(mode)


func _snap_idle_layout() -> void:
	if hero != null:
		hero.position = HERO_IDLE_POS
		hero.scale = Vector2.ONE
	_set_hero_anim("idle")


func _snap_fight_layout() -> void:
	if hero != null:
		hero.position = HERO_FIGHT_POS
		hero.scale = Vector2.ONE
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
		world_layer.add_child(signpost)
		signposts.append(signpost)


func _hide_signposts() -> void:
	for signpost in signposts:
		if is_instance_valid(signpost):
			signpost.queue_free()
	signposts.clear()


func _make_signpost(path_kind: String) -> Control:
	var meta: Dictionary = ContentDB.path_labels.get(path_kind, {})
	var bounty := session.path_bounty(path_kind)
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
	panel.z_index = 255
	UiKit.style_panel(
		panel,
		Color(0.18, 0.14, 0.10, 0.82),
		UiKit.C_GOLD if path_kind in ["shop", "forge"] or not bounty.is_empty() else UiKit.C_ACCENT if path_kind == "quest" else UiKit.C_LINE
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
	var title_text := str(meta.get("name", path_kind))
	if not bounty.is_empty():
		title_text = str(ContentDB.get_enemy(str(bounty["enemy_id"])).get("name", title_text))
	var title := UiKit.label(title_text, 16 if bounty.is_empty() else 15, UiKit.C_TEXT, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	if bounty.is_empty():
		var hint := str(meta.get("hint", ""))
		if path_kind == "forge":
			hint += " · %d хрустиков" % GameSessionRunFlow.FORGE_COST
		box.add_child(UiKit.label(hint, 11, UiKit.C_MUTED))
	else:
		box.add_child(UiKit.label(str(bounty["goal"]), 13, BattleUi.CREAM))
		box.add_child(BattleUi.text("Доплата +%d хрустика" % int(bounty["gold"]), 12, BattleUi.GOLD, true))

	var button := UiKit.button("Войти", true)
	button.custom_minimum_size = Vector2(0, 30)
	button.pressed.connect(func() -> void:
		if on_choose_path.is_valid():
			on_choose_path.call(path_kind)
	)
	box.add_child(button)
	return node


func _clear_path_hud() -> void:
	if path_hud_layer == null:
		return
	for child in path_hud_layer.get_children():
		child.queue_free()
	path_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preparation_panel = null
	loot_panel = null


func _build_preparation_hud() -> void:
	_clear_path_hud()
	if path_hud_layer == null or not session.is_preparing_battle():
		return
	var choices := session.ready_card_choices()
	if choices.is_empty():
		ready_picker_open = false
	var width := 430.0 if ready_picker_open else 374.0
	preparation_panel = BattleUi.panel("plate", 15, 12)
	preparation_panel.position = Vector2(1262 - width, 101)
	preparation_panel.custom_minimum_size = Vector2(width, 0)
	preparation_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	path_hud_layer.add_child(preparation_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	preparation_panel.add_child(box)
	var title := session.pending_transition_title
	if title.is_empty() or title == "Скоро бой":
		title = "Подготовка к бою"
	box.add_child(BattleUi.text(title, 14, BattleUi.GOLD, true))
	var enemy := session.pending_enemy
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 8)
	box.add_child(heading)
	var name_label := BattleUi.text(str(enemy.get("name", "Чудовище")), 22, BattleUi.CREAM, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(name_label)
	heading.add_child(BattleUi.icon("heart", 20, Color("eb7363")))
	heading.add_child(BattleUi.text(str(int(enemy.get("hp", 8))), 17, BattleUi.CREAM, true))

	var intents := ContentDB.enemy_intents_for(str(enemy.get("id", "")))
	if not intents.is_empty():
		box.add_child(UiKit.label("Первый ход · %s" % str(intents[0].get("name", "")), 14, BattleUi.WATER))
	var bounty := session.combat_bounty()
	if not bounty.is_empty():
		box.add_child(UiKit.label("%s · Награда +%d хрустиков" % [str(bounty["goal"]), int(bounty["gold"])], 13, BattleUi.GOLD))

	if ready_picker_open:
		_build_ready_card_options(box, choices)
	elif not choices.is_empty():
		var card_name := str(ContentDB.get_card(session.pending_ready_card).get("name", ""))
		var label := "Выбрать карту на старт" if card_name.is_empty() else "На старт · %s" % card_name
		var prepare := BattleUi.button(label)
		prepare.pressed.connect(_toggle_ready_picker)
		box.add_child(prepare)

	var fight := BattleUi.button("В бой", true)
	fight.pressed.connect(engage_now)
	box.add_child(fight)


func _build_ready_card_options(box: VBoxContainer, choices: Array[String]) -> void:
	box.add_child(BattleUi.text("Одна карта в стартовую руку", 14, BattleUi.GOLD, true))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = mini(choices.size(), 5) * 54
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)
	for card_id in choices:
		var card := ContentDB.get_card(card_id)
		var prepared := card_id == session.pending_ready_card
		var option := BattleUi.panel("steel", 8, 5)
		list.add_child(option)
		var row := HBoxContainer.new()
		option.add_child(row)
		var detail := VBoxContainer.new()
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(detail)
		var name_label := BattleUi.text(str(card["name"]), 14, BattleUi.GOLD if prepared else BattleUi.CREAM, true)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		detail.add_child(name_label)
		var summary := EffectResolver.preview_line(card)
		var effects := BattleUi.text(summary, 12, BattleUi.MUTED)
		effects.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		detail.add_child(effects)
		var pick := BattleUi.button("Убрать" if prepared else "В руку")
		pick.custom_minimum_size.y = 34
		pick.tooltip_text = "%s\n%s" % [str(card.get("text", "")), summary]
		pick.pressed.connect(_select_ready_card.bind("" if prepared else card_id))
		row.add_child(pick)
	var back := BattleUi.button("Назад")
	back.pressed.connect(_toggle_ready_picker)
	box.add_child(back)


func _toggle_ready_picker() -> void:
	ready_picker_open = not ready_picker_open
	_build_preparation_hud()


func _select_ready_card(card_id: String) -> void:
	ready_picker_open = false
	session.set_ready_card(card_id)


func engage_now() -> void:
	if session.is_preparing_battle() and on_finish_approach.is_valid():
		on_finish_approach.call()


func _build_loot_pick_hud() -> void:
	_clear_path_hud()
	if path_hud_layer == null or session == null:
		return
	path_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var talismans := GameSessionRunFlow.road_loot_talismans(session)
	var has_talismans := not talismans.is_empty()
	loot_panel = BattleUi.panel("plate", 14, 12)
	loot_panel.position = Vector2(492, 145) if has_talismans else Vector2(848, 118)
	loot_panel.custom_minimum_size = Vector2(764 if has_talismans else 408, 0)
	loot_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	path_hud_layer.add_child(loot_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	loot_panel.add_child(box)
	var upgrade := session.road_loot_upgrade()
	var can_reroll := session.can_reroll_road_loot()
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	var heading := BattleUi.text("Выбери одну награду" if has_talismans else "Выбери награду", 18, BattleUi.GOLD, true)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	header.add_child(BattleUi.text("Хрустики %d" % session.state.gold, 13, BattleUi.GOLD))
	var skip := BattleUi.button("Пропустить")
	skip.tooltip_text = "Пропустить награду"
	skip.pressed.connect(session.skip_road_loot)
	header.add_child(skip)
	_add_bounty_payout(box)

	var card_list := box
	if has_talismans:
		var columns := HBoxContainer.new()
		columns.add_theme_constant_override("separation", 16)
		box.add_child(columns)
		card_list = VBoxContainer.new()
		card_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_list.add_theme_constant_override("separation", 8)
		columns.add_child(card_list)
		card_list.add_child(BattleUi.text("Карты", 14, BattleUi.CREAM, true))
		_add_loot_talismans(columns, talismans)

	for cid in session.loot_offer:
		var card_id := str(cid)
		var card: Dictionary = ContentDB.get_card(card_id)
		var pinned := card_id == session.loot_pin_id
		var option := BattleUi.panel("steel", 10, 6)
		card_list.add_child(option)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		option.add_child(row)
		var text_box := VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.add_theme_constant_override("separation", 2)
		row.add_child(text_box)
		var name_label := BattleUi.text(str(card.get("name", card_id)), 14, BattleUi.GOLD if pinned else BattleUi.CREAM, true)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text_box.add_child(name_label)
		text_box.add_child(UiKit.label(EffectResolver.preview_line(card), 12, BattleUi.MUTED))
		if can_reroll:
			var pin_btn := BattleUi.button("Закреплена" if pinned else "Закрепить")
			pin_btn.add_theme_font_size_override("font_size", 13)
			if pinned:
				pin_btn.add_theme_stylebox_override("normal", BattleUi.frame("bronze"))
				pin_btn.add_theme_color_override("font_color", BattleUi.GOLD)
				pin_btn.tooltip_text = "Снять закрепление"
			pin_btn.pressed.connect(session.pin_road_loot.bind(card_id))
			row.add_child(pin_btn)
		var pick_btn := BattleUi.button("Взять")
		pick_btn.custom_minimum_size = Vector2(76, 36)
		pick_btn.pressed.connect(session.take_road_loot.bind(card_id))
		row.add_child(pick_btn)

	var cost := GameSessionRunFlow.LOOT_REROLL_COST
	if can_reroll:
		if session.loot_pin_id.is_empty():
			card_list.add_child(BattleUi.text("Закрепи карту, которую хочешь оставить.", 13, BattleUi.MUTED))
		var reroll_btn := BattleUi.button("Заменить две карты · %d хрустика" % cost)
		reroll_btn.add_theme_stylebox_override("disabled", BattleUi.frame("spent"))
		reroll_btn.add_theme_color_override("font_disabled_color", BattleUi.MUTED)
		reroll_btn.disabled = session.loot_pin_id.is_empty()
		reroll_btn.pressed.connect(session.reroll_road_loot)
		card_list.add_child(reroll_btn)
	elif session.loot_rerolled:
		card_list.add_child(BattleUi.text("Две карты заменены", 13, BattleUi.MUTED))
	elif session.state.gold < cost:
		card_list.add_child(BattleUi.text("Перебор стоит %d хрустика" % cost, 13, BattleUi.MUTED))

	if not upgrade.is_empty():
		var upgrade_panel := BattleUi.panel("steel", 12, 8)
		box.add_child(upgrade_panel)
		var detail := VBoxContainer.new()
		detail.add_theme_constant_override("separation", 5)
		upgrade_panel.add_child(detail)
		detail.add_child(BattleUi.text("Подкладка из плаща", 16, BattleUi.GOLD, true))
		detail.add_child(UiKit.label("Заменит один «Щит». " + str(upgrade.get("text", "")), 13, BattleUi.CREAM))
		var upgrade_btn := BattleUi.button("Улучшить щит", true)
		upgrade_btn.custom_minimum_size.y = 36
		upgrade_btn.pressed.connect(session.take_road_loot_upgrade)
		detail.add_child(upgrade_btn)


func _add_loot_talismans(columns: HBoxContainer, talismans: Array[Dictionary]) -> void:
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 328
	list.add_theme_constant_override("separation", 8)
	columns.add_child(list)
	list.add_child(BattleUi.text("Талисманы", 14, BattleUi.CREAM, true))

	for talisman in talismans:
		var id := str(talisman["id"])
		var is_spur := id == RunState.SILVER_SPUR
		var offer := BattleUi.panel("steel" if is_spur else "bronze", 12, 8)
		list.add_child(offer)
		var details := VBoxContainer.new()
		details.add_theme_constant_override("separation", 5)
		offer.add_child(details)
		var title := str(talisman["name"])
		details.add_child(BattleUi.text(title, 16, BattleUi.WATER if is_spur else BattleUi.GOLD, true))
		details.add_child(UiKit.label(str(talisman["blurb"]), 14, BattleUi.CREAM))
		var equip := BattleUi.button("Надеть", true)
		equip.tooltip_text = "Надеть «%s» вместо карты" % title
		equip.pressed.connect(session.take_road_loot_talisman.bind(id))
		details.add_child(equip)


func _add_bounty_payout(box: VBoxContainer) -> void:
	var bonus := int(session.state.combat_flags.get(RunState.BOUNTY_GOLD, 0))
	if bonus > 0:
		box.add_child(BattleUi.text("За поручение +%d хрустика" % bonus, 13, BattleUi.GOLD, true))


func _animate_hero() -> void:
	if hero == null:
		return
	if parallax != null:
		parallax.focus_foreground_on(hero)
	if hero_shadow != null:
		var pulse := sin(hero_t * 2.4) * 0.02
		hero_shadow.scale.x = 1.0 + pulse
		hero_shadow.modulate.a = 0.26 + pulse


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
	if is_instance_valid(enemy_actor) and _enemy_art_id == eid:
		_refresh_enemy_chrome()
		return
	_clear_enemy()

	_enemy_art_id = eid
	enemy_actor = Control.new()
	enemy_actor.position = ENEMY_FIGHT_POS
	enemy_actor.size = Vector2(320, 280)
	enemy_actor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_actor.z_index = 80
	world_layer.add_child(enemy_actor)

	# низ рамки 300×246 — на линии земли героя (y 552 на экране)
	enemy_art = UiKit.art_rect(ContentDB.enemy_asset_path(eid), Rect2(10, 20, 300, 246))
	if enemy_art != null:
		enemy_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		enemy_actor.add_child(enemy_art)
	_refresh_enemy_chrome()


func _refresh_enemy_chrome() -> void:
	if enemy_actor == null or session == null:
		return
	if intent_chip != null and is_instance_valid(intent_chip):
		enemy_actor.remove_child(intent_chip)
		intent_chip.queue_free()
		intent_chip = null
	if session.combat == null:
		return

	var combat := session.combat
	intent_chip = BattleUi.panel("plate", 12, 10)
	intent_chip.position = Vector2(38, maxf(-208.0, enemy_art.position.y - 100.0) if is_instance_valid(enemy_art) else -95.0)
	intent_chip.size = Vector2(244, 73)
	intent_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intent_chip.z_index = 180
	enemy_actor.add_child(intent_chip)

	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 5)
	intent_chip.add_child(rows)
	var vitals := HBoxContainer.new()
	vitals.add_theme_constant_override("separation", 9)
	rows.add_child(vitals)
	var seen_name := "В лунном свете" if combat.shows_true_form() else combat.enemy_name
	var name_label := BattleUi.text(seen_name, 14, BattleUi.CREAM, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vitals.add_child(name_label)
	vitals.add_child(BattleUi.text("%d / %d" % [combat.enemy_hp, combat.enemy_max_hp], 14, BattleUi.CREAM, true))

	var health := ProgressBar.new()
	var track := StyleBoxFlat.new()
	track.bg_color = Color("131d27")
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("ba665b")
	health.add_theme_stylebox_override("background", track)
	health.add_theme_stylebox_override("fill", fill)
	health.custom_minimum_size = Vector2(0, 6)
	health.max_value = maxi(combat.enemy_max_hp, 1)
	health.value = combat.enemy_hp
	health.show_percentage = false
	rows.add_child(health)

	var intent := HBoxContainer.new()
	intent.add_theme_constant_override("separation", 6)
	rows.add_child(intent)
	var kind := str(combat.current_intent.get("kind", ""))
	var attack := kind == "attack"
	var color := Color("f3a78f") if attack else BattleUi.WATER
	var icon := "sword" if attack else "shield" if kind == "defend" else "skill"
	intent.add_child(BattleUi.icon(icon, 16, color))
	var description := combat.telemetry_line()
	if combat.bell_attack_silenced():
		description = "Набат сорван"
	elif combat.bell_is_winding_up():
		description = "Готовит набат · удар %d" % combat.prepared_attack_damage()
	elif combat.dragon_is_winding_up():
		description = "Готовит дыхание · удар %d" % combat.prepared_attack_damage()
	elif combat.dragon_wind_phase and kind == "dirty":
		description = "Порыв ветра · Залип"
	elif combat.has_interruptible_preparation():
		var move := "Разводит ветви" if combat.preparation_charge() > 0 else "Замах сбит"
		description = "%s · удар %d" % [move, combat.prepared_attack_damage()]
	elif attack and not combat.intent_revealed:
		description = "Удар ≈ %d" % combat.potential_damage()
	var clue := BattleUi.text(description, 13, color)
	clue.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	clue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intent.add_child(clue)
	if combat.dragon_wind_phase:
		rows.add_child(BattleUi.text("Ветер на шпиле", 13, BattleUi.GOLD, true))

	var bounty := session.combat_bounty()
	if not bounty.is_empty():
		var fulfilled := session.is_combat_bounty_met(bounty)
		var goal := str(bounty["progress"] if fulfilled else bounty.get("combat_hint", bounty["goal"]))
		var tint := Color("accf9d") if fulfilled else BattleUi.GOLD
		var objective := HBoxContainer.new()
		objective.add_theme_constant_override("separation", 6)
		rows.add_child(objective)
		objective.add_child(BattleUi.icon("skill", 16, tint))
		objective.add_child(BattleUi.text(goal, 13, tint, true))


func _refresh_true_form() -> void:
	var combat := session.combat
	if combat == null or enemy_art == null:
		return
	var revealed := combat.shows_true_form()
	if not revealed:
		if true_enemy_art != null:
			true_enemy_art.hide()
			weak_point.hide()
			enemy_art.show()
		return
	if true_enemy_art == null:
		_build_true_form()
	if true_enemy_art == null:
		return
	if not true_enemy_art.visible:
		true_enemy_art.modulate = Color(1.28, 1.38, 1.50)
		create_tween().tween_property(true_enemy_art, "modulate", Color.WHITE, 0.30)
	true_enemy_art.show()
	enemy_art.hide()
	weak_point.visible = combat.can_target_weak_point()
	if weak_point.visible:
		weak_point_forecast.text = combat.weak_point_forecast()


func _build_true_form() -> void:
	var dragon := session.combat.enemy_id == "dragon"
	var art_size := Vector2(192, 184) if dragon else enemy_art.size
	true_enemy_art = UiKit.texture_rect_from_path(ContentDB.enemy_truth_path(session.combat.enemy_id), art_size.x, art_size.y)
	if true_enemy_art == null:
		return
	true_enemy_art.position = Vector2(58, 82) if dragon else enemy_art.position
	true_enemy_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	true_enemy_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_actor.add_child(true_enemy_art)
	true_enemy_art.hide()

	weak_point = Control.new()
	weak_point.position = Vector2(142, 171) if dragon else Vector2(286, 134)
	weak_point.size = Vector2(350, 92) if dragon else Vector2(236, 130)
	weak_point.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_actor.add_child(weak_point)
	if dragon:
		var axis := Panel.new()
		axis.position = Vector2(0, 10)
		axis.size = Vector2(28, 46)
		axis.mouse_filter = Control.MOUSE_FILTER_IGNORE
		axis.add_theme_stylebox_override("panel", BattleUi.focus_outline())
		weak_point.add_child(axis)
		var line := ColorRect.new()
		line.position = Vector2(28, 32)
		line.size = Vector2(104, 2)
		line.color = BattleUi.WATER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		weak_point.add_child(line)
	else:
		var rope := UiKit.texture_rect_from_path("res://assets/enemies/belfry_chime_rope.png", art_size.x, art_size.y)
		if rope != null:
			rope.position = enemy_art.position - weak_point.position
			rope.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			rope.mouse_filter = Control.MOUSE_FILTER_IGNORE
			weak_point.add_child(rope)
	var plate := BattleUi.panel("steel", 12, 7)
	plate.position = Vector2(132, 16) if dragon else Vector2(70, 26)
	plate.size = Vector2(155, 48)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weak_point.add_child(plate)
	var captions := VBoxContainer.new()
	plate.add_child(captions)
	captions.add_child(BattleUi.text("Ось флюгера" if dragon else "Верёвка", 14, BattleUi.GOLD, true))
	weak_point_forecast = BattleUi.text("", 13, BattleUi.CREAM)
	captions.add_child(weak_point_forecast)


func _clear_enemy() -> void:
	if enemy_actor != null and is_instance_valid(enemy_actor):
		enemy_actor.queue_free()
	enemy_actor = null
	_enemy_art_id = ""
	enemy_art = null
	true_enemy_art = null
	weak_point = null
	weak_point_forecast = null
	intent_chip = null
