class_name GameSession
extends RefCounted
## Session flow for MVP build: weapon -> profession -> rooms -> combat with intents.

signal state_changed

var state: RunState
var combat: CombatState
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
var pending_transition_backdrop_path: String = ""
var pending_transition_title: String = ""
var pending_transition_subtitle: String = ""
var loot_offer: Array[String] = []
var extra_wave_pending: bool = false
var loot_after_combat: bool = true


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


func play_offer_now(card_id: String) -> void:
	GameSessionRunFlow.play_offer_now(self, card_id)


func play_from_hand(card_id: String) -> void:
	GameSessionCombatFlow.play_from_hand(self, card_id)


func use_inventory_item(index: int) -> void:
	GameSessionCombatFlow.use_inventory_item(self, index)


func move_inventory_item(index: int, delta: int) -> void:
	if state == null or ui_mode != "approach":
		return
	state.move_inventory_item(index, delta)
	emit_state_changed()


func end_player_turn() -> void:
	GameSessionCombatFlow.end_player_turn(self)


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


func _finish_crash() -> void:
	GameSessionRunFlow.finish_crash(self)


func _finish_aborted(need: int) -> void:
	GameSessionRunFlow.finish_aborted(self, need)


func _finish_run() -> void:
	GameSessionRunFlow.finish_run(self)


func prepare_path_combat_transition(kind: String) -> void:
	GameSessionCombatFlow.prepare_path_combat_transition(self, kind)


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
