class_name CombatScreenBuilder
extends RefCounted


static func build_overlay(host: Control, session: GameSession, on_play_card: Callable, on_end_turn: Callable, on_aim_card: Callable, on_toggle_quiet_bell: Callable, quiet_bell_picking: bool) -> void:
	for child in host.get_children():
		host.remove_child(child)
		child.queue_free()
	if session == null or session.combat == null:
		return
	var bell_ready := session.state.quiet_bell_available()
	var discarding := bell_ready and quiet_bell_picking

	add_tray(host)

	var note := BattleUi.panel("steel", 11, 8)
	note.position = Vector2(1038, 572)
	note.size = Vector2(224, 58)
	note.mouse_filter = Control.MOUSE_FILTER_PASS
	note.tooltip_text = session.last_resolve_text
	host.add_child(note)
	var caption := BattleUi.text("", 13, BattleUi.CREAM)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.max_lines_visible = 2
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_child(caption)
	var show_preview := func(card_id: String) -> void:
		if not is_instance_valid(caption) or not is_instance_valid(note):
			return
		var text: String
		if discarding:
			text = _preview_bell_discard(session.state, card_id)
		else:
			text = _turn_forecast(session) if card_id == "" else _preview(session, card_id)
		caption.text = text
		note.visible = not text.is_empty()
	show_preview.call("")

	var hand_area := Control.new()
	hand_area.position = Vector2(134, 564)
	hand_area.size = Vector2(890, 140)
	hand_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(hand_area)
	var on_discard := session.use_quiet_bell if discarding else Callable()
	HandFanBuilder.build(hand_area, session, on_play_card, on_aim_card, show_preview, on_discard)

	var end_turn := BattleUi.button("Конец хода", true)
	end_turn.position = Vector2(1038, 644)
	end_turn.size = Vector2(224, 51)
	end_turn.pressed.connect(on_end_turn)
	host.add_child(end_turn)
	if bell_ready:
		var bell := BattleUi.button("Отменить сброс" if discarding else "Бубенчик · +1 лапа")
		bell.position = Vector2(1038, 506)
		bell.size = Vector2(224, 40)
		bell.tooltip_text = "Сбросить карту из руки и вернуть одну лапу."
		bell.pressed.connect(on_toggle_quiet_bell)
		host.add_child(bell)
	if session.combat.can_inspect_weak_point():
		var cost := CombatState.INSPECTION_COST
		var inspect := BattleUi.button("Присмотреться · %d Чутьё" % cost)
		inspect.position = Vector2(724, 202)
		inspect.size = Vector2(244, 40)
		inspect.disabled = session.state.focus < cost
		inspect.add_theme_stylebox_override("disabled", BattleUi.frame("spent"))
		inspect.tooltip_text = "Чутьё в запасе: %d" % session.state.focus
		if RunRoleLogic.can_draw_on_reveal(session.state):
			inspect.tooltip_text += "\nСледопыт · добор 1 карты"
		inspect.pressed.connect(session.inspect_weak_point)
		host.add_child(inspect)


static func add_tray(host: Control) -> void:
	var tray := NinePatchRect.new()
	tray.texture = preload("res://assets/ui/px/ornate_tray.png")
	tray.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tray.patch_margin_top = 4
	tray.patch_margin_bottom = 2
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.position = Vector2(0, 554)
	var viewport := host.get_viewport_rect().size
	tray.size = Vector2(maxf(1280.0, viewport.x), maxf(166.0, viewport.y - tray.position.y))
	host.add_child(tray)


static func _preview_bell_discard(state: RunState, card_id: String) -> String:
	if card_id.is_empty() or not state.can_discard_card(card_id):
		return "Выбери карту для сброса\nВернётся 1 лапа"
	var card_name := str(ContentDB.get_card(card_id).get("name", card_id))
	return "%s в сброс\nЛапы %d → %d" % [card_name, state.action_points, state.action_points + 1]


