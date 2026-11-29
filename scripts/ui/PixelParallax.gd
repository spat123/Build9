class_name PixelParallax
extends Control
## Пиксельный фон зоны слоями: каждый слой зациклен по ширине и едет со своей
## скоростью (дальний медленнее). Сдвиг — только по сетке пикселей игры (PIXEL_SCALE), без сглаживания.
## Слои берутся из манифеста `zone_layers` (ContentDB.zone_layers).

const PIXEL_SCALE := 4
const FOREGROUND_SHADER := preload("res://scripts/ui/ParallaxForeground.gdshader")

var _layers: Array = []  # [{root: Control, width: float, speed: float}]
var _offset: float = 0.0
var _glide: Tween
var _foreground_dimmed: bool = false
var _foreground_material: ShaderMaterial


func setup(layers: Array, screen_width: float = 1280.0) -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for spec in layers:
		var tex: Texture2D = load(str(spec.get("path", ""))) as Texture2D
		if tex == null:
			continue
		var w := float(tex.get_width() * PIXEL_SCALE)
		var h := float(tex.get_height() * PIXEL_SCALE)
		var root := Control.new()
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.z_index = int(spec.get("z", 0))
		if root.z_index > 0 and _foreground_material == null:
			_foreground_material = ShaderMaterial.new()
			_foreground_material.shader = FOREGROUND_SHADER
		add_child(root)
		var copies := int(ceil(screen_width / w)) + 1
		for i in range(copies):
			var rect := TextureRect.new()
			rect.texture = tex
			rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rect.stretch_mode = TextureRect.STRETCH_SCALE
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if root.z_index > 0:
				rect.material = _foreground_material
			rect.position = Vector2(i * w, 0)
			rect.size = Vector2(w, h)
			root.add_child(rect)
		_layers.append({"root": root, "width": w, "speed": float(spec.get("speed", 1.0))})


func focus_foreground_on(actor: Control) -> void:
	if _foreground_material != null:
		_foreground_material.set_shader_parameter("actor_center", actor.get_global_rect().get_center())


## Сдвинуть мир на px экранных пикселей (скорость бега × dt).
func scroll(px: float) -> void:
	_set_offset(_offset + px)


func glide(px: float) -> void:
	if _glide != null:
		_glide.kill()
	_glide = create_tween()
	_glide.tween_method(_set_offset, _offset, _offset + px, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_offset(value: float) -> void:
	_offset = value
	for layer in _layers:
		var w: float = layer["width"]
		var shift := fposmod(_offset * float(layer["speed"]), w)
		(layer["root"] as Control).position.x = -floorf(shift / PIXEL_SCALE) * PIXEL_SCALE


func dim_foreground(value: bool) -> void:
	if value == _foreground_dimmed:
		return
	_foreground_dimmed = value
	var tween: Tween
	for layer in _layers:
		var root := layer["root"] as Control
		if root.z_index > 0:
			if tween == null:
				tween = create_tween().set_parallel(true)
			tween.tween_property(root, "modulate:a", 0.22 if value else 1.0, 0.25)
