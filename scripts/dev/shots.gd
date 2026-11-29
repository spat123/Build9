extends SceneTree
## Проходит открытие Лунной дороги обычными действиями.
## godot --path . --script res://scripts/dev/shots.gd -- --out=<папка>
## Для прогона использовать отдельную копию игры. Новый поход заменяет черновик сохранения.

var output := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			output = arg.substr(6)
	_run.call_deferred()


func _run() -> void:
	var main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run()
	var session = main.session
	_shot("01_intro")

	var layers: Array = main.world_stage.parallax._layers
	if not _check(layers.size() == 5, "Подключены пять слоёв Лунной дороги"):
		return
	var initial_x: Array[float] = []
	for layer in layers:
		initial_x.append(layer["root"].position.x)
	for line in range(12):
		if session.ui_mode != "intro":
			break
		session.advance_prologue()
	if not _check(session.uses_battle_plan() and session.combat.enemy_id == "moonroad_scarecrow", "Пролог сразу открывает бой с планом"):
		return
	await create_timer(0.44).timeout
	var distance: Array[float] = []
	for index in range(layers.size()):
		distance.append(fposmod(initial_x[index] - layers[index]["root"].position.x, layers[index]["width"]))
	if not _check(distance[0] > 0 and distance[-2] > distance[0] * 8 and distance[-1] > distance[-2] * 1.9, "Ближний план уходит заметно быстрее дороги и горизонта"):
		return
	_shot("02_plan")
	if not _check(session.state.hand.size() == 5, "В начальной руке пять карт"):
		return
	session.set_battle_planning(false)
	await process_frame
	_shot("03_combat")

	var cards := _find_cards(main.world_stage.combat_layer)
	if not _check(cards.size() == 5 and cards[-1].get_global_rect().end.y <= 720, "Все карты целиком в пределах экрана"):
		return
	for button in cards:
		if button.tooltip_text.begins_with("Щит"):
			button.mouse_entered.emit()
			await process_frame
			_shot("04_shield_forecast")
			button.pressed.emit()
			break
	if not _check(session.state.block == 4 and session.state.action_points == 2, "Щит разыгрывается с панели карт"):
		return

	for button in _find_cards(main.world_stage.combat_layer):
		if button.tooltip_text.begins_with("Выпад"):
			button.pressed.emit()
			break
	await process_frame
	await process_frame
	if not _check(main.world_stage.aim_arrow.active, "Атака с карты включает прицел"):
		return
	var target: Control = main.world_stage.enemy_art
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = target.get_canvas_transform() * target.get_global_rect().get_center()
	click.pressed = true
	root.push_input(click, true)
	click = click.duplicate()
	click.pressed = false
	root.push_input(click, true)
	await process_frame
	if not _check(session.combat.enemy_hp == 4 and session.state.action_points == 0, "Выпад тратит лапы и наносит урон"):
		return
	if not _check(main.world_stage._hero_anim()._tag == "attack" and main.world_stage.enemy_art._tag == "hurt", "Обновление интерфейса не сбрасывает удар Мави и реакцию пугала"):
		return
	await process_frame
	_shot("05_spent_hand")
	var before: int = session.state.stability
	session.end_player_turn()
	if not _check(session.state.stability == before, "Блок поглощает первый удар"):
		return
	if not _check(main.world_stage._hero_anim()._tag == "guard" and main.world_stage.enemy_art._tag == "attack", "Удар врага и блок Мави видны даже без потери Бодрости"):
		return
	session.play_from_hand("hero_moonblade")
	await create_timer(0.25).timeout
	if not _check(session.ui_mode == "loot", "Пугало побеждено обычными картами, награды готовы"):
		return
	_shot("06_truth")

	for photo in get_nodes_in_group("owner_view"):
		photo.close()
	await process_frame
	_shot("07_rewards")
	session.skip_road_loot()
	await process_frame
	if not _check(session.ui_mode == "path", "После награды можно выбрать путь"):
		return
	await create_timer(1.36).timeout
	_shot("08_path")
	if not output.is_empty():
		for zone_index in [1, 2]:
			session.state.zone_index = zone_index
			session._enter_zone(false)
			await create_timer(0.58).timeout
			var world = main.world_stage
			if not _check(world.parallax != null and world.parallax._layers.size() >= 4, "Подключены слои зоны %s" % session.current_zone["name"]):
				return
			_shot("09_fortress" if zone_index == 1 else "10_belfry")
	main.queue_free()
	await process_frame
	quit()


func _find_cards(overlay: Control) -> Array[Button]:
	var cards: Array[Button] = []
	for panel in overlay.get_children():
		for child in panel.get_children():
			if child is Button and child.custom_minimum_size.y == 140:
				cards.append(child)
	return cards


func _check(ok: bool, message: String) -> bool:
	print("OK " if ok else "FAIL ", message)
	if not ok:
		quit(1)
	return ok


func _shot(name: String) -> void:
	if output.is_empty() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(output)
	RenderingServer.force_draw(false)
	var error := root.get_texture().get_image().save_png(output.path_join(name + ".png"))
	if error != OK:
		push_error("Не удалось сохранить кадр %s: %s" % [name, error_string(error)])
	else:
		print("Кадр ", name)
