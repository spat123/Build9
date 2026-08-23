class_name GameSessionRunFlow
extends RefCounted


static func start_new_run(session, p_seed: int = 0) -> void:
	session.state = RunState.new(p_seed)
	session.combat = null
	session.current_zone = {}
	session.current_event = {}
	session.offer = _to_string_array([])
	session.path_options = _to_string_array([])
	session.shop_offers = []
	session.role_choices = _to_string_array([])
	session.ending = {}
	session.scene_pressure = 0
	session.scene_backdrop_path = ""
	session.last_resolve_text = ""
	session.clear_pending_transition()
	session.loot_offer = _to_string_array([])
	session.extra_wave_pending = false
	session.loot_after_combat = false
	GameSessionPrologueFlow.begin(session)


static func pick_hero(session, card_id: String) -> void:
	if not ContentDB.starters.has(card_id):
		return
	session.state.hero_card_id = card_id
	session.state.phase = "pick_role"
	session.ui_mode = "pick_role"
	session.role_choices = _to_string_array(ContentDB.pick_from_ids(ContentDB.role_choice_ids(), 3, session.state.rng))
	session.narrator_line = "Теперь выбери случайную профессию забега. Она добавит в колоду свой пакет карт."
	session.stake_line = "Профессия - это временный класс рана, а не просто текст на табличке."
	session.emit_state_changed()


static func pick_role(session, card_id: String) -> void:
	if card_id not in session.role_choices:
		return
	session.state.choose_role(card_id)
	session.state.build_starting_deck()
	session.state.zone_index = 0
	session.state.rooms_cleared_in_zone = 0
	enter_zone(session, false)


static func enter_zone(session, from_previous: bool) -> void:
	session.clear_pending_transition()
	if session.state.zone_index >= ContentDB.zones.size():
		enter_final_boss(session)
		return
	session.current_zone = ContentDB.zones[session.state.zone_index]
	session.current_event = {}
	session.state.rooms_cleared_in_zone = 0
	if from_previous:
		session.state.add_gold(2)
	session.narrator_line = str(session.current_zone.get("blurb", ""))
	if not from_previous:
		session.prepare_path_combat_transition("combat")
		return
	var first := str(session.current_zone.get("first_room", "event"))
	show_path_choice(session, first)


static func enter_final_boss(session) -> void:
	session.clear_pending_transition()
	session.state.phase = "room"
	session.state.room_kind = "boss"
	session.current_zone = {"id": "finale", "name": "Логово дракона", "pressure": 2}
	session.current_event = {}
	session.scene_pressure = 2
	var boss: Dictionary = ContentDB.final_boss
	session._begin_specific_combat(
		boss,
		ContentDB.zone_asset_path("dungeon"),
		str(boss.get("blurb", "Финал.")),
		"У босса телеметрия видна, но без скана детали и модификаторы все еще неочевидны."
	)


static func enter_room(session, kind: String) -> void:
	session.clear_pending_transition()
	session.state.phase = "room"
	session.state.room_kind = kind
	session.scene_pressure = int(session.current_zone.get("pressure", 1))
	match kind:
		"combat", "elite", "quest_combat":
			session._start_combat(kind == "elite")
		"shop":
			start_shop(session)
		"event", "quest":
			start_event(session, kind == "quest")
		_:
			start_event(session, false)


static func start_event(session, is_quest: bool) -> void:
	var ids: Array = session.current_zone.get("events", [])
	if ids.is_empty():
		ids = ["v_gate"]
	var pick := str(ids[session.state.rng.randi_range(0, ids.size() - 1)])
	if is_quest and ContentDB.get_zone_event("v_quest").size() > 0 and session.state.zone_index == 0:
		pick = "v_quest"
	session.current_event = ContentDB.get_zone_event(pick)
	if session.current_event.is_empty():
		session.current_event = {"title": pick, "setup": "Событие.", "stake": "", "pool": []}
	session.current_event = session.current_event.duplicate(true)
	session.current_event["id"] = pick
	session.scene_backdrop_path = ContentDB.event_asset_path(pick)
	if session.scene_backdrop_path == "":
		session.scene_backdrop_path = ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	session.narrator_line = ContentDB.line_for(pick, session._flag_view())
	if session.narrator_line == "":
		session.narrator_line = str(session.current_event.get("setup", ""))
	session.stake_line = str(session.current_event.get("stake", "Выбор из 3 карт."))
	if session.scene_pressure > 0:
		session.stake_line += " · Давление после выбора: %s−%d" % [TagLexicon.STA_ICON, session.scene_pressure]
	session.offer = _to_string_array(ContentDB.event_offer_for_state(session.current_event.get("pool", []), 4, session.state.rng, session.state))
	session.last_resolve_text = ""
	session.ui_mode = "event"
	session.emit_state_changed()


