class_name PixelSheetSprite
extends TextureRect
## Пиксельный спрайт из листа pixel-art-studio: `<имя>.png` + `<имя>.json` (кадры, длительности, теги).
## Увеличение только целым множителем pixel_scale, без сглаживания (правило «Один пиксель» из CLAUDE.md).
## play(tag) — цикл; play_once(tag) — один раз, потом снова цикл (и сигнал once_finished).

signal once_finished

var pixel_scale: int = 4
var frame_size := Vector2i(48, 32)
var meta: Dictionary = {}  # meta из JSON листа (у эффектов pixelfx — meta.pixelfx: pivot, anchor, loop)
var _clock_ms: float = 0.0
var _frames: Array[Texture2D] = []
var _durations: Array[int] = []
var _tags: Dictionary = {}
var _tag: String = ""
var _loop_tag: String = ""
var _once: bool = false


static func has_sheet(png_path: String) -> bool:
	return png_path != "" and FileAccess.file_exists(png_path.get_basename() + ".json")


func load_sheet(png_path: String) -> bool:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	_frames.clear()
	_durations.clear()
	_tags.clear()
	var sheet: Texture2D = load(png_path) as Texture2D
	var file := FileAccess.open(png_path.get_basename() + ".json", FileAccess.READ)
	if sheet == null or file == null:
		push_error("PixelSheetSprite: нет листа %s" % png_path)
		return false
	var data = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_error("PixelSheetSprite: не читается JSON листа %s" % png_path)
		return false
	for f in data.get("frames", []):
		var r: Dictionary = f["frame"]
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(r["x"], r["y"], r["w"], r["h"])
		_frames.append(atlas)
		_durations.append(int(f.get("duration", 100)))
		frame_size = Vector2i(int(r["w"]), int(r["h"]))
	meta = data.get("meta", {})
	for t in data.get("meta", {}).get("frameTags", []):
		_tags[str(t["name"])] = t
	var px := Vector2(frame_size * pixel_scale)
	custom_minimum_size = px
	size = px
	set_process(true)
	return not _frames.is_empty()


## Ставит кадр низом по центру прямоугольника box (в координатах родителя), по сетке пикселей игры.
func place_bottom_center(box: Rect2) -> void:
	var px := Vector2(frame_size * pixel_scale)
	var x := box.position.x + roundf((box.size.x - px.x) / 2.0 / pixel_scale) * pixel_scale
	position = Vector2(x, box.position.y + box.size.y - px.y)


func has_tag(tag: String) -> bool:
	return _tags.has(tag)


func play(tag: String) -> void:
	_loop_tag = tag
	_once = false
	_start(tag)


func play_once(tag: String) -> void:
	if tag != "" and not _tags.has(tag):
		return
	_once = true
	_start(tag)


func _start(tag: String) -> void:
	if _tags.has(tag):
		_tag = tag
	elif not _tags.is_empty() and not _tags.has(_tag):
		_tag = str(_tags.keys()[0])
	_clock_ms = 0.0
	_apply_frame()


func _process(delta: float) -> void:
	if _frames.is_empty():
		return
	_clock_ms += delta * 1000.0
	_apply_frame()


func _sequence() -> Array[int]:
	var seq: Array[int] = []
	var t: Dictionary = _tags.get(_tag, {})
	if t.is_empty():
		for i in range(_frames.size()):
			seq.append(i)
		return seq
	for i in range(int(t["from"]), int(t["to"]) + 1):
		seq.append(i)
	if str(t.get("direction", "forward")) in ["pingpong", "ping-pong"] and seq.size() > 2:
		for i in range(seq.size() - 2, 0, -1):
			seq.append(seq[i])
	return seq


func _apply_frame() -> void:
	var seq := _sequence()
	if seq.is_empty():
		return
	var total := 0
	for i in seq:
		total += _durations[i]
	if _once and _clock_ms >= total:
		_once = false
		once_finished.emit()
		_start(_loop_tag)
		return
	var t := fmod(_clock_ms, float(maxi(total, 1)))
	for i in seq:
		t -= _durations[i]
		if t < 0.0:
			texture = _frames[i]
			return
	texture = _frames[seq[-1]]
