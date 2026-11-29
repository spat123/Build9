extends RefCounted
## Preview runs normal combat rules against copies and skips writes to the meta save.


static func build(state: RunState, combat: CombatState, cards: Array[PackedStringArray]) -> Dictionary:
	var projected_state := RunState.new(state.rng_seed)
	projected_state.from_dict(state.to_dict().duplicate(true))
	var projected_combat := CombatState.new()
	projected_combat.from_dict(combat.to_dict().duplicate(true))
	var turns: Array[Dictionary] = []
	var valid := true

	for slot in range(cards.size()):
		var intent := projected_combat.current_intent
		var turn := {
			"kind": str(intent.get("kind", "")),
			"name": str(intent.get("name", "")),
			"armor": int(intent.get("armor", 0)),
			"damage": projected_combat.potential_damage(),
			"claw_hits": projected_state.card_hits("moon_claw"),
			"spur_bonus": projected_state.silver_spur_bonus("hero_moonblade"),
			"available_ap": projected_state.action_points,
			"claw_cost_before": projected_state.card_cost("moon_claw"),
			"weapon_used_before": projected_state.has_turn_flag("weapon_used"),
		}
		var card_effects: Array[Dictionary] = []
		for card_id in cards[slot]:
			card_effects.append({
				"claw_hits": projected_state.card_hits(card_id),
				"spur_bonus": projected_state.silver_spur_bonus(card_id),
			})
			var card := ContentDB.get_card(card_id)
			if card.is_empty() or not projected_state.can_play_card(card_id):
				valid = false
				continue
			GameSessionCombatFlow.resolve_combat_card(projected_state, projected_combat, card, false, false)
			if bool(card.get("strip_weapon", false)):
				projected_combat.apply_enemy_turn(projected_state)
				projected_combat.roll_next_intent(projected_state.rng)
			if projected_combat.is_defeated():
				break
		turn["remaining_ap"] = projected_state.action_points
		turn["claw_cost"] = projected_state.card_cost("moon_claw")
		turn["weapon_used"] = projected_state.has_turn_flag("weapon_used")
		turn["next_claw_hits"] = projected_state.card_hits("moon_claw")
		turn["next_spur_bonus"] = projected_state.silver_spur_bonus("hero_moonblade")
		turn["block"] = projected_state.block
		turn["card_effects"] = card_effects
		turn["defeated"] = projected_combat.is_defeated()
		turns.append(turn)
		if projected_combat.is_defeated():
			break
		projected_combat.apply_enemy_turn(projected_state)
		if projected_state.is_crashed():
			break
		var held_cards := cards[slot + 1] if slot + 1 < cards.size() else PackedStringArray()
		GameSessionCombatFlow.start_next_turn(projected_state, projected_combat, held_cards)
		if projected_state.is_crashed():
			break

	return {
		"turns": turns,
		"stability": projected_state.stability,
		"enemy_hp": projected_combat.enemy_hp,
		"valid": valid,
	}
