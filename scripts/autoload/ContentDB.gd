extends Node
## Loads content JSON and provides runtime metadata for MVP systems.

var cards: Dictionary = {}
var signatures: Dictionary = {}
var starters: Dictionary = {}
var zones: Array = []
var zone_events: Dictionary = {}
var path_labels: Dictionary = {}
var final_boss: Dictionary = {}
var enemies: Dictionary = {}
var talismans: Dictionary = {}
var shop_catalog: Array = []
var endings: Array = []
var narrator: Dictionary = {}
var prologue: Dictionary = {}
var assets_manifest: Dictionary = {}


func _ready() -> void:
	_load_all()


func _load_all() -> void:
	var card_root := _load_json("res://data/cards.json")
	cards = _index_by_id(card_root.get("cards", []))
	signatures = _index_by_id(card_root.get("signatures", []))

	var zone_root := _load_json("res://data/zones.json")
	zones = zone_root.get("zones", [])
	zone_events = zone_root.get("events", {})
	path_labels = zone_root.get("path_labels", {})
	final_boss = zone_root.get("final_boss", {})

	var combat_root := _load_json("res://data/enemies.json")
	enemies = _index_by_id(combat_root.get("enemies", []))
	starters = _index_by_id(combat_root.get("starters", []))
	talismans = _index_by_id(combat_root.get("talismans", []))
	shop_catalog = ContentRules.enrich_shop_catalog(combat_root.get("shop_catalog", []))

	endings = _load_json("res://data/endings.json").get("endings", [])
	narrator = _load_json("res://data/narrator.json")
	prologue = _load_json("res://data/prologue.json")
	assets_manifest = _load_json("res://assets/ASSETS_MANIFEST.json")


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Missing content: %s" % path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Bad JSON: %s" % path)
		return {}
	return data


func _index_by_id(list: Array) -> Dictionary:
	var out := {}
	for item in list:
		if typeof(item) == TYPE_DICTIONARY and item.has("id"):
			out[str(item["id"])] = item
	return out

func get_card(id: String) -> Dictionary:
	var base: Dictionary = {}
	if starters.has(id):
		base = starters[id].duplicate(true)
	elif cards.has(id):
		base = cards[id].duplicate(true)
	elif signatures.has(id):
		base = signatures[id].duplicate(true)
	if base.is_empty():
		return {}
	return ContentRules.apply_card_override(id, base)


func is_combat_card(id: String) -> bool:
	if id in ContentRules.NON_COMBAT_CARD_IDS:
		return false
	var card := get_card(id)
	if card.is_empty():
		return false
	if str(card.get("type", "")) == "role":
		return false
	var combat_keys := [
		"damage",
		"block",
		"stability",
		"focus",
		"gold",
		"hero_boost",
		"reveal_intent",
		"create_item",
		"ap_delta",
		"draw",
		"bug_delta",
		"exhaust_battle",
		"exhaust_run",
		"strip_weapon",
	]
	for key in combat_keys:
		if card.has(key):
			return true
	return false

func get_enemy(id: String) -> Dictionary:
	if enemies.has(id):
		return enemies[id]
	if str(final_boss.get("id", "")) == id:
		return final_boss
	return {}


func path_bounty(zone_id: String, path_kind: String) -> Dictionary:
	for zone in zones:
		if zone.get("id") == zone_id:
			return zone.get("path_bounties", {}).get(path_kind, {})
	return {}


func enemy_intents_for(id: String) -> Array:
	return ContentRules.enemy_intents_for(id, str(final_boss.get("id", "")))


func get_consumable(id: String) -> Dictionary:
	return ContentRules.get_consumable(id)


func get_talisman(id: String) -> Dictionary:
	if talismans.has(id):
		return talismans[id]
	if id != "":
		for item in shop_catalog:
			if item.get("talisman_id") == id:
				return item
	return {}


func get_zone_event(id: String) -> Dictionary:
	return zone_events.get(id, {})


func get_ending(id: String) -> Dictionary:
	for ending in endings:
		if str(ending.get("id", "")) == id:
			return ending
	return {}


func starter_ids() -> Array[String]:
	var out: Array[String] = []
	for id in starters.keys():
		out.append(str(id))
	out.sort()
	return out


func role_choice_ids() -> Array[String]:
	return ContentRules.role_choice_ids()


func role_package_for(role_card_id: String) -> Array[String]:
	var role_id := role_runtime_id(role_card_id)
	if role_id == "":
		return []
	return ContentRules.role_package_for(role_id)


func role_runtime_id(role_card_id: String) -> String:
	var card := get_card(role_card_id)
	for eff in card.get("effects", []):
		if typeof(eff) == TYPE_DICTIONARY and str(eff.get("op", "")) == "role":
			return str(eff.get("id", ""))
	return ""


func hero_package_for(hero_card_id: String) -> Array[String]:
	return ContentRules.hero_package_for(hero_card_id)


func neutral_starter_pack() -> Array[String]:
	return ContentRules.neutral_starter_pack()


func all_card_ids() -> Array[String]:
	var out: Array[String] = []
	for id in cards.keys():
		out.append(str(id))
	return out


