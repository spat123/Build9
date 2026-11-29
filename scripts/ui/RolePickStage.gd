class_name RolePickStage
extends Control

var session: GameSession


func configure(p_session: GameSession) -> void:
	session = p_session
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
	if session.ui_mode == "pick_road_role":
		_build_road_choice()
		return

	var built := RunStageScaffold.build(
		self,
		session,
		"Выбор повадки",
		session.stake_line,
		"Хозяин",
		session.narrator_line,
		{
			"backdrop_path": ContentDB.hub_asset_path(),
			"show_hero": false,
			"show_actor": false
		}
	)
	var stage: Control = built["stage"]

	var row := HBoxContainer.new()
	row.position = Vector2(292, 198)
	row.size = Vector2(930, 420)
	row.add_theme_constant_override("separation", 14)
	stage.add_child(row)
	RunStageScaffold.animate_node_in(row, Vector2(0, 18), 0.08, 0.24)

	for rid in session.role_choices:
		row.add_child(ChoiceCardBuilder.make_card_panel(session, str(rid), "role_pick"))


func _build_road_choice() -> void:
	var stage := SceneStageBuilder.add_backdrop(self, session.scene_backdrop_path, Color(0.05, 0.08, 0.13, 0.32))
	var background := PixelParallax.new()
	background.setup(ContentDB.zone_layers(str(session.current_zone.get("id", ""))), get_viewport_rect().size.x)
	background.modulate = Color(0.76, 0.82, 0.88)
	stage.add_child(background)
	background.dim_foreground(true)
	var hero := SceneStageBuilder.add_hero_foreground(stage, Vector2(148, 316))
	background.focus_foreground_on(hero)
	var animation := hero.get_meta("anim") as HeroAnimSprite
	animation.set_mode("idle")
	var choices := VBoxContainer.new()
	choices.position = Vector2(436, 151)
	choices.size.x = 746
	choices.z_index = 260
	choices.add_theme_constant_override("separation", 15)
	stage.add_child(choices)
	choices.add_child(BattleUi.text("Выбери повадку", 30, BattleUi.CREAM, true))
	choices.add_child(BattleUi.text("Она будет действовать до конца похода", 15, BattleUi.CREAM))

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 16)
	choices.add_child(cards)
	for card_id in session.role_choices:
		cards.add_child(_road_role_card(card_id))

	var previous := session.state.role_card_id
	if not previous.is_empty() and previous not in session.role_choices:
		var previous_name := str(ContentDB.get_card(previous).get("name", "Текущая повадка"))
		var keep := BattleUi.button("Оставить «%s»" % previous_name)
		keep.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		keep.pressed.connect(session.pick_role.bind(previous))
		choices.add_child(keep)


func _road_role_card(card_id: String) -> PanelContainer:
	var card := ContentDB.get_card(card_id)
	var shieldbearer := card_id == "role_shieldbearer"
	var tint := BattleUi.WATER if shieldbearer else BattleUi.GOLD
	var panel := BattleUi.panel("steel", 20, 18)
	panel.custom_minimum_size = Vector2(0, 226)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	panel.add_child(body)
	var icon := BattleUi.icon("shield" if shieldbearer else "skill", 38, tint)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(icon)
	body.add_child(BattleUi.text(str(card["name"]), 21, tint, true))
	var description := UiKit.label(str(card["text"]), 15, BattleUi.CREAM)
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(description)
	var choose := BattleUi.button("Выбрать", true)
	choose.pressed.connect(session.pick_role.bind(card_id))
	body.add_child(choose)
	return panel
