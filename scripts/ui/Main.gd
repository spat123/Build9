extends Control

@onready var root_host: Control = $Root
var session: GameSession
var world_stage: SideRunnerStage
var inventory_drawer_open: bool = false
var map_drawer_open: bool = false

const WORLD_MODES := ["intro", "choose_one", "boom", "path", "path_transition", "approach", "loot", "explore", "combat", "combat_return_transition"]
const FORGE_STAGE := preload("res://scripts/ui/ForgeStage.gd")


func _ready() -> void:
	$Bg.color = UiKit.C_BG
	_build_menu()
	# Для проверки без кликов: Godot --path . -- --autostart (сразу новый забег).
	if "--autostart" in OS.get_cmdline_user_args():
		_start_run.call_deferred()


func _clear_root() -> void:
	world_stage = null
	for c in root_host.get_children():
		c.queue_free()


func _build_menu() -> void:
	_close_drawers()
	_clear_root()
	_add_background_art(ContentDB.hub_asset_path(), Color(0.04, 0.03, 0.02, 0.68))

	var screen_margin := MarginContainer.new()
	screen_margin.set_anchors_preset(PRESET_FULL_RECT)
	screen_margin.add_theme_constant_override("margin_left", 28)
	screen_margin.add_theme_constant_override("margin_top", 24)
	screen_margin.add_theme_constant_override("margin_right", 28)
	screen_margin.add_theme_constant_override("margin_bottom", 24)
	root_host.add_child(screen_margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 18)
	screen_margin.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	root.add_child(header)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 12)
	header.add_child(left)
	left.add_child(UiKit.label("МЕЧ И МИСКА", 48, UiKit.C_ACCENT, false))
	left.add_child(UiKit.label("Сэр Мави Серый отправляется по Лунной дороге.", 16, UiKit.C_MUTED))
	left.add_child(UiKit.label("Бодрость на старте ♥ %d · походов: %d · сокровищ: %d" % [
		RunState.starting_stability(),
		MetaSave.runs_completed,
		MetaSave.currency
	], 13, UiKit.C_INFO))

	var start := UiKit.button("Отправиться в поход", true)
	start.custom_minimum_size = Vector2(0, 48)
	start.pressed.connect(_start_run)
	left.add_child(start)
	if RunSave.has_run():
		var cont := UiKit.button("Продолжить поход")
		cont.custom_minimum_size = Vector2(0, 44)
		cont.pressed.connect(_continue_run)
		left.add_child(cont)

	var logo := UiKit.texture_rect_from_path(ContentDB.logo_asset_path(), 320, 180)
	if logo != null:
		header.add_child(logo)

	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	root.add_child(content)

	var info_panel := PanelContainer.new()
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.style_panel(info_panel)
	content.add_child(info_panel)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 8)
	info_panel.add_child(iv)
	iv.add_child(UiKit.label("Лунная дорога", 20, UiKit.C_ACCENT, false))
	iv.add_child(UiKit.label("До башни всего несколько поворотов. По ночам даже старое пугало может показаться чудовищем.", 14, UiKit.C_TEXT))


func _start_run() -> void:
	session = GameSession.new()
	session.state_changed.connect(_render_run)
	_close_drawers()
	session.start_new_run()
	_render_run()


func _continue_run() -> void:
	session = GameSession.new()
	session.state_changed.connect(_render_run)
	_close_drawers()
	if not RunSave.load_into(session):
		_start_run()
		return
	_render_run()


