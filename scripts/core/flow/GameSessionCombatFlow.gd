class_name GameSessionCombatFlow
extends RefCounted


static func prepare_path_combat_transition(session, kind: String) -> void:
	session.state.phase = "room"
	session.state.room_kind = kind
	session.scene_pressure = int(session.current_zone.get("pressure", 1))
	session.current_event = {}

	var enemy: Dictionary = _roll_enemy(session, kind == "elite")
	session.pending_room_kind = kind
	session.pending_room_elite = kind == "elite"
	session.pending_enemy = enemy.duplicate(true)
	session.pending_transition_backdrop_path = _combat_backdrop_path(session)
	session.pending_transition_title = "Скоро бой"
	session.pending_transition_subtitle = "Пока бежишь — переложи карманы. Можно ударить сразу."
	session.scene_backdrop_path = session.pending_transition_backdrop_path
	session.narrator_line = "Дорога пустая. Справа мигает предупреждение."
	session.stake_line = "Контакт ещё не виден. Есть время переложить карманы."
	session.last_resolve_text = ""
	if kind == "elite":
		session.extra_wave_pending = true
	else:
		session.extra_wave_pending = false
	session.ui_mode = "approach"
	session.emit_state_changed()


static func commit_pending_room_transition(session) -> void:
	if session.pending_enemy.is_empty():
		return
	var enemy: Dictionary = session.pending_enemy.duplicate(true)
	begin_enemy_combat(
		session,
		enemy,
		session.pending_transition_backdrop_path,
		str(enemy.get("blurb", "Бой.")),
		"Стойка. Карты снизу, телеметрия над врагом, дорога та же."
	)


static func clear_pending_transition(session) -> void:
	session.pending_room_kind = ""
	session.pending_room_elite = false
	session.pending_enemy = {}
	session.pending_transition_backdrop_path = ""
	session.pending_transition_title = ""
	session.pending_transition_subtitle = ""


static func start_combat(session, elite: bool) -> void:
	if elite:
		session.extra_wave_pending = true
	else:
		session.extra_wave_pending = false
	var enemy: Dictionary = _roll_enemy(session, elite)
	var backdrop_path: String = _combat_backdrop_path(session)
	begin_enemy_combat(
		session,
		enemy,
		backdrop_path,
		str(enemy.get("blurb", "Бой.")),
		"Стойка. Карты снизу, телеметрия над врагом, дорога та же."
	)


static func begin_enemy_combat(session, enemy: Dictionary, backdrop_path: String, narrator_line: String, stake_line: String) -> void:
	clear_pending_transition(session)
	session.combat = CombatState.new()
	session.combat.setup(enemy)
	session.state.begin_combat()
	session.combat.roll_next_intent(session.state.rng)
	var opening: String = RunRoleLogic.apply_opening_passive(session.state, session.combat, "")
	if session.state.enemy_strikes_first:
		var first_hit: PackedStringArray = session.combat.apply_enemy_turn(session.state)
		session.combat.roll_next_intent(session.state.rng)
		var upkeep: PackedStringArray = session.state.start_player_turn()
		var bits: PackedStringArray = PackedStringArray()
		bits.append("Враг бьёт первым. Initiative сломана.")
		for line in first_hit:
			bits.append(line)
		for line2 in upkeep:
			bits.append(line2)
		session.last_resolve_text = "\n".join(bits)
	else:
		session.last_resolve_text = opening
		session.state.start_player_turn()
	if session.state.prologue_step == "throw_fight" and "act_throw_sword" not in session.state.hand:
		session.state.hand.insert(0, "act_throw_sword")
	session.scene_backdrop_path = backdrop_path
	session.narrator_line = narrator_line
	session.stake_line = stake_line
	if session.last_resolve_text == "":
		session.last_resolve_text = ""
	session.ui_mode = "combat"
	session.emit_state_changed()


static func play_from_hand(session, card_id: String) -> void:
	if session.combat == null:
		return
	if not session.state.can_play_card(card_id):
		return
	var card: Dictionary = ContentDB.get_card(card_id)
	if card.is_empty():
		return
	session.state.last_played_id = card_id
	session.state.spend_action_points(session.state.card_cost(card_id))
	if card_id == session.state.hero_card_id:
		session.state.set_turn_flag("weapon_used", true)
	session.last_resolve_text = EffectResolver.apply(card, session.state, session.combat)
	session.state.move_played_card(card_id, card)
	if bool(card.get("strip_weapon", false)):
		session.narrator_line = "Это не скилл. Это DiscardWeapon() на подтверждении. Извини."
		session.stake_line = "Меч не вернётся. Дальше блок и чужая initiative."
		var punish: PackedStringArray = session.combat.apply_enemy_turn(session.state)
		if punish.size() > 0:
			session.last_resolve_text += "\n" + "\n".join(punish)
		session.combat.roll_next_intent(session.state.rng)
	if session.combat.is_defeated():
		_win_combat(session)
		return
	session.ui_mode = "combat"
	session.emit_state_changed()


