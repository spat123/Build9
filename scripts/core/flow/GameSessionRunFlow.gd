class_name GameSessionRunFlow
extends RefCounted

const ROAD_SHIELD := "moon_shield"
const PADDED_SHIELD := "moon_padded_shield"
const LOOT_REROLL_COST := 2
const MOONROAD_ROLES: Array[String] = ["role_shieldbearer", "role_tracker"]
const FORGE_EVENT := "c_smith"
const FORGE_COST := 5
const FORGE_UPGRADED := "forge_upgraded"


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
	session.loot_pin_id = ""
	session.loot_rerolled = false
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
	session.narrator_line = "Выбери повадку на этот поход. Она добавит в колоду свои карты."
	session.stake_line = "Повадка — на один поход. Кот переменчив."
	session.emit_state_changed()


static func pick_role(session, card_id: String) -> void:
	if session.ui_mode == "pick_road_role":
		if card_id in session.role_choices:
			session.state.choose_role(card_id)
		elif card_id.is_empty() or card_id != session.state.role_card_id:
			return
		session.role_choices.clear()
		_advance_zone(session)
		return
	if session.ui_mode != "pick_role":
		return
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
	session.current_zone = {"id": "dungeon", "name": "Шпиль колокольни", "pressure": 2}
	session.current_event = {}
	session.scene_pressure = 2
	var boss: Dictionary = ContentDB.final_boss
	var intro_line := ContentDB.line_for("boss_intro", session._flag_view())
	if intro_line == "":
		intro_line = str(boss.get("blurb", "Финал."))
	session.pending_transition_title = "Финальный бой"
	session.narrator_line = intro_line
	session.stake_line = "Замысел Змея виден, но подробности — только чутьём."
	GameSessionCombatFlow.queue_approach(session, boss, ContentDB.zone_asset_path("dungeon"))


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
		"forge":
			start_forge(session)
		"event", "quest":
			start_event(session, kind == "quest")
		_:
			start_event(session, false)


static func start_event(session, is_quest: bool) -> void:
	var ids: Array = session.current_zone.get("events", []).duplicate()
	ids.erase(FORGE_EVENT)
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
	var narrator_key := str(session.current_event.get("narrator_key", pick))
	session.narrator_line = ContentDB.line_for(narrator_key, session._flag_view())
	if session.narrator_line == "" and narrator_key != pick:
		session.narrator_line = ContentDB.line_for(pick, session._flag_view())
	if session.narrator_line == "":
		session.narrator_line = str(session.current_event.get("setup", ""))
	session.stake_line = str(session.current_event.get("stake", "Выбор из 3 карт."))
	if session.scene_pressure > 0:
		session.stake_line += " · Усталость после выбора: %s−%d" % [TagLexicon.STA_ICON, session.scene_pressure]
	session.offer = _to_string_array(ContentDB.event_offer_for_state(session.current_event.get("pool", []), 4, session.state.rng, session.state))
	session.last_resolve_text = ""
	session.ui_mode = "event"
	session.emit_state_changed()


static func start_shop(session) -> void:
	session.scene_backdrop_path = ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	session.narrator_line = "Лавка. Тут меняют хрустики на карты, припасы и надежду."
	session.stake_line = "Карты, припасы и снаряжение"
	session.shop_offers = []
	var catalog: Array = []
	for item in ContentDB.shop_catalog.duplicate(true):
		if item.get("kind") != "talisman":
			catalog.append(item)
		elif session.shop_offers.is_empty() and session.state.zone_index > 0 and item.get("talisman_id") != session.state.talisman_id:
			session.shop_offers.append(item)
	for i in range(catalog.size() - 1, 0, -1):
		var j: int = session.state.rng.randi_range(0, i)
		var tmp = catalog[i]
		catalog[i] = catalog[j]
		catalog[j] = tmp
	for i2 in range(mini(3 - session.shop_offers.size(), catalog.size())):
		session.shop_offers.append(catalog[i2])
	session.last_resolve_text = ""
	session.ui_mode = "shop"
	session.emit_state_changed()


