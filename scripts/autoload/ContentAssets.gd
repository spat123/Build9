class_name ContentAssets
extends RefCounted


static func asset_path(manifest: Dictionary, section: String, key: String) -> String:
	var bucket = manifest.get(section, {})
	if typeof(bucket) != TYPE_DICTIONARY:
		return ""
	var rel := str(bucket.get(key, ""))
	if rel == "":
		return ""
	return "res://assets/%s" % rel


static func enemy_asset_path(manifest: Dictionary, enemy_id: String) -> String:
	return asset_path(manifest, "enemies", enemy_id)


static func zone_asset_path(manifest: Dictionary, zone_id: String) -> String:
	return asset_path(manifest, "zones", zone_id)


static func path_asset_path(manifest: Dictionary, kind: String) -> String:
	return asset_path(manifest, "path", kind)


static func intent_asset_path(manifest: Dictionary, intent_kind: String, _revealed: bool) -> String:
	if intent_kind == "prepare":
		return asset_path(manifest, "intent", "prepare")
	return asset_path(manifest, "intent", "revealed")


static func card_back_asset_path(manifest: Dictionary) -> String:
	return asset_path(manifest, "cards", "card_back")


static func card_frame_asset_path(manifest: Dictionary, card_type: String) -> String:
	match card_type:
		"glitch":
			return asset_path(manifest, "cards", "frame_glitch")
		"patch":
			return asset_path(manifest, "cards", "frame_patch")
		"hero":
			return asset_path(manifest, "cards", "frame_hero")
		"role":
			return asset_path(manifest, "cards", "frame_role")
		_:
			return asset_path(manifest, "cards", "frame_action")


static func logo_asset_path(manifest: Dictionary) -> String:
	return asset_path(manifest, "branding", "logo")


static func hub_asset_path(manifest: Dictionary) -> String:
	return asset_path(manifest, "hub", "bug_tavern")


static func narrator_portrait_path(manifest: Dictionary) -> String:
	return asset_path(manifest, "portraits", "narrator")


static func hero_portrait_path(manifest: Dictionary) -> String:
	return asset_path(manifest, "portraits", "hero_npc")


static func hero_runner_path(manifest: Dictionary) -> String:
	return asset_path(manifest, "heroes", "runner")


static func hero_idle_path(manifest: Dictionary) -> String:
	return asset_path(manifest, "heroes", "idle_front")


static func hero_combat_path(manifest: Dictionary) -> String:
	return asset_path(manifest, "heroes", "combat")


static func hero_run_paths(manifest: Dictionary) -> Array[String]:
	var packed: Array[String] = _hero_run_dir_paths()
	if packed.size() > 0:
		return packed
	var out: Array[String] = []
	for key in ["run_1", "run_2", "run_3", "run_4"]:
		var path := asset_path(manifest, "heroes", key)
		if path != "":
			out.append(path)
	return out


static func _hero_run_dir_paths() -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open("res://assets/heroes/run")
	if dir == null:
		return out
	var names: Array[String] = []
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		var lower := fname.to_lower()
		if not dir.current_is_dir() and lower.ends_with(".png"):
			names.append(fname)
		fname = dir.get_next()
	dir.list_dir_end()
	names.sort()
	for name in names:
		out.append("res://assets/heroes/run/%s" % name)
	return out


static func event_asset_path(manifest: Dictionary, event_id: String) -> String:
	return asset_path(manifest, "events", event_id)


static func consumable_asset_path(manifest: Dictionary, item_id: String) -> String:
	match item_id:
		"heal_potion":
			return asset_path(manifest, "consumables", "heal")
		"bomb":
			return asset_path(manifest, "consumables", "bomb")
		"scanner":
			return asset_path(manifest, "consumables", "scanner")
		_:
			return ""
