class_name ResolveStage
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
		_title(),
		"",
		"",
		"",
		{
			"backdrop_path": RunStageScaffold.resolve_backdrop_path(session, true),
			"show_hero": false,
			"show_actor": false
		}
	)
	var stage: Control = built["stage"]

	var overlay := RunStageScaffold.add_dialog_overlay(
		stage,
		_title(),
		session.last_resolve_text,
		{
			"position": Vector2(402, 242),
			"size": Vector2(790, 338),
			"portrait_path": ContentDB.narrator_portrait_path(),
			"portrait_caption": _speaker(),
			"border": UiKit.C_ACCENT if session.state.phase != "crash" else UiKit.C_BAD
		}
	)
	var panel: Control = overlay["panel"]
	var content: VBoxContainer = overlay["content"]
	RunStageScaffold.animate_node_in(panel, Vector2(0, 18), 0.06, 0.24)

	if session.stake_line != "" and session.state.phase != "pick_role":
		var stake := PanelContainer.new()
		UiKit.style_panel(stake, Color("101521"), UiKit.C_LINE)
		content.add_child(stake)
		stake.add_child(UiKit.label(session.stake_line, 12, UiKit.C_MUTED))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	content.add_child(actions)

	var btn := UiKit.button("Дальше", true)
	btn.custom_minimum_size = Vector2(220, 44)
	btn.pressed.connect(func() -> void:
		session.continue_after_resolve()
	)
	actions.add_child(btn)

	if session.state.phase != "pick_role":
		var status := RunStageScaffold.add_status_strip(stage, _status_text())
		RunStageScaffold.animate_node_in(status, Vector2(0, 10), 0.04, 0.22)


func _title() -> String:
	if session.state.phase == "crash":
		return "Сборка сорвалась"
	if session.state.room_kind == "boss":
		return "Финальный отклик"
	if session.state.phase == "pick_role":
		return ""
	if session.state.room_kind in ["event", "quest"]:
		return "Выбор принят"
	return "Сцена сменилась"


func _speaker() -> String:
	if session.state.phase == "crash":
		return "Система"
	if session.state.room_kind == "boss":
		return "Рассказчик"
	return "Результат"


func _status_text() -> String:
	if session.state.phase == "crash":
		return "BUILD FAILED  |  сессия требует финального разбора"
	if session.state.room_kind == "boss":
		return "FINAL SECTOR  |  петля почти закрыта"
	if session.state.phase == "pick_role":
		return "RUN INIT  |  канон забега только что зафиксирован"
	return "STATE UPDATED  |  дорожка ждет следующего шага"