static func leave_shop(session) -> void:
	complete_room(session, "Ты уходишь из лавки, унося либо силу, либо сожаление.")


static func start_forge(session) -> void:
	session.current_event = ContentDB.get_zone_event(FORGE_EVENT)
	session.scene_backdrop_path = ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	session.narrator_line = str(session.current_event.get("setup", ""))
	session.stake_line = str(session.current_event.get("stake", ""))
	session.last_resolve_text = ""
	session.ui_mode = "forge"
	session.emit_state_changed()


static func forge_upgrades(session) -> Dictionary:
	var offers := {}
	if session.ui_mode != "forge" or session.state.has_run_flag(FORGE_UPGRADED):
		return offers
	var deck: Array[String] = session.state.deck_cards
	if PADDED_SHIELD in deck:
		offers[PADDED_SHIELD] = "moon_braced_padded_shield"
	elif ROAD_SHIELD in deck:
		offers[ROAD_SHIELD] = "moon_braced_shield"
	if "moon_rest" in deck:
		offers["moon_rest"] = "moon_ambush_rest"
	return offers


static func upgrade_at_forge(session, card_id: String) -> void:
	var replacement := str(forge_upgrades(session).get(card_id, ""))
	if replacement.is_empty() or session.state.gold < FORGE_COST:
		return
	var slot: int = session.state.deck_cards.find(card_id)
	session.state.deck_cards[slot] = replacement
	session.state.add_gold(-FORGE_COST)
	session.state.set_run_flag(FORGE_UPGRADED)
	session.last_resolve_text = "«%s» теперь в колоде." % str(ContentDB.get_card(replacement).get("name", replacement))
	session.emit_state_changed()


static func leave_forge(session) -> void:
	if session.ui_mode == "forge":
		complete_room(session)


static func buy_shop_item(session, index: int) -> void:
	if session.ui_mode != "shop" or index < 0 or index >= session.shop_offers.size():
		return
	var item: Dictionary = session.shop_offers[index]
	var kind := str(item.get("kind", ""))
	var talisman_id := str(item.get("talisman_id", ""))
	if kind == "talisman" and (talisman_id == session.state.talisman_id or ContentDB.get_talisman(talisman_id).is_empty()):
		return
	var price := int(item.get("price", 0))
	if session.state.gold < price:
		return
	session.state.add_gold(-price)
	var msg := "Куплено: %s (−%d %s)." % [str(item.get("name", "?")), price, TagLexicon.GOLD_ICON]
	match kind:
		"card":
			var cid := str(item.get("card_id", ""))
			session.state.add_card_to_deck(cid)
			msg += " Карта ушла в колоду похода."
		"item":
			var item_id := str(item.get("item_id", ""))
			if session.state.add_item(item_id):
				msg += " Предмет — в заначку."
			else:
				msg += " Заначка полна. Предмет потерян."
		"heal":
			session.state.change_stability(int(item.get("amount", 2)))
			msg += " ♥ -> %d." % session.state.stability
		"upgrade_hero":
			session.state.hero_bonus_damage += 1
			msg += " Урон оружия теперь %d." % session.state.hero_damage()
		"talisman":
			session.state.talisman_id = talisman_id
			msg += " Талисман надет до конца похода."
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
		session.last_resolve_text += "\n[усталость] %s−%d -> %d" % [TagLexicon.STA_ICON, session.scene_pressure, session.state.stability]
	var after := str(card.get("hook", ""))
	if after != "":
		session.last_resolve_text += "\n…%s" % after
	if session.state.room_kind == "quest" and card_id in ["act_sword", "act_duel", "act_threat"]:
		session.last_resolve_text += "\n\nПоручение принято через драку. В следующей комнате — бой."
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
		if session.current_zone.get("id") == "moonroad":
			session.role_choices = MOONROAD_ROLES.duplicate()
			session.state.phase = "pick_role"
			session.ui_mode = "pick_road_role"
			session.emit_state_changed()
			return
		_advance_zone(session)
		return
	show_path_choice(session)


