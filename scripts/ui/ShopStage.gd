class_name ShopStage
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

	var stage := SceneStageBuilder.add_backdrop(self, RunStageScaffold.resolve_backdrop_path(session))
	var hero := SceneStageBuilder.add_hero_foreground(stage, Vector2(114, 318))
	var animation := hero.get_meta("anim") as HeroAnimSprite
	animation.set_mode("idle")

	var overlay := RunStageScaffold.add_dialog_overlay(
		stage,
		"Лавка",
		"Хрустики %d" % session.state.gold,
		{
			"position": Vector2(348, 169),
			"size": Vector2(892, 416),
			"border": UiKit.C_GOLD
		}
	)
	var panel: Control = overlay["panel"]
	panel.z_index = 260
	var content: VBoxContainer = overlay["content"]
	RunStageScaffold.animate_node_in(panel, Vector2(0, 18), 0.08, 0.24)

	var offer_row := HBoxContainer.new()
	offer_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	offer_row.add_theme_constant_override("separation", 10)
	content.add_child(offer_row)
	for i in range(session.shop_offers.size()):
		offer_row.add_child(_build_offer_card(i))

	if session.last_resolve_text != "":
		var note := PanelContainer.new()
		UiKit.style_panel(note, Color("101521"), UiKit.C_OK)
		content.add_child(note)
		note.add_child(UiKit.label(session.last_resolve_text, 12, UiKit.C_TEXT))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	content.add_child(actions)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(spacer)
	var leave := UiKit.button("Уйти из лавки", false)
	leave.custom_minimum_size = Vector2(220, 44)
	leave.pressed.connect(func() -> void:
		session.leave_shop()
	)
	actions.add_child(leave)


func _build_offer_card(index: int) -> Control:
	var item: Dictionary = session.shop_offers[index]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(222, 214)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var offer_color := Color("22263a") if item.get("kind") == "talisman" else Color("151a24")
	UiKit.style_panel(panel, offer_color, UiKit.C_GOLD)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	box.add_child(head)
	var title := UiKit.label(str(item.get("name", "?")), 16, UiKit.C_TEXT, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.label("%d %s" % [int(item.get("price", 0)), TagLexicon.GOLD_ICON], 15, UiKit.C_GOLD, false))

	box.add_child(UiKit.label(str(item.get("blurb", "")), 12, UiKit.C_MUTED))
	box.add_child(_kind_badge(str(item.get("kind", "")), item))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	var replacing: bool = item.get("kind") == "talisman" and not session.state.talisman_id.is_empty()
	var buy := UiKit.button("Заменить талисман" if replacing else "Купить", true)
	buy.disabled = session.state.gold < int(item.get("price", 0))
	buy.pressed.connect(func() -> void:
		session.buy_shop_item(index)
	)
	box.add_child(buy)
	return panel


func _kind_badge(kind: String, item: Dictionary) -> Control:
	var panel := PanelContainer.new()
	UiKit.style_panel(panel, Color("101521"), UiKit.C_LINE)
	var label_text := "Ассортимент"
	match kind:
		"card":
			label_text = "Карта в колоду похода"
		"item":
			label_text = "Припас в заначку"
		"heal":
			label_text = "Бодрость +%d" % int(item.get("amount", 0))
		"upgrade_hero":
			label_text = "Усиление оружия +1"
		"talisman":
			var worn := ContentDB.get_talisman(session.state.talisman_id)
			label_text = "Талисман" if worn.is_empty() else "Заменит «%s»" % str(worn["name"])
	panel.add_child(UiKit.label(label_text, 12, UiKit.C_INFO))
	return panel
