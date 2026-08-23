class_name ContentRules
extends RefCounted

const ROLE_CHOICES: Array[String] = ["role_lawyer", "role_bard", "role_speedrunner"]

const ROLE_PACKAGES := {
	"lawyer": ["act_lawsuit", "act_court", "act_petition"],
	"bard": ["act_song", "act_compliment", "act_tavern"],
	"speedrunner": ["act_run", "act_map", "act_skip"],
	"archer": ["act_guard", "patch_collision"],
}

const HERO_PACKAGES := {
	"hero_blade": ["act_threat", "patch_collision"],
	"hero_lute": ["act_song", "act_tea", "act_compliment"],
	"hero_debugger": ["act_bugreport", "act_debug", "act_hitbox"],
}

const NEUTRAL_STARTER_PACK: Array[String] = [
	"act_heal",
	"act_pray",
	"patch_collision",
	"act_shout",
]

const COMBAT_REWARD_IDS: Array[String] = [
	"act_shout",
	"act_heal",
	"act_tea",
	"act_pray",
	"act_threat",
	"act_compliment",
	"act_bugreport",
	"patch_collision",
	"patch_balance",
	"glitch_dupe",
]

const NON_COMBAT_CARD_IDS: Array[String] = [
	"act_talk",
]

const CONSUMABLES := {
	"heal_potion": {
		"id": "heal_potion",
		"name": "Хилка",
		"text": "Быстрое лечение. Пьется вне очереди.",
		"kind": "heal",
		"amount": 2,
		"quick": true,
	},
	"bomb": {
		"id": "bomb",
		"name": "Бомба",
		"text": "Бьет по врагу, не занимая розыгрыш карты.",
		"kind": "damage",
		"amount": 3,
		"quick": true,
	},
	"scanner": {
		"id": "scanner",
		"name": "Сканер",
		"text": "Уточняет точные модификаторы намерения врага.",
		"kind": "reveal_intent",
		"quick": true,
	},
}