static func _advance_zone(session) -> void:
	session.state.zone_index += 1
	if session.state.zone_index >= ContentDB.zones.size():
		enter_final_boss(session)
		return
	enter_zone(session, true)


static func show_path_choice(session, forced_kind: String = "") -> void:
	session.clear_pending_transition()
	session.state.phase = "path"
	session.current_event = {}
	session.scene_backdrop_path = ContentDB.zone_asset_path(str(session.current_zone.get("id", "")))
	var pool: Array = session.current_zone.get("path_pool", ["combat", "event", "shop"]).duplicate()
	var required_paths: Array[String] = []
	if not forced_kind.is_empty():
		required_paths.append(forced_kind)
	elif session.state.rooms_cleared_in_zone == 1:
		if "elite" in pool and session.path_bounty("elite").get("first_fork", false):
			required_paths.append("elite")
		if session.current_zone.get("id") == "city":
			required_paths.append("forge")
	var options := _to_string_array(ContentDB.pick_from_ids(pool, mini(3, pool.size()), session.state.rng))
	for kind in required_paths:
		options.erase(kind)
	options.resize(mini(options.size(), 3 - required_paths.size()))
	options.append_array(required_paths)
	session.path_options = options
	session.narrator_line = "Дорога разветвляется. Мави задерживается у указателей."
	session.stake_line = "Выбери, куда дальше."
	session.last_resolve_text = ""
	session.ui_mode = "path"
	session.emit_state_changed()


static func choose_path(session, kind: String) -> void:
	if session.ui_mode != "path" or kind not in session.path_options:
		return
	if kind in ["combat", "elite"]:
		session.prepare_path_combat_transition(kind)
		return
	enter_room(session, kind)


