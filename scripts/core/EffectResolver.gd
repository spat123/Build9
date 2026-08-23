class_name EffectResolver
extends RefCounted


static func stability_delta(card: Dictionary) -> int:
	if card.has("stability"):
		return int(card["stability"])
	match str(card.get("type", "")):
		"glitch":
			return -1
		"patch":
			return 1
		_:
			return 0


static func focus_delta(card: Dictionary) -> int:
	if card.has("focus"):
		return int(card["focus"])
	return 0


static func preview_line(card: Dictionary, full: bool = true, bonus_dmg: int = 0) -> String:
	if not full:
		return "последствия скрыты"
	var bits: PackedStringArray = []
	var cost := int(card.get("cost", 1))
	bits.append("ОД %d" % cost)
	var dmg := int(card.get("damage", 0)) + bonus_dmg
	if dmg > 0:
		bits.append("⚔ %d" % dmg)
	var block := int(card.get("block", 0))
	if block > 0:
		bits.append("🛡 %d" % block)
	var sta := stability_delta(card)
	if sta != 0:
		bits.append(TagLexicon.format_stability(sta))
	var foc := focus_delta(card)
	if foc != 0:
		bits.append(TagLexicon.format_focus(foc))
	var ap := int(card.get("ap_delta", 0))
	if ap != 0:
		bits.append("ОД %+d" % ap)
	var draw := int(card.get("draw", 0))
	if draw > 0:
		bits.append("добор %d" % draw)
	if bool(card.get("reveal_intent", false)):
		bits.append("скан")
	if str(card.get("create_item", "")) != "":
		var item := ContentDB.get_consumable(str(card.get("create_item", "")))
		bits.append("предмет: %s" % str(item.get("name", "?")))
	if bool(card.get("exhaust_battle", false)):
		bits.append("сгорает в бою")
	if bool(card.get("exhaust_run", false)):
		bits.append("сгорает в забеге")
	if bits.is_empty():
		bits.append("без цены")
	return " · ".join(bits)


static func preview_story(card: Dictionary, full: bool = true) -> String:
	if not full:
		return ""
	var resolve := str(card.get("resolve", "")).strip_edges()
	if resolve == "":
		return ""
	if resolve.length() > 90:
		return resolve.substr(0, 87) + "…"
	return resolve


static func apply(card: Dictionary, state: RunState, combat: CombatState = null) -> String:
	var bits: PackedStringArray = []
	for eff in card.get("effects", []):
		if typeof(eff) != TYPE_DICTIONARY:
			continue
		match str(eff.get("op", "")):
			"tag":
				var tag := str(eff.get("tag", ""))
				var amount := int(eff.get("n", 1))
				state.add_tag(tag, amount)
				bits.append(TagLexicon.format_tag(tag, amount))
			"role":
				var role := str(eff.get("id", ""))
				state.role_id = role
				state.set_run_flag("role_%s" % role, true)
				bits.append("%s Роль: %s" % [TagLexicon.ROLE_ICON, role])
			"flag":
				MetaSave.set_flag(str(eff.get("id", "")), true)
				state.set_run_flag(str(eff.get("id", "")), true)
			"meta_flag":
				MetaSave.set_flag(str(eff.get("id", "")), true)
				state.set_run_flag(str(eff.get("id", "")), true)
			"currency":
				var c := int(eff.get("n", 1))
				state.currency_earned += c
				bits.append("%s Тикет %+d" % [TagLexicon.TICKET_ICON, c])
			"gold":
				var g := int(eff.get("n", 1))
				state.add_gold(g)
				bits.append("🪙 Золото %+d" % g)
			_:
				pass

	var sta := stability_delta(card)
	if sta != 0:
		state.change_stability(sta)
		bits.append(TagLexicon.format_stability(sta, state.stability))

	var foc := focus_delta(card)
	if foc != 0:
		state.change_focus(foc)
		bits.append(TagLexicon.format_focus(foc, state.focus))

	var block := int(card.get("block", 0))
	if block > 0:
		state.gain_block(block)
		bits.append("🛡 Блок +%d -> %d" % [block, state.block])

	var ap_delta := int(card.get("ap_delta", 0))
	if ap_delta != 0:
		state.add_action_points(ap_delta)
		bits.append("ОД %+d -> %d" % [ap_delta, state.action_points])

	var draw := int(card.get("draw", 0))
	for _i in range(draw):
		state.draw_card()
	if draw > 0:
		bits.append("Добор %d" % draw)

	var hero_boost := int(card.get("hero_boost", 0))
	if hero_boost > 0:
		state.hero_bonus_damage += hero_boost
		bits.append("Герой %+d к урону" % hero_boost)

	var created_item := str(card.get("create_item", ""))
	if created_item != "":
		if state.add_item(created_item):
			var item := ContentDB.get_consumable(created_item)
			bits.append("Предмет: %s" % str(item.get("name", created_item)))
		else:
			bits.append("Inventory_Overflow_Exception")

	if bool(card.get("strip_weapon", false)):
		state.strip_weapon()
		state.enemy_strikes_first = true
		bits.append("Оружие: null. Initiative сломана.")

	var bug_delta := int(card.get("bug_delta", 0))
	if bug_delta > 0:
		state.bug_pressure += bug_delta
		state.add_tag("bug", bug_delta)
		bits.append("Хаос %+d" % bug_delta)

	if combat != null:
		var damage: int = state.card_damage(str(card.get("id", "")))
		if damage > 0:
			var dealt: int = int(combat.take_damage(damage))
			if dealt > 0:
				bits.append("⚔ Урон %d -> враг %d/%d" % [dealt, combat.enemy_hp, combat.enemy_max_hp])
			else:
				bits.append("⚔ Урон ушел в броню")
		if bool(card.get("reveal_intent", false)):
			combat.reveal_intent()
			bits.append("Телеметрия уточнена")
		_apply_role_combat_passives(card, state, bits)

	var result_text := str(card.get("resolve", ""))
	if result_text == "":
		result_text = "KNOWN ISSUE: эффект без текста."
	if bits.size() > 0:
		result_text += "\n\n[изменения] " + " · ".join(bits)
	if state.is_crashed():
		result_text += "\n\n⚠ СТАБИЛЬНОСТЬ 0 — билд падает."
	return result_text


static func _apply_role_combat_passives(card: Dictionary, state: RunState, bits: PackedStringArray) -> void:
	match str(state.role_id):
		"lawyer":
			if bool(card.get("reveal_intent", false)):
				state.gain_block(1)
				bits.append("Юрист: 🛡 +1 -> %d" % state.block)
		"bard":
			if not state.has_turn_flag("bard_encore") and _is_support_card(card):
				state.set_turn_flag("bard_encore", true)
				state.add_action_points(1)
				bits.append("Бард: ОД +1 -> %d" % state.action_points)
		"speedrunner":
			if not state.has_turn_flag("speedrunner_chain") and int(card.get("cost", 1)) == 0:
				state.set_turn_flag("speedrunner_chain", true)
				if state.draw_card():
					bits.append("Спидраннер: добор 1")
				else:
					bits.append("Спидраннер: добор не сработал")
		_:
			pass


static func _is_support_card(card: Dictionary) -> bool:
	var damage := int(card.get("damage", 0))
	if damage > 0:
		return false
	return int(card.get("block", 0)) > 0 \
		or stability_delta(card) > 0 \
		or focus_delta(card) > 0 \
		or int(card.get("draw", 0)) > 0 \
		or int(card.get("ap_delta", 0)) > 0 \
		or bool(card.get("reveal_intent", false)) \
		or str(card.get("create_item", "")) != ""
