class_name RunRoleLogic
extends RefCounted


static func reveal_text(state) -> String:
	var role_card: Dictionary = ContentDB.get_card(str(state.role_card_id))
	var hero_card: Dictionary = ContentDB.get_card(str(state.hero_card_id))
	var role_name: String = str(role_card.get("name", state.role_id))
	var hero_name: String = str(hero_card.get("name", state.hero_card_id))
	return "%s.\nПассив: %s.\nОружие: %s." % [role_name, passive_text(str(state.role_id)), hero_name]


static func apply_opening_passive(state, combat, current_text: String) -> String:
	if combat == null:
		return current_text
	if str(state.role_id) == "lawyer" and not state.has_combat_flag("lawyer_opening_reveal"):
		state.set_combat_flag("lawyer_opening_reveal", true)
		combat.reveal_intent()
		return "Пассив профессии: Юрист сразу уточняет первое намерение врага."
	return current_text


static func passive_text(role_id: String) -> String:
	match role_id:
		"lawyer":
			return "первое намерение врага в бою сразу уточняется; любая разведка дает +1 блок"
		"bard":
			return "в начале каждого хода получает +1 блок; первая саппорт-карта хода дает +1 ОД"
		"speedrunner":
			return "первый ход начинается с +1 ОД; первая бесплатная карта хода дает добор"
		"archer":
			return "класс из чужого коммита: лука нет, осталась защита"
		_:
			return "пока без пассива"
