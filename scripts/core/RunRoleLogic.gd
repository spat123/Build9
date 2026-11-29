class_name RunRoleLogic
extends RefCounted

const FREE_CLAWS := "shieldbearer_free_claws"
const SHIELD_BONUS_USED := "shieldbearer_bonus_used"
const REVEAL_DRAW_USED := "tracker_reveal_draw_used"


static func reveal_text(state) -> String:
	var role_card: Dictionary = ContentDB.get_card(str(state.role_card_id))
	var hero_card: Dictionary = ContentDB.get_card(str(state.hero_card_id))
	var role_name: String = str(role_card.get("name", state.role_id))
	var hero_name: String = str(hero_card.get("name", state.hero_card_id))
	return "%s.\nСвойство: %s.\nОружие: %s." % [role_name, passive_text(str(state.role_id)), hero_name]


static func apply_opening_passive(state, combat, current_text: String) -> String:
	if combat == null:
		return current_text
	if str(state.role_id) == "lawyer" and not state.has_combat_flag("lawyer_opening_reveal"):
		state.set_combat_flag("lawyer_opening_reveal", true)
		combat.reveal_intent()
		return "Повадка «%s»: чутьё сразу видит первый замысел врага." % TagLexicon.role_name("lawyer")
	return current_text


static func passive_text(role_id: String) -> String:
	match role_id:
		"shieldbearer", "tracker":
			return str(ContentDB.get_card("role_%s" % role_id).get("text", ""))
		"lawyer":
			return "чутьё сразу видит первый замысел врага; каждое срабатывание чутья даёт +1 блок"
		"bard":
			return "в начале каждого хода +1 блок; первая карта поддержки за ход даёт ещё одну лапу"
		"speedrunner":
			return "в первом ходу на одну лапу больше; первая бесплатная карта за ход даёт добор"
		"archer":
			return "досталась не та повадка: нападать лень, осталась защита"
		_:
			return "повадка пока не проявилась"


static func can_reward_full_block(state) -> bool:
	return state.role_id == "shieldbearer" and not state.has_combat_flag(SHIELD_BONUS_USED)


static func reward_full_block(state, lines: PackedStringArray) -> void:
	if can_reward_full_block(state):
		state.set_combat_flag(SHIELD_BONUS_USED)
		state.set_combat_flag(FREE_CLAWS)
		lines.append("Щитоносец · следующие «Когти» стоят 0 лап")


static func can_draw_on_reveal(state) -> bool:
	return state.role_id == "tracker" and not state.has_combat_flag(REVEAL_DRAW_USED) \
		and (not state.draw_pile.is_empty() or not state.discard_pile.is_empty())


static func draw_on_reveal(state) -> String:
	if not can_draw_on_reveal(state) or not state.draw_card():
		return ""
	state.set_combat_flag(REVEAL_DRAW_USED)
	return "Следопыт · добор 1 карты"
