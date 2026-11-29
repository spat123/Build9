class_name GameSession
extends RefCounted
## Session flow for MVP build: weapon -> profession -> rooms -> combat with intents.

signal state_changed

const MANUAL_BATTLE_PREFERENCE := "moonroad_manual" # Existing save key.
const OLD_WARDEN_MANUAL := "warden_manual"
const PLAN_FORECAST := preload("res://scripts/core/BattlePlanForecast.gd")

var state: RunState
var combat: CombatState
var enemy_action: String = "" # Одноразовая подсказка для анимации текущего хода врага.
var claw_echo: bool = false
var current_zone: Dictionary = {}
var current_event: Dictionary = {}
var offer: Array[String] = []
var path_options: Array[String] = []
var shop_offers: Array = []
var last_resolve_text: String = ""
var narrator_line: String = ""
var ending: Dictionary = {}
var ui_mode: String = "pick_hero"
var stake_line: String = ""
var scene_pressure: int = 0
var role_choices: Array[String] = []
var scene_backdrop_path: String = ""
var pending_room_kind: String = ""
var pending_room_elite: bool = false
var pending_enemy: Dictionary = {}
var pending_ready_card: String = ""
var pending_transition_backdrop_path: String = ""
var pending_transition_title: String = ""
var pending_transition_subtitle: String = ""
var loot_offer: Array[String] = []
var loot_pin_id: String = ""
var loot_rerolled: bool = false
var extra_wave_pending: bool = false
var loot_after_combat: bool = true
## Кадр «взгляд хозяина» после победы: {enemy_id, line}; UI показывает его один раз и очищает (Main._render_run).
var owner_view: Dictionary = {}


func emit_state_changed() -> void:
	if ui_mode == "ending":
		RunSave.clear()
	else:
		RunSave.save_run(self)
	state_changed.emit()


func start_new_run(p_seed: int = 0) -> void:
	GameSessionRunFlow.start_new_run(self, p_seed)


func advance_prologue() -> void:
	GameSessionPrologueFlow.advance(self)


func pick_prologue_class(card_id: String) -> void:
	GameSessionPrologueFlow.pick_glitch_class(self, card_id)


func pick_hero(card_id: String) -> void:
	GameSessionRunFlow.pick_hero(self, card_id)


func pick_role(card_id: String) -> void:
	GameSessionRunFlow.pick_role(self, card_id)


func _enter_zone(from_previous: bool) -> void:
	GameSessionRunFlow.enter_zone(self, from_previous)


func _enter_final_boss() -> void:
	GameSessionRunFlow.enter_final_boss(self)


func _enter_room(kind: String) -> void:
	GameSessionRunFlow.enter_room(self, kind)


func _start_combat(elite: bool) -> void:
	GameSessionCombatFlow.start_combat(self, elite)


func _start_event(is_quest: bool) -> void:
	GameSessionRunFlow.start_event(self, is_quest)


func _start_shop() -> void:
	GameSessionRunFlow.start_shop(self)


func leave_shop() -> void:
	GameSessionRunFlow.leave_shop(self)


func buy_shop_item(index: int) -> void:
	GameSessionRunFlow.buy_shop_item(self, index)


func upgrade_at_forge(card_id: String) -> void:
	GameSessionRunFlow.upgrade_at_forge(self, card_id)


func leave_forge() -> void:
	GameSessionRunFlow.leave_forge(self)


func play_offer_now(card_id: String) -> void:
	GameSessionRunFlow.play_offer_now(self, card_id)


func play_from_hand(card_id: String, target_weak_point: bool = false) -> void:
	if battle_plan_in_progress():
		return
	GameSessionCombatFlow.play_from_hand(self, card_id, target_weak_point)


func inspect_weak_point() -> void:
	GameSessionCombatFlow.inspect_weak_point(self)


func use_quiet_bell(card_id: String) -> void:
	if ui_mode != "combat" or combat == null or not state.use_quiet_bell(card_id):
		return
	last_resolve_text = "Тихий бубенчик · «%s» в сброс, +1 лапа" % str(ContentDB.get_card(card_id).get("name", card_id))
	emit_state_changed()