const ENEMY_INTENTS := {
	"rat_swarm": [
		{"kind": "attack", "name": "Куснуть", "damage_bonus": 0, "hint": "Слабая атака."},
		{"kind": "dirty", "name": "Засорить интерфейс", "bug": "lag", "hint": "Шанс на мелкий баг."},
		{"kind": "defend", "name": "Юркнуть в щель", "armor": 2, "hint": "Немного брони."},
	],
	"tutorial_troll": [
		{"kind": "attack", "name": "Удар плейсхолдером", "damage_bonus": 1, "hint": "Тяжелый прямой удар."},
		{"kind": "prepare", "name": "Замахнуться", "charge": 2, "hint": "Готовит сильный удар."},
		{"kind": "attack", "name": "Размахнуться кубом", "damage_bonus": 0, "hint": "Обычная атака."},
	],
	"glitch_wolf": [
		{"kind": "attack", "name": "Дерганый рывок", "damage_bonus": 0, "hint": "Быстрый выпад."},
		{"kind": "dirty", "name": "Разрыв анимации", "bug": "lag", "hint": "Ломает темп."},
		{"kind": "attack", "name": "Срыв хитстопа", "damage_bonus": 1, "hint": "Резкий урон."},
	],
	"quest_guard": [
		{"kind": "defend", "name": "Поднять щит регламента", "armor": 3, "hint": "Копит броню."},
		{"kind": "attack", "name": "Стандартный штраф", "damage_bonus": 1, "hint": "Базовая атака."},
		{"kind": "dirty", "name": "Вернуть с бумагами", "bug": "lag", "hint": "Удорожает ход."},
	],
	"dupe_beggar": [
		{"kind": "dirty", "name": "Сделать дубль", "bug": "memory_leak", "hint": "Усиливает баг-давление."},
		{"kind": "attack", "name": "Просить агрессивно", "damage_bonus": 0, "hint": "Слабый урон."},
		{"kind": "defend", "name": "Прятаться за копией", "armor": 2, "hint": "Слегка защищается."},
	],
	"balance_mage_apprentice": [
		{"kind": "prepare", "name": "Разогреть NaN-шар", "charge": 2, "hint": "Готовит скриптовый урон."},
		{"kind": "attack", "name": "Бросить NaN", "damage_bonus": 1, "hint": "Бьет сильно."},
		{"kind": "dirty", "name": "Перекрутить баланс", "bug": "lag", "hint": "Съедает темп."},
	],
	"hitbox_slime": [
		{"kind": "defend", "name": "Расплыться шире", "armor": 3, "hint": "Набирает броню."},
		{"kind": "attack", "name": "Налечь массой", "damage_bonus": 1, "hint": "Тяжелое столкновение."},
		{"kind": "dirty", "name": "Залить интерфейс", "bug": "memory_leak", "hint": "Давит багами."},
	],
	"null_knight": [
		{"kind": "attack", "name": "Null-укол", "damage_bonus": 1, "hint": "Колющий удар."},
		{"kind": "defend", "name": "Нулевая стойка", "armor": 4, "hint": "Много брони."},
		{"kind": "prepare", "name": "Собрать исключение", "charge": 2, "hint": "Готовит мощную атаку."},
	],
	"navmesh_ghost": [
		{"kind": "attack", "name": "Выйти из стены", "damage_bonus": 1, "hint": "Внезапный удар."},
		{"kind": "dirty", "name": "Сломать маршрут", "bug": "lag", "hint": "Лишает темпа."},
		{"kind": "attack", "name": "Пройти насквозь", "damage_bonus": 0, "hint": "Еще один укол."},
	],
	"elite_duplicate": [
		{"kind": "dirty", "name": "Размножить баг", "bug": "memory_leak", "hint": "Поднимает хаос."},
		{"kind": "defend", "name": "Дублировать броню", "armor": 4, "hint": "Крепкая защита."},
		{"kind": "attack", "name": "Двойной упрек", "damage_bonus": 2, "hint": "Больно бьет."},
	],
	"elite_questgiver": [
		{"kind": "dirty", "name": "Навесить новый квест", "bug": "lag", "hint": "Давит на ход."},
		{"kind": "prepare", "name": "Оформить поручение", "charge": 2, "hint": "Готовит тяжелый удар."},
		{"kind": "attack", "name": "Наказать за просрочку", "damage_bonus": 2, "hint": "Сильная атака."},
	],
	"elite_compiler": [
		{"kind": "prepare", "name": "Собрать ошибку", "charge": 3, "hint": "Очень опасная подготовка."},
		{"kind": "dirty", "name": "Сломать сборку", "bug": "memory_leak", "hint": "Ломает ритм."},
		{"kind": "attack", "name": "Выдать фатал", "damage_bonus": 2, "hint": "Сильный урон."},
	],
	"dragon": [
		{"kind": "prepare", "name": "Набрать огонь", "charge": 3, "hint": "Готовит мощное дыхание."},
		{"kind": "attack", "name": "Дыхнуть билдом", "damage_bonus": 2, "hint": "Основная атака босса."},
		{"kind": "dirty", "name": "Проклясть интерфейс", "bug": "memory_leak", "hint": "Накрывает багом."},
		{"kind": "defend", "name": "Чешуя из плейсхолдеров", "armor": 4, "hint": "Набирает броню."},
	],
}

const CARD_OVERRIDES := {
	"act_sword": {"cost": 1, "damage": 4},
	"act_song": {"cost": 1, "damage": 2, "block": 2},
	"act_hitbox": {"cost": 1, "damage": 3, "bug_delta": 1},
	"act_lawsuit": {"cost": 1, "damage": 2, "block": 2},
	"act_skip": {"cost": 0, "ap_delta": 1},
	"act_pray": {"cost": 1, "block": 2, "stability": 1},
	"act_bugreport": {"cost": 1, "damage": 2, "reveal_intent": true},
	"act_tea": {"cost": 1, "stability": 1, "block": 1},
	"act_bribe": {"cost": 1, "damage": 1, "gold": 1},
	"act_map": {"cost": 1, "reveal_intent": true, "draw": 1, "ap_delta": 1},
	"act_shout": {"cost": 1, "damage": 2, "block": 1},
	"act_heal": {"cost": 1, "create_item": "heal_potion"},
	"act_steal": {"cost": 1, "gold": 2},
	"act_court": {"cost": 2, "damage": 4, "reveal_intent": true, "block": 1},
	"patch_crits": {"cost": 1, "block": 3, "exhaust_battle": true},
	"patch_skip": {"cost": 0, "ap_delta": 1, "draw": 1, "exhaust_battle": true},
	"patch_save": {"cost": 1, "stability": 2, "block": 1, "exhaust_battle": true},
	"patch_balance": {"cost": 1, "block": 2, "draw": 1},
	"patch_ui": {"cost": 1, "reveal_intent": true, "block": 2},
	"glitch_dupe": {"cost": 1, "damage": 1, "draw": 1, "bug_delta": 1},
	"glitch_clip": {"cost": 1, "damage": 4, "bug_delta": 1, "exhaust_battle": true},
	"glitch_lang": {"cost": 1, "reveal_intent": true, "damage": 1, "bug_delta": 1},
	"glitch_time": {"cost": 0, "ap_delta": 1, "bug_delta": 1},
	"glitch_mirror": {"cost": 1, "damage": 2, "block": 2, "bug_delta": 1},
	"act_quest_log": {"cost": 1, "draw": 1, "reveal_intent": true},
	"act_smith": {"cost": 1, "block": 2, "hero_boost": 1},
	"act_church": {"cost": 1, "stability": 1, "block": 2},
	"act_tavern": {"cost": 1, "draw": 2, "focus": 1},
	"act_trap": {"cost": 1, "damage": 3},
	"act_riddle": {"cost": 1, "reveal_intent": true, "draw": 1},
	"act_duel": {"cost": 2, "damage": 5},
	"act_petition": {"cost": 1, "block": 3, "draw": 1},
	"act_debug": {"cost": 1, "reveal_intent": true, "draw": 1, "bug_delta": 1},
	"patch_collision": {"cost": 1, "block": 4},
	"glitch_inventory": {"cost": 1, "create_item": "bomb", "bug_delta": 1},
	"act_compliment": {"cost": 0, "block": 1, "stability": 1},
	"act_threat": {"cost": 1, "damage": 3},
	"act_run": {"cost": 0, "ap_delta": 1, "block": 1},
}

