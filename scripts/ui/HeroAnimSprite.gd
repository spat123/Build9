class_name HeroAnimSprite
extends TextureRect
## Cycles flat hero frames: run on the road, combat stance in a fight.

const RUN_FPS_SHORT := 8.0
const RUN_FPS_LONG := 12.0

var mode: String = "run"
var _clock: float = 0.0
var _run: Array[Texture2D] = []
var _combat: Texture2D
var _idle: Texture2D


func configure(width: float, height: float) -> void:
	custom_minimum_size = Vector2(width, height)
	size = Vector2(width, height)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_run.clear()
	for path in ContentDB.hero_run_paths():
		var tex: Texture2D = load(path) as Texture2D
		if tex != null:
			_run.append(tex)
	_combat = load(ContentDB.hero_combat_path()) as Texture2D
	_idle = load(ContentDB.hero_idle_path()) as Texture2D
	set_process(true)
	_apply_frame()


func set_mode(next_mode: String) -> void:
	if mode == next_mode:
		return
	mode = next_mode
	_clock = 0.0
	_apply_frame()


func _process(delta: float) -> void:
	if mode != "run" or _run.is_empty():
		return
	_clock += delta
	_apply_frame()


func _apply_frame() -> void:
	if mode == "combat" and _combat != null:
		texture = _combat
		return
	if mode == "idle" and _idle != null:
		texture = _idle
		return
	if _run.is_empty():
		if _idle != null:
			texture = _idle
		return
	var fps: float = RUN_FPS_LONG if _run.size() >= 12 else RUN_FPS_SHORT
	var idx: int = int(_clock * fps) % _run.size()
	texture = _run[idx]
