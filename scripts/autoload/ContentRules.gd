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
		"name": "Вкусняшка",
		"text": "Возвращает бодрость. Съедается вне очереди.",
		"kind": "heal",
		"amount": 2,
		"quick": true,
	},
	"bomb": {
		"id": "bomb",
		"name": "Шарик из фольги",
		"text": "Летит в чудовище. Не тратит розыгрыш карты.",
		"kind": "damage",
		"amount": 3,
		"quick": true,
	},
	"scanner": {
		"id": "scanner",
		"name": "Кошачья мята",
		"text": "Обостряет чутьё: виден точный замысел врага.",
		"kind": "reveal_intent",
		"quick": true,
	},
}

## Имена ходов врагов — под чудовищ «Меч и миска» (docs/STORY.md). Чудовища гостиной (cucumber, laser_dot, doorbell,
## robo_vacuum) получили ходы и числа своих предшественников из Build9: rat_swarm, glitch_wolf, tutorial_troll,
## elite_duplicate. Старые id пока остаются (пролог зовёт rat_swarm и tutorial_troll) — с теми же кошачьими ходами.
## Кухня и ванная — этап 2 (имена ходов уже по чудовищам из STORY), dragon — Ревущий Змей (пылесос), этап 3.
const ENEMY_INTENTS := {
	"moonroad_scarecrow": [
		{"kind": "attack", "name": "Размах веткой", "damage_bonus": 1},
		{"kind": "prepare", "name": "Натянуть рукава", "charge": 1},
		{"kind": "attack", "name": "Взмах плащом", "damage_bonus": 0},
	],
	"moonroad_warden": [
		{"kind": "prepare", "name": "Развести ветви", "charge": 1, "interrupt_card": "moon_leap"},
		{"kind": "attack", "name": "Удар через изгородь", "damage_bonus": 1},
		{"kind": "defend", "name": "Спрятаться в плаще", "armor": 2},
	],
	"fortress_armor": [
		{"kind": "defend", "name": "Сомкнуть щитки", "armor": 3, "hint": "Набирает броню."},
		{"kind": "attack", "name": "Удар латной перчаткой", "damage_bonus": 0, "hint": "Прямой удар."},
		{"kind": "prepare", "name": "Занести наруч", "charge": 1, "hint": "Усиливает следующий удар."},
	],
	"fortress_warden": [
		{"kind": "prepare", "name": "Тяжёлая стойка", "charge": 2, "hint": "Готовит сильный удар."},
		{"kind": "attack", "name": "Удар караульного", "damage_bonus": 1, "hint": "Больно бьёт."},
		{"kind": "defend", "name": "Латный строй", "armor": 4, "hint": "Крепкая защита."},
	],
	"belfry_bell": [
		{"kind": "dirty", "name": "Дребезг цепей", "bug": "lag", "hint": "Сбивает темп."},
		{"kind": "attack", "name": "Тяжёлый удар языка", "damage_bonus": 1, "hint": "Тяжёлый прямой удар."},
		{"kind": "defend", "name": "Скрыться в тени арки", "armor": 3, "hint": "Набирает броню."},
	],
	"belfry_chime": [
		{"kind": "prepare", "name": "Раскачать набат", "charge": 2, "hint": "Готовит оглушающий звон."},
		{"kind": "attack", "name": "Оглушающий благовест", "damage_bonus": 2, "hint": "Мощная атака."},
		{"kind": "dirty", "name": "Отзвук по стенам", "bug": "memory_leak", "hint": "Давит на заначку и бодрость."},
	],
	"cucumber": [
		{"kind": "attack", "name": "Возникнуть за спиной", "damage_bonus": 0, "hint": "Слабо, но внезапно."},
		{"kind": "dirty", "name": "Лежать и не моргать", "bug": "lag", "hint": "Насылает «Залип»."},
		{"kind": "defend", "name": "Укатиться под диван", "armor": 2, "hint": "Немного брони."},
	],
	"laser_dot": [
		{"kind": "attack", "name": "Метнуться по стене", "damage_bonus": 0, "hint": "Быстрый выпад."},
		{"kind": "dirty", "name": "Замереть на ковре", "bug": "lag", "hint": "Ломает темп."},
		{"kind": "attack", "name": "Вспыхнуть в глаза", "damage_bonus": 1, "hint": "Резкий урон."},
	],
	"doorbell": [
		{"kind": "attack", "name": "Звон на весь дом", "damage_bonus": 1, "hint": "Тяжелый прямой удар."},
		{"kind": "prepare", "name": "Зловеще затихнуть", "charge": 2, "hint": "Готовит сильный удар."},
		{"kind": "attack", "name": "Дребезг", "damage_bonus": 0, "hint": "Обычная атака."},
	],
	"robo_vacuum": [
		{"kind": "dirty", "name": "Подобрать всё с пола", "bug": "memory_leak", "hint": "Ворует из заначки."},
		{"kind": "defend", "name": "Встать на зарядку", "armor": 4, "hint": "Крепкая защита."},
		{"kind": "attack", "name": "Наехать в упор", "damage_bonus": 2, "hint": "Больно бьет."},
	],
	"dragon": [
		{"kind": "prepare", "name": "Расправить крылья", "charge": 3, "hint": "Готовит тяжёлый выпад."},
		{"kind": "attack", "name": "Дыхнуть жаром", "damage_bonus": 2, "hint": "Основная атака Змея."},
		{"kind": "defend", "name": "Сомкнуть чешую", "armor": 4, "hint": "Набирает броню."},
	],
}

const DRAGON_WIND_INTENTS := [
	{"kind": "dirty", "name": "Порыв ветра", "bug": "lag", "hint": "Следующий ход с потерей одной лапы."},
	{"kind": "attack", "name": "Удар крылом", "damage_bonus": 1, "hint": "Змей бьёт вдоль парапета."},
	{"kind": "defend", "name": "Сомкнуть чешую", "armor": 3, "hint": "Набирает броню."},
]

const CARD_OVERRIDES := {
	"act_sword": {"cost": 1, "damage": 4},
	"act_song": {"cost": 1, "damage": 2, "block": 2},
	"act_hitbox": {"cost": 1, "damage": 3, "bug_delta": 1},
	"act_lawsuit": {"cost": 1, "damage": 2, "block": 2},
	"act_skip": {"cost": 0, "ap_delta": 1},
	"act_pray": {"cost": 1, "block": 2, "stability": 1},
	"act_bugreport": {"cost": 1, "damage": 2, "reveal_intent": true},
	"act_tea": {"cost": 1, "stability": 1, "block": 1},
	"act_bribe": {"cost": 1, "damage": 1},
	"act_map": {"cost": 1, "reveal_intent": true, "draw": 1, "ap_delta": 1},
	"act_shout": {"cost": 1, "damage": 2, "block": 1},
	"act_heal": {"cost": 1, "create_item": "heal_potion"},
	"act_steal": {"cost": 1},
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
				copy["name"] = "Кошачья мята"
				copy["blurb"] = "Припас. Обостряет чутьё: виден точный замысел."
			"buy_glitch":
				copy["kind"] = "item"
				copy["item_id"] = "bomb"
				copy["name"] = "Шарик из фольги"
				copy["blurb"] = "Припас. Метко летит в чудовище."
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
		{"kind": "dirty", "name": "Сбить с толку", "bug": "lag", "hint": "Насылает помеху."},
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
