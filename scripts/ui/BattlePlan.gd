extends RefCounted

const FORECAST := preload("res://scripts/core/BattlePlanForecast.gd")


static func build(host: Control, session: GameSession, cards: Array[PackedStringArray], active_slot: int,
		on_slot: Callable, on_card: Callable, on_remove: Callable, on_start: Callable) -> void:
	for child in host.get_children():
		host.remove_child(child)
		child.queue_free()
	CombatScreenBuilder.add_tray(host)

	var row := HBoxContainer.new()
	row.position = Vector2(142, 567)
	row.size = Vector2(1118, 136)
	row.add_theme_constant_override("separation", 12)
	host.add_child(row)

	if session.battle_plan_in_progress():
		var plate := BattleUi.panel("steel", 16, 12)
		plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(plate)
		var details := VBoxContainer.new()
		details.alignment = BoxContainer.ALIGNMENT_CENTER
		details.add_theme_constant_override("separation", 8)
		plate.add_child(details)
		details.add_child(BattleUi.text("Мави исполняет план", 20, BattleUi.GOLD, true))
		var intent := session.combat.current_intent.duplicate()
		intent["damage"] = session.combat.potential_damage()
		var names := PackedStringArray()
		var scheduled: Array[PackedStringArray] = [session.scheduled_plan_cards()]
		var simulated: Dictionary = FORECAST.build(session.state, session.combat, scheduled)
		var effects: Array[Dictionary] = simulated["turns"][0]["card_effects"]
		for index in range(scheduled[0].size()):
			var card_id := scheduled[0][index]
			names.append(_card_name(card_id) + _talisman_suffix(card_id, effects[index] if index < effects.size() else {}))
		details.add_child(BattleUi.text("Следом · %s   /   %s" % [
			"Пропуск" if names.is_empty() else " → ".join(names), _intent_label(intent)], 16, BattleUi.CREAM))
		return

	var projection: Dictionary = FORECAST.build(session.state, session.combat, cards)
	var turns: Array[Dictionary] = projection["turns"]
	var active_turn := turns[active_slot] if active_slot < turns.size() else {}
	row.add_child(_hand(session, cards, active_slot, active_turn, on_card))
	for slot in range(cards.size()):
		var intent := turns[slot] if slot < turns.size() else {}
		var original_damage := session.combat.prepared_attack_damage() if slot == 1 and session.combat.is_preparing() else -1
		row.add_child(_slot(cards[slot], slot, slot == active_slot, intent, original_damage,
			session.plan_card_limit(), on_slot, on_remove))

	var actions := VBoxContainer.new()
	actions.custom_minimum_size.x = 214
	actions.add_theme_constant_override("separation", 6)
	row.add_child(actions)
	var final_stability := int(projection["stability"])
	var final_enemy_hp := int(projection["enemy_hp"])
	var forecast := VBoxContainer.new()
	forecast.add_theme_constant_override("separation", 0)
	actions.add_child(forecast)
	var health_color := Color("eb8672") if final_stability < session.state.stability else BattleUi.WATER
	forecast.add_child(BattleUi.text("Бодрость %d → %d" % [session.state.stability, final_stability], 14, health_color, true))
	forecast.add_child(BattleUi.text("Враг %d → %d" % [session.combat.enemy_hp, final_enemy_hp], 14, BattleUi.CREAM, true))
	if not projection["valid"]:
		forecast.add_child(BattleUi.text("Проверь порядок и лапы", 13, Color("eb8672"), true))
	var play := BattleUi.button("Разыграть план", true)
	play.disabled = not projection["valid"] or (cards[0].is_empty() and cards[1].is_empty())
	play.add_theme_stylebox_override("disabled", BattleUi.frame("spent"))
	play.pressed.connect(on_start)
	actions.add_child(play)
	var manual := BattleUi.button("Ручной бой")
	manual.pressed.connect(session.set_battle_planning.bind(false))
	actions.add_child(manual)


static func _hand(session: GameSession, cards: Array[PackedStringArray], slot: int, turn: Dictionary, on_card: Callable) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 390
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 7)
	var limit := session.plan_card_limit()
	var next: Dictionary = turn if limit == 1 else {
		"claw_hits": turn.get("next_claw_hits", 1),
		"spur_bonus": turn.get("next_spur_bonus", 0),
	}
	var ring_ready := int(next.get("claw_hits", 1)) == 2
	var spur_bonus := int(next.get("spur_bonus", 0))
	var heading := "Ход %d · выбери до двух карт" % (slot + 1) if limit == 2 else "Одна карта на ход"
	if ring_ready:
		heading = "Кольцо · «Когти» ×2 на ходу %d" % (slot + 1)
	elif spur_bonus > 0:
		heading = "Шпора · «Выпад» %+d на ходу %d" % [spur_bonus, slot + 1]
	box.add_child(BattleUi.text(heading, 16, BattleUi.GOLD if ring_ready or spur_bonus > 0 else BattleUi.CREAM, true))

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 95
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)

	var shown: Array[String] = []
	for card_id in session.state.hand:
		if card_id in shown:
			continue
		shown.append(card_id)
		var card := ContentDB.get_card(card_id)
		var name := str(card.get("short_name", _card_name(card_id)))
		var suffix := _talisman_suffix(card_id, next)
		var btn := BattleUi.button(name + suffix)
		btn.clip_text = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_stylebox_override("disabled", BattleUi.frame("spent"))
		btn.disabled = not _can_queue_card(session, cards, slot, turn, card)
		btn.tooltip_text = str(card.get("text", ""))
		if card_id in cards[slot] or not suffix.is_empty():
			btn.add_theme_stylebox_override("normal", BattleUi.frame("bronze"))
		btn.pressed.connect(on_card.bind(card_id))
		grid.add_child(btn)

	var skip := BattleUi.button("Пропустить ход")
	skip.pressed.connect(on_card.bind(""))
	grid.add_child(skip)
	return box


