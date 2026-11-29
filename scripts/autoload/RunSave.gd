extends Node
## Rough mid-run save. Not a replay. Enough to continue after closing the game.

const SAVE_PATH := "user://run_save.json"


func has_run() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func clear() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)


func save_run(session) -> void:
	if session == null or session.state == null:
		return
	if session.ui_mode == "ending":
		clear()
		return
	var payload := {
		"ui_mode": session.ui_mode,
		"narrator_line": session.narrator_line,
		"stake_line": session.stake_line,
		"last_resolve_text": session.last_resolve_text,
		"scene_backdrop_path": session.scene_backdrop_path,
		"scene_pressure": session.scene_pressure,
		"offer": _strings(session.offer),
		"loot_offer": _strings(session.loot_offer),
		"loot_pin_id": session.loot_pin_id,
		"loot_rerolled": session.loot_rerolled,
		"path_options": _strings(session.path_options),
		"role_choices": _strings(session.role_choices),
		"loot_after_combat": session.loot_after_combat,
		"extra_wave_pending": session.extra_wave_pending,
		"shop_offers": session.shop_offers,
		"current_zone": session.current_zone,
		"current_event": session.current_event,
		"pending_room_kind": session.pending_room_kind,
		"pending_room_elite": session.pending_room_elite,
		"pending_enemy": session.pending_enemy,
		"pending_ready_card": session.pending_ready_card,
		"pending_transition_backdrop_path": session.pending_transition_backdrop_path,
		"pending_transition_title": session.pending_transition_title,
		"pending_transition_subtitle": session.pending_transition_subtitle,
		"state": session.state.to_dict(),
		"combat": session.combat.to_dict() if session.combat != null else {},
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("Cannot write run save")
		return
	f.store_string(JSON.stringify(payload, "\t"))


func load_into(session) -> bool:
	if not has_run():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return false
	session.state = RunState.new(int(data.get("state", {}).get("rng_seed", 0)))
	session.state.from_dict(data.get("state", {}))
	session.ui_mode = str(data.get("ui_mode", "intro"))
	session.narrator_line = str(data.get("narrator_line", ""))
	session.stake_line = str(data.get("stake_line", ""))
	session.last_resolve_text = str(data.get("last_resolve_text", ""))
	session.scene_backdrop_path = str(data.get("scene_backdrop_path", ""))
	session.scene_pressure = int(data.get("scene_pressure", 0))
	session.offer = _strings(data.get("offer", []))
	session.loot_offer = _strings(data.get("loot_offer", []))
	session.loot_pin_id = str(data.get("loot_pin_id", ""))
	session.loot_rerolled = bool(data.get("loot_rerolled", false))
	session.path_options = _strings(data.get("path_options", []))
	session.role_choices = _strings(data.get("role_choices", []))
	session.loot_after_combat = bool(data.get("loot_after_combat", true))
	session.extra_wave_pending = bool(data.get("extra_wave_pending", false))
	session.shop_offers = data.get("shop_offers", [])
	if typeof(session.shop_offers) != TYPE_ARRAY:
		session.shop_offers = []
	session.current_zone = data.get("current_zone", {})
	session.current_event = data.get("current_event", {})
	session.pending_room_kind = str(data.get("pending_room_kind", ""))
	session.pending_room_elite = bool(data.get("pending_room_elite", false))
	session.pending_enemy = data.get("pending_enemy", {})
	session.pending_ready_card = str(data.get("pending_ready_card", ""))
	session.pending_transition_backdrop_path = str(data.get("pending_transition_backdrop_path", ""))
	session.pending_transition_title = str(data.get("pending_transition_title", ""))
	session.pending_transition_subtitle = str(data.get("pending_transition_subtitle", ""))
	var combat_data = data.get("combat", {})
	if typeof(combat_data) == TYPE_DICTIONARY and not combat_data.is_empty():
		session.combat = CombatState.new()
		session.combat.from_dict(combat_data)
	else:
		session.combat = null
	return true


func _strings(value) -> Array[String]:
	var out: Array[String] = []
	if typeof(value) != TYPE_ARRAY:
		return out
	for item in value:
		out.append(str(item))
	return out
