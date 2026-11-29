class_name HandFanBuilder
extends RefCounted

const CARD_SIZE := Vector2(168, 140)
const CARD_GAP := 9.0


static func build(hand_host: Control, session: GameSession, on_play_card: Callable, on_aim_card: Callable, on_preview: Callable, on_discard: Callable) -> void:
	var hand := session.state.hand
	if hand.is_empty():
		var empty := BattleUi.text("Рука пуста", 15, BattleUi.MUTED)
		empty.position = Vector2(14, 50)
		hand_host.add_child(empty)
		return

	var gaps := CARD_GAP * (hand.size() - 1)
	var card_width := minf(CARD_SIZE.x, floorf((hand_host.size.x - gaps) / hand.size()))
	var width := card_width * hand.size() + gaps
	var start := maxf(0.0, (hand_host.size.x - width) / 2.0)
	for index in range(hand.size()):
		var card := _make_card(session, hand[index], card_width, on_play_card, on_aim_card, on_preview, on_discard)
		card.position = Vector2(roundf(start + index * (card_width + CARD_GAP)), 0)
		card.size = Vector2(card_width, CARD_SIZE.y)
		hand_host.add_child(card)


static func _make_card(session: GameSession, card_id: String, width: float, on_play_card: Callable, on_aim_card: Callable, on_preview: Callable, on_discard: Callable) -> Button:
	var card := ContentDB.get_card(card_id)
	var discarding := on_discard.is_valid()
	var playable := session.state.can_discard_card(card_id) if discarding else session.state.can_play_card(card_id)
	var damage := session.state.card_damage(card_id)
	var block := int(card.get("block", 0))
	var bonus := damage - int(card.get("damage", 0))
	var has_padding := bool(card.get("counter_guard", false))
	var counter_ready := card_id == "moon_claw" and session.state.has_combat_flag(RunState.COUNTER_READY)
	var hits := session.state.card_hits(card_id)
	var spur_bonus := session.state.silver_spur_bonus(card_id)
	var free_claws := card_id == "moon_claw" and session.state.has_combat_flag(RunRoleLogic.FREE_CLAWS)
	var state_skin := "paper" if playable else "spent"
	var ink := BattleUi.PAPER if playable else Color("f4eee1")
	var polish := BattleUi.frame(state_skin)
	polish.modulate_color = Color(1.08, 1.08, 1.08)
	var pressed := BattleUi.frame(state_skin)
	pressed.modulate_color = Color(0.88, 0.90, 0.91)

	var control := Button.new()
	control.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	control.custom_minimum_size = Vector2(width, CARD_SIZE.y)
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if playable else Control.CURSOR_ARROW
	control.add_theme_stylebox_override("normal", BattleUi.frame(state_skin))
	control.add_theme_stylebox_override("hover", polish)
	control.add_theme_stylebox_override("pressed", pressed)
	control.add_theme_stylebox_override("focus", BattleUi.focus_outline())

	var ribbon_color := Color("263d48") if playable else Color("303b49")
	var carries_block := int(card.get(RunState.BLOCK_ON_PREPARE, 0)) > 0
	if playable and (discarding or has_padding or counter_ready or hits == 2 or spur_bonus > 0 or free_claws or (carries_block and session.combat.is_preparing())):
		ribbon_color = Color("675037")
	_add_line(control, Rect2(8, 11, width - 16, 34), ribbon_color)
	_add_line(control, Rect2(10, 44, width - 20, 2), Color("a9855b") if playable else Color("738898"))

	var name_text := str(card.get("name", card_id))
	var title := _line(str(card.get("short_name", name_text)), Rect2(46, 11, width - 58, 34), 14 if has_padding or carries_block else 15, BattleUi.CREAM, true)
	control.add_child(title)

	var cost_badge := BattleUi.panel("bronze" if playable else "plate", 0, 0)
	cost_badge.position = Vector2(10, 12)
	cost_badge.size = Vector2(34, 31)
	cost_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.add_child(cost_badge)
	var cost := _line(str(session.state.card_cost(card_id)), Rect2(0, 0, 34, 31), 17, BattleUi.GOLD if playable else BattleUi.MUTED, true)
	cost_badge.add_child(cost)

	var default_icon := "sword" if damage > 0 else "shield" if block > 0 else "skill"
	var icon_name := str(card.get("combat_icon", default_icon))
	var icon_color := Color("783b39") if damage > 0 else Color("39576a") if block > 0 else Color("4b5b4e")
	var icon := BattleUi.icon(icon_name, 48, icon_color if playable else Color("aab8c1"))
	icon.position = Vector2((width - 48) / 2.0, 49)
	control.add_child(icon)
	_add_line(control, Rect2(14, 102, width - 28, 2), Color("a9855b") if playable else Color("748896"))

	var summary := EffectResolver.preview_line(card, true, bonus, false)
	if has_padding or carries_block:
		summary += "\n" + str(card.get("text", ""))
	elif summary.is_empty():
		summary = str(card.get("text", ""))
	if free_claws:
		summary += "\nЩитоносец · 0 лап"
	if hits == 2 and not discarding:
		summary += "\nКольцо контрудара · два удара"
	if spur_bonus > 0 and not discarding:
		summary += "\nСеребряная шпора · урон %+d" % spur_bonus
	if card_id == "moon_leap" and not discarding and session.state.can_prime_silver_spur():
		summary += "\nШпора · «Выпад» %+d на следующем ходу" % RunState.SILVER_SPUR_DAMAGE
	if bool(card.get("reveal_intent", false)) and not session.combat.intent_revealed and RunRoleLogic.can_draw_on_reveal(session.state):
		summary += "\nСледопыт · добор 1 карты"
	var face_effects := PackedStringArray()
	if damage > 0:
		face_effects.append("Урон %d × 2" % damage if hits == 2 and not discarding else "Урон %d" % damage)
	if block > 0:
		face_effects.append("Блок %d" % block)
	var stability := EffectResolver.stability_delta(card)
	if stability != 0:
		face_effects.append("Бодрость %+d" % stability)
		var focus := EffectResolver.focus_delta(card)
		if damage == 0 and block == 0 and focus != 0:
			face_effects[0] = "♥ %+d · Чутьё %+d" % [stability, focus]
	var face_text := summary if face_effects.is_empty() else "  ·  ".join(face_effects)
	control.add_child(_line(face_text, Rect2(9, 105, width - 18, 25), 13, ink, true))

	var availability := ""
	if discarding:
		availability = "Сбросить за +1 лапу" if playable else "Выбери обычную карту"
	elif not playable:
		availability = "Уже сыграно в этом ходу" if card_id == session.state.hero_card_id and session.state.has_turn_flag("weapon_used") else "Не хватает лап"
	control.tooltip_text = "\n".join(PackedStringArray([name_text, summary, availability])).strip_edges()
	var outline := Panel.new()
	outline.position = Vector2(-2, -2)
	outline.size = Vector2(width, CARD_SIZE.y) + Vector2(4, 4)
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.add_theme_stylebox_override("panel", BattleUi.focus_outline())
	outline.hide()
	control.add_child(outline)
	var preview := func() -> void:
		outline.show()
		on_preview.call(card_id)
	var clear_preview := func() -> void:
		outline.hide()
		on_preview.call("")
	control.mouse_entered.connect(preview)
	control.mouse_exited.connect(clear_preview)
	control.focus_entered.connect(preview)
	control.focus_exited.connect(clear_preview)
	control.pressed.connect(func() -> void:
		if discarding:
			if playable:
				on_discard.call(card_id)
			return
		if not session.state.can_play_card(card_id):
			return
		if on_aim_card.is_valid() and (damage > 0 or bool(card.get("strip_weapon", false))):
			on_aim_card.call(card_id, control)
		else:
			on_play_card.call(card_id)
	)
	return control


static func _line(value: String, bounds: Rect2, size: int, ink: Color, bold: bool = false) -> Label:
	var label := BattleUi.text(value, size, ink, bold)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.position = bounds.position
	label.size = bounds.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


static func _add_line(host: Control, bounds: Rect2, ink: Color) -> void:
	var strip := ColorRect.new()
	strip.position = bounds.position
	strip.size = bounds.size
	strip.color = ink
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(strip)
