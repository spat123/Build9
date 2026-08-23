class_name UiKit
extends RefCounted

const C_BG := Color("12151c")
const C_PANEL := Color("1c2230")
const C_PANEL2 := Color("242b3b")
const C_LINE := Color("3a455c")
const C_TEXT := Color("e7ecf5")
const C_MUTED := Color("9aa6bd")
const C_ACCENT := Color("d4a84b")
const C_OK := Color("6fbf8a")
const C_BAD := Color("e07a6a")
const C_INFO := Color("6aa7e0")
const C_GOLD := Color("e6c35c")


static func style_panel(panel: PanelContainer, bg: Color = C_PANEL, border: Color = C_LINE) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)


static func label(text: String, size: int = 16, color: Color = C_TEXT, autowrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if autowrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 36)
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_ACCENT if primary else C_PANEL2
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	if not primary:
		sb.border_color = C_LINE
		sb.set_border_width_all(1)
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate()
	sb_h.bg_color = sb.bg_color.lightened(0.08)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_color_override("font_color", Color("1a1408") if primary else C_TEXT)
	return b


static func meter_row(title: String, value: int, max_v: int, fill: Color) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var top := HBoxContainer.new()
	box.add_child(top)
	var t := label(title, 13, C_MUTED, false)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(label("%d/%d" % [value, max_v], 13, C_TEXT, false))
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = maxi(max_v, 1)
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("0d1016")
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	box.add_child(bar)
	return box


static func texture_rect_from_path(path: String, width: float, height: float, fill_rect: bool = false) -> TextureRect:
	if path == "":
		return null
	var tex = load(path)
	if tex == null:
		return null
	var rect := TextureRect.new()
	rect.texture = tex
	rect.custom_minimum_size = Vector2(width, height)
	if fill_rect:
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.custom_minimum_size = Vector2.ZERO
		rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	else:
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return rect