func _render_run() -> void:
	if not session.owner_view.is_empty():  # «взгляд хозяина» поверх всего, мир под ним продолжает жить
		var ov: Dictionary = session.owner_view
		session.owner_view = {}
		var backdrop := str(ov.get("backdrop_path", RunStageScaffold.resolve_backdrop_path(session)))
		OwnerView.show_over(self, backdrop, str(ov["enemy_id"]), str(ov["line"]), str(ov.get("caption", "")))
	var mode := session.ui_mode
	if _is_world_mode(mode) and is_instance_valid(world_stage) and world_stage.is_inside_tree() and world_stage.can_reuse_world():
		world_stage.sync_from_session()
		if mode != "ending":
			_render_shell()
		return

	_clear_root()
	match mode:
		"pick_hero":
			_render_stage_pick_hero()
		"pick_role", "pick_road_role":
			_render_stage_pick_role()
		"intro", "choose_one", "boom", "path", "path_transition", "approach", "loot", "explore", "combat", "combat_return_transition":
			_render_stage_world()
		"event":
			_render_stage_event()
		"shop":
			_render_stage_shop()
		"forge":
			var stage := FORGE_STAGE.new()
			root_host.add_child(stage)
			stage.configure(session)
		"resolve":
			_render_stage_resolve()
		"ending":
			_render_stage_ending()
		_:
			_render_stage_resolve()

	if mode != "ending":
		_render_shell()


func _is_world_mode(mode: String) -> bool:
	return mode in WORLD_MODES


func _render_stage_world() -> void:
	world_stage = SideRunnerStage.new()
	root_host.add_child(world_stage)
	world_stage.configure(
		session,
		func(kind: String) -> void:
			_close_drawers()
			session.choose_path(kind),
		func() -> void:
			_close_drawers()
			session.commit_pending_room_transition(),
		func() -> void:
			session.commit_post_combat_transition()
	)


func _render_stage_pick_hero() -> void:
	var stage: HeroPickStage = HeroPickStage.new()
	root_host.add_child(stage)
	stage.configure(session)


func _render_stage_pick_role() -> void:
	var stage: RolePickStage = RolePickStage.new()
	root_host.add_child(stage)
	stage.configure(session)


func _render_stage_event() -> void:
	var stage := EventStage.new()
	root_host.add_child(stage)
	stage.configure(session)


func _render_stage_shop() -> void:
	var stage := ShopStage.new()
	root_host.add_child(stage)
	stage.configure(session)


func _render_stage_resolve() -> void:
	var stage := ResolveStage.new()
	root_host.add_child(stage)
	stage.configure(session)


func _render_stage_ending() -> void:
	var stage := EndingStage.new()
	root_host.add_child(stage)
	stage.configure(session, _build_menu)


func _render_shell() -> void:
	_remove_shell()
	var shell := RunHudShell.new()
	shell.z_index = 300
	root_host.add_child(shell)
	shell.configure(
		session,
		inventory_drawer_open,
		map_drawer_open,
		_toggle_inventory_drawer,
		_toggle_map_drawer,
		_close_drawers_and_refresh,
		func(index: int) -> void:
			if session.ui_mode == "combat":
				session.use_inventory_item(index),
		func(index: int, delta: int) -> void:
			session.move_inventory_item(index, delta),
		func() -> void:
			if is_instance_valid(world_stage):
				world_stage.engage_now()
	)


func _refresh_shell() -> void:
	if session == null or session.ui_mode == "ending":
		return
	_render_shell()


func _remove_shell() -> void:
	for child in root_host.get_children():
		if child is RunHudShell:
			root_host.remove_child(child)
			child.queue_free()


func _toggle_inventory_drawer() -> void:
	inventory_drawer_open = not inventory_drawer_open
	if inventory_drawer_open:
		map_drawer_open = false
	_refresh_shell()


func _toggle_map_drawer() -> void:
	map_drawer_open = not map_drawer_open
	if map_drawer_open:
		inventory_drawer_open = false
	_refresh_shell()


func _close_drawers() -> void:
	inventory_drawer_open = false
	map_drawer_open = false


func _close_drawers_and_refresh() -> void:
	_close_drawers()
	_refresh_shell()


func _add_background_art(path: String, veil: Color) -> void:
	var bg := UiKit.texture_rect_from_path(path, size.x, size.y, true)
	if bg != null:
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_host.add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = veil
	root_host.add_child(shade)