static func _turn_forecast(session: GameSession) -> String:
	if session.combat.bell_attack_silenced():
		return "Набат сорван\nУрон 0"
	if session.combat.bell_is_winding_up():
		var line := "\nЦель для «Когтей» — верёвка" if session.combat.can_cut_bell_rope() else ""
		return "Следующий набат %d%s" % [session.combat.prepared_attack_damage(), line]
	if session.combat.dragon_is_winding_up():
		var line := "\n«Когти» заклинят ось" if session.combat.can_target_weak_point() else ""
		return "Следующее дыхание %d%s" % [session.combat.prepared_attack_damage(), line]
	if session.combat.has_interruptible_preparation():
		var hint := "Прыжок собьёт замах" if session.combat.preparation_charge() > 0 else "Замах сбит"
		return "Следующий удар %d\n%s" % [session.combat.prepared_attack_damage(), hint]
	if not _is_attack(session.combat):
		if session.state.has_combat_flag(RunRoleLogic.FREE_CLAWS):
			return "Щитоносец\nСледующие «Когти» за 0 лап"
		if session.state.has_combat_flag(RunState.COUNTER_READY):
			return "Контрудар готов\nСледующие «Когти» +%d" % RunState.COUNTER_DAMAGE
		return session.last_resolve_text.get_slice("\n", 0)
	var loss := maxi(0, session.combat.potential_damage() - session.state.block)
	if loss == 0:
		return "До конца хода\nЩит выдержит" if session.combat.intent_revealed else "До конца хода\nЩит должен выдержать"
	var prefix := "" if session.combat.intent_revealed else "≈"
	return "После хода\nПотеря %s%d бодрости" % [prefix, loss]


static func _preview(session: GameSession, card_id: String) -> String:
	var state := session.state
	var combat := session.combat
	if combat == null:
		return ""
	var card := ContentDB.get_card(card_id)
	var title := str(card.get("name", card_id))
	if not state.can_play_card(card_id):
		var reason := "Уже сыграно в этом ходу" if card_id == state.hero_card_id and state.has_turn_flag("weapon_used") else "Не хватает лап"
		return "%s · %s" % [title, reason]
	var parts := PackedStringArray()
	var forecast := ""
	var hits := state.card_hits(card_id)
	var damage := maxi(0, state.card_damage(card_id) * hits - combat.enemy_armor)
	if damage > 0:
		parts.append("Враг ♥ %d → %d" % [combat.enemy_hp, maxi(0, combat.enemy_hp - damage)])
	if hits == 2:
		forecast = "Кольцо контрудара · два удара"
	var spur_bonus := state.silver_spur_bonus(card_id)
	if spur_bonus > 0:
		forecast = "Серебряная шпора · урон %+d" % spur_bonus
	var block := int(card.get("block", 0))
	if block > 0:
		parts.append("Блок %d → %d" % [state.block, state.block + block])
		var carried := int(card.get(RunState.BLOCK_ON_PREPARE, 0))
		if carried > 0 and combat.is_preparing():
			forecast = "На следующий ход · %d блока" % mini(state.block + block, carried)
		if CombatScreenBuilder._is_attack(combat) and damage < combat.enemy_hp:
			var old_loss := maxi(0, combat.potential_damage() - state.block)
			var new_loss := maxi(0, old_loss - block)
			var approx := "" if combat.intent_revealed else "≈"
			forecast = "Потеря ♥ %s%d → %s%d" % [approx, old_loss, approx, new_loss]
			if combat.potential_damage() > 0 and new_loss == 0:
				var padded := bool(card.get("counter_guard", false))
				if state.can_charge_counter_ring():
					forecast = "Кольцо · «Когти» ×2 на след. ходу"
				elif RunRoleLogic.can_reward_full_block(state):
					forecast = "«Когти» 0 лап · +%d урона" % RunState.COUNTER_DAMAGE if padded else "Полный блок · «Когти» за 0 лап"
				elif padded:
					forecast = "Полный блок · «Когти» +%d" % RunState.COUNTER_DAMAGE
	var removed := combat.charge_removed_by(card_id)
	if removed > 0 and damage < combat.enemy_hp:
		var next_attack := combat.prepared_attack_damage()
		forecast = "Следующий удар %d → %d" % [next_attack, next_attack - removed]
	elif card_id == "moon_leap" and damage < combat.enemy_hp and state.can_prime_silver_spur():
		forecast = "Шпора · «Выпад» %+d на след. ходу" % RunState.SILVER_SPUR_DAMAGE
	if card_id == CombatState.WEAK_POINT_CARD and combat.can_target_weak_point():
		forecast = combat.weak_point_forecast()
	if parts.is_empty():
		parts.append(EffectResolver.preview_line(card, true, 0, false))
	var effects := "  ·  ".join(parts)
	return effects if forecast == "" else effects + "\n" + forecast


static func _is_attack(combat: CombatState) -> bool:
	return str(combat.current_intent.get("kind", "")) == "attack" and not combat.bell_attack_silenced()
