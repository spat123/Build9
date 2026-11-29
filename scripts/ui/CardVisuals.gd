class_name CardVisuals
extends RefCounted


static func decorate_card_host(host: Control, card_type: String, use_card_back: bool = false) -> void:
	var base_fill := ColorRect.new()
	base_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_fill.color = Color(0.07, 0.09, 0.13, 0.92)
	host.add_child(base_fill)

	var frame_path: String = ContentDB.card_asset_path("frame_back") if use_card_back else ContentDB.card_frame_asset_path(card_type)
	if frame_path.contains("/px/"):
		_add_pixel_frame(host, frame_path, use_card_back)
		return
	if use_card_back:
		frame_path = ContentDB.card_back_asset_path()
	var frame = UiKit.texture_rect_from_path(frame_path, 180, 240, true)
	if frame != null:
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.add_child(frame)


## Пиксельная рамка (pixel-art/ui/build.py): девятисрез 64×64 (исходник 16×16 ×4), поля 20 — углы не тянутся.
## У рубашки большой карты по центру — лапа-эмблема ×4.
static func _add_pixel_frame(host: Control, path: String, with_emblem: bool) -> void:
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return
	var np := NinePatchRect.new()
	np.texture = tex
	np.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	np.set_anchors_preset(Control.PRESET_FULL_RECT)
	np.patch_margin_left = 20
	np.patch_margin_top = 20
	np.patch_margin_right = 20
	np.patch_margin_bottom = 20
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(np)
	if not with_emblem:
		return
	var em_tex: Texture2D = load(ContentDB.card_asset_path("back_emblem")) as Texture2D
	if em_tex == null:
		return
	var em := TextureRect.new()
	em.texture = em_tex
	em.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	em.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	em.stretch_mode = TextureRect.STRETCH_SCALE
	em.mouse_filter = Control.MOUSE_FILTER_IGNORE
	em.size = Vector2(em_tex.get_width() * 4, em_tex.get_height() * 4)
	em.set_anchors_preset(Control.PRESET_CENTER)
	em.position = -em.size / 2.0
	host.add_child(em)


static func icon(path: String, size: float = 32.0) -> TextureRect:
	var rect = UiKit.texture_rect_from_path(path, size, size)
	if rect != null:
		rect.custom_minimum_size = Vector2(size, size)
	return rect