static func start_shop(session) -> void:
	session.scene_backdrop_path = ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	session.narrator_line = "Ларек хотфиксов. Тут продают карты, расходники и временную надежду."
	session.stake_line = "Выбери, чем лечить билд: уроном, предметом или пластырем."
	session.shop_offers = []
	var catalog: Array = ContentDB.shop_catalog.duplicate(true)
	for i in range(catalog.size() - 1, 0, -1):
		var j: int = session.state.rng.randi_range(0, i)
		var tmp = catalog[i]
		catalog[i] = catalog[j]
		catalog[j] = tmp
	for i2 in range(mini(3, catalog.size())):
		session.shop_offers.append(catalog[i2])
	session.last_resolve_text = ""
	session.ui_mode = "shop"
	session.emit_state_changed()


static func leave_shop(session) -> void:
	complete_room(session, "Ты выходишь из магазина, унося либо силу, либо сожаление.")


static func buy_shop_item(session, index: int) -> void:
	if index < 0 or index >= session.shop_offers.size():
		return
	var item: Dictionary = session.shop_offers[index]
	var price := int(item.get("price", 0))
	if session.state.gold < price:
		return
	session.state.add_gold(-price)
	var kind := str(item.get("kind", ""))
	var msg := "Куплено: %s (−%d 🪙)." % [str(item.get("name", "?")), price]
	match kind:
		"card":
			var cid := str(item.get("card_id", ""))
			session.state.add_card_to_deck(cid)
			msg += " Карта ушла в колоду забега."
		"item":
			var item_id := str(item.get("item_id", ""))
			if session.state.add_item(item_id):
				msg += " Предмет отправлен в карман."
			else:
				msg += " Карманы полны. Предмет потерян."
		"heal":
			session.state.change_stability(int(item.get("amount", 2)))
			msg += " ♥ -> %d." % session.state.stability
		"upgrade_hero":
			session.state.hero_bonus_damage += 1
			msg += " Урон оружия теперь %d." % session.state.hero_damage()
		_:
			pass
	session.shop_offers.remove_at(index)
	session.last_resolve_text = msg
	session.ui_mode = "shop"
	session.emit_state_changed()


static func play_offer_now(session, card_id: String) -> void:
	if card_id not in session.offer:
		return
	var card: Dictionary = ContentDB.get_card(card_id)
	if card.is_empty():
		return
	session.state.last_played_id = card_id
	session.last_resolve_text = EffectResolver.apply(card, session.state, null)
	session.offer.erase(card_id)
	if session.scene_pressure > 0:
		session.state.change_stability(-session.scene_pressure)
		session.last_resolve_text += "\n[давление] %s−%d -> %d" % [TagLexicon.STA_ICON, session.scene_pressure, session.state.stability]
	var after := str(card.get("hook", ""))
	if after != "":
		session.last_resolve_text += "\n…%s" % after
	if session.state.room_kind == "quest" and card_id in ["act_sword", "act_duel", "act_threat"]:
		session.last_resolve_text += "\n\nКвест принят через конфликт. В следующей комнате будет бой."
		session.state.set_run_flag("pending_quest_combat", true)
	session.ui_mode = "resolve"
	session.emit_state_changed()


static func continue_after_resolve(session) -> void:
	if session.state.is_crashed():
		finish_crash(session)
		return
	if session.state.has_run_flag("pending_start_zone"):
		session.state.flags.erase("pending_start_zone")
		enter_zone(session, false)
		return
	if session.state.has_run_flag("boss_slain"):
		session.state.flags.erase("boss_slain")
		finish_run(session)
		return
	if session.state.has_run_flag("pending_quest_combat"):
		session.state.flags.erase("pending_quest_combat")
		session.state.rooms_cleared_in_zone += 1
		enter_room(session, "combat")
		return
	complete_room(session, session.last_resolve_text)


static func complete_room(session, _msg: String = "") -> void:
	session.state.rooms_cleared_in_zone += 1
	var need := int(session.current_zone.get("rooms_to_clear", 4))
	if session.state.room_kind == "boss":
		finish_run(session)
		return
	if session.state.rooms_cleared_in_zone >= need:
		var need_sta: int = 2 + session.state.zone_index
		if session.state.stability < need_sta:
			finish_aborted(session, need_sta)
			return
		session.state.zone_index += 1
		if session.state.zone_index >= ContentDB.zones.size():
			enter_final_boss(session)
			return
		enter_zone(session, true)
		return
	show_path_choice(session)


static func show_path_choice(session, forced_kind: String = "") -> void:
	session.clear_pending_transition()
	session.state.phase = "path"
	session.current_event = {}
	session.scene_backdrop_path = ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	var pool: Array = session.current_zone.get("path_pool", ["combat", "event", "shop"]).duplicate()
	session.path_options = _to_string_array(ContentDB.pick_from_ids(pool, mini(3, pool.size()), session.state.rng))
	if forced_kind != "":
		if forced_kind not in session.path_options:
			if session.path_options.size() >= 3:
				session.path_options[session.path_options.size() - 1] = forced_kind
			else:
				session.path_options.append(forced_kind)
	var unique: Array[String] = []
	for kind in session.path_options:
		var path_kind := str(kind)
		if path_kind in unique:
			continue
		unique.append(path_kind)
	session.path_options = unique
	session.narrator_line = "Впереди уже видны ближайшие двери и указатели."
	session.stake_line = "Выбери следующий сектор."
	session.last_resolve_text = ""
	session.ui_mode = "path"
	session.emit_state_changed()


