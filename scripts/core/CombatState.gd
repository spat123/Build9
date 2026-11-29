class_name CombatState
extends RefCounted
## Single-enemy combat model with visible base telemetry and scanable exact intent data.

const WEAK_POINT_CARD := "moon_claw"
const INSPECTION_COST := 1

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
var bell_inspected: bool = false
var bell_rope_cut: bool = false
var dragon_axis_seen: bool = false
var dragon_axis_jammed: bool = false
var dragon_wind_phase: bool = false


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
	bell_inspected = false
	bell_rope_cut = false
	dragon_axis_seen = false
	dragon_axis_jammed = false
	dragon_wind_phase = false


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
		"bell_inspected": bell_inspected,
		"bell_rope_cut": bell_rope_cut,
		"dragon_axis_seen": dragon_axis_seen,
		"dragon_axis_jammed": dragon_axis_jammed,
		"dragon_wind_phase": dragon_wind_phase,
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
	bell_inspected = bool(data.get("bell_inspected", false))
	bell_rope_cut = bool(data.get("bell_rope_cut", false))
	dragon_axis_seen = bool(data.get("dragon_axis_seen", false))
	dragon_axis_jammed = bool(data.get("dragon_axis_jammed", false))
	dragon_wind_phase = bool(data.get("dragon_wind_phase", false))


func is_defeated() -> bool:
	return enemy_hp <= 0


func roll_next_intent(_rng: RandomNumberGenerator) -> void:
	var mute_attack := bell_is_winding_up() and bell_attack_silenced()
	if enemy_id == "dragon" and not dragon_wind_phase and enemy_hp * 2 <= enemy_max_hp and not dragon_is_winding_up():
		dragon_wind_phase = true
		intent_pool = ContentRules.DRAGON_WIND_INTENTS.duplicate(true)
		intent_cursor = -1
		charged_bonus = 0
	if intent_pool.is_empty():
		current_intent = {"kind": "attack", "name": "Ударить", "damage_bonus": 0, "hint": "Базовая атака."}
	else:
		intent_cursor = (intent_cursor + 1) % intent_pool.size()
		current_intent = intent_pool[intent_cursor].duplicate(true)
	if mute_attack and str(current_intent.get("kind")) == "attack":
		current_intent["bell_attack_silenced"] = true
	intent_revealed = false


func reveal_intent() -> bool:
	var first_reveal := not intent_revealed
	intent_revealed = true
	return first_reveal


func basic_intent_line() -> String:
	if current_intent.is_empty():
		return "Чутьё пока молчит."
	var kind := str(current_intent.get("kind", "attack"))
	match kind:
		"attack":
			return "Атака примерно на %d." % potential_damage()
		"defend":
			return "Защита примерно на %d брони." % int(current_intent.get("armor", 2))
		"prepare":
			return "Подготовка мощного удара."
		"dirty":
			return "Готовит помеху."
		_:
			return "Непонятно, что задумал."


func telemetry_line() -> String:
	if intent_revealed:
		return intent_line()
	return basic_intent_line()


func hidden_intent_line() -> String:
	return telemetry_line()


func intent_line() -> String:
	if current_intent.is_empty():
		return "Замысел пока не ясен."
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
			return "%s -> помеха: %s" % [name, TagLexicon.bug_name(str(current_intent.get("bug", "lag")))]
		_:
			return name


func potential_damage() -> int:
	if bell_attack_silenced():
		return 0
	return maxi(0, enemy_damage + int(current_intent.get("damage_bonus", 0)) + charged_bonus)


func bell_is_winding_up() -> bool:
	return enemy_id == "belfry_chime" and is_preparing()


func can_inspect_bell() -> bool:
	return bell_is_winding_up() and not bell_inspected


func can_cut_bell_rope() -> bool:
	return bell_is_winding_up() and bell_inspected and not bell_rope_cut


func cut_bell_rope() -> void:
	bell_rope_cut = true
	current_intent["bell_attack_silenced"] = true


func bell_attack_silenced() -> bool:
	return bool(current_intent.get("bell_attack_silenced", false))


func dragon_is_winding_up() -> bool:
	return enemy_id == "dragon" and not dragon_wind_phase and is_preparing()


func is_preparing() -> bool:
	return current_intent.get("kind") == "prepare"


