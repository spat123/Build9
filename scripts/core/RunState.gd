class_name RunState
extends RefCounted
## Run state for MVP combat: deck, AP, inventory, bugs, tags, path progress.

const HAND_LIMIT := 5
const STABILITY_MAX := 10
const ACTION_POINTS_BASE := 3
const FOCUS_MAX := 3
const INVENTORY_MIN := 2
const COUNTER_GUARD := "counter_guard"
const COUNTER_READY := "counter_ready"
const COUNTER_DAMAGE := 2
const BLOCK_ON_PREPARE := "block_on_prepare"
const PLAN_FOLLOWUP := "warden_followup" # Existing save key.
const INTERRUPTED_PREPARATION := "interrupted_preparation"
const BLOCKED_CHARGED_ATTACK := "blocked_charged_attack"
const BOUNTY_GOLD := "bounty_gold"
const QUIET_BELL := "quiet_bell"
const QUIET_BELL_TURN := "quiet_bell_turn"
const COUNTER_RING := "counter_ring"
const COUNTER_RING_TURN := "counter_ring_turn"
const SILVER_SPUR := "silver_spur"
const SILVER_SPUR_TURN := "silver_spur_turn"
const SILVER_SPUR_DAMAGE := 2
const TAGS := ["law", "chaos", "speed", "charm", "bug", "faith", "violence", "meta"]

var tags: Dictionary = {}
var flags: Dictionary = {}
var zone_index: int = 0
var rooms_cleared_in_zone: int = 0
var phase: String = "pick_hero" # pick_hero | pick_role | path | room | ending | crash
var room_kind: String = ""
var last_played_id: String = ""
var rng_seed: int = 0
var rng := RandomNumberGenerator.new()
var currency_earned: int = 0
var gold: int = 0
var stability: int = 6
var focus: int = 2
var hero_card_id: String = ""
var role_card_id: String = ""
var role_id: String = ""
var hero_bonus_damage: int = 0
var talisman_id: String = ""
var deck_cards: Array[String] = []
var persistent_cards: Array[String] = []
var draw_pile: Array[String] = []
var discard_pile: Array[String] = []
var hand: Array[String] = []
var exhausted_run: Array[String] = []
var exhausted_battle: Array[String] = []
var action_points: int = ACTION_POINTS_BASE
var block: int = 0
var pending_ap_penalty: int = 0
var pending_stability_loss: int = 0
var bug_pressure: int = 0
var active_bugs: Array[String] = []
var inventory: Array[String] = []
var inventory_limit: int = INVENTORY_MIN
var combat_turn_index: int = 0
var combat_flags: Dictionary = {}
var turn_flags: Dictionary = {}
var prologue_step: String = "wake"
var prologue_line: int = 0
var enemy_strikes_first: bool = false


func _init(p_seed: int = 0) -> void:
	rng_seed = p_seed if p_seed != 0 else int(Time.get_unix_time_from_system())
	rng.seed = rng_seed
	for t in TAGS:
		tags[t] = 0
	stability = starting_stability()
	focus = 2
	gold = 3
	inventory_limit = starting_inventory_limit()


static func starting_stability() -> int:
	var completed: int = int(MetaSave.runs_completed)
	var bonus: int = 0
	if completed >= 9:
		bonus = 3
	elif completed >= 6:
		bonus = 2
	elif completed >= 3:
		bonus = 1
	return 6 + bonus


static func starting_inventory_limit() -> int:
	return INVENTORY_MIN + (1 if MetaSave.has_flag("upgrade_inventory_slot") else 0)


func add_tag(tag: String, amount: int = 1) -> void:
	if not tags.has(tag):
		tags[tag] = 0
	tags[tag] = clampi(int(tags[tag]) + amount, 0, 99)


func change_stability(delta: int) -> void:
	stability = clampi(stability + delta, 0, STABILITY_MAX)


func change_focus(delta: int) -> void:
	focus = clampi(focus + delta, 0, FOCUS_MAX)


func add_gold(amount: int) -> void:
	gold = maxi(0, gold + amount)


func is_crashed() -> bool:
	return stability <= 0


func set_run_flag(flag: String, value = true) -> void:
	flags[flag] = value


func has_run_flag(flag: String) -> bool:
	return bool(flags.get(flag, false))


