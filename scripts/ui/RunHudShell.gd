class_name RunHudShell
extends Control

var session: GameSession
var inventory_open: bool = false
var map_open: bool = false
var on_toggle_inventory: Callable
var on_toggle_map: Callable
var on_close_drawers: Callable
var on_use_item: Callable
var on_move_item: Callable
var on_engage_now: Callable


func configure(
		p_session: GameSession,
		p_inventory_open: bool,
		p_map_open: bool,
		p_on_toggle_inventory: Callable,
		p_on_toggle_map: Callable,
		p_on_close_drawers: Callable,
		p_on_use_item: Callable = Callable(),
		p_on_move_item: Callable = Callable(),
		p_on_engage_now: Callable = Callable()
) -> void:
	session = p_session
	inventory_open = p_inventory_open
	map_open = p_map_open
	on_toggle_inventory = p_on_toggle_inventory
	on_toggle_map = p_on_toggle_map
	on_close_drawers = p_on_close_drawers
	on_use_item = p_on_use_item
	on_move_item = p_on_move_item
	on_engage_now = p_on_engage_now
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_inside_tree():
		_build()


func _ready() -> void:
	if session != null:
		_build()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	if session == null or session.state == null:
		return

	var combat := session.ui_mode == "combat"
	_build_vitals(combat)
	if combat:
		_build_piles()
	elif session.ui_mode != "pick_road_role":
		_build_location()
	_build_side_buttons()
	_build_veil()
	_build_inventory_drawer()
	_build_map_drawer()


func _build_vitals(combat: bool) -> void:
	var plate := BattleUi.panel("steel", 9, 8)
	plate.position = Vector2(18, 18)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	plate.add_child(row)
	var portrait := UiKit.texture_rect_from_path(ContentDB.hero_portrait_path(), 58, 58)
	if portrait != null:
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(portrait)

	var readout := VBoxContainer.new()
	readout.alignment = BoxContainer.ALIGNMENT_CENTER
	readout.add_theme_constant_override("separation", 6)
	row.add_child(readout)
	var health := HBoxContainer.new()
	health.add_theme_constant_override("separation", 8)
	readout.add_child(health)
	health.add_child(BattleUi.icon("heart", 20, Color("eb7363")))
	health.add_child(BattleUi.text("%d / %d" % [session.state.stability, RunState.STABILITY_MAX], 20, BattleUi.CREAM, true))
	if session.state.block > 0 and combat:
		health.add_child(BattleUi.icon("shield", 18, BattleUi.WATER))
		health.add_child(BattleUi.text(str(session.state.block), 16, BattleUi.WATER, true))

	if combat:
		var energy := HBoxContainer.new()
		energy.add_theme_constant_override("separation", 5)
		energy.tooltip_text = "%d лап для розыгрыша карт" % session.state.action_points
		readout.add_child(energy)
		var available := session.state.action_points
		for index in range(RunState.ACTION_POINTS_BASE):
			energy.add_child(BattleUi.icon("paw", 18, BattleUi.GOLD if index < available else Color("61737b")))
		if available > RunState.ACTION_POINTS_BASE:
			energy.add_child(BattleUi.text("+%d" % (available - RunState.ACTION_POINTS_BASE), 14, BattleUi.GOLD, true))


