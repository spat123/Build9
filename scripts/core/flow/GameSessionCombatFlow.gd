class_name GameSessionCombatFlow
extends RefCounted


static func prepare_path_combat_transition(session, kind: String) -> void:
	session.state.phase = "room"
	session.state.room_kind = kind
	session.scene_pressure = int(session.current_zone.get("pressure", 1))
	session.current_event = {}

	session.pending_transition_title = "Подготовка к бою"
	session.pending_transition_subtitle = ""
	session.narrator_line = "На дороге впереди что-то шевельнулось."
	session.stake_line = "Выбери карту в стартовую руку или начни бой."
	session.extra_wave_pending = kind == "elite"
	queue_approach(session, _roll_enemy(session, session.extra_wave_pending), _combat_backdrop_path(session), session.extra_wave_pending)


static func queue_approach(session, enemy: Dictionary, backdrop_path: String, elite: bool = false) -> void:
	session.combat = null
	session.pending_room_kind = str(session.state.room_kind)
	session.pending_room_elite = elite
	session.pending_enemy = enemy.duplicate(true)
	session.pending_ready_card = ""
	session.pending_transition_backdrop_path = backdrop_path
	session.scene_backdrop_path = backdrop_path
	session.last_resolve_text = ""
	session.ui_mode = "approach"
	if session.is_moonroad():
		commit_pending_room_transition(session)
		return
	session.emit_state_changed()


static func commit_pending_room_transition(session) -> void:
	if not session.is_preparing_battle():
		return
	var enemy: Dictionary = session.pending_enemy.duplicate(true)
	var ready_card: String = session.pending_ready_card if session.pending_ready_card in session.ready_card_choices() else ""
	var boss: bool = session.pending_room_kind == "boss"
	begin_enemy_combat(
		session,
		enemy,
		session.pending_transition_backdrop_path,
		session.narrator_line if boss else str(enemy.get("blurb", "Бой.")),
		session.stake_line if boss else "Стойка. Карты снизу, чутьё — над врагом.",
		ready_card
	)


static func clear_pending_transition(session) -> void:
	session.pending_room_kind = ""
	session.pending_room_elite = false
	session.pending_enemy = {}
	session.pending_ready_card = ""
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
	if session.state.zone_index > 0:
		session.pending_transition_title = "Подготовка к бою"
		queue_approach(session, enemy, backdrop_path, elite)
		return
	begin_enemy_combat(
		session,
		enemy,
		backdrop_path,
		str(enemy.get("blurb", "Бой.")),
		"Стойка. Карты снизу, чутьё — над врагом."
	)


static func begin_enemy_combat(session, enemy: Dictionary, backdrop_path: String, narrator_line: String, stake_line: String, ready_card: String = "") -> void:
	clear_pending_transition(session)
	session.enemy_action = ""
	session.claw_echo = false
	session.combat = CombatState.new()
	session.combat.setup(enemy)
	session.state.begin_combat(ready_card)
	session.combat.roll_next_intent(session.state.rng)
	var opening: String = RunRoleLogic.apply_opening_passive(session.state, session.combat, "")
	if session.state.enemy_strikes_first:
		var first_hit := _apply_enemy_turn(session)
		session.combat.roll_next_intent(session.state.rng)
		var upkeep: PackedStringArray = session.state.start_player_turn()
		var bits: PackedStringArray = PackedStringArray()
		bits.append("Враг бьёт первым: меча больше нет.")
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


static func inspect_weak_point(session) -> void:
	if session.ui_mode != "combat" or session.combat == null or not session.combat.can_inspect_weak_point():
		return
	if session.state.focus < CombatState.INSPECTION_COST:
		return
	session.state.change_focus(-CombatState.INSPECTION_COST)
	if session.combat.bell_is_winding_up():
		session.combat.bell_inspected = true
		session.last_resolve_text = "В лунном свете Мави замечает верёвку. Её можно срезать «Когтями»."
	else:
		session.combat.dragon_axis_seen = true
		session.last_resolve_text = "В лунном свете Мави замечает ось флюгера. Её можно заклинить «Когтями»."
	var draw_note := RunRoleLogic.draw_on_reveal(session.state)
	if not draw_note.is_empty():
		session.last_resolve_text += "\n" + draw_note
	session.emit_state_changed()