func use_inventory_item(index: int) -> void:
	if battle_plan_in_progress():
		return
	GameSessionCombatFlow.use_inventory_item(self, index)


func move_inventory_item(index: int, delta: int) -> void:
	if not is_preparing_battle():
		return
	state.move_inventory_item(index, delta)
	emit_state_changed()


func end_player_turn() -> void:
	if battle_plan_in_progress():
		return
	GameSessionCombatFlow.end_player_turn(self)


func is_moonroad() -> bool:
	return current_zone.get("id") == "moonroad"


func allows_battle_plan() -> bool:
	if ui_mode != "combat" or combat == null:
		return false
	return (is_moonroad() and combat.enemy_id in ["moonroad_scarecrow", "moonroad_warden"]) \
		or (current_zone.get("id") == "city" and combat.enemy_id in ["fortress_armor", "fortress_warden"])


func plan_card_limit() -> int:
	return 2 if current_zone.get("id") == "city" else 1


func uses_battle_plan() -> bool:
	return allows_battle_plan() and not bool(state.flags.get(MANUAL_BATTLE_PREFERENCE, state.has_combat_flag(OLD_WARDEN_MANUAL)))


func battle_plan_in_progress() -> bool:
	return allows_battle_plan() and state.combat_flags.has(RunState.PLAN_FOLLOWUP)


func set_battle_planning(enabled: bool) -> void:
	if not allows_battle_plan() or battle_plan_in_progress():
		return
	state.set_run_flag(MANUAL_BATTLE_PREFERENCE, not enabled)
	emit_state_changed()


func can_reserve_plan_card(card_id: String, turn: PackedStringArray, other_turn: PackedStringArray) -> bool:
	if card_id not in state.hand:
		return false
	if card_id in state.persistent_cards:
		return card_id not in turn
	return turn.count(card_id) + other_turn.count(card_id) < state.hand.count(card_id)


func play_battle_plan(first_card: String, second_card: String) -> void:
	var plan: Array[PackedStringArray] = [
		PackedStringArray() if first_card.is_empty() else PackedStringArray([first_card]),
		PackedStringArray() if second_card.is_empty() else PackedStringArray([second_card]),
	]
	play_battle_plan_cards(plan)


func play_battle_plan_cards(plan: Array[PackedStringArray]) -> bool:
	if not uses_battle_plan() or battle_plan_in_progress() or plan.size() != 2:
		return false
	if plan[0].is_empty() and plan[1].is_empty():
		return false
	var reserved: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray()]
	for turn_index in range(2):
		if plan[turn_index].size() > plan_card_limit():
			return false
		for card_id in plan[turn_index]:
			if not can_reserve_plan_card(card_id, reserved[turn_index], reserved[1 - turn_index]):
				return false
			var turn := reserved[turn_index]
			turn.append(card_id)
			reserved[turn_index] = turn
	if not PLAN_FORECAST.build(state, combat, plan)["valid"]:
		return false
	state.set_combat_flag(RunState.PLAN_FOLLOWUP, Array(plan[1]))
	_resolve_planned_turn(plan[0], plan[1])
	return true


func scheduled_plan_cards() -> PackedStringArray:
	var saved = state.combat_flags.get(RunState.PLAN_FOLLOWUP, [])
	if saved is String:
		return PackedStringArray() if saved.is_empty() else PackedStringArray([saved])
	return PackedStringArray(saved) if saved is Array or saved is PackedStringArray else PackedStringArray()


func finish_battle_plan() -> void:
	if not battle_plan_in_progress():
		return
	var cards := scheduled_plan_cards()
	state.combat_flags.erase(RunState.PLAN_FOLLOWUP)
	_resolve_planned_turn(cards)


func _resolve_planned_turn(cards: PackedStringArray, held_cards: PackedStringArray = PackedStringArray()) -> void:
	for card_id in cards:
		if ui_mode != "combat":
			return
		GameSessionCombatFlow.play_from_hand(self, card_id, false, false)
	if ui_mode == "combat":
		GameSessionCombatFlow.end_player_turn(self, held_cards)