func can_inspect_weak_point() -> bool:
	return can_inspect_bell() or (dragon_is_winding_up() and not dragon_axis_seen)


func shows_true_form() -> bool:
	return (bell_is_winding_up() and bell_inspected) or (dragon_is_winding_up() and dragon_axis_seen)


func can_target_weak_point() -> bool:
	return can_cut_bell_rope() or (dragon_is_winding_up() and dragon_axis_seen and not dragon_axis_jammed)


func jam_dragon_axis() -> void:
	dragon_axis_jammed = true
	current_intent["charge"] = 0


func weak_point_forecast() -> String:
	if bell_is_winding_up():
		return "Набат %d → 0" % prepared_attack_damage()
	var damage := prepared_attack_damage()
	return "Дыхание %d → %d" % [damage, damage - preparation_charge()]


func has_interruptible_preparation() -> bool:
	return current_intent.has("interrupt_card")


func preparation_charge() -> int:
	return int(current_intent.get("charge", 0))


func prepared_attack_damage() -> int:
	if bell_attack_silenced():
		return 0
	# This preparation precedes an attack in the intent cycle.
	var attack := next_intent()
	return maxi(0, enemy_damage + int(attack.get("damage_bonus", 0)) + charged_bonus + preparation_charge())


func next_intent() -> Dictionary:
	if intent_pool.is_empty():
		return {}
	return intent_pool[(intent_cursor + 1) % intent_pool.size()]


func charge_removed_by(card_id: String) -> int:
	if has_interruptible_preparation() and str(current_intent["interrupt_card"]) == card_id:
		return preparation_charge()
	return 0


func interrupt_preparation(card_id: String) -> bool:
	if charge_removed_by(card_id) <= 0:
		return false
	current_intent["charge"] = 0
	return true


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
	if bell_attack_silenced():
		charged_bonus = 0
		lines.append("Верёвка срезана. Набат сорван.")
		return lines
	var kind := str(current_intent.get("kind", "attack"))
	var name := str(current_intent.get("name", "Ход врага"))
	match kind:
		"attack":
			var attack_damage := potential_damage()
			var dealt: int = state.take_incoming_damage(attack_damage)
			lines.append("%s: враг наносит %d." % [name, dealt])
			if attack_damage > 0 and dealt == 0:
				RunRoleLogic.reward_full_block(state, lines)
				if state.can_charge_counter_ring():
					state.set_combat_flag(RunState.COUNTER_RING_TURN, state.combat_turn_index + 1)
					lines.append("Кольцо контрудара · «Когти» ударят дважды на следующем ходу.")
				if charged_bonus > 0:
					state.set_combat_flag(RunState.BLOCKED_CHARGED_ATTACK)
			if attack_damage > 0 and state.has_turn_flag(RunState.COUNTER_GUARD):
				state.set_turn_flag(RunState.COUNTER_GUARD, false)
				if dealt == 0:
					state.set_combat_flag(RunState.COUNTER_READY)
					lines.append("Контрудар готов. Следующие «Когти» нанесут +%d урона." % RunState.COUNTER_DAMAGE)
			charged_bonus = 0
		"defend":
			var gain := int(current_intent.get("armor", 2))
			enemy_armor += gain
			lines.append("%s: враг получает %d брони." % [name, gain])
		"prepare":
			var charge := int(current_intent.get("charge", 2))
			if charge > 0:
				charged_bonus += charge
				lines.append("%s: враг заряжает следующую атаку на %+d." % [name, charge])
			else:
				lines.append("Замах сбит. Следующий удар без усиления.")
		"dirty":
			var bug_id := str(current_intent.get("bug", "lag"))
			state.add_bug(bug_id)
			var extra := ""
			match bug_id:
				"lag":
					var lost_card: String = state.discard_random_non_persistent_from_hand()
					if lost_card != "":
						extra = " Из руки выбита карта «%s»." % str(ContentDB.get_card(lost_card).get("name", lost_card))
				"memory_leak":
					var lost_item: String = state.remove_random_item()
					if lost_item != "":
						extra = " Из заначки пропало: «%s»." % str(ContentDB.get_consumable(lost_item).get("name", lost_item))
				_:
					pass
			lines.append("%s: насылает помеху «%s».%s" % [name, TagLexicon.bug_name(bug_id), extra])
		_:
			lines.append("%s: делает что-то непонятное." % name)
	return lines
