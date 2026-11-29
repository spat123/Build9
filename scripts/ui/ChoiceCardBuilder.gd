class_name ChoiceCardBuilder
extends RefCounted


static func make_card_panel(session: GameSession, card_id: String, mode: String, on_pick: Callable = Callable()) -> PanelContainer:
	var card: Dictionary = ContentDB.get_card(card_id)
	var card_type := str(card.get("type", "?"))
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(180, 240)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.style_panel(panel, UiKit.C_PANEL, _type_color(card_type))

	var host := Control.new()
	host.custom_minimum_size = Vector2(180, 240)
	panel.add_child(host)
	var mystery: bool = mode == "role_pick" or mode == "prologue"
	CardVisuals.decorate_card_host(host, card_type, mystery)

	if mystery:
		var veil := ColorRect.new()
		veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		veil.color = Color(0.05, 0.07, 0.1, 0.42)
		host.add_child(veil)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 12
	box.offset_top = 10
	box.offset_right = -12
	box.offset_bottom = -10
	box.add_theme_constant_override("separation", 5)
	host.add_child(box)

	if mystery:
		_build_role_pick_content(box)
	else:
		_build_card_content(box, session, card, card_id, card_type)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	match mode:
		"hero":
			var choose_btn := UiKit.button("Выбрать", true)
			choose_btn.pressed.connect(func() -> void:
				session.pick_hero(card_id)
			)
			box.add_child(choose_btn)
		"role_pick":
			var role_btn := UiKit.button("Взять повадку", true)
			role_btn.pressed.connect(func() -> void:
				session.pick_role(card_id)
			)
			box.add_child(role_btn)
		"prologue":
			var take_btn := UiKit.button("Выбрать", true)
			take_btn.pressed.connect(func() -> void:
				if on_pick.is_valid():
					on_pick.call(card_id, panel)
				else:
					session.pick_prologue_class(card_id)
			)
			box.add_child(take_btn)
		"display":
			pass

	return panel


static func _build_role_pick_content(box: VBoxContainer) -> void:
	box.add_child(UiKit.label("ПОВАДКА ?", 11, UiKit.C_ACCENT, false))

	var mystery := VBoxContainer.new()
	mystery.custom_minimum_size = Vector2(0, 120)
	mystery.alignment = BoxContainer.ALIGNMENT_CENTER
	mystery.add_theme_constant_override("separation", 6)
	box.add_child(mystery)

	var q := UiKit.label("???", 28, UiKit.C_ACCENT, false)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mystery.add_child(q)

	var hint := UiKit.label("Скрытая повадка", 13, UiKit.C_TEXT, false)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mystery.add_child(hint)

	box.add_child(UiKit.label("Повадка на этот поход", 16, UiKit.C_TEXT))
	box.add_child(UiKit.label("Содержимое откроется только после выбора.", 12, UiKit.C_MUTED))


static func _build_card_content(box: VBoxContainer, session: GameSession, card: Dictionary, card_id: String, card_type: String) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)

	top.add_child(UiKit.label(TagLexicon.card_type_name(card_type).to_upper(), 11, _type_color(card_type), false))

	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_spacer)

	var cost_badge := PanelContainer.new()
	UiKit.style_panel(cost_badge, Color("161d29"), _type_color(card_type))
	top.add_child(cost_badge)
	cost_badge.add_child(UiKit.label("%s: %d" % [TagLexicon.AP_NAME, int(card.get("cost", 1))], 11, UiKit.C_ACCENT, false))

	box.add_child(UiKit.label(str(card.get("name", card_id)), 16, UiKit.C_TEXT))
	box.add_child(UiKit.label(str(card.get("text", "")), 12, UiKit.C_MUTED))

	var bonus: int = 0
	if session != null and card_id == session.state.hero_card_id:
		bonus = session.state.hero_bonus_damage

	var preview_panel := PanelContainer.new()
	UiKit.style_panel(preview_panel, Color("141820"), _type_color(card_type))
	box.add_child(preview_panel)

	var preview_box := VBoxContainer.new()
	preview_panel.add_child(preview_box)
	preview_box.add_child(UiKit.label(EffectResolver.preview_line(card, true, bonus), 12, UiKit.C_TEXT))


static func _type_color(card_type: String) -> Color:
	match card_type:
		"glitch":
			return UiKit.C_BAD
		"patch":
			return UiKit.C_OK
		"hero":
			return UiKit.C_ACCENT
		"role":
			return UiKit.C_ACCENT
		"action":
			return UiKit.C_INFO
		_:
			return UiKit.C_MUTED