func _build_location() -> void:
	var label_text := session.state.progress_label()
	var parts := label_text.split(" · ", false, 1)
	var plate := BattleUi.panel("plate", 14, 8)
	plate.position = Vector2(478, 20)
	plate.size = Vector2(324, 44)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	var text := BattleUi.text(parts[0], 16, BattleUi.CREAM, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if parts.size() > 1:
		var caption := VBoxContainer.new()
		caption.add_theme_constant_override("separation", 0)
		plate.add_child(caption)
		caption.add_child(text)
		var progress := BattleUi.text(parts[1].capitalize(), 12, BattleUi.MUTED)
		progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_child(progress)
	else:
		plate.add_child(text)


func _build_piles() -> void:
	_add_pile("Колода", session.state.draw_pile.size(), 579)
	_add_pile("Сброс", session.state.discard_pile.size(), 641)


func _add_pile(title: String, count: int, y: float) -> void:
	var panel := BattleUi.panel("plate", 7, 6)
	panel.position = Vector2(16, y)
	panel.size = Vector2(111, 52)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	panel.add_child(row)
	row.add_child(BattleUi.icon("stack", 32))
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(BattleUi.text(title, 12, BattleUi.MUTED))
	text.add_child(BattleUi.text(str(count), 16, BattleUi.CREAM, true))


func _build_side_buttons() -> void:
	var inventory := BattleUi.button("Заначка")
	inventory.position = Vector2(1036, 20)
	inventory.size = Vector2(119, 42)
	inventory.pressed.connect(func() -> void:
		if on_toggle_inventory.is_valid():
			on_toggle_inventory.call()
	)
	add_child(inventory)

	var map_button := BattleUi.button("Карта")
	map_button.position = Vector2(1165, 20)
	map_button.size = Vector2(97, 42)
	map_button.pressed.connect(func() -> void:
		if on_toggle_map.is_valid():
			on_toggle_map.call()
	)
	add_child(map_button)


func _build_veil() -> void:
	if session.is_preparing_battle():
		return
	if not inventory_open and not map_open:
		return
	var veil := Button.new()
	veil.set_anchors_preset(PRESET_FULL_RECT)
	veil.flat = true
	veil.text = ""
	veil.focus_mode = Control.FOCUS_NONE
	veil.mouse_default_cursor_shape = Control.CURSOR_ARROW
	veil.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	veil.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	veil.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	veil.modulate = Color(1, 1, 1, 1)
	var bg := ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = Color(0.02, 0.03, 0.05, 0.24)
	veil.add_child(bg)
	veil.pressed.connect(func() -> void:
		if on_close_drawers.is_valid():
			on_close_drawers.call()
	)
	add_child(veil)


func _build_inventory_drawer() -> void:
	var drawer := PanelContainer.new()
	drawer.position = Vector2(-344, 132)
	drawer.size = Vector2(326, 570)
	drawer.z_index = 300  # выше героя (240)
	UiKit.style_panel(drawer, Color(0.08, 0.09, 0.13, 0.96), Color("5f4334"))
	add_child(drawer)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	drawer.add_child(box)
	box.add_child(UiKit.label("Заначка", 20, UiKit.C_ACCENT, false))
	box.add_child(UiKit.label(_loadout_line(), 12, UiKit.C_MUTED))
	var talisman := ContentDB.get_talisman(session.state.talisman_id)
	if not talisman.is_empty():
		var equipped := BattleUi.text("Талисман · %s" % str(talisman["name"]), 13, BattleUi.GOLD, true)
		equipped.mouse_filter = Control.MOUSE_FILTER_PASS
		equipped.tooltip_text = str(talisman["blurb"])
		box.add_child(equipped)
	box.add_child(UiKit.label("Занято %d/%d" % [session.state.inventory.size(), session.state.inventory_limit], 12, UiKit.C_INFO, false))
	if session.is_preparing_battle():
		box.add_child(UiKit.label("Стрелками ↑↓ можно изменить порядок припасов.", 12, UiKit.C_ACCENT))
		if on_engage_now.is_valid():
			var fight_btn := UiKit.button("В бой", true)
			fight_btn.custom_minimum_size = Vector2(0, 40)
			fight_btn.pressed.connect(func() -> void:
				on_engage_now.call()
			)
			box.add_child(fight_btn)

	var items_wrap := VBoxContainer.new()
	items_wrap.add_theme_constant_override("separation", 6)
	box.add_child(items_wrap)
	if session.state.inventory.is_empty():
		items_wrap.add_child(UiKit.label("Пока пусто.", 13, UiKit.C_MUTED))
	else:
		for i in range(session.state.inventory.size()):
			items_wrap.add_child(_inventory_row(i))

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 1)
	divider.color = UiKit.C_LINE
	box.add_child(divider)
	box.add_child(UiKit.label("Колода", 16, UiKit.C_TEXT, false))
	box.add_child(UiKit.label(session.state.deck_status_line(), 12, UiKit.C_MUTED))
	box.add_child(UiKit.label("Нрав: %s" % session.state.all_tags_line(), 12, UiKit.C_MUTED))

	var tween := drawer.create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(drawer, "position:x", 18 if inventory_open else -344, 0.18)


