class_name SceneStageBuilder
extends RefCounted


static func add_backdrop(root_host: Control, backdrop_path: String, veil: Color = Color(0.05, 0.05, 0.08, 0.28)) -> Control:
	var stage := Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_host.add_child(stage)

	var bg := _backdrop_rect(backdrop_path)
	if bg != null:
		stage.add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = veil
	stage.add_child(shade)

	var ground_haze := ColorRect.new()
	ground_haze.position = Vector2(0, 502)
	ground_haze.size = Vector2(1280, 240)
	ground_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_haze.color = Color(0.03, 0.03, 0.05, 0.38)
	stage.add_child(ground_haze)
	return stage


## Фон сцены с явным размером (растягивание по родителю давало 0×0 на экранах лавки и событий):
## пиксельный фон (≤ 640 px шириной) — целым множителем без сглаживания. Картинки Build9 — как было в Build9
## (по родителю: в раннере видны, на экранах сцен нет — их старые надписи там не показываем).
static func _backdrop_rect(path: String) -> TextureRect:
	if path == "":
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return null
	if tex.get_width() > 640:
		var old := UiKit.texture_rect_from_path(path, 1280, 720, true)
		if old != null:
			old.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return old
	var bg := TextureRect.new()
	bg.texture = tex
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.position = Vector2.ZERO
	var k := maxi(1, int(1280 / tex.get_width()))
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(tex.get_width() * k, tex.get_height() * k)
	return bg


static func add_hero_foreground(stage: Control, position: Vector2 = Vector2(120, 318), scale_value: float = 1.05) -> Control:
	var hero := Control.new()
	hero.position = position
	hero.size = Vector2(168, 236)
	# Пиксельный герой не растягиваем: только целый множитель внутри HeroAnimSprite. scale_value — от Build9, не действует.
	hero.scale = Vector2.ONE
	hero.z_index = 240
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(hero)

	var shadow := ColorRect.new()
	shadow.position = Vector2(32, 228)
	shadow.size = Vector2(112, 8)
	shadow.color = Color(0, 0, 0, 0.38)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(shadow)

	var body := Control.new()
	body.position = Vector2(0, 0)
	body.size = Vector2(168, 236)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(body)

	var sprite := HeroAnimSprite.new()
	sprite.position = Vector2(0, 0)
	sprite.configure(168, 236)
	sprite.set_mode("run")
	body.add_child(sprite)
	hero.set_meta("anim", sprite)
	return hero


static func add_header(stage: Control, title: String, subtitle: String = "") -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = Vector2(26, 76)
	panel.size = Vector2(544, 98 if subtitle != "" else 74)
	UiKit.style_panel(panel, Color("141924"), UiKit.C_LINE)
	stage.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(UiKit.label(title, 24, UiKit.C_ACCENT, false))
	if subtitle != "":
		box.add_child(UiKit.label(subtitle, 13, UiKit.C_TEXT))
	return panel


static func add_actor_plate(stage: Control, title: String, body: String, anchor_pos: Vector2 = Vector2(860, 82)) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = anchor_pos
	panel.size = Vector2(364, 108)
	UiKit.style_panel(panel, Color(0.10, 0.11, 0.16, 0.86), UiKit.C_LINE)
	stage.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(UiKit.label(title, 18, UiKit.C_TEXT, false))
	box.add_child(UiKit.label(body, 13, UiKit.C_MUTED))
	return panel


static func bubble_button(text: String, callback: Callable, width: float = 388.0, primary: bool = false, min_height: float = 86.0) -> PanelContainer:
	var bubble := PanelContainer.new()
	bubble.custom_minimum_size = Vector2(width, min_height)
	UiKit.style_panel(
		bubble,
		Color(0.92, 0.94, 0.98, 0.20) if primary else Color(0.86, 0.90, 0.96, 0.14),
		UiKit.C_ACCENT if primary else Color(0.82, 0.85, 0.91, 0.56)
	)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	bubble.add_child(box)
	box.add_child(UiKit.label(text, 14, UiKit.C_TEXT))

	var button := Button.new()
	button.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	button.text = ""
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	button.pressed.connect(callback)
	bubble.add_child(button)
	return bubble
