extends Control


func configure(session: GameSession) -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var stage := SceneStageBuilder.add_backdrop(self, RunStageScaffold.resolve_backdrop_path(session), Color(0.05, 0.05, 0.08, 0.14))
	var hero := SceneStageBuilder.add_hero_foreground(stage, Vector2(128, 330))
	var animation := hero.get_meta("anim") as HeroAnimSprite
	animation.set_mode("idle")

	var panel := BattleUi.panel("plate", 22, 20)
	panel.position = Vector2(362, 140)
	panel.custom_minimum_size = Vector2(850, 0)
	panel.z_index = 260
	stage.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)

	var header := HBoxContainer.new()
	content.add_child(header)
	var title := BattleUi.text(str(session.current_event.get("title", "Забытая кузница")), 25, BattleUi.CREAM, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(BattleUi.text("Хрустики  %d" % session.state.gold, 18, BattleUi.GOLD, true))

	var upgrades := GameSessionRunFlow.forge_upgrades(session)
	if not upgrades.is_empty():
		content.add_child(BattleUi.text("Можно заменить одну карту до конца похода.", 16, BattleUi.MUTED))
		for card_id in upgrades:
			content.add_child(_comparison(session, str(card_id), str(upgrades[card_id])))
	elif not session.last_resolve_text.is_empty():
		content.add_child(BattleUi.text(session.last_resolve_text, 18, BattleUi.WATER))
	else:
		content.add_child(BattleUi.text("В колоде нет карт, которые можно переделать здесь.", 16, BattleUi.MUTED))

	var footer := HBoxContainer.new()
	content.add_child(footer)
	var status := BattleUi.text("", 15, BattleUi.GOLD)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not upgrades.is_empty() and session.state.gold < GameSessionRunFlow.FORGE_COST:
		status.text = "Для переделки нужно %d хрустиков." % GameSessionRunFlow.FORGE_COST
	footer.add_child(status)
	var leave := BattleUi.button("Вернуться на дорогу", upgrades.is_empty())
	leave.custom_minimum_size.x = 208
	leave.pressed.connect(session.leave_forge)
	footer.add_child(leave)


func _comparison(session: GameSession, original: String, replacement: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_card_preview(original, false))
	row.add_child(BattleUi.text("→", 22, BattleUi.GOLD, true))
	row.add_child(_card_preview(replacement, true))

	var buy := BattleUi.button("Переделать · %d" % GameSessionRunFlow.FORGE_COST, true)
	buy.custom_minimum_size.x = 176
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.disabled = session.state.gold < GameSessionRunFlow.FORGE_COST
	buy.pressed.connect(session.upgrade_at_forge.bind(original))
	row.add_child(buy)
	return row


func _card_preview(card_id: String, reforged: bool) -> PanelContainer:
	var card := ContentDB.get_card(card_id)
	var panel := BattleUi.panel("bronze" if reforged else "steel", 14, 10)
	panel.custom_minimum_size = Vector2(320 if reforged else 206, 126)
	if reforged:
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)

	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 7)
	box.add_child(heading)
	heading.add_child(BattleUi.icon(str(card.get("combat_icon", "shield")), 24, BattleUi.GOLD if reforged else BattleUi.WATER))
	heading.add_child(BattleUi.text(str(card.get("name", card_id)), 17, BattleUi.CREAM, true))
	var desc := BattleUi.text(str(card.get("text", "")), 14, BattleUi.CREAM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(desc)
	box.add_child(BattleUi.text("Лапы  %d" % int(card.get("cost", 1)), 13, BattleUi.GOLD if reforged else BattleUi.MUTED))
	return panel