static func play_from_hand(session, card_id: String, target_weak_point: bool = false, refresh: bool = true) -> void:
	if session.ui_mode != "combat" or session.combat == null:
		return
	if not session.state.can_play_card(card_id):
		return
	if target_weak_point and (card_id != CombatState.WEAK_POINT_CARD or not session.combat.can_target_weak_point()):
		return
	var card: Dictionary = ContentDB.get_card(card_id)
	if card.is_empty():
		return
	if not target_weak_point and session.state.card_hits(card_id) == 2 \
			and session.state.card_damage(card_id) < session.combat.enemy_hp + session.combat.enemy_armor:
		session.claw_echo = true
	session.last_resolve_text = resolve_combat_card(session.state, session.combat, card, target_weak_point)
	if bool(card.get("strip_weapon", false)):
		session.narrator_line = "Мавик, это было моё. Ладно, потом достану из-под дивана."
		session.stake_line = "Меч не вернётся. Дальше — блок, а враги бьют первыми."
		var punish := _apply_enemy_turn(session)
		if punish.size() > 0:
			session.last_resolve_text += "\n" + "\n".join(punish)
		session.combat.roll_next_intent(session.state.rng)
	if session.combat.is_defeated():
		_win_combat(session)
		return
	session.ui_mode = "combat"
	if refresh:
		session.emit_state_changed()


static func resolve_combat_card(state: RunState, combat: CombatState, card: Dictionary,
		target_weak_point: bool = false, write_meta: bool = true) -> String:
	var card_id := str(card["id"])
	state.last_played_id = card_id
	state.spend_action_points(state.card_cost(card_id))
	if card_id == state.hero_card_id:
		state.set_turn_flag("weapon_used", true)
	var result: String
	if not target_weak_point:
		result = EffectResolver.apply(card, state, combat, write_meta)
	else:
		state.set_combat_flag(RunState.COUNTER_READY, false)
		if combat.bell_is_winding_up():
			combat.cut_bell_rope()
			result = "Мави срезает верёвку. Набат сорван."
		else:
			combat.jam_dragon_axis()
			result = "Ось заклинило. Следующее дыхание на %d урона." % combat.prepared_attack_damage()
	state.move_played_card(card_id, card)
	return result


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
			var first_reveal: bool = session.combat.reveal_intent()
			session.last_resolve_text = "Ты используешь %s. Чутьё: замысел ясен." % str(item.get("name", item_id))
			if first_reveal:
				var draw_note := RunRoleLogic.draw_on_reveal(session.state)
				if not draw_note.is_empty():
					session.last_resolve_text += "\n" + draw_note
		_:
			session.last_resolve_text = "Предмет срабатывает. Мави делает вид, что так и задумано."
	if session.combat.is_defeated():
		_win_combat(session)
		return
	session.emit_state_changed()


static func end_player_turn(session, held_cards: PackedStringArray = PackedStringArray()) -> void:
	if session.ui_mode != "combat" or session.combat == null:
		return
	var lines := _apply_enemy_turn(session)
	session.last_resolve_text = "\n".join(lines)
	if session.state.is_crashed():
		session.last_resolve_text += "\n⚠ Мави уснул посреди боя."
		session.ui_mode = "resolve"
		session.emit_state_changed()
		return
	var upkeep := start_next_turn(session.state, session.combat, held_cards)
	if upkeep.size() > 0:
		if session.last_resolve_text != "":
			session.last_resolve_text += "\n"
		session.last_resolve_text += "\n".join(upkeep)
	if session.state.is_crashed():
		session.last_resolve_text += "\n⚠ Помехи доконали: Мави уснул между ходами."
		session.ui_mode = "resolve"
		session.emit_state_changed()
		return
	session.ui_mode = "combat"
	session.emit_state_changed()