static func _can_queue_card(session: GameSession, cards: Array[PackedStringArray], slot: int,
		turn: Dictionary, card: Dictionary) -> bool:
	if turn.is_empty() or card.is_empty():
		return false
	var replace_card := session.plan_card_limit() == 1
	if not replace_card and turn["defeated"]:
		return false
	var selected := PackedStringArray() if replace_card else cards[slot]
	var card_id := str(card["id"])
	if selected.size() >= session.plan_card_limit() or not session.can_reserve_plan_card(card_id, selected, cards[1 - slot]):
		return false
	if card_id == session.state.hero_card_id and bool(turn["weapon_used_before" if replace_card else "weapon_used"]):
		return false
	var cost := int(card.get("cost", 1))
	if card_id == "moon_claw":
		cost = int(turn["claw_cost_before" if replace_card else "claw_cost"])
	return cost <= int(turn["available_ap" if replace_card else "remaining_ap"])


static func _slot(cards: PackedStringArray, slot: int, active: bool, intent: Dictionary,
		original_damage: int, limit: int, on_slot: Callable, on_remove: Callable) -> PanelContainer:
	var panel := BattleUi.panel("bronze" if active else "steel", 10, 8)
	panel.custom_minimum_size = Vector2(198, 128)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)
	if limit == 1:
		column.add_child(BattleUi.text("Ход %d" % (slot + 1), 14, BattleUi.GOLD if active else BattleUi.MUTED, true))
		column.add_child(BattleUi.text(_intent_label(intent, original_damage), 17, BattleUi.CREAM, true))
		var card_id := cards[0] if not cards.is_empty() else ""
		var name := "Выбрать карту" if card_id.is_empty() else _card_name(card_id)
		var button := BattleUi.button(name + _talisman_suffix(card_id, intent))
		button.clip_text = true
		button.pressed.connect(on_slot.bind(slot))
		column.add_child(button)
		return panel

	var heading := "Ход %d" % (slot + 1)
	if not intent.is_empty():
		heading += " · лапы %d/%d" % [int(intent["remaining_ap"]), int(intent["available_ap"])]
	var select := _compact_button(heading)
	select.pressed.connect(on_slot.bind(slot))
	column.add_child(select)
	column.add_child(BattleUi.text(_intent_label(intent, original_damage), 15, BattleUi.CREAM, true))
	if cards.is_empty():
		var add_card := _compact_button("Выбрать карту")
		add_card.pressed.connect(on_slot.bind(slot))
		column.add_child(add_card)
	for index in range(cards.size()):
		var card_id := cards[index]
		var effects: Array = intent.get("card_effects", [])
		var suffix := _talisman_suffix(card_id, effects[index] if index < effects.size() else {})
		var remove := _compact_button("%s%s  ×" % [_card_name(card_id), suffix])
		remove.tooltip_text = "Убрать «%s» из хода %d" % [_card_name(card_id), slot + 1]
		remove.pressed.connect(on_remove.bind(slot, index))
		column.add_child(remove)
	return panel


static func _compact_button(title: String) -> Button:
	var btn := BattleUi.button(title)
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_stylebox_override("normal", BattleUi.frame("plate", 8, 3))
	btn.add_theme_stylebox_override("hover", BattleUi.frame("steel", 8, 3))
	btn.add_theme_stylebox_override("pressed", BattleUi.frame("steel", 8, 3))
	btn.custom_minimum_size.y = 26
	btn.clip_text = true
	return btn


static func _intent_label(intent: Dictionary, original_damage: int = -1) -> String:
	match str(intent.get("kind", "")):
		"prepare":
			return "Замах"
		"attack":
			var damage := int(intent.get("damage", 0))
			if original_damage >= 0 and original_damage != damage:
				return "Удар · %d → %d" % [original_damage, damage]
			var block := int(intent.get("block", 0))
			if block > 0 and intent.has("available_ap"):
				return "Удар · %d  /  блок %d" % [damage, block]
			return "Удар · %d" % damage
		"defend":
			return "Броня · +%d" % int(intent.get("armor", 0))
	return str(intent.get("name", "Ход не состоится"))


static func _card_name(card_id: String) -> String:
	return "Пропуск" if card_id.is_empty() else str(ContentDB.get_card(card_id).get("name", card_id))


static func _talisman_suffix(card_id: String, turn: Dictionary) -> String:
	if card_id == "moon_claw" and int(turn.get("claw_hits", 1)) == 2:
		return " ×2"
	var bonus := int(turn.get("spur_bonus", 0))
	if card_id == "hero_moonblade" and bonus > 0:
		return " %+d" % bonus
	return ""
