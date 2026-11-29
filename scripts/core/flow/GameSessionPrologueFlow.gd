class_name GameSessionPrologueFlow
extends RefCounted


static func begin(session) -> void:
	session.state.phase = "intro"
	session.state.prologue_step = "wake"
	session.state.prologue_line = 0
	session.state.hero_card_id = ""
	session.state.role_card_id = ""
	session.state.role_id = ""
	session.state.deck_cards.clear()
	session.state.persistent_cards.clear()
	session.current_zone = ContentDB.zones[0] if ContentDB.zones.size() > 0 else {}
	if session.current_zone.has("opening_weapon"):
		session.state.prologue_step = "moonroad_wake"
	session.state.zone_index = 0
	session.scene_backdrop_path = ContentDB.zone_asset_path(str(session.current_zone.get("id", "village")))
	session.loot_after_combat = false
	session.ui_mode = "intro"
	_apply_line(session)
	RunSave.save_run(session)


static func current_line(session) -> Dictionary:
	var pack: Array = ContentDB.prologue_lines(session.state.prologue_step)
	if pack.is_empty():
		return {"speaker": "Хозяин", "text": "…"}
	var idx: int = clampi(session.state.prologue_line, 0, pack.size() - 1)
	var line = pack[idx]
	if typeof(line) != TYPE_DICTIONARY:
		return {"speaker": "Хозяин", "text": str(line)}
	return line


static func advance(session) -> void:
	var step := str(session.state.prologue_step)
	var pack: Array = ContentDB.prologue_lines(step)
	if session.state.prologue_line < pack.size() - 1:
		session.state.prologue_line += 1
		_apply_line(session)
		session.emit_state_changed()
		RunSave.save_run(session)
		return
	match step:
		"moonroad_wake":
			_begin_road(session)
		"wake":
			_give_temp_sword(session)
		"after_first":
			session.ui_mode = "choose_one"
			session.offer = _to_strings(["role_knight", "role_bard", "role_lawyer"])
			session.narrator_line = "Три карты рубашкой вверх. Выбери одну наугад."
			session.stake_line = "Что внутри — станет ясно потом."
			session.emit_state_changed()
			RunSave.save_run(session)
		"boom":
			_start_throw_fight(session)
		"throw_intro":
			session.emit_state_changed()
		"after_throw":
			_finish_prologue(session)
		_:
			session.emit_state_changed()


static func pick_glitch_class(session, _card_id: String) -> void:
	if session.ui_mode != "choose_one":
		return
	session.offer = _to_strings([])
	session.state.choose_role("role_archer")
	for cid in ContentDB.role_package_for("role_archer"):
		session.state.add_card_to_deck(cid)
	session.state.prologue_step = "boom"
	session.state.prologue_line = 0
	session.ui_mode = "boom"
	_apply_line(session)
	session.emit_state_changed()
	RunSave.save_run(session)


static func after_combat_win(session) -> bool:
	var step := str(session.state.prologue_step)
	if step == "first_fight":
		session.combat = null
		session.state.prologue_step = "after_first"
		session.state.prologue_line = 0
		session.offer = _to_strings(["role_knight", "role_bard", "role_lawyer"])
		session.ui_mode = "choose_one"
		session.loot_after_combat = false
		_apply_line(session)
		session.emit_state_changed()
		RunSave.save_run(session)
		return true
	if step == "throw_fight":
		session.combat = null
		session.state.prologue_step = "after_throw"
		session.state.prologue_line = 0
		session.ui_mode = "intro"
		session.loot_after_combat = false
		_apply_line(session)
		session.emit_state_changed()
		RunSave.save_run(session)
		return true
	return false


static func _begin_road(session) -> void:
	var weapon := str(session.current_zone["opening_weapon"])
	session.state.hero_card_id = weapon
	session.state.persistent_cards = _to_strings([weapon])
	for card_id in session.current_zone.get("opening_deck", []):
		session.state.add_card_to_deck(str(card_id))
	session.state.add_item("heal_potion")
	session.state.prologue_step = "done"
	session.loot_after_combat = true
	session.prepare_path_combat_transition("combat")


static func _give_temp_sword(session) -> void:
	session.state.hero_card_id = "hero_blade"
	session.state.persistent_cards = _to_strings(["hero_blade"])
	session.state.deck_cards.clear()
	session.state.add_card_to_deck("act_guard")
	session.state.add_card_to_deck("patch_collision")
	session.state.add_item("heal_potion")
	session.state.prologue_step = "first_fight"
	session.state.room_kind = "combat"
	session.loot_after_combat = false
	var enemy: Dictionary = ContentDB.get_enemy("cucumber")
	session.pending_room_kind = "combat"
	session.pending_room_elite = false
	session.pending_enemy = enemy.duplicate(true)
	session.pending_transition_backdrop_path = session.scene_backdrop_path
	session.pending_transition_title = "Скоро бой"
	session.pending_transition_subtitle = "Меч пока при тебе. Беги."
	session.narrator_line = "Мавик, не носись. У меня созвон."
	session.stake_line = "Повадки ещё нет. Есть меч и решимость."
	session.ui_mode = "approach"
	session.emit_state_changed()
	RunSave.save_run(session)


static func _start_throw_fight(session) -> void:
	session.state.prologue_step = "throw_fight"
	session.state.room_kind = "combat"
	session.loot_after_combat = false
	var enemy: Dictionary = ContentDB.get_enemy("doorbell")
	session.pending_room_kind = "combat"
	session.pending_room_elite = false
	session.pending_enemy = enemy.duplicate(true)
	session.pending_transition_backdrop_path = session.scene_backdrop_path
	session.pending_transition_title = "Снова бой"
	session.pending_transition_subtitle = "В руке новая карта. Мави уверен, что это приём."
	session.narrator_line = ContentDB.prologue_lines("throw_intro")[0].get("text", "Ещё чудовище.")
	session.stake_line = "Хозяин уже косится."
	session.ui_mode = "approach"
	session.emit_state_changed()
	RunSave.save_run(session)


static func _finish_prologue(session) -> void:
	session.state.prologue_step = "done"
	session.state.enemy_strikes_first = true
	session.loot_after_combat = true
	session.narrator_line = "Улетело под диван. Достану в выходные."
	session.stake_line = "Нет меча. Есть блок. Враги бьют первыми."
	GameSessionRunFlow.show_path_choice(session, "")
	RunSave.save_run(session)


static func _apply_line(session) -> void:
	var line: Dictionary = current_line(session)
	session.narrator_line = str(line.get("text", ""))
	session.stake_line = str(line.get("speaker", "Хозяин"))


static func _to_strings(values: Array) -> Array[String]:
	var out: Array[String] = []
	for item in values:
		out.append(str(item))
	return out
