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


## Слои пиксельного фона зоны: [{path: res://…, speed: 0.2}, …] от дальнего к ближнему; пусто — фон одной картинкой.
## «Правда» врага для кадра «взгляд хозяина» (что это на самом деле); пусто — кадр не показываем.
static func enemy_truth_path(manifest: Dictionary, enemy_id: String) -> String:
	return asset_path(manifest, "enemy_truth", enemy_id)


static func zone_layers(manifest: Dictionary, zone_id: String) -> Array:
	var out: Array = []
	var bucket = manifest.get("zone_layers", {})
	if typeof(bucket) != TYPE_DICTIONARY:
		return out
	for spec in bucket.get(zone_id, []):
		out.append({
			"path": "res://assets/%s" % str(spec.get("path", "")),
			"speed": float(spec.get("speed", 1.0)),
			"z": int(spec.get("z", 0)),
		})
	return out


static func path_asset_path(manifest: Dictionary, kind: String) -> String:
	return asset_path(manifest, "path", kind)


static func intent_asset_path(manifest: Dictionary, intent_kind: String, _revealed: bool) -> String:
	if intent_kind == "prepare":
		return asset_path(manifest, "intent", "prepare")
	return asset_path(manifest, "intent", "revealed")


static func card_asset_path(manifest: Dictionary, key: String) -> String:
	return asset_path(manifest, "cards", key)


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


static func hero_portrait_path(manifest: Dictionary) -> String:
	return asset_path(manifest, "portraits", "hero_npc")


static func hero_sheet_path(manifest: Dictionary) -> String:
	return asset_path(manifest, "heroes", "sheet")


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
