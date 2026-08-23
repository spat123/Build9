class_name CombatScreenBuilder
extends RefCounted
## Combat chrome only: hand, log, end turn. Piles live in RunHudShell.


static func build_overlay(host: Control, session: GameSession, on_play_card: Callable, on_end_turn: Callable, on_aim_card: Callable = Callable()) -> void:
	for child in host.get_children():
		child.queue_free()
	if session == null or session.combat == null:
		return

	var narrator := PanelContainer.new()
	narrator.position = Vector2(108, 76)
	narrator.size = Vector2(860, 52)
	UiKit.style_panel(narrator, Color(0.08, 0.09, 0.13, 0.78), UiKit.C_LINE)
	host.add_child(narrator)
	narrator.add_child(UiKit.label(session.narrator_line, 14, UiKit.C_TEXT))

	var end_turn := UiKit.button("Конец хода", true)
	end_turn.position = Vector2(1078, 528)
	end_turn.size = Vector2(178, 52)
	end_turn.pressed.connect(on_end_turn)
	host.add_child(end_turn)

	var hero_chip := PanelContainer.new()
	hero_chip.position = Vector2(18, 338)
	hero_chip.size = Vector2(214, 78)
	UiKit.style_panel(hero_chip, Color(0.08, 0.10, 0.15, 0.82), UiKit.C_LINE)
	host.add_child(hero_chip)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 4)
	hero_chip.add_child(hv)
	hv.add_child(UiKit.label("Стойка", 12, UiKit.C_MUTED, false))
	hv.add_child(UiKit.label("Блок %d  ·  ОД %d" % [session.state.block, session.state.action_points], 14, UiKit.C_INFO, false))

	if session.last_resolve_text != "":
		var log_panel := PanelContainer.new()
		log_panel.position = Vector2(248, 428)
		log_panel.size = Vector2(720, 58)
		UiKit.style_panel(log_panel, Color(0.08, 0.10, 0.14, 0.82), UiKit.C_LINE)
		host.add_child(log_panel)
		log_panel.add_child(UiKit.label(session.last_resolve_text, 12, UiKit.C_MUTED))

	var hand_area := Control.new()
	hand_area.position = Vector2(168, 478)
	hand_area.size = Vector2(900, 242)
	hand_area.mouse_filter = Control.MOUSE_FILTER_PASS
	host.add_child(hand_area)
	HandFanBuilder.build(hand_area, session, on_play_card, on_aim_card)