static func choose_path(session, kind: String) -> void:
	if kind not in session.path_options and session.path_options.size() > 0:
		return
	if kind in ["combat", "elite"]:
		session.prepare_path_combat_transition(kind)
		return
	enter_room(session, kind)


static func finish_crash(session) -> void:
	session.state.phase = "crash"
	session.ending = {
		"id": "crash",
		"name": "Краш до босса",
		"narrator": "Сессия оборвана в тот момент, когда код уже хрустел.",
		"text": "♥=0 в «%s». Билд развалился до финала.\nЗолото забега сгорело. Мета-тикеты: +%d." % [
			str(session.current_zone.get("name", "?")),
			1 + session.state.currency_earned
		]
	}
	MetaSave.remember_ending("crash", 1 + session.state.currency_earned)
	MetaSave.set_flag("saw_crash", true)
	session.ui_mode = "ending"
	session.narrator_line = session.ending["narrator"]
	session.last_resolve_text = session.ending["text"]
	session.emit_state_changed()


static func finish_aborted(session, need: int) -> void:
	session.state.phase = "crash"
	session.ending = {
		"id": "aborted",
		"name": "Зона закрыта",
		"narrator": "Продюсер: «Дальше не пускаем. Система уже дымится».",
		"text": "Нужно ≥ %d ♥ для следующей зоны, у тебя %d.\nМета растет: +%d тикет(ов)." % [
			need,
			session.state.stability,
			1 + session.state.currency_earned
		]
	}
	MetaSave.remember_ending("aborted", 1 + session.state.currency_earned)
	session.ui_mode = "ending"
	session.narrator_line = session.ending["narrator"]
	session.last_resolve_text = session.ending["text"]
	session.emit_state_changed()


static func finish_run(session) -> void:
	session.state.phase = "ending"
	session.ending = ContentDB.resolve_ending(session.state.tags, session._flag_view())
	MetaSave.remember_ending(str(session.ending.get("id", "classic")), 3 + session.state.currency_earned)
	MetaSave.set_flag("met_dragon", true)
	session.ui_mode = "ending"
	session.narrator_line = str(session.ending.get("narrator", ""))
	session.last_resolve_text = str(session.ending.get("text", "")) + "\n\nЗабег завершен. Канон начинает дышать."
	session.emit_state_changed()


static func distance_to_boss_label(session) -> String:
	if session.state.room_kind == "boss":
		return "финальный босс"
	if session.state.phase in ["ending", "crash", "pick_hero", "pick_role"]:
		return ""
	var left: int = ContentDB.zones.size() - session.state.zone_index
	return "зон до дракона: %d" % left


static func prepare_road_loot(session) -> void:
	var pool: Array = []
	if session.current_zone.has("combat_rewards"):
		pool = session.current_zone["combat_rewards"]
	var fallback: Array[String] = ContentRules.combat_reward_ids()
	for cid in fallback:
		if cid in pool:
			continue
		pool.append(cid)
	var exclude: Array = []
	if session.state.hero_card_id != "":
		exclude.append(session.state.hero_card_id)
	var picked: Array[String] = ContentDB.pick_offer(pool, 3, session.state.rng, exclude)
	var combat_only: Array[String] = []
	for cid in picked:
		var card: Dictionary = ContentDB.get_card(cid)
		if card.is_empty():
			continue
		if str(card.get("type", "")) == "hero":
			continue
		if not ContentDB.is_combat_card(cid):
			continue
		if cid in combat_only:
			continue
		combat_only.append(cid)
	session.loot_offer = combat_only
	if session.loot_offer.size() < 3:
		finish_road_loot(session)
		return
	session.narrator_line = "После победы на дороге три карты. Возьми одну в колоду."
	session.stake_line = "Выбери награду: одна из трёх карт. Оружие так не копируется."
	session.ui_mode = "loot"
	session.emit_state_changed()


static func take_road_loot(session, card_id: String) -> void:
	if session.ui_mode != "loot":
		return
	if card_id not in session.loot_offer:
		return
	session.state.add_card_to_deck(card_id)
	session.last_resolve_text = "Подобрал: %s. Карта ушла в колоду." % str(ContentDB.get_card(card_id).get("name", card_id))
	finish_road_loot(session)


static func skip_road_loot(session) -> void:
	if session.ui_mode != "loot":
		return
	session.last_resolve_text = "Пробежал мимо лута."
	finish_road_loot(session)


static func finish_road_loot(session) -> void:
	session.loot_offer = _to_string_array([])
	if session.extra_wave_pending:
		session.extra_wave_pending = false
		session.loot_after_combat = false
		session.prepare_followup_wave()
		return
	session.loot_after_combat = true
	continue_after_resolve(session)


static func _to_string_array(values: Array) -> Array[String]:
	var result: Array[String] = []
	for value in values:
		result.append(str(value))
	return result
