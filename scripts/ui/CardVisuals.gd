class_name CardVisuals
extends RefCounted


static func decorate_card_host(host: Control, card_type: String, use_card_back: bool = false) -> void:
	var base_fill := ColorRect.new()
	base_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_fill.color = Color(0.07, 0.09, 0.13, 0.92)
	host.add_child(base_fill)

	var frame_path: String = ContentDB.card_back_asset_path() if use_card_back else ContentDB.card_frame_asset_path(card_type)
	var frame = UiKit.texture_rect_from_path(frame_path, 180, 240, true)
	if frame != null:
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.add_child(frame)


static func icon(path: String, size: float = 32.0) -> TextureRect:
	var rect = UiKit.texture_rect_from_path(path, size, size)
	if rect != null:
		rect.custom_minimum_size = Vector2(size, size)
	return rect
