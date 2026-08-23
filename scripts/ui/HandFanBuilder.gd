class_name HandFanBuilder
extends RefCounted


static func build(hand_host: Control, session: GameSession, on_play_card: Callable, on_aim_card: Callable = Callable()) -> void:
	for child in hand_host.get_children():
		child.queue_free()

	var hand_size: int = session.state.hand.size()
	if hand_size == 0:
		var empty := UiKit.label("Рука пуста", 12, UiKit.C_MUTED, false)
		empty.position = Vector2(12, 20)
		hand_host.add_child(empty)
		return

	var card_size := Vector2(208, 292)
	var available_width: float = hand_host.size.x
	if available_width <= 1.0:
		available_width = hand_host.custom_minimum_size.x
	if available_width <= 1.0:
		available_width = 680.0

	var step: float = 132.0
	if hand_size > 1:
		step = (available_width - card_size.x) / float(hand_size - 1)
		step = clamp(step, 92.0, 146.0)

	var total_width: float = card_size.x + step * float(hand_size - 1)
	var start_x: float = maxf(0.0, (available_width - total_width) * 0.5)
	var base_y: float = 92.0

	for i in range(hand_size):
		var card_id: String = str(session.state.hand[i])
		var panel := _make_hand_card(session, card_id, on_play_card, on_aim_card)
		panel.position = Vector2(start_x + step * float(i), base_y)
		panel.set_meta("base_position", panel.position)
		panel.set_meta("base_z", i)
		panel.z_index = i
		hand_host.add_child(panel)


static func _make_hand_card(session: GameSession, card_id: String, on_play_card: Callable, on_aim_card: Callable = Callable()) -> PanelContainer:
	var card := ContentDB.get_card(card_id)
	var card_type: String = str(card.get("type", "?"))
	var can_play: bool = session.state.can_play_card(card_id)
	var bonus: int = session.state.hero_bonus_damage if card_id == session.state.hero_card_id else 0

	var panel := PanelContainer.new()
	panel.size = Vector2(208, 292)
	panel.custom_minimum_size = panel.size
	panel.pivot_offset = panel.size * 0.5
	UiKit.style_panel(panel, UiKit.C_PANEL, _type_color(card_type))
	if not can_play:
		panel.modulate = Color(1.0, 1.0, 1.0, 0.72)

	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(host)
	CardVisuals.decorate_card_host(host, card_type)

	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color(0.06, 0.08, 0.12, 0.28)
	host.add_child(veil)

	var top := HBoxContainer.new()
	top.offset_left = 8
	top.offset_top = 8
	top.offset_right = -8
	top.offset_bottom = 0
	top.size = Vector2(190, 30)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 6)
	host.add_child(top)
	top.add_child(UiKit.label(card_type.to_upper(), 11, _type_color(card_type), false))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	var cost_badge := PanelContainer.new()
	cost_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.style_panel(cost_badge, Color("161d29"), _type_color(card_type))
	cost_badge.add_child(UiKit.label("%d ОД" % int(card.get("cost", 1)), 12, UiKit.C_ACCENT, false))
	top.add_child(cost_badge)

	var title := UiKit.label(str(card.get("name", card_id)), 19, UiKit.C_TEXT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.position = Vector2(12, 44)
	title.size = Vector2(184, 48)
	host.add_child(title)

	if card_id == session.state.hero_card_id:
		var used: bool = session.state.has_turn_flag("weapon_used")
		var weapon_line := "1 удар за ход"
		if used:
			weapon_line = "уже в этом ходу"
		var weapon_hint := UiKit.label(weapon_line, 12, UiKit.C_BAD if used else UiKit.C_ACCENT, false)
		weapon_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		weapon_hint.position = Vector2(12, 96)
		weapon_hint.size = Vector2(184, 28)
		host.add_child(weapon_hint)

	var text := UiKit.label(EffectResolver.preview_line(card, true, bonus), 13, UiKit.C_MUTED)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.position = Vector2(12, 144)
	text.size = Vector2(184, 88)
	host.add_child(text)

	var hitbox := Button.new()
	hitbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hitbox.focus_mode = Control.FOCUS_NONE
	hitbox.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hitbox.flat = true
	hitbox.text = ""
	hitbox.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	hitbox.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	hitbox.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	hitbox.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	panel.add_child(hitbox)

	hitbox.mouse_entered.connect(func() -> void:
		if is_instance_valid(panel):
			_set_hover_state(panel, true)
	)
	hitbox.mouse_exited.connect(func() -> void:
		if is_instance_valid(panel):
			_set_hover_state(panel, false)
	)
	hitbox.pressed.connect(func() -> void:
		if not session.state.can_play_card(card_id):
			return
		var needs_aim: bool = on_aim_card.is_valid() and _card_needs_aim(session, card_id)
		if needs_aim:
			on_aim_card.call(card_id, panel)
		else:
			on_play_card.call(card_id)
	)
	return panel


static func _card_needs_aim(session: GameSession, card_id: String) -> bool:
	var card: Dictionary = ContentDB.get_card(card_id)
	if int(card.get("damage", 0)) > 0:
		return true
	if bool(card.get("strip_weapon", false)):
		return true
	if card_id == session.state.hero_card_id:
		return true
	return false


static func _set_hover_state(panel: Control, hovered: bool) -> void:
		if not is_instance_valid(panel):
		return
	var base_position: Vector2 = panel.position
	if panel.has_meta("base_position"):
		base_position = panel.get_meta("base_position")
	var base_z: int = panel.z_index
	if panel.has_meta("base_z"):
		base_z = int(panel.get_meta("base_z"))
	if panel.has_meta("hover_tween"):
		var tween_ref: Variant = panel.get_meta("hover_tween")
		if tween_ref is Tween:
			(tween_ref as Tween).kill()

	if hovered:
		panel.z_index = base_z + 100

	var target_position := base_position + Vector2(0, -96 if hovered else 0)
	var target_scale := Vector2(1.08, 1.08) if hovered else Vector2.ONE
	var tween := panel.create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "position", target_position, 0.14)
	tween.parallel().tween_property(panel, "scale", target_scale, 0.14)
	if not hovered:
		tween.finished.connect(func() -> void:
			panel.z_index = base_z
		)
	panel.set_meta("hover_tween", tween)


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
