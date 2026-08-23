class_name CombatAimArrow
extends Control
## Point a card at the enemy. Click the enemy to confirm. Click empty space to cancel.

var from_global: Vector2 = Vector2.ZERO
var enemy_rect: Rect2 = Rect2()
var on_confirm: Callable
var on_cancel: Callable
var hovering_enemy: bool = false
var active: bool = false
var armed: bool = false
var hint_label: Label
var dim: ColorRect


func _ready() -> void:
	_fill_parent()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 800
	z_as_relative = false
	set_process(true)
	set_process_input(false)


func begin_aim(from: Vector2, p_enemy_rect: Rect2, p_on_confirm: Callable, p_on_cancel: Callable) -> void:
	from_global = from
	enemy_rect = p_enemy_rect.grow(36.0)
	on_confirm = p_on_confirm
	on_cancel = p_on_cancel
	active = true
	armed = false
	_fill_parent()
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	move_to_front()
	if dim == null:
		dim = ColorRect.new()
		dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		dim.color = Color(0.04, 0.05, 0.08, 0.18)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dim)
		move_child(dim, 0)
	dim.visible = true
	if hint_label == null:
		hint_label = UiKit.label("Укажи врага стрелкой. ЛКМ — удар. ПКМ — отмена.", 14, UiKit.C_ACCENT, false)
		hint_label.position = Vector2(320, 24)
		hint_label.size = Vector2(640, 28)
		hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hint_label)
	hint_label.visible = true
	set_process_input(true)
	queue_redraw()


func stop_aim() -> void:
	active = false
	armed = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process_input(false)
	if hint_label != null:
		hint_label.visible = false
	if dim != null:
		dim.visible = false
	queue_redraw()


func _fill_parent() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if get_parent() is Control:
		size = (get_parent() as Control).size


func _process(_delta: float) -> void:
	if not active:
		return
	if not armed:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			armed = true
	var mouse_pos: Vector2 = get_global_mouse_position()
	hovering_enemy = enemy_rect.has_point(mouse_pos)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not active or not armed:
		return
	if not (event is InputEventMouseButton) or not event.pressed:
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel()
		get_viewport().set_input_as_handled()
		return
	if mouse_event.button_index == MOUSE_BUTTON_LEFT:
		if hovering_enemy:
			_confirm()
		else:
			_cancel()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if not active:
		return
	var origin: Vector2 = make_canvas_position_local(from_global)
	var tip: Vector2 = make_canvas_position_local(get_global_mouse_position())
	if hovering_enemy:
		tip = make_canvas_position_local(enemy_rect.get_center())
	var color := UiKit.C_ACCENT if hovering_enemy else UiKit.C_BAD
	draw_line(origin, tip, color, 5.0, true)
	var direction: Vector2 = tip - origin
	if direction.length() < 8.0:
		return
	var nose: Vector2 = direction.normalized()
	var left_wing: Vector2 = nose.rotated(2.5) * 18.0
	var right_wing: Vector2 = nose.rotated(-2.5) * 18.0
	draw_colored_polygon(PackedVector2Array([tip, tip - left_wing, tip - right_wing]), color)
	if hovering_enemy:
		draw_rect(Rect2(make_canvas_position_local(enemy_rect.position), enemy_rect.size), Color(color.r, color.g, color.b, 0.22), false, 3.0)


func _confirm() -> void:
	stop_aim()
	if on_confirm.is_valid():
		on_confirm.call()


func _cancel() -> void:
	stop_aim()
	if on_cancel.is_valid():
		on_cancel.call()
