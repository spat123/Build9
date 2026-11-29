class_name OwnerView
extends Control
## «Взгляд хозяина» — фирменный кадр после победы (docs/STORY.md, «Главный приём»): на ~2 с игра становится
## фотографией хозяина. Рамка-полароид, та же гостиная, Мави гордо сидит, на месте чудовища — то, чем оно было
## на самом деле (`assets/enemies/<id>_truth.png`), внизу тапки хозяина и его подпись (`truth_line` врага).
## Клик закрывает раньше. Пиксели — целым ×4, как весь мир.

const PIXEL_SCALE := 4
const HOLD := 1.9
const PAPER := Color("f3ede6")
const INK := Color("1a1320")
const PHOTO_SIZE := Vector2(1280, 720)
const HERO_BOX := Rect2(140, 316, 168, 236)     # место Мави в бою (SideRunnerStage.HERO_FIGHT_POS)
const ENEMY_FOOT := Vector2(846, 552)            # низ-центр чудовища в бою — там лежит «правда»

signal finished


static func show_over(host: Control, backdrop_path: String, enemy_id: String, line: String, heading: String = "") -> OwnerView:
	var view := OwnerView.new()
	host.add_child(view)
	view._build(backdrop_path, enemy_id, line, heading)
	return view


func _build(backdrop_path: String, enemy_id: String, line: String, heading: String) -> void:
	add_to_group("owner_view")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 1000
	mouse_filter = Control.MOUSE_FILTER_STOP

	var backing := ColorRect.new()
	backing.color = INK
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backing)
	backing.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var photo := Control.new()
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.clip_contents = true
	add_child(photo)
	photo.set_anchors_preset(PRESET_CENTER)
	photo.offset_left = -PHOTO_SIZE.x * 0.5
	photo.offset_top = -PHOTO_SIZE.y * 0.5
	photo.offset_right = PHOTO_SIZE.x * 0.5
	photo.offset_bottom = PHOTO_SIZE.y * 0.5

	var bg := _pixel_rect(backdrop_path)
	if bg != null:
		var source_size := bg.texture.get_size()
		var scale_to_cover := ceilf(maxf(PHOTO_SIZE.x / source_size.x, PHOTO_SIZE.y / source_size.y))
		bg.size = source_size * scale_to_cover
		bg.position = ((PHOTO_SIZE - bg.size) * 0.5).snapped(Vector2.ONE * scale_to_cover)
		photo.add_child(bg)

	var hero := PixelSheetSprite.new()
	if hero.load_sheet(ContentDB.hero_sheet_path()):
		hero.place_bottom_center(HERO_BOX)
		hero.play("sit" if heading.is_empty() else "ready")
		photo.add_child(hero)

	var truth := _pixel_rect(ContentDB.enemy_truth_path(enemy_id))
	if truth != null:
		truth.position = Vector2(
			ENEMY_FOOT.x - roundf(truth.size.x / 2.0 / PIXEL_SCALE) * PIXEL_SCALE,
			ENEMY_FOOT.y - truth.size.y + PIXEL_SCALE
		)
		photo.add_child(truth)

	if heading.is_empty():
		var slippers := _pixel_rect("res://assets/ui/owner_slippers.png")
		if slippers != null:
			slippers.position = Vector2(560, 600 - slippers.size.y + 44)
			photo.add_child(slippers)

	# рамка полароида: поля 24 px, снизу — место для подписи
	for r in [Rect2(0, 0, 1280, 24), Rect2(0, 0, 24, 720), Rect2(1256, 0, 24, 720), Rect2(0, 600, 1280, 120)]:
		var edge := ColorRect.new()
		edge.position = r.position
		edge.size = r.size
		edge.color = PAPER
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		photo.add_child(edge)

	var tag := UiKit.label("Взгляд хозяина" if heading.is_empty() else heading, 13, Color(0.35, 0.32, 0.36), false)
	tag.position = Vector2(40, 612)
	photo.add_child(tag)
	var caption := UiKit.label(line, 24, INK)
	caption.position = Vector2(40, 636)
	caption.size = Vector2(1200, 64)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	photo.add_child(caption)

	# вспышка камеры и выдержка
	var flash := ColorRect.new()
	flash.size = PHOTO_SIZE
	flash.color = Color(1, 1, 1, 0.90) if heading.is_empty() else Color(0.62, 0.79, 0.97, 0.38)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.add_child(flash)
	if heading.is_empty():
		Sfx.play("shutter")
	get_tree().create_timer(0.22).timeout.connect(func() -> void: Sfx.play("win"))
	var tween := create_tween()
	tween.tween_property(flash, "color:a", 0.0, 0.16)
	tween.tween_interval(HOLD)
	tween.tween_callback(close)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	finished.emit()
	queue_free()


func _pixel_rect(path: String) -> TextureRect:
	if path == "":
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return null
	var rect := TextureRect.new()
	rect.texture = tex
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = Vector2(tex.get_width() * PIXEL_SCALE, tex.get_height() * PIXEL_SCALE)
	return rect
