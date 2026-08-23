class_name CombatState
extends RefCounted
## Single-enemy combat model with visible base telemetry and scanable exact intent data.

var enemy_id: String = ""
var enemy_name: String = ""
var enemy_hp: int = 0
var enemy_max_hp: int = 0
var enemy_damage: int = 0
var enemy_gold: int = 0
var enemy_armor: int = 0
var current_intent: Dictionary = {}
var intent_revealed: bool = false
var intent_pool: Array = []
var intent_cursor: int = -1
var charged_bonus: int = 0


func setup(enemy: Dictionary) -> void:
	enemy_id = str(enemy.get("id", ""))
	enemy_name = str(enemy.get("name", enemy_id))
	enemy_max_hp = int(enemy.get("hp", 8))
	enemy_hp = enemy_max_hp
	enemy_damage = int(enemy.get("damage", 1))
	enemy_gold = int(enemy.get("gold", 5))
	enemy_armor = 0
	intent_pool = ContentDB.enemy_intents_for(enemy_id)
	intent_cursor = -1
	charged_bonus = 0
	current_intent = {}
	intent_revealed = false


func to_dict() -> Dictionary:
	return {
		"enemy_id": enemy_id,
		"enemy_name": enemy_name,
		"enemy_hp": enemy_hp,
		"enemy_max_hp": enemy_max_hp,
		"enemy_damage": enemy_damage,
		"enemy_gold": enemy_gold,
		"enemy_armor": enemy_armor,
		"current_intent": current_intent,
		"intent_revealed": intent_revealed,
		"intent_pool": intent_pool,
		"intent_cursor": intent_cursor,
		"charged_bonus": charged_bonus,
	}


func from_dict(data: Dictionary) -> void:
	enemy_id = str(data.get("enemy_id", ""))
	enemy_name = str(data.get("enemy_name", enemy_id))
	enemy_hp = int(data.get("enemy_hp", 0))
	enemy_max_hp = int(data.get("enemy_max_hp", enemy_hp))
	enemy_damage = int(data.get("enemy_damage", 1))
	enemy_gold = int(data.get("enemy_gold", 0))
	enemy_armor = int(data.get("enemy_armor", 0))
	current_intent = data.get("current_intent", {})
	intent_revealed = bool(data.get("intent_revealed", false))
	intent_pool = data.get("intent_pool", [])
	intent_cursor = int(data.get("intent_cursor", -1))
	charged_bonus = int(data.get("charged_bonus", 0))


func is_defeated() -> bool:
	return enemy_hp <= 0


func roll_next_intent(_rng: RandomNumberGenerator) -> void:
	if intent_pool.is_empty():
		current_intent = {"kind": "attack", "name": "Ударить", "damage_bonus": 0, "hint": "Базовая атака."}
	else:
		intent_cursor = (intent_cursor + 1) % intent_pool.size()
		current_intent = intent_pool[intent_cursor].duplicate(true)
	intent_revealed = false


func reveal_intent() -> void:
	intent_revealed = true


func basic_intent_line() -> String:
	if current_intent.is_empty():
		return "Телеметрия еще не собрана."
	var kind := str(current_intent.get("kind", "attack"))
	match kind:
		"attack":
			return "Атака примерно на %d." % potential_damage()
		"defend":
			return "Защита примерно на %d брони." % int(current_intent.get("armor", 2))
		"prepare":
			return "Подготовка мощного удара."
		"dirty":
			return "Дебафф или баг-эффект."
		_:
			return "Непонятное действие."


func telemetry_line() -> String:
	if intent_revealed:
		return intent_line()
	return basic_intent_line()


func hidden_intent_line() -> String:
	return telemetry_line()


func intent_line() -> String:
	if current_intent.is_empty():
		return "Намерение еще не выбрано."
	var name := str(current_intent.get("name", "Ход"))
	var kind := str(current_intent.get("kind", "attack"))
	match kind:
		"attack":
			return "%s -> атака на %d" % [name, potential_damage()]
		"defend":
			return "%s -> броня +%d" % [name, int(current_intent.get("armor", 2))]
		"prepare":
			return "%s -> заряд на %+d к следующей атаке" % [name, int(current_intent.get("charge", 2))]
		"dirty":
			return "%s -> баг: %s" % [name, str(current_intent.get("bug", "lag"))]
		_:
			return name


func potential_damage() -> int:
	return maxi(0, enemy_damage + int(current_intent.get("damage_bonus", 0)) + charged_bonus)


func take_damage(amount: int) -> int:
	var left := maxi(0, amount)
	if enemy_armor > 0:
		var blocked := mini(enemy_armor, left)
		enemy_armor -= blocked
		left -= blocked
	enemy_hp = maxi(0, enemy_hp - left)
	return left


func apply_enemy_turn(state) -> PackedStringArray:
	var lines := PackedStringArray()
	if current_intent.is_empty():
		return lines
	var kind := str(current_intent.get("kind", "attack"))
	var name := str(current_intent.get("name", "Ход врага"))
	match kind:
		"attack":
			var dealt: int = int(state.take_incoming_damage(potential_damage()))
			lines.append("%s: враг наносит %d." % [name, dealt])
			charged_bonus = 0
		"defend":
			var gain := int(current_intent.get("armor", 2))
			enemy_armor += gain
			lines.append("%s: враг получает %d брони." % [name, gain])
		"prepare":
			var charge := int(current_intent.get("charge", 2))
			charged_bonus += charge
			lines.append("%s: враг заряжает следующую атаку на %+d." % [name, charge])
		"dirty":
			var bug_id := str(current_intent.get("bug", "lag"))
			state.add_bug(bug_id)
			var extra := ""
			match bug_id:
				"lag":
					var lost_card: String = state.discard_random_non_persistent_from_hand()
					if lost_card != "":
						extra = " Из руки выбита карта \"%s\"." % str(ContentDB.get_card(lost_card).get("name", lost_card))
				"memory_leak":
					var lost_item: String = state.remove_random_item()
					if lost_item != "":
						extra = " Карман теряет \"%s\"." % str(ContentDB.get_consumable(lost_item).get("name", lost_item))
				_:
					pass
			lines.append("%s: вешает баг %s.%s" % [name, bug_id, extra])
		_:
			lines.append("%s: непонятное действие." % name)
	return lines