func dominant_tags(limit: int = 3) -> Array:
	var pairs: Array = []
	for t in tags.keys():
		pairs.append({"t": t, "v": int(tags[t])})
	pairs.sort_custom(func(a, b): return int(a["v"]) > int(b["v"]))
	var out: Array = []
	for p in pairs:
		if int(p["v"]) <= 0:
			continue
		out.append(TagLexicon.format_tag_value(str(p["t"]), int(p["v"])))
		if out.size() >= limit:
			break
	return out


func all_tags_line() -> String:
	var parts: PackedStringArray = []
	for t in TAGS:
		var v := int(tags.get(t, 0))
		if v > 0:
			parts.append(TagLexicon.format_tag_value(t, v))
	return " · ".join(parts) if parts.size() > 0 else "пока пусто"


func choose_role(role_card: String) -> void:
	role_card_id = role_card
	var role_card_data := ContentDB.get_card(role_card)
	for eff in role_card_data.get("effects", []):
		if typeof(eff) != TYPE_DICTIONARY:
			continue
		match str(eff.get("op", "")):
			"role":
				role_id = str(eff.get("id", ""))
			"tag":
				add_tag(str(eff.get("tag", "")), int(eff.get("n", 1)))
	if role_id != "":
		set_run_flag("role_%s" % role_id, true)
		set_run_flag("has_role", true)


func build_starting_deck() -> void:
	deck_cards = []
	persistent_cards = []
	if hero_card_id != "":
		persistent_cards.append(hero_card_id)
	for cid in ContentDB.hero_package_for(hero_card_id):
		add_card_to_deck(cid)
	for cid2 in ContentDB.role_package_for(role_card_id):
		add_card_to_deck(cid2)
	for neutral in ContentDB.neutral_starter_pack():
		add_card_to_deck(neutral)
	match hero_card_id:
		"hero_blade":
			add_item("bomb")
			add_item("heal_potion")
		"hero_lute":
			add_item("heal_potion")
			add_item("scanner")
		"hero_debugger":
			add_item("scanner")
			add_item("bomb")
		_:
			add_item("heal_potion")
			add_item("bomb")


func add_card_to_deck(card_id: String) -> void:
	if card_id == "" or card_id == hero_card_id:
		return
	if card_id in persistent_cards:
		return
	if ContentDB.get_card(card_id).is_empty():
		return
	if not ContentDB.is_combat_card(card_id):
		return
	deck_cards.append(card_id)


func hero_damage() -> int:
	var card := ContentDB.get_card(hero_card_id)
	return int(card.get("damage", 0)) + hero_bonus_damage


func card_damage(card_id: String) -> int:
	var card := ContentDB.get_card(card_id)
	var dmg := int(card.get("damage", 0))
	if card_id == hero_card_id:
		dmg += hero_bonus_damage
	if card_id == "moon_claw" and has_combat_flag(COUNTER_READY):
		dmg += COUNTER_DAMAGE
	return dmg + silver_spur_bonus(card_id)


func can_charge_counter_ring() -> bool:
	return talisman_id == COUNTER_RING and not combat_flags.has(COUNTER_RING_TURN)


func card_hits(card_id: String) -> int:
	if card_id == "moon_claw" and talisman_id == COUNTER_RING \
			and int(combat_flags.get(COUNTER_RING_TURN, -1)) == combat_turn_index:
		return 2
	return 1


func can_prime_silver_spur() -> bool:
	return talisman_id == SILVER_SPUR and int(combat_flags.get(SILVER_SPUR_TURN, 0)) != -1


func silver_spur_bonus(card_id: String) -> int:
	if card_id == "hero_moonblade" and talisman_id == SILVER_SPUR \
			and int(combat_flags.get(SILVER_SPUR_TURN, -1)) == combat_turn_index:
		return SILVER_SPUR_DAMAGE
	return 0


func card_cost(card_id: String) -> int:
	if card_id == "moon_claw" and has_combat_flag(RunRoleLogic.FREE_CLAWS):
		return 0
	var card := ContentDB.get_card(card_id)
	return int(card.get("cost", 1))


func can_play_card(card_id: String) -> bool:
	if card_id not in hand:
		return false
	if action_points < card_cost(card_id):
		return false
	if card_id == hero_card_id and has_turn_flag("weapon_used"):
		return false
	return true


func battle_ready_cards() -> Array[String]:
	var choices: Array[String] = []
	if persistent_cards.size() >= HAND_LIMIT:
		return choices
	for card_id in deck_cards:
		if card_id != hero_card_id and card_id not in persistent_cards and card_id not in exhausted_run \
			and card_id not in choices and ContentDB.is_combat_card(card_id):
			choices.append(card_id)
	return choices


