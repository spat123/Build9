extends Node
## Прогресс между походами: увиденные концовки, память хозяина (флаги), сокровища.

const SAVE_PATH := "user://meta_save.json"

var seen_endings: Array[String] = []
var narrator_flags: Dictionary = {} # String -> bool/int
var runs_completed: int = 0
var currency: int = 0 # сокровища между походами


func _ready() -> void:
	load_save()


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	seen_endings = _to_string_array(data.get("seen_endings", []))
	narrator_flags = data.get("narrator_flags", {})
	runs_completed = int(data.get("runs_completed", 0))
	currency = int(data.get("currency", 0))


func save() -> void:
	var payload := {
		"seen_endings": seen_endings,
		"narrator_flags": narrator_flags,
		"runs_completed": runs_completed,
		"currency": currency,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("Cannot write meta save")
		return
	f.store_string(JSON.stringify(payload, "\t"))


func set_flag(flag: String, value = true) -> void:
	narrator_flags[flag] = value
	save()


func has_flag(flag: String) -> bool:
	return bool(narrator_flags.get(flag, false))


func remember_ending(ending_id: String, reward_currency: int = 2) -> void:
	if ending_id not in seen_endings:
		seen_endings.append(ending_id)
	runs_completed += 1
	currency += reward_currency
	save()


func _to_string_array(value) -> Array[String]:
	var out: Array[String] = []
	if typeof(value) != TYPE_ARRAY:
		return out
	for item in value:
		out.append(str(item))
	return out