static func use_inventory_item(session, index: int) -> void:
	if session.ui_mode != "combat" or session.combat == null:
		return
	var item_id: String = session.state.remove_item_at(index)
	if item_id == "":
		return
	var item: Dictionary = ContentDB.get_consumable(item_id)
	if item.is_empty():
		return
	match str(item.get("kind", "")):
		"heal":
			session.state.change_stability(int(item.get("amount", 2)))
			session.last_resolve_text = "Ты используешь %s. %s." % [
				str(item.get("name", item_id)),
				TagLexicon.format_stability(0, session.state.stability)
			]
		"damage":
			var dealt: int = session.combat.take_damage(int(item.get("amount", 0)))
			session.last_resolve_text = "Ты используешь %s. Враг получает %d." % [
				str(item.get("name", item_id)),
				dealt
			]
		"reveal_intent":
			session.combat.reveal_intent()
			session.last_resolve_text = "Ты используешь %s. Телеметрия уточнена." % str(item.get("name", item_id))
		_:
			session.last_resolve_text = "Предмет срабатывает, но мир делает вид, что все было по плану."
	if session.combat.is_defeated():
		_win_combat(session)
		return
	session.emit_state_changed()


static func end_player_turn(session) -> void:
	if session.ui_mode != "combat" or session.combat == null:
		return
	var lines: PackedStringArray = session.combat.apply_enemy_turn(session.state)
	session.last_resolve_text = "\n".join(lines)
	if session.state.is_crashed():
		session.last_resolve_text += "\n⚠ Краш в бою."
		session.ui_mode = "resolve"
		session.emit_state_changed()
		return
	session.combat.roll_next_intent(session.state.rng)
	var upkeep: PackedStringArray = session.state.start_player_turn()
	if upkeep.size() > 0:
		if session.last_resolve_text != "":
			session.last_resolve_text += "\n"
		session.last_resolve_text += "\n".join(upkeep)
	if session.state.is_crashed():
		session.last_resolve_text += "\n⚠ Баги добили билд между ходами."
		session.ui_mode = "resolve"
		session.emit_state_changed()
		return
	session.ui_mode = "combat"
	session.emit_state_changed()


static func _win_combat(session) -> void:
	session.state.add_gold(session.combat.enemy_gold)
	session.last_resolve_text += "\n\nПобеда! +%d золота." % session.combat.enemy_gold
	if GameSessionPrologueFlow.after_combat_win(session):
		return
	if session.state.room_kind == "boss":
		session.state.set_run_flag("boss_slain", true)
		session.ui_mode = "resolve"
		session.emit_state_changed()
		return
	session.pending_transition_title = "Сектор очищен: %s" % session.combat.enemy_name
	session.pending_transition_subtitle = "Пыль оседает. Маршрут снова открыт."
	session.scene_backdrop_path = ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	session.narrator_line = "Контакт закрыт. Герой снова срывается вправо по той же дороге."
	session.stake_line = "Впереди на дороге может блестеть лут."
	session.ui_mode = "combat_return_transition"
	session.emit_state_changed()


static func commit_post_combat_transition(session) -> void:
	session.combat = null
	if session.loot_after_combat:
		session.prepare_road_loot()
		return
	session.loot_after_combat = true
	session.continue_after_resolve()


static func prepare_followup_wave(session) -> void:
	var enemy: Dictionary = _roll_enemy(session, false)
	session.pending_room_kind = str(session.state.room_kind)
	session.pending_room_elite = false
	session.pending_enemy = enemy.duplicate(true)
	session.pending_transition_backdrop_path = _combat_backdrop_path(session)
	session.pending_transition_title = "Ещё контакт"
	session.pending_transition_subtitle = "Вторая волна. Справа снова алерт."
	session.scene_backdrop_path = session.pending_transition_backdrop_path
	session.narrator_line = "Дорога не пустая. Справа снова мигает бой."
	session.stake_line = "Вторая волна сектора. Можно переложить карманы."
	session.last_resolve_text = ""
	session.ui_mode = "approach"
	session.emit_state_changed()


static func _roll_enemy(session, elite: bool) -> Dictionary:
	var pool_key: String = "enemies"
	if elite:
		pool_key = "elites"
	var pool: Array = []
	if session.current_zone.has(pool_key):
		pool = session.current_zone[pool_key]
	if pool.is_empty():
		pool = ["rat_swarm"]
	var last_index: int = pool.size() - 1
	if last_index < 0:
		last_index = 0
	var eid := str(pool[session.state.rng.randi_range(0, last_index)])
	var enemy: Dictionary = ContentDB.get_enemy(eid)
	if enemy.is_empty():
		enemy = {
			"id": eid,
			"name": eid,
			"hp": 8,
			"damage": 1,
			"gold": 5,
			"blurb": "UNKNOWN ENEMY"
		}
	return enemy


static func _combat_backdrop_path(session) -> String:
	var backdrop_path: String = ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	if session.state.room_kind == "quest_combat" and session.current_event.size() > 0:
		var quest_backdrop: String = ContentDB.event_asset_path(str(session.current_event.get("id", "")))
		if quest_backdrop != "":
			backdrop_path = quest_backdrop
	return backdrop_path