func begin_combat(ready_card: String = "") -> void:
	phase = "room"
	block = 0
	action_points = ACTION_POINTS_BASE
	pending_ap_penalty = 0
	pending_stability_loss = 0
	exhausted_battle = []
	combat_turn_index = 0
	combat_flags.clear()
	turn_flags.clear()
	_reset_battle_deck()
	if ready_card in draw_pile:
		# The next draw pops one copy from the end of the shuffled pile.
		draw_pile.erase(ready_card)
		draw_pile.append(ready_card)


func _reset_battle_deck() -> void:
	draw_pile = []
	discard_pile = []
	hand = []
	for cid in deck_cards:
		if cid in exhausted_run:
			continue
		draw_pile.append(cid)
	_shuffle(draw_pile)


func start_player_turn(carried_block: int = 0, held_cards: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var lines := PackedStringArray()
	combat_turn_index += 1
	turn_flags.clear()
	var reserved: Array[String] = []
	for card_id in held_cards:
		if card_id in hand and card_id not in persistent_cards:
			reserved.append(card_id)
			remove_from_hand(card_id)
	_discard_non_persistent_hand()
	hand.append_array(reserved)
	block = carried_block
	if carried_block > 0:
		lines.append("Щит с упором · сохранено блока: %d" % carried_block)
	action_points = maxi(0, ACTION_POINTS_BASE - pending_ap_penalty)
	pending_ap_penalty = 0
	if pending_stability_loss > 0:
		change_stability(-pending_stability_loss)
		lines.append("[помеха] %s−%d → %d" % [TagLexicon.STA_ICON, pending_stability_loss, stability])
		pending_stability_loss = 0
	if bug_pressure > 0:
		change_stability(-1)
		lines.append("[шкода] шкодить утомительно: %s−1 → %d" % [TagLexicon.STA_ICON, stability])
	for sticky in persistent_cards:
		if sticky not in hand:
			hand.append(sticky)
	draw_to_limit()
	match role_id:
		"bard":
			gain_block(1)
			lines.append("[повадка] %s: 🛡 +1 → %d" % [TagLexicon.role_name(role_id), block])
		"speedrunner":
			if combat_turn_index == 1:
				add_action_points(1)
				lines.append("[повадка] %s: %s +1 → %d" % [TagLexicon.role_name(role_id), TagLexicon.AP_NAME, action_points])
	return lines


func draw_to_limit() -> void:
	while hand.size() < HAND_LIMIT:
		if not draw_card():
			break


func draw_card() -> bool:
	if draw_pile.is_empty():
		if discard_pile.is_empty():
			return false
		draw_pile = discard_pile.duplicate()
		discard_pile.clear()
		_shuffle(draw_pile)
	if draw_pile.is_empty():
		return false
	var cid := str(draw_pile.pop_back())
	if cid in persistent_cards and cid in hand:
		return draw_card()
	hand.append(cid)
	return true


func move_played_card(card_id: String, card: Dictionary) -> void:
	if card_id == "moon_claw":
		combat_flags.erase(RunRoleLogic.FREE_CLAWS)
	if card_id in persistent_cards:
		return
	remove_from_hand(card_id)
	if bool(card.get("exhaust_run", false)):
		if card_id not in exhausted_run:
			exhausted_run.append(card_id)
		return
	if bool(card.get("exhaust_battle", false)):
		exhausted_battle.append(card_id)
		return
	discard_pile.append(card_id)


func end_turn_cleanup() -> void:
	_discard_non_persistent_hand()


func _discard_non_persistent_hand() -> void:
	var keep: Array[String] = []
	for cid in hand:
		if cid in persistent_cards:
			keep.append(cid)
		else:
			discard_pile.append(cid)
	hand = keep


func spend_action_points(amount: int) -> void:
	action_points = maxi(0, action_points - amount)


func add_action_points(amount: int) -> void:
	action_points = maxi(0, action_points + amount)


func gain_block(amount: int) -> void:
	block = maxi(0, block + amount)


func take_incoming_damage(amount: int) -> int:
	var left := maxi(0, amount)
	if block > 0:
		var blocked := mini(block, left)
		block -= blocked
		left -= blocked
	change_stability(-left)
	return left


func add_bug(bug_id: String) -> void:
	active_bugs.append(bug_id)
	bug_pressure += 1
	match bug_id:
		"lag":
			pending_ap_penalty += 1
			if talisman_id == QUIET_BELL and not combat_flags.has(QUIET_BELL_TURN):
				set_combat_flag(QUIET_BELL_TURN, combat_turn_index + 1)
		"memory_leak":
			pending_stability_loss += 1
		_:
			pending_stability_loss += 1


func set_turn_flag(flag: String, value = true) -> void:
	turn_flags[flag] = value


func has_turn_flag(flag: String) -> bool:
	return bool(turn_flags.get(flag, false))


func set_combat_flag(flag: String, value = true) -> void:
	combat_flags[flag] = value


func has_combat_flag(flag: String) -> bool:
	return bool(combat_flags.get(flag, false))


func has_item(item_id: String) -> bool:
	return item_id in inventory


func add_item(item_id: String) -> bool:
	if inventory.size() >= inventory_limit:
		return false
	if ContentDB.get_consumable(item_id).is_empty():
		return false
	inventory.append(item_id)
	return true


func remove_item_at(index: int) -> String:
	if index < 0 or index >= inventory.size():
		return ""
	var item_id := str(inventory[index])
	inventory.remove_at(index)
	return item_id


func move_inventory_item(index: int, delta: int) -> void:
	var target: int = index + delta
	if index < 0 or index >= inventory.size():
		return
	if target < 0 or target >= inventory.size():
		return
	var tmp := str(inventory[index])
	inventory[index] = inventory[target]
	inventory[target] = tmp


func remove_random_item() -> String:
	if inventory.is_empty():
		return ""
	var index := rng.randi_range(0, inventory.size() - 1)
	return remove_item_at(index)


func quiet_bell_available() -> bool:
	if talisman_id != QUIET_BELL or int(combat_flags.get(QUIET_BELL_TURN, -1)) != combat_turn_index:
		return false
	for card_id in hand:
		if can_discard_card(card_id):
			return true
	return false


func can_discard_card(card_id: String) -> bool:
	return card_id != hero_card_id and card_id not in persistent_cards and card_id in hand


func use_quiet_bell(card_id: String) -> bool:
	if not quiet_bell_available() or not can_discard_card(card_id):
		return false
	_discard_from_hand(card_id)
	set_combat_flag(QUIET_BELL_TURN, -1)
	add_action_points(1)
	return true


func _discard_from_hand(card_id: String) -> void:
	remove_from_hand(card_id)
	discard_pile.append(card_id)


func discard_random_non_persistent_from_hand() -> String:
	var candidates: Array[String] = []
	for cid in hand:
		if cid not in persistent_cards:
			candidates.append(cid)
	if candidates.is_empty():
		return ""
	var picked := str(candidates[rng.randi_range(0, candidates.size() - 1)])
	_discard_from_hand(picked)
	return picked


func progress_label() -> String:
	if phase == "intro":
		return "ПРОЛОГ"
	if phase == "pick_hero":
		return "ВЫБОР ОРУЖИЯ"
	if phase == "pick_role":
		return "ВЫБОР ПОВАДКИ"
	if phase == "ending" or phase == "crash":
		return "ИТОГ"
	if room_kind == "boss":
		return "ФИНАЛЬНЫЙ БОСС"
	var zname := "?"
	if zone_index < ContentDB.zones.size():
		zname = str(ContentDB.zones[zone_index].get("name", "?"))
	var need := 4
	if zone_index < ContentDB.zones.size():
		need = int(ContentDB.zones[zone_index].get("rooms_to_clear", 4))
	return "%s · комната %d/%d" % [zname, rooms_cleared_in_zone + 1, need]


func deck_status_line() -> String:
	return "добор %d · сброс %d · сгорело: в бою %d, в походе %d" % [
		draw_pile.size(),
		discard_pile.size(),
		exhausted_battle.size(),
		exhausted_run.size(),
	]


func bug_line() -> String:
	if active_bugs.is_empty():
		return "помех нет"
	var names: PackedStringArray = []
	for b in active_bugs:
		names.append(TagLexicon.bug_name(b))
	return "шкода %d · %s" % [bug_pressure, ", ".join(names)]


func _shuffle(list: Array[String]) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := list[i]
		list[i] = list[j]
		list[j] = tmp


func remove_from_hand(card_id: String) -> void:
	var i := hand.find(card_id)
	if i >= 0:
		hand.remove_at(i)


func strip_weapon() -> void:
	var old_id := hero_card_id
	if old_id != "":
		remove_from_hand(old_id)
		var sticky_i := persistent_cards.find(old_id)
		if sticky_i >= 0:
			persistent_cards.remove_at(sticky_i)
	hero_card_id = ""
	set_run_flag("sword_discarded", true)


func to_dict() -> Dictionary:
	return {
		"rng_seed": rng_seed,
		"rng_state": rng.state,
		"phase": phase,
		"room_kind": room_kind,
		"zone_index": zone_index,
		"rooms_cleared_in_zone": rooms_cleared_in_zone,
		"hero_card_id": hero_card_id,
		"role_card_id": role_card_id,
		"role_id": role_id,
		"hero_bonus_damage": hero_bonus_damage,
		"talisman_id": talisman_id,
		"gold": gold,
		"stability": stability,
		"focus": focus,
		"action_points": action_points,
		"block": block,
		"bug_pressure": bug_pressure,
		"inventory_limit": inventory_limit,
		"combat_turn_index": combat_turn_index,
		"currency_earned": currency_earned,
		"pending_ap_penalty": pending_ap_penalty,
		"pending_stability_loss": pending_stability_loss,
		"prologue_step": prologue_step,
		"prologue_line": prologue_line,
		"enemy_strikes_first": enemy_strikes_first,
		"tags": tags,
		"flags": flags,
		"deck_cards": deck_cards,
		"persistent_cards": persistent_cards,
		"draw_pile": draw_pile,
		"discard_pile": discard_pile,
		"hand": hand,
		"exhausted_run": exhausted_run,
		"exhausted_battle": exhausted_battle,
		"inventory": inventory,
		"active_bugs": active_bugs,
		"combat_flags": combat_flags,
		"turn_flags": turn_flags,
	}


func from_dict(data: Dictionary) -> void:
	rng_seed = int(data.get("rng_seed", rng_seed))
	rng.seed = rng_seed
	rng.state = int(data.get("rng_state", rng.state))
	phase = str(data.get("phase", phase))
	room_kind = str(data.get("room_kind", room_kind))
	zone_index = int(data.get("zone_index", zone_index))
	rooms_cleared_in_zone = int(data.get("rooms_cleared_in_zone", rooms_cleared_in_zone))
	hero_card_id = str(data.get("hero_card_id", hero_card_id))
	role_card_id = str(data.get("role_card_id", role_card_id))
	role_id = str(data.get("role_id", role_id))
	hero_bonus_damage = int(data.get("hero_bonus_damage", hero_bonus_damage))
	talisman_id = str(data.get("talisman_id", ""))
	gold = int(data.get("gold", gold))
	stability = int(data.get("stability", stability))
	focus = int(data.get("focus", focus))
	action_points = int(data.get("action_points", action_points))
	block = int(data.get("block", block))
	bug_pressure = int(data.get("bug_pressure", bug_pressure))
	inventory_limit = int(data.get("inventory_limit", inventory_limit))
	combat_turn_index = int(data.get("combat_turn_index", combat_turn_index))
	currency_earned = int(data.get("currency_earned", currency_earned))
	pending_ap_penalty = int(data.get("pending_ap_penalty", pending_ap_penalty))
	pending_stability_loss = int(data.get("pending_stability_loss", pending_stability_loss))
	prologue_step = str(data.get("prologue_step", prologue_step))
	prologue_line = int(data.get("prologue_line", prologue_line))
	enemy_strikes_first = bool(data.get("enemy_strikes_first", enemy_strikes_first))
	tags = data.get("tags", tags)
	flags = data.get("flags", flags)
	combat_flags = data.get("combat_flags", {})
	turn_flags = data.get("turn_flags", {})
	deck_cards = _read_strings(data.get("deck_cards", []))
	persistent_cards = _read_strings(data.get("persistent_cards", []))
	draw_pile = _read_strings(data.get("draw_pile", []))
	discard_pile = _read_strings(data.get("discard_pile", []))
	hand = _read_strings(data.get("hand", []))
	exhausted_run = _read_strings(data.get("exhausted_run", []))
	exhausted_battle = _read_strings(data.get("exhausted_battle", []))
	inventory = _read_strings(data.get("inventory", []))
	active_bugs = _read_strings(data.get("active_bugs", []))


func _read_strings(value) -> Array[String]:
	var out: Array[String] = []
	if typeof(value) != TYPE_ARRAY:
		return out
	for item in value:
		out.append(str(item))
	return out
