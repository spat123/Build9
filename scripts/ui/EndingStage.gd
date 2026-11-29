class_name EndingStage
extends Control

var session: GameSession
var on_back_to_menu: Callable


func configure(p_session: GameSession, p_on_back_to_menu: Callable) -> void:
	session = p_session
	on_back_to_menu = p_on_back_to_menu
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	if is_inside_tree():
		_build()


func _ready() -> void:
	if session != null:
		_build()


func _build() -> void:
	for child in get_children():
		child.queue_free()

	var crashed: bool = session.state.phase == "crash"
	var built := RunStageScaffold.build(
		self,
		session,
		("КОНЕЦ: " if crashed else "ФИНАЛ: ") + str(session.ending.get("name", "?")),
		_subtitle(),
		"Хозяин",
		session.narrator_line,
		{
			"backdrop_path": RunStageScaffold.resolve_backdrop_path(session, true),
			"hero_pos": Vector2(180, 318)
		}
	)
	var stage: Control = built["stage"]
	if crashed and built.get("hero") != null:  # Бодрость кончилась — Мави спит прямо в кадре
		var hero: Control = built["hero"]
		var anim := hero.get_meta("anim") as HeroAnimSprite if hero.has_meta("anim") else null
		if anim != null:
			anim.set_mode("sleep")
		PixelFx.burst(stage, "sleep", Vector2(180 + 84, 318 + 236))  # буквы Z над спящим, цикл

	var info := RunStageScaffold.add_info_panel(
		stage,
		session.last_resolve_text,
		Vector2(470, 260),
		Vector2(714, 224),
		UiKit.C_BAD if crashed else UiKit.C_OK,
		Color("141924"),
		16
	)
	RunStageScaffold.animate_node_in(info, Vector2(0, 18), 0.06, 0.24)

	var status := RunStageScaffold.add_status_strip(
		stage,
		"ПОХОД ОКОНЧЕН  |  сокровища унесены в коробку",
		Vector2(26, 598),
		Vector2(438, 54),
		UiKit.C_BAD if crashed else UiKit.C_OK
	)
	RunStageScaffold.animate_node_in(status, Vector2(0, 10), 0.04, 0.22)

	var btn := UiKit.button("В коробку", true)
	btn.position = Vector2(952, 520)
	btn.size = Vector2(232, 48)
	btn.pressed.connect(_on_back_pressed)
	stage.add_child(btn)
	RunStageScaffold.animate_node_in(btn, Vector2(0, 12), 0.10, 0.22)


func _on_back_pressed() -> void:
	if on_back_to_menu.is_valid():
		on_back_to_menu.call()


func _subtitle() -> String:
	if session.state.phase == "crash":
		return "Бодрость кончилась. Мави спит, подвиг подождёт."
	return "Королевство запомнит этот поход. Хозяин — вряд ли."
