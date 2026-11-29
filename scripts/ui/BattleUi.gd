class_name BattleUi
extends RefCounted

const DIR := "res://assets/ui/px/"
const PAPER := Color("2d2728")
const CREAM := Color("f4e4c7")
const MUTED := Color("a6b9bd")
const GOLD := Color("f3cd87")
const WATER := Color("89d2d3")

static var _bold: FontVariation


static func frame(variant: String, margin_x: float = 12, margin_y: float = 8) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load(DIR + "ornate_%s.png" % variant) as Texture2D
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 14.0)
		style.set_content_margin(side, margin_x if side == SIDE_LEFT or side == SIDE_RIGHT else margin_y)
	return style


static func panel(variant: String = "plate", margin_x: float = 12, margin_y: float = 8) -> PanelContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", frame(variant, margin_x, margin_y))
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return box


static func text(value: String, font_size: int, color: Color = CREAM, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if bold:
		label.add_theme_font_override("font", strong_font())
	return label


static func strong_font() -> FontVariation:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.8
	return _bold


static func icon(icon_name: String, pixels: int, tint: Color = Color.WHITE) -> TextureRect:
	var image := UiKit.texture_rect_from_path(DIR + "battle_%s.png" % icon_name, pixels, pixels)
	image.size = Vector2(pixels, pixels)
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.modulate = tint
	return image


static func button(title: String, primary: bool = false) -> Button:
	var control := Button.new()
	control.text = title
	control.custom_minimum_size = Vector2(0, 40)
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	control.add_theme_font_override("font", strong_font())
	control.add_theme_font_size_override("font_size", 18 if primary else 15)
	var normal := frame("wine" if primary else "plate")
	var hover := frame("wine" if primary else "steel")
	hover.modulate_color = Color(1.18, 1.16, 1.12)
	var clicked := frame("wine" if primary else "steel")
	clicked.modulate_color = Color(0.80, 0.84, 0.86)
	control.add_theme_stylebox_override("normal", normal)
	control.add_theme_stylebox_override("hover", hover)
	control.add_theme_stylebox_override("pressed", clicked)
	control.add_theme_stylebox_override("focus", focus_outline())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		control.add_theme_color_override(state, CREAM)
	return control


static func focus_outline() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = WATER
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	return style