func _win_combat() -> void:
	GameSessionCombatFlow._win_combat(self)


func continue_after_resolve() -> void:
	GameSessionRunFlow.continue_after_resolve(self)


func _complete_room(_msg: String = "") -> void:
	GameSessionRunFlow.complete_room(self, _msg)


func _show_path_choice(forced_kind: String = "") -> void:
	GameSessionRunFlow.show_path_choice(self, forced_kind)


func choose_path(kind: String) -> void:
	GameSessionRunFlow.choose_path(self, kind)


func path_bounty(kind: String) -> Dictionary:
	return ContentDB.path_bounty(str(current_zone.get("id", "")), kind)


func combat_bounty() -> Dictionary:
	if not extra_wave_pending:
		return {}
	var bounty := path_bounty(state.room_kind)
	var enemy_id := combat.enemy_id if combat != null else str(pending_enemy.get("id", ""))
	return bounty if bounty.get("enemy_id") == enemy_id else {}


func is_combat_bounty_met(bounty: Dictionary) -> bool:
	var condition := str(bounty["combat_flag"])
	if condition == "bell_rope_cut":
		return combat != null and combat.bell_rope_cut
	return state.has_combat_flag(condition)


func _finish_crash() -> void:
	GameSessionRunFlow.finish_crash(self)


func _finish_aborted(need: int) -> void:
	GameSessionRunFlow.finish_aborted(self, need)


func _finish_run() -> void:
	GameSessionRunFlow.finish_run(self)


func prepare_path_combat_transition(kind: String) -> void:
	GameSessionCombatFlow.prepare_path_combat_transition(self, kind)


func is_preparing_battle() -> bool:
	return state != null and not pending_enemy.is_empty() and ui_mode in ["approach", "path_transition"]


func ready_card_choices() -> Array[String]:
	if not is_preparing_battle() or state.zone_index < 1:
		return []
	return state.battle_ready_cards()


func set_ready_card(card_id: String) -> void:
	var choices := ready_card_choices()
	if choices.is_empty() or (card_id != "" and card_id not in choices):
		return
	pending_ready_card = card_id
	emit_state_changed()


func commit_pending_room_transition() -> void:
	GameSessionCombatFlow.commit_pending_room_transition(self)


func commit_post_combat_transition() -> void:
	GameSessionCombatFlow.commit_post_combat_transition(self)


func prepare_followup_wave() -> void:
	GameSessionCombatFlow.prepare_followup_wave(self)


func prepare_road_loot() -> void:
	GameSessionRunFlow.prepare_road_loot(self)


func take_road_loot(card_id: String) -> void:
	GameSessionRunFlow.take_road_loot(self, card_id)


func take_road_loot_talisman(talisman_id: String) -> void:
	GameSessionRunFlow.take_road_loot_talisman(self, talisman_id)


func can_reroll_road_loot() -> bool:
	return GameSessionRunFlow.can_reroll_road_loot(self)


func pin_road_loot(card_id: String) -> void:
	GameSessionRunFlow.pin_road_loot(self, card_id)


func reroll_road_loot() -> void:
	GameSessionRunFlow.reroll_road_loot(self)


func road_loot_upgrade() -> Dictionary:
	return GameSessionRunFlow.road_loot_upgrade(self)


func take_road_loot_upgrade() -> void:
	GameSessionRunFlow.take_road_loot_upgrade(self)


func skip_road_loot() -> void:
	GameSessionRunFlow.skip_road_loot(self)


func clear_pending_transition() -> void:
	GameSessionCombatFlow.clear_pending_transition(self)


func _begin_specific_combat(enemy: Dictionary, backdrop_path: String, narrator: String, stake: String) -> void:
	GameSessionCombatFlow.begin_enemy_combat(self, enemy, backdrop_path, narrator, stake)


func _flag_view() -> Dictionary:
	var merged := MetaSave.narrator_flags.duplicate(true)
	for k in state.flags.keys():
		merged[k] = state.flags[k]
	return merged


func distance_to_boss_label() -> String:
	return GameSessionRunFlow.distance_to_boss_label(self)