func _inventory_row(index: int) -> Control:
	var item_id := str(session.state.inventory[index])
	var item: Dictionary = ContentDB.get_consumable(item_id)
	var panel := PanelContainer.new()
	UiKit.style_panel(panel, Color("151a24"), Color("5f4334"))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)

	var icon := UiKit.texture_rect_from_path(ContentDB.consumable_asset_path(item_id), 24, 24)
	if icon != null:
		row.add_child(icon)

	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override("separation", 2)
	row.add_child(text_box)
	text_box.add_child(UiKit.label(str(item.get("name", item_id)), 13, UiKit.C_TEXT, false))
	text_box.add_child(UiKit.label(str(item.get("blurb", "Припас.")), 11, UiKit.C_MUTED))

	if on_move_item.is_valid() and session.is_preparing_battle():
		var up_btn := UiKit.button("↑", false)
		up_btn.custom_minimum_size = Vector2(36, 28)
		up_btn.disabled = index <= 0
		up_btn.pressed.connect(func() -> void:
			on_move_item.call(index, -1)
		)
		row.add_child(up_btn)
		var down_btn := UiKit.button("↓", false)
		down_btn.custom_minimum_size = Vector2(36, 28)
		down_btn.disabled = index >= session.state.inventory.size() - 1
		down_btn.pressed.connect(func() -> void:
			on_move_item.call(index, 1)
		)
		row.add_child(down_btn)

	if on_use_item.is_valid() and session.ui_mode == "combat":
		var use_btn := UiKit.button("Исп.", false)
		use_btn.custom_minimum_size = Vector2(56, 28)
		use_btn.pressed.connect(func() -> void:
			on_use_item.call(index)
		)
		row.add_child(use_btn)

	return panel


func _build_map_drawer() -> void:
	var drawer := PanelContainer.new()
	drawer.position = Vector2(1280, 132)
	drawer.size = Vector2(326, 570)
	drawer.z_index = 300  # выше героя (240)
	UiKit.style_panel(drawer, Color(0.08, 0.09, 0.13, 0.96), UiKit.C_LINE)
	add_child(drawer)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	drawer.add_child(box)
	box.add_child(UiKit.label("Карта похода", 20, UiKit.C_ACCENT, false))
	box.add_child(BattleUi.text("Чутьё %d  ·  Хрустики %d" % [session.state.focus, session.state.gold], 13, BattleUi.MUTED))
	box.add_child(UiKit.label("Повадка", 16, UiKit.C_TEXT, false))
	box.add_child(UiKit.label(RunRoleLogic.passive_text(session.state.role_id), 12, UiKit.C_MUTED))
	box.add_child(UiKit.label("Помехи", 16, UiKit.C_TEXT, false))
	box.add_child(UiKit.label(session.state.bug_line(), 12, UiKit.C_BAD if session.state.bug_pressure > 0 else UiKit.C_MUTED))
	box.add_child(UiKit.label("Нрав", 16, UiKit.C_TEXT, false))
	box.add_child(UiKit.label(_dominant_tags_line(), 12, UiKit.C_INFO))
	box.add_child(UiKit.label("Маршрут", 16, UiKit.C_TEXT, false))
	box.add_child(_zone_list())

	var tween := drawer.create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(drawer, "position:x", 936 if map_open else 1280, 0.18)


func _zone_list() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	for i in range(ContentDB.zones.size()):
		var zone: Dictionary = ContentDB.zones[i]
		var row := PanelContainer.new()
		var border := UiKit.C_LINE
		if i == session.state.zone_index:
			border = UiKit.C_ACCENT
		elif i < session.state.zone_index:
			border = UiKit.C_OK
		UiKit.style_panel(row, Color("151a24"), border)
		var text := str(zone.get("name", "?"))
		if i == session.state.zone_index:
			text += "  |  %d/%d" % [
				session.state.rooms_cleared_in_zone,
				int(zone.get("rooms_to_clear", 4))
			]
		row.add_child(UiKit.label(text, 12, UiKit.C_TEXT, false))
		box.add_child(row)
	var boss := PanelContainer.new()
	UiKit.style_panel(boss, Color("151a24"), UiKit.C_BAD)
	boss.add_child(UiKit.label("ФИНАЛЬНЫЙ БОСС", 12, UiKit.C_TEXT, false))
	box.add_child(boss)
	return box


func _loadout_line() -> String:
	var hero_name := str(ContentDB.get_card(session.state.hero_card_id).get("name", "оружие не выбрано"))
	var role_name := str(ContentDB.get_card(session.state.role_card_id).get("name", "повадка не выбрана"))
	return "%s  |  %s" % [hero_name, role_name]


func _dominant_tags_line() -> String:
	var tags := session.state.dominant_tags(3)
	if tags.is_empty():
		return "пока не определился"
	return " · ".join(tags)