static func start_next_turn(state: RunState, combat: CombatState, held_cards: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var carried_block := 0
	if combat.is_preparing():
		var limit := int(state.turn_flags.get(RunState.BLOCK_ON_PREPARE, 0))
		carried_block = mini(state.block, limit)
	combat.roll_next_intent(state.rng)
	return state.start_player_turn(carried_block, held_cards)


static func _apply_enemy_turn(session) -> PackedStringArray:
	session.enemy_action = "" if session.combat.bell_attack_silenced() else str(session.combat.current_intent.get("kind", ""))
	return session.combat.apply_enemy_turn(session.state)


static func _win_combat(session) -> void:
	if session.ui_mode != "combat" or session.combat == null or not session.combat.is_defeated():
		return
	session.state.combat_flags.erase(RunState.PLAN_FOLLOWUP)
	var beaten: Dictionary = ContentDB.get_enemy(str(session.combat.enemy_id))
	if ContentDB.enemy_truth_path(str(session.combat.enemy_id)) != "" and str(beaten.get("truth_line", "")) != "":
		session.owner_view = {
			"enemy_id": str(session.combat.enemy_id),
			"line": str(beaten["truth_line"]),
			"caption": str(beaten.get("truth_caption", "")),
			"backdrop_path": session.scene_backdrop_path,
		}
	session.state.add_gold(session.combat.enemy_gold)
	session.last_resolve_text += "\n\nПобеда! +%d хрустиков." % session.combat.enemy_gold
	var bounty: Dictionary = session.combat_bounty()
	if not bounty.is_empty() and session.is_combat_bounty_met(bounty):
		var bonus := int(bounty["gold"])
		session.state.add_gold(bonus)
		session.state.set_combat_flag(RunState.BOUNTY_GOLD, bonus)
		session.last_resolve_text += "\nПоручение выполнено · +%d хрустика" % bonus
	if GameSessionPrologueFlow.after_combat_win(session):
		return
	if session.state.room_kind == "boss":
		session.state.set_run_flag("boss_slain", true)
		session.ui_mode = "resolve"
		session.emit_state_changed()
		return
	session.scene_backdrop_path = ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	session.ui_mode = "combat_return_transition"
	commit_post_combat_transition(session)


static func commit_post_combat_transition(session) -> void:
	if session.ui_mode != "combat_return_transition":
		return
	session.combat = null
	if session.loot_after_combat:
		session.prepare_road_loot()
		return
	session.loot_after_combat = true
	session.continue_after_resolve()


static func prepare_followup_wave(session) -> void:
	var enemy: Dictionary = _roll_enemy(session, false)
	session.pending_transition_title = "Вторая волна"
	session.pending_transition_subtitle = ""
	session.narrator_line = "За поворотом снова зашуршала трава."
	session.stake_line = "Вторая волна. Можно перебрать заначку."
	queue_approach(session, enemy, _combat_backdrop_path(session))


static func _roll_enemy(session, elite: bool) -> Dictionary:
	var pool_key: String = "enemies"
	if elite:
		pool_key = "elites"
	var pool: Array = []
	if session.current_zone.has(pool_key):
		pool = session.current_zone[pool_key]
	if pool.is_empty():
		pool = ["moonroad_scarecrow"]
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
			"blurb": "Неведомое чудовище."
		}
	return enemy


static func _combat_backdrop_path(session) -> String:
	var backdrop_path: String = ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	if session.state.room_kind == "quest_combat" and session.current_event.size() > 0:
		var quest_backdrop: String = ContentDB.event_asset_path(str(session.current_event.get("id", "")))
		if quest_backdrop != "":
			backdrop_path = quest_backdrop
	return backdrop_path
