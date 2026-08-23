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

	_build_top_hud()
	_build_side_buttons()
	_build_corner_piles()
	_build_veil()
	_build_inventory_drawer()
	_build_map_drawer()


func _build_top_hud() -> void:
	var progress := PanelContainer.new()
	progress.position = Vector2(18, 12)
	progress.size = Vector2(170, 52)
	UiKit.style_panel(progress, Color(0.08, 0.10, 0.15, 0.92), UiKit.C_LINE)
	add_child(progress)
	var pbox := VBoxContainer.new()
	pbox.add_theme_constant_override("separation", 2)
	progress.add_child(pbox)
	pbox.add_child(UiKit.label("СЕССИЯ", 11, UiKit.C_MUTED, false))
	pbox.add_child(UiKit.label(session.state.progress_label(), 13, UiKit.C_ACCENT, false))

	var resources := PanelContainer.new()
	resources.position = Vector2(204, 12)
	resources.size = Vector2(642, 52)
	UiKit.style_panel(resources, Color(0.08, 0.10, 0.15, 0.92), UiKit.C_LINE)
	add_child(resources)

	var row := HBoxContainer.new()
	row.set_anchors_preset(PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	resources.add_child(row)
	row.add_child(_stat_chip("♥", "%d/%d" % [session.state.stability, RunState.STABILITY_MAX], UiKit.C_BAD if session.state.stability <= 3 else UiKit.C_OK))
	row.add_child(_stat_chip("ОД", str(session.state.action_points), UiKit.C_INFO))
	row.add_child(_stat_chip("◎", str(session.state.focus), UiKit.C_TEXT))
	row.add_child(_stat_chip("🪙", str(session.state.gold), UiKit.C_GOLD))
	row.add_child(_stat_chip("БАГ", str(session.state.bug_pressure), UiKit.C_BAD if session.state.bug_pressure > 0 else UiKit.C_MUTED))

	var scripts := PanelContainer.new()
	scripts.position = Vector2(862, 12)
	scripts.size = Vector2(400, 52)
	UiKit.style_panel(scripts, Color(0.08, 0.10, 0.15, 0.92), UiKit.C_LINE)
	add_child(scripts)
	var srow := HBoxContainer.new()
	srow.set_anchors_preset(PRESET_FULL_RECT)
	srow.add_theme_constant_override("separation", 8)
	scripts.add_child(srow)
	srow.add_child(_script_chip("роль", _role_short_line(), UiKit.C_ACCENT))
	srow.add_child(_script_chip("эффекты", _script_short_line(), UiKit.C_INFO if session.state.bug_pressure == 0 else UiKit.C_BAD))


func _build_side_buttons() -> void:
	var inv := UiKit.button("ИНВ", false)
	inv.position = Vector2(18, 84)
	inv.size = Vector2(72, 36)
	inv.pressed.connect(func() -> void:
		if on_toggle_inventory.is_valid():
			on_toggle_inventory.call()
	)
	add_child(inv)

	var map_btn := UiKit.button("КАРТА", false)
	map_btn.position = Vector2(1176, 84)
	map_btn.size = Vector2(86, 36)
	map_btn.pressed.connect(func() -> void:
		if on_toggle_map.is_valid():
			on_toggle_map.call()
	)
	add_child(map_btn)


func _build_corner_piles() -> void:
	add_child(_make_corner_pile(
		Vector2(16, 598),
		"Колода",
		_draw_count(),
		UiKit.C_INFO
	))
	add_child(_make_corner_pile(
		Vector2(1172, 598),
		"Сброс",
		session.state.discard_pile.size(),
		UiKit.C_MUTED
	))


func _make_corner_pile(pos: Vector2, title: String, amount: int, border: Color) -> Control:
	var pile_root := Control.new()
	pile_root.position = pos
	pile_root.size = Vector2(92, 114)
	pile_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pile_root.z_index = 12

	var caption := UiKit.label(title, 11, UiKit.C_MUTED, false)
	caption.position = Vector2(0, 0)
	caption.size = Vector2(92, 16)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pile_root.add_child(caption)

	var stack := PanelContainer.new()
	stack.position = Vector2(8, 18)
	stack.size = Vector2(76, 96)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.style_panel(stack, Color("101521"), border)
	pile_root.add_child(stack)

	var stack_host := Control.new()
	stack_host.custom_minimum_size = Vector2(76, 96)
	stack_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(stack_host)

	var card_back := UiKit.texture_rect_from_path(ContentDB.card_back_asset_path(), 68, 88)
	if card_back != null:
		card_back.position = Vector2(4, 4)
		card_back.size = Vector2(68, 88)
		card_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack_host.add_child(card_back)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color(0.04, 0.05, 0.09, 0.40)
	stack_host.add_child(shade)

	var badge := PanelContainer.new()
	badge.position = Vector2(54, 78)
	badge.size = Vector2(36, 28)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.style_panel(badge, Color("1a1010"), UiKit.C_BAD)
	pile_root.add_child(badge)
	var count := UiKit.label(str(amount), 14, UiKit.C_TEXT, false)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(count)
	return pile_root


func _draw_count() -> int:
	if session.ui_mode == "combat" or session.combat != null:
		return session.state.draw_pile.size()
	return session.state.deck_cards.size()


func _build_veil() -> void:
	if session != null and session.ui_mode == "approach":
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
	drawer.z_index = 20
	UiKit.style_panel(drawer, Color(0.08, 0.09, 0.13, 0.96), Color("5f4334"))
	add_child(drawer)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	drawer.add_child(box)
	box.add_child(UiKit.label("Инвентарь", 20, UiKit.C_ACCENT, false))
	box.add_child(UiKit.label(_loadout_line(), 12, UiKit.C_MUTED))
	box.add_child(UiKit.label("Карманы %d/%d" % [session.state.inventory.size(), session.state.inventory_limit], 12, UiKit.C_INFO, false))
	if session.ui_mode == "approach":
		box.add_child(UiKit.label("Пока бежишь — переложи карманы ↑↓. Можно сразу в бой.", 12, UiKit.C_ACCENT))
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
	box.add_child(UiKit.label("Теги: %s" % session.state.all_tags_line(), 12, UiKit.C_MUTED))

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
	text_box.add_child(UiKit.label(str(item.get("blurb", "Предмет.")), 11, UiKit.C_MUTED))

	if on_move_item.is_valid() and session.ui_mode == "approach":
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
	drawer.z_index = 20
	UiKit.style_panel(drawer, Color(0.08, 0.09, 0.13, 0.96), UiKit.C_LINE)
	add_child(drawer)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	drawer.add_child(box)
	box.add_child(UiKit.label("Карта и скрипты", 20, UiKit.C_ACCENT, false))
	box.add_child(UiKit.label("Забег не выходит из кадра: это просто выездная панель.", 12, UiKit.C_MUTED))
	box.add_child(UiKit.label("Пассив", 16, UiKit.C_TEXT, false))
	box.add_child(UiKit.label(RunRoleLogic.passive_text(session.state.role_id), 12, UiKit.C_MUTED))
	box.add_child(UiKit.label("Ошибки", 16, UiKit.C_TEXT, false))
	box.add_child(UiKit.label(session.state.bug_line(), 12, UiKit.C_BAD if session.state.bug_pressure > 0 else UiKit.C_MUTED))
	box.add_child(UiKit.label("Доминирующие теги", 16, UiKit.C_TEXT, false))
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


func _stat_chip(icon_text: String, value_text: String, color: Color) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(112, 0)
	UiKit.style_panel(panel, Color("141924"), color)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	row.add_child(UiKit.label(icon_text, 12, color, false))
	row.add_child(UiKit.label(value_text, 14, UiKit.C_TEXT, false))
	return panel


func _script_chip(title: String, value: String, border: Color) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.style_panel(panel, Color("141924"), border)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	box.add_child(UiKit.label(title.to_upper(), 10, UiKit.C_MUTED, false))
	box.add_child(UiKit.label(value, 11, UiKit.C_TEXT, false))
	return panel


func _loadout_line() -> String:
	var hero_name := str(ContentDB.get_card(session.state.hero_card_id).get("name", "оружие не выбрано"))
	var role_name := str(ContentDB.get_card(session.state.role_card_id).get("name", "профессия не выбрана"))
	return "%s  |  %s" % [hero_name, role_name]


func _role_short_line() -> String:
	if session.state.role_id == "":
		return "пассив еще не выбран"
	return str(ContentDB.get_card(session.state.role_card_id).get("name", session.state.role_id))


func _script_short_line() -> String:
	if session.state.bug_pressure > 0:
		return "хаос %d" % session.state.bug_pressure
	var parts := session.state.dominant_tags(2)
	if parts.is_empty():
		return "чистый прогон"
	return " · ".join(parts)


func _dominant_tags_line() -> String:
	var tags := session.state.dominant_tags(3)
	if tags.is_empty():
		return "пока без выраженного уклона"
	return " · ".join(tags)