static func finish_crash(session) -> void:
	session.state.phase = "crash"
	session.ending = {
		"id": "crash",
		"name": "Уснул на середине подвига",
		"narrator": "Уснул прямо на коврике. Лапы дёргаются — кого-то догоняет.",
		"text": "♥ 0 в «%s». Мави уснул, не дойдя до Змея.\nХрустики похода съедены. Сокровища: +%d." % [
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
		"name": "Дальше не пустили",
		"narrator": "Так, всё. Дверь закрываю, иди спать.",
		"text": "Нужно ≥ %d ♥ для следующей зоны, у тебя %d.\nСокровища: +%d." % [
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
	session.last_resolve_text = str(session.ending.get("text", "")) + "\n\nПоход окончен. Королевство спасено — по версии Мави."
	session.emit_state_changed()


static func distance_to_boss_label(session) -> String:
	if session.state.room_kind == "boss":
		return "финальный босс"
	if session.state.phase in ["ending", "crash", "pick_hero", "pick_role"]:
		return ""
	var left: int = ContentDB.zones.size() - session.state.zone_index
	return "зон до Змея: %d" % left


static func prepare_road_loot(session) -> void:
	session.loot_offer = ContentDB.pick_offer(_road_loot_pool(session), 3, session.state.rng)
	session.loot_pin_id = ""
	session.loot_rerolled = false
	if session.loot_offer.size() < 3:
		finish_road_loot(session)
		return
	session.narrator_line = "После победы на полу три карты. Возьми одну в колоду."
	session.stake_line = "Выбери награду: одна из трёх карт. Оружие так не копируется."
	session.ui_mode = "loot"
	if not road_loot_talismans(session).is_empty():
		session.narrator_line = "У изгороди что-то блеснуло. Мави заметил кольцо и шпору."
		session.stake_line = "Возьми одну карту или один талисман."
	session.emit_state_changed()


static func _road_loot_pool(session) -> Array[String]:
	var candidates: Array = session.current_zone.get("combat_rewards", []).duplicate()
	candidates.append_array(ContentRules.combat_reward_ids())
	var pool: Array[String] = []
	for entry in candidates:
		var card_id := str(entry)
		if card_id in pool or card_id == session.state.hero_card_id:
			continue
		if ContentDB.is_combat_card(card_id) and ContentDB.get_card(card_id).get("type") != "hero":
			pool.append(card_id)
	return pool


static func _road_loot_replacements(session) -> Array[String]:
	return _road_loot_pool(session).filter(func(card_id: String) -> bool:
		return card_id not in session.loot_offer
	)


static func can_reroll_road_loot(session) -> bool:
	return session.ui_mode == "loot" and session.loot_offer.size() == 3 and not session.loot_rerolled \
		and session.state.gold >= LOOT_REROLL_COST and _road_loot_replacements(session).size() >= 2


static func pin_road_loot(session, card_id: String) -> void:
	if not can_reroll_road_loot(session) or card_id not in session.loot_offer:
		return
	session.loot_pin_id = "" if session.loot_pin_id == card_id else card_id
	session.emit_state_changed()


static func reroll_road_loot(session) -> void:
	if not can_reroll_road_loot(session):
		return
	var slot: int = session.loot_offer.find(session.loot_pin_id)
	if slot < 0:
		return
	var cards := ContentDB.pick_offer(_road_loot_replacements(session), 2, session.state.rng)
	cards.insert(slot, session.loot_pin_id)
	session.loot_offer = cards
	session.state.add_gold(-LOOT_REROLL_COST)
	session.loot_rerolled = true
	session.emit_state_changed()


static func take_road_loot(session, card_id: String) -> void:
	if session.ui_mode != "loot":
		return
	if card_id not in session.loot_offer:
		return
	session.state.add_card_to_deck(card_id)
	session.last_resolve_text = "Подобрал: %s. Карта ушла в колоду." % str(ContentDB.get_card(card_id).get("name", card_id))
	finish_road_loot(session)


static func road_loot_talismans(session) -> Array[Dictionary]:
	if session.ui_mode != "loot" or not session.is_moonroad() or session.state.rooms_cleared_in_zone != 0:
		return []
	if session.state.room_kind != "combat" or not session.state.talisman_id.is_empty():
		return []
	var offers: Array[Dictionary] = []
	for id in [RunState.COUNTER_RING, RunState.SILVER_SPUR]:
		var talisman := ContentDB.get_talisman(id)
		if not talisman.is_empty():
			offers.append(talisman)
	return offers


static func take_road_loot_talisman(session, talisman_id: String) -> void:
	for talisman in road_loot_talismans(session):
		if talisman.get("id") == talisman_id:
			session.state.talisman_id = talisman_id
			session.last_resolve_text = "Мави надел «%s»." % str(talisman["name"])
			finish_road_loot(session)
			return


static func road_loot_upgrade(session) -> Dictionary:
	if session.ui_mode != "loot" or not session.extra_wave_pending or session.current_zone.get("id") != "moonroad":
		return {}
	if ROAD_SHIELD not in session.state.deck_cards or PADDED_SHIELD in session.state.deck_cards:
		return {}
	return ContentDB.get_card(PADDED_SHIELD)


static func take_road_loot_upgrade(session) -> void:
	if road_loot_upgrade(session).is_empty():
		return
	var slot: int = session.state.deck_cards.find(ROAD_SHIELD)
	session.state.deck_cards[slot] = PADDED_SHIELD
	finish_road_loot(session)


static func skip_road_loot(session) -> void:
	if session.ui_mode != "loot":
		return
	session.last_resolve_text = "Мави оставил награду."
	finish_road_loot(session)


static func finish_road_loot(session) -> void:
	session.loot_offer = _to_string_array([])
	session.loot_pin_id = ""
	session.loot_rerolled = false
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