func pick_offer(pool: Array, count: int, rng: RandomNumberGenerator, exclude: Array = []) -> Array[String]:
	var candidates: Array[String] = []
	for item in pool:
		var cid := str(item)
		if cid in exclude:
			continue
		if get_card(cid).size() > 0:
			candidates.append(cid)
	for i in range(candidates.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp
	var result: Array[String] = []
	for i in range(mini(count, candidates.size())):
		result.append(candidates[i])
	return result


func event_offer_for_state(pool: Array, count: int, rng: RandomNumberGenerator, state) -> Array[String]:
	var filtered: Array[String] = []
	for item in pool:
		var cid := str(item)
		if is_card_available_for_event(cid, state):
			filtered.append(cid)
	return pick_offer(filtered, count, rng, [])


func is_card_available_for_event(card_id: String, state) -> bool:
	if state == null:
		return true
	var card := get_card(card_id)
	var ctype := str(card.get("type", ""))
	if ctype == "role":
		return str(state.role_id) == ""
	if str(state.role_id) == "lawyer" and card_id == "act_lawsuit":
		return true
	if str(state.role_id) == "bard" and card_id == "act_song":
		return true
	if str(state.role_id) == "speedrunner" and card_id in ["act_run", "act_map", "act_skip"]:
		return true
	if card_id == "act_heal":
		return state.has_item("heal_potion") or state.stability <= state.STABILITY_MAX - 2
	if card_id == "glitch_inventory":
		return state.bug_pressure >= 1
	return ctype != "role"


func pick_from_ids(ids: Array, count: int, rng: RandomNumberGenerator) -> Array[String]:
	var copy: Array[String] = []
	for x in ids:
		copy.append(str(x))
	for i in range(copy.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := copy[i]
		copy[i] = copy[j]
		copy[j] = tmp
	var out: Array[String] = []
	for i2 in range(mini(count, copy.size())):
		out.append(copy[i2])
	return out


func resolve_ending(tags: Dictionary, flags: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_score := -9999
	for ending in endings:
		var eid := str(ending.get("id", ""))
		if eid in ["crash", "aborted"]:
			continue
		var score := _score_ending(ending, tags, flags)
		if score > best_score:
			best_score = score
			best = ending
	if best.is_empty() and endings.size() > 0:
		return get_ending("classic")
	return best


func _score_ending(ending: Dictionary, tags: Dictionary, flags: Dictionary) -> int:
	var req: Dictionary = ending.get("require", {})
	var score := int(ending.get("priority", 0))
	for key in req.keys():
		var need := int(req[key])
		var have := int(tags.get(key, 0))
		if have < need:
			return -1000
		score += have - need
	var need_flags: Array = ending.get("require_flags", [])
	for flag in need_flags:
		if not bool(flags.get(str(flag), false)):
			return -1000
		score += 2
	var forbid_flags: Array = ending.get("forbid_flags", [])
	for flag2 in forbid_flags:
		if bool(flags.get(str(flag2), false)):
			return -1000
	return score


func line_for(context: String, flags: Dictionary) -> String:
	var bucket: Array = narrator.get(context, [])
	if bucket.is_empty():
		return ""
	var fallback := ""
	for entry in bucket:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var need: Array = entry.get("if_flags", [])
		var ok := true
		for f in need:
			if not bool(flags.get(str(f), MetaSave.has_flag(str(f)))):
				ok = false
				break
		if ok and need.size() > 0:
			return str(entry.get("text", ""))
		if need.is_empty() and fallback == "":
			fallback = str(entry.get("text", ""))
	return fallback


func asset_path(section: String, key: String) -> String:
	return ContentAssets.asset_path(assets_manifest, section, key)


func enemy_asset_path(enemy_id: String) -> String:
	return ContentAssets.enemy_asset_path(assets_manifest, enemy_id)


func zone_asset_path(zone_id: String) -> String:
	return ContentAssets.zone_asset_path(assets_manifest, zone_id)


func enemy_truth_path(enemy_id: String) -> String:
	return ContentAssets.enemy_truth_path(assets_manifest, enemy_id)


func card_asset_path(key: String) -> String:
	return ContentAssets.card_asset_path(assets_manifest, key)


func zone_layers(zone_id: String) -> Array:
	return ContentAssets.zone_layers(assets_manifest, zone_id)


func path_asset_path(kind: String) -> String:
	return ContentAssets.path_asset_path(assets_manifest, kind)


func intent_asset_path(intent_kind: String, revealed: bool) -> String:
	return ContentAssets.intent_asset_path(assets_manifest, intent_kind, revealed)


func card_back_asset_path() -> String:
	return ContentAssets.card_back_asset_path(assets_manifest)


func card_frame_asset_path(card_type: String) -> String:
	return ContentAssets.card_frame_asset_path(assets_manifest, card_type)


func logo_asset_path() -> String:
	return ContentAssets.logo_asset_path(assets_manifest)


func hub_asset_path() -> String:
	return ContentAssets.hub_asset_path(assets_manifest)


func hero_portrait_path() -> String:
	return ContentAssets.hero_portrait_path(assets_manifest)


func hero_sheet_path() -> String:
	return ContentAssets.hero_sheet_path(assets_manifest)


func prologue_lines(step: String) -> Array:
	var pack = prologue.get(step, [])
	if typeof(pack) != TYPE_ARRAY:
		return []
	return pack


func event_asset_path(event_id: String) -> String:
	return ContentAssets.event_asset_path(assets_manifest, event_id)


func consumable_asset_path(item_id: String) -> String:
	return ContentAssets.consumable_asset_path(assets_manifest, item_id)
