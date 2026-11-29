class_name RunStageScaffold
extends RefCounted


static func resolve_backdrop_path(session, fallback_hub: bool = false) -> String:
	var backdrop_path := str(session.scene_backdrop_path)
	if backdrop_path == "" and session.current_zone.size() > 0:
		backdrop_path = ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	if backdrop_path == "" and fallback_hub:
		backdrop_path = ContentDB.hub_asset_path()
	return backdrop_path


static func build(root_host: Control, session, title: String, subtitle: String, speaker: String, body: String, options: Dictionary = {}) -> Dictionary:
	var backdrop_path := str(options.get("backdrop_path", resolve_backdrop_path(session)))
	var veil: Color = options.get("veil", Color(0.05, 0.05, 0.08, 0.22))
	var hero_pos: Vector2 = options.get("hero_pos", Vector2(200, 318))
	var hero_scale := float(options.get("hero_scale", 1.08))
	var actor_pos: Vector2 = options.get("actor_pos", Vector2(842, 82))
	var show_hero := bool(options.get("show_hero", true))
	var show_actor := bool(options.get("show_actor", true))

	var stage: Control = SceneStageBuilder.add_backdrop(root_host, backdrop_path, veil)
	var hero: Control = null
	if show_hero:
		hero = SceneStageBuilder.add_hero_foreground(stage, hero_pos, hero_scale)
		hero.z_index = 0  # в сценах (лавка, событие, итог) панели — поверх героя
	var header: PanelContainer = SceneStageBuilder.add_header(stage, title, subtitle)
	var actor: Control = null
	if show_actor:
		actor = SceneStageBuilder.add_actor_plate(stage, speaker, body, actor_pos)
	if bool(options.get("animate_in", true)):
		animate_in(
			stage,
			hero,
			header,
			actor,
			float(options.get("enter_duration", 0.24))
		)
	return {
		"stage": stage,
		"hero": hero,
		"header": header,
		"actor": actor
	}


static func add_status_strip(stage: Control, text: String, position: Vector2 = Vector2(26, 598), size: Vector2 = Vector2(438, 54), border: Color = UiKit.C_LINE) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = position
	panel.size = size
	UiKit.style_panel(panel, Color(0.10, 0.10, 0.14, 0.72), border)
	stage.add_child(panel)
	panel.add_child(UiKit.label(text, 12, UiKit.C_MUTED))
	return panel


static func add_info_panel(stage: Control, text: String, position: Vector2, size: Vector2, border: Color = UiKit.C_ACCENT, bg: Color = Color("141924"), font_size: int = 14) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = position
	panel.size = size
	UiKit.style_panel(panel, bg, border)
	stage.add_child(panel)
	panel.add_child(UiKit.label(text, font_size, UiKit.C_TEXT))
	return panel


static func add_dialog_overlay(stage: Control, title: String, body: String, options: Dictionary = {}) -> Dictionary:
	var panel := PanelContainer.new()
	panel.position = options.get("position", Vector2(372, 244))
	panel.size = options.get("size", Vector2(848, 372))
	UiKit.style_panel(panel, options.get("bg", Color(0.08, 0.09, 0.13, 0.94)), options.get("border", UiKit.C_LINE))
	stage.add_child(panel)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 10)
	panel.add_child(root)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	root.add_child(content)

	var title_label := UiKit.label(title, 24, UiKit.C_ACCENT, false)
	content.add_child(title_label)
	var body_label := UiKit.label(body, int(options.get("body_size", 14)), UiKit.C_TEXT)
	content.add_child(body_label)

	return {
		"panel": panel,
		"portrait_panel": null,
		"portrait_host": null,
		"content": content,
		"title": title_label,
		"body": body_label
	}


static func animate_in(stage: Control, hero: Control = null, header: Control = null, actor: Control = null, duration: float = 0.24) -> void:
	if stage == null:
		return
	stage.modulate.a = 0.0
	var tween := stage.create_tween()
	tween.set_parallel(true)
	tween.tween_property(stage, "modulate:a", 1.0, duration).from(0.0)

	if hero != null:
		var hero_target := hero.position
		var hero_start := hero_target + Vector2(-22, 18)
		hero.position = hero_start
		hero.modulate.a = 0.0
		tween.tween_property(hero, "position", hero_target, duration).from(hero_start)
		tween.tween_property(hero, "modulate:a", 1.0, duration).from(0.0)

	if header != null:
		var header_target := header.position
		var header_start := header_target + Vector2(0, -18)
		header.position = header_start
		header.modulate.a = 0.0
		tween.tween_property(header, "position", header_target, duration).from(header_start)
		tween.tween_property(header, "modulate:a", 1.0, duration).from(0.0)

	if actor != null:
		var actor_target := actor.position
		var actor_start := actor_target + Vector2(18, 0)
		actor.position = actor_start
		actor.modulate.a = 0.0
		tween.tween_property(actor, "position", actor_target, duration).from(actor_start)
		tween.tween_property(actor, "modulate:a", 1.0, duration).from(0.0)


static func animate_node_in(node: CanvasItem, offset: Vector2 = Vector2(0, 16), delay: float = 0.0, duration: float = 0.24) -> void:
	if node == null:
		return
	var original_pos := Vector2.ZERO
	var can_move := node is Control
	if can_move:
		original_pos = (node as Control).position
		(node as Control).position = original_pos + offset
	node.modulate.a = 0.0
	var tween := node.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.set_parallel(true)
	node.modulate.a = 0.0
	tween.tween_property(node, "modulate:a", 1.0, duration).from(0.0)
	if can_move:
		tween.tween_property(node, "position", original_pos, duration).from(original_pos + offset)