const HEAVY_CARD_IDS: Array[String] = [
	"act_court",
	"act_duel",
	"glitch_clip",
]


static func enrich_shop_catalog(list: Array) -> Array:
	var out: Array = []
	for item in list:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var copy: Dictionary = item.duplicate(true)
		match str(copy.get("id", "")):
			"buy_heal":
				copy["kind"] = "item"
				copy["item_id"] = "heal_potion"
			"buy_focus":
				copy["kind"] = "item"
				copy["item_id"] = "scanner"
				copy["name"] = "Сканер намерений"
				copy["blurb"] = "Расходник. Уточняет точные модификаторы намерения."
			"buy_glitch":
				copy["kind"] = "item"
				copy["item_id"] = "bomb"
				copy["name"] = "Бомба"
				copy["blurb"] = "Расходник. Быстрый взрыв."
		out.append(copy)
	return out


static func apply_card_override(id: String, base: Dictionary) -> Dictionary:
	var override: Dictionary = CARD_OVERRIDES.get(id, {})
	var merged := base.duplicate(true)
	if not override.is_empty():
		for key in override.keys():
			if key == "effects":
				var extra: Array = override[key]
				var current: Array = merged.get("effects", [])
				merged["effects"] = current + extra
				continue
			merged[key] = override[key]
	merged["cost"] = normalized_card_cost(id, merged)
	return merged


static func normalized_card_cost(id: String, card: Dictionary) -> int:
	if card.has("cost"):
		return maxi(0, int(card.get("cost", 1)))
	if id in HEAVY_CARD_IDS:
		return 2
	var damage := int(card.get("damage", 0))
	if damage >= 5:
		return 2
	return 1


static func enemy_intents_for(id: String, final_boss_id: String) -> Array:
	if ENEMY_INTENTS.has(id):
		return ENEMY_INTENTS[id].duplicate(true)
	if id == final_boss_id:
		return ENEMY_INTENTS.get("dragon", []).duplicate(true)
	return [
		{"kind": "attack", "name": "Ударить", "damage_bonus": 0, "hint": "Базовая атака."},
		{"kind": "defend", "name": "Закрыться", "armor": 2, "hint": "Немного брони."},
		{"kind": "dirty", "name": "Сломать темп", "bug": "lag", "hint": "Подкладывает баг."},
	]


static func get_consumable(id: String) -> Dictionary:
	return CONSUMABLES.get(id, {}).duplicate(true)


static func role_choice_ids() -> Array[String]:
	var out: Array[String] = []
	for id in ROLE_CHOICES:
		out.append(str(id))
	return out


static func role_package_for(role_id: String) -> Array[String]:
	var out: Array[String] = []
	for id in ROLE_PACKAGES.get(role_id, []):
		out.append(str(id))
	return out


static func hero_package_for(hero_card_id: String) -> Array[String]:
	var out: Array[String] = []
	for id in HERO_PACKAGES.get(hero_card_id, []):
		out.append(str(id))
	return out


static func combat_reward_ids() -> Array[String]:
	var out: Array[String] = []
	for id in COMBAT_REWARD_IDS:
		out.append(str(id))
	return out


static func neutral_starter_pack() -> Array[String]:
	var out: Array[String] = []
	for id in NEUTRAL_STARTER_PACK:
		out.append(str(id))
	return out
