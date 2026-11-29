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


static func preview_line(card: Dictionary, full: bool = true, bonus_dmg: int = 0, show_cost: bool = true) -> String:
	if not full:
		return "последствия скрыты"
	var bits: PackedStringArray = []
	if show_cost:
		bits.append("%s: %d" % [TagLexicon.AP_NAME, int(card.get("cost", 1))])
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
		bits.append("%s %+d" % [TagLexicon.AP_NAME, ap])
	var draw := int(card.get("draw", 0))
	if draw > 0:
		bits.append("добор %d" % draw)
	if bool(card.get("reveal_intent", false)):
		bits.append("чутьё")
	if str(card.get("create_item", "")) != "":
		var item := ContentDB.get_consumable(str(card.get("create_item", "")))
		bits.append("предмет: %s" % str(item.get("name", "?")))
	if bool(card.get("exhaust_battle", false)):
		bits.append("сгорает в бою")
	if bool(card.get("exhaust_run", false)):
		bits.append("сгорает в походе")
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


static func apply(card: Dictionary, state: RunState, combat: CombatState = null, write_meta: bool = true) -> String:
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
				if str(card.get("id", "")) != "":
					state.role_card_id = str(card.get("id", ""))
				state.set_run_flag("role_%s" % role, true)
				state.set_run_flag("has_role", true)
				bits.append("%s Повадка: %s" % [TagLexicon.ROLE_ICON, TagLexicon.role_name(role)])
			"flag":
				if write_meta:
					MetaSave.set_flag(str(eff.get("id", "")), true)
				state.set_run_flag(str(eff.get("id", "")), true)
			"meta_flag":
				if write_meta:
					MetaSave.set_flag(str(eff.get("id", "")), true)
				state.set_run_flag(str(eff.get("id", "")), true)
			"currency":
				var c := int(eff.get("n", 1))
				state.currency_earned += c
				bits.append("%s Сокровища %+d" % [TagLexicon.TICKET_ICON, c])
			"gold":
				var g := int(eff.get("n", 1))
				state.add_gold(g)
				bits.append("%s Хрустики %+d" % [TagLexicon.GOLD_ICON, g])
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
		bits.append("%s %+d -> %d" % [TagLexicon.AP_NAME, ap_delta, state.action_points])

	var draw := int(card.get("draw", 0))
	for _i in range(draw):
		state.draw_card()
	if draw > 0:
		bits.append("Добор %d" % draw)

	var hero_boost := int(card.get("hero_boost", 0))
	if hero_boost > 0:
		state.hero_bonus_damage += hero_boost
		bits.append("Мави %+d к урону" % hero_boost)

	var created_item := str(card.get("create_item", ""))
	if created_item != "":
		if state.add_item(created_item):
			var item := ContentDB.get_consumable(created_item)
			bits.append("Предмет: %s" % str(item.get("name", created_item)))
		else:
			bits.append("Заначка полна")

	if bool(card.get("strip_weapon", false)):
		state.strip_weapon()
		state.enemy_strikes_first = true
		bits.append("Меча больше нет. Теперь враги бьют первыми.")

	var bug_delta := int(card.get("bug_delta", 0))
	if bug_delta > 0:
		state.bug_pressure += bug_delta
		state.add_tag("bug", bug_delta)
		bits.append("Шкода %+d" % bug_delta)

	if combat != null:
		var card_id := str(card.get("id", ""))
		var damage: int = state.card_damage(card_id)
		var spur_bonus := state.silver_spur_bonus(card_id)
		if spur_bonus > 0:
			state.set_combat_flag(RunState.SILVER_SPUR_TURN, -1)
			bits.append("Серебряная шпора · урон %+d" % spur_bonus)
		if card_id == "moon_claw" and state.has_combat_flag(RunState.COUNTER_READY):
			state.set_combat_flag(RunState.COUNTER_READY, false)
			bits.append("Контрудар +%d" % RunState.COUNTER_DAMAGE)
		if damage > 0:
			var dealt: int = int(combat.take_damage(damage))
			if state.card_hits(card_id) == 2:
				state.set_combat_flag(RunState.COUNTER_RING_TURN, -1)
				if not combat.is_defeated():
					dealt += combat.take_damage(damage)
					bits.append("Кольцо контрудара · второй удар")
			if dealt > 0:
				bits.append("⚔ Урон %d -> враг %d/%d" % [dealt, combat.enemy_hp, combat.enemy_max_hp])
			else:
				bits.append("⚔ Урон ушел в броню")
		if bool(card.get("counter_guard", false)):
			state.set_turn_flag(RunState.COUNTER_GUARD)
		var carry_limit := int(card.get(RunState.BLOCK_ON_PREPARE, 0))
		if carry_limit > 0 and combat.is_preparing():
			state.set_turn_flag(RunState.BLOCK_ON_PREPARE, carry_limit)
			bits.append("На следующий ход до %d блока" % carry_limit)
		if not combat.is_defeated() and combat.interrupt_preparation(card_id):
			state.set_combat_flag(RunState.INTERRUPTED_PREPARATION)
			bits.append("Замах сбит. Следующий удар %d" % combat.prepared_attack_damage())
		if card_id == "moon_leap" and not combat.is_defeated() and state.can_prime_silver_spur():
			state.set_combat_flag(RunState.SILVER_SPUR_TURN, state.combat_turn_index + 1)
			bits.append("Шпора · «Выпад» %+d урона на следующем ходу" % RunState.SILVER_SPUR_DAMAGE)
		if bool(card.get("reveal_intent", false)):
			var first_reveal := combat.reveal_intent()
			bits.append("Чутьё: замысел ясен")
			if first_reveal:
				var bonus := RunRoleLogic.draw_on_reveal(state)
				if not bonus.is_empty():
					bits.append(bonus)
		_apply_role_combat_passives(card, state, bits)

	var result_text := str(card.get("resolve", ""))
	if result_text == "":
		result_text = "Мави делает вид, что так и задумано."
	if bits.size() > 0:
		result_text += "\n\n[изменения] " + " · ".join(bits)
	if state.is_crashed():
		result_text += "\n\n⚠ БОДРОСТЬ 0 — Мави засыпает."
	return result_text


static func _apply_role_combat_passives(card: Dictionary, state: RunState, bits: PackedStringArray) -> void:
	match str(state.role_id):
		"lawyer":
			if bool(card.get("reveal_intent", false)):
				state.gain_block(1)
				bits.append("%s: 🛡 +1 -> %d" % [TagLexicon.role_name("lawyer"), state.block])
		"bard":
			if not state.has_turn_flag("bard_encore") and _is_support_card(card):
				state.set_turn_flag("bard_encore", true)
				state.add_action_points(1)
				bits.append("%s: %s +1 -> %d" % [TagLexicon.role_name("bard"), TagLexicon.AP_NAME, state.action_points])
		"speedrunner":
			if not state.has_turn_flag("speedrunner_chain") and int(card.get("cost", 1)) == 0:
				state.set_turn_flag("speedrunner_chain", true)
				if state.draw_card():
					bits.append("%s: добор 1" % TagLexicon.role_name("speedrunner"))
				else:
					bits.append("%s: добор не сработал" % TagLexicon.role_name("speedrunner"))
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
