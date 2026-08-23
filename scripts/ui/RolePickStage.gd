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

	var built := RunStageScaffold.build(
		self,
		session,
		"Выбор профессии",
		session.stake_line,
		"Рассказчик",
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
