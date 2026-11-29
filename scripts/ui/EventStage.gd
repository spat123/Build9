class_name EventStage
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
		str(session.current_event.get("title", "Сцена")),
		session.stake_line,
		"",
		"",
		{
			"veil": Color(0.05, 0.05, 0.08, 0.18),
			"hero_pos": Vector2(200, 318),
			"hero_scale": 1.08,
			"show_actor": false
		}
	)
	var stage: Control = built["stage"]

	var status := RunStageScaffold.add_status_strip(stage, "СОБЫТИЕ  |  выбери карту — мир подстроится")
	RunStageScaffold.animate_node_in(status, Vector2(0, 10), 0.04, 0.22)

	var overlay := RunStageScaffold.add_dialog_overlay(
		stage,
		str(session.current_event.get("title", "Сцена")),
		session.narrator_line,
		{
			"position": Vector2(352, 220),
			"size": Vector2(870, 392),
			"border": UiKit.C_ACCENT
		}
	)
	var panel: Control = overlay["panel"]
	var content: VBoxContainer = overlay["content"]
	RunStageScaffold.animate_node_in(panel, Vector2(0, 18), 0.08, 0.24)

	var stake := PanelContainer.new()
	UiKit.style_panel(stake, Color("101521"), UiKit.C_LINE)
	content.add_child(stake)
	stake.add_child(UiKit.label(session.stake_line, 12, UiKit.C_MUTED))

	var offer_scroll := ScrollContainer.new()
	offer_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	offer_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	offer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(offer_scroll)

	var offer_column := VBoxContainer.new()
	offer_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	offer_column.add_theme_constant_override("separation", 8)
	offer_scroll.add_child(offer_column)

	for cid in session.offer:
		var offer_id := str(cid)
		var card: Dictionary = ContentDB.get_card(offer_id)
		var bubble: PanelContainer = SceneStageBuilder.bubble_button(
			"%s\n%s" % [str(card.get("name", offer_id)), str(card.get("text", ""))],
			func() -> void:
				session.play_offer_now(offer_id),
			428.0,
			false,
			64.0
		)
		offer_column.add_child(bubble)
