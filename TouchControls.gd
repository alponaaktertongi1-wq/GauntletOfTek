class_name TouchControls
extends Control
## Mobile HUD: floating-style joystick (left), Jump + Run buttons (right),
## drag-to-look on the free right-hand area. Also works with mouse/keyboard on desktop.

signal jump_pressed
signal look_dragged(delta: Vector2)

var move_vector := Vector2.ZERO      # x: right, y: down (screen space; up = forward = -y)
var run_held := false
var run_toggle := false

const JOY_RADIUS := 130.0
const KNOB_RADIUS := 56.0

var _joy_id := -1
var _joy_center := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _look_id := -1
var _jump_id := -1
var _run_id := -1
var _joy_home := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	_joy_home = Vector2(220, size.y - 220)
	if _joy_id == -1:
		_joy_center = _joy_home
		_joy_pos = _joy_home
	queue_redraw()

func _jump_rect() -> Rect2:
	return Rect2(Vector2(size.x - 230, size.y - 250) - Vector2(80, 80), Vector2(160, 160))

func _run_rect() -> Rect2:
	return Rect2(Vector2(size.x - 420, size.y - 170) - Vector2(65, 65), Vector2(130, 130))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_on_press(t.index, t.position)
		else:
			_on_release(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		_on_drag(d.index, d.position, d.relative)

func _on_press(idx: int, pos: Vector2) -> void:
	if _jump_rect().has_point(pos) and _jump_id == -1:
		_jump_id = idx
		jump_pressed.emit()
	elif _run_rect().has_point(pos) and _run_id == -1:
		_run_id = idx
		run_toggle = not run_toggle
	elif pos.x < size.x * 0.45 and _joy_id == -1:
		_joy_id = idx
		_joy_center = pos
		_joy_pos = pos
		_update_move()
	elif _look_id == -1:
		_look_id = idx
	queue_redraw()

func _on_release(idx: int) -> void:
	if idx == _joy_id:
		_joy_id = -1
		move_vector = Vector2.ZERO
		_joy_center = _joy_home
		_joy_pos = _joy_home
	elif idx == _look_id:
		_look_id = -1
	elif idx == _jump_id:
		_jump_id = -1
	elif idx == _run_id:
		_run_id = -1
	queue_redraw()

func _on_drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	if idx == _joy_id:
		_joy_pos = pos
		_update_move()
	elif idx == _look_id:
		look_dragged.emit(rel)
	queue_redraw()

func _update_move() -> void:
	var off := _joy_pos - _joy_center
	if off.length() > JOY_RADIUS:
		off = off.normalized() * JOY_RADIUS
		_joy_pos = _joy_center + off
	var v := off / JOY_RADIUS
	if v.length() < 0.12:
		v = Vector2.ZERO
	move_vector = v

## Combined input (touch joystick or keyboard) — called by the player each frame.
func get_move() -> Vector2:
	var kb := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if kb.length() > 0.0:
		return kb
	return move_vector

func is_running() -> bool:
	return run_toggle or Input.is_action_pressed("run")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		jump_pressed.emit()

func _draw() -> void:
	var accent := Color(0.96, 0.69, 0.16)
	# joystick base + knob
	draw_circle(_joy_center, JOY_RADIUS, Color(0, 0, 0, 0.22))
	draw_arc(_joy_center, JOY_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.45), 3.0, true)
	draw_circle(_joy_pos, KNOB_RADIUS, Color(1, 1, 1, 0.38))
	draw_arc(_joy_pos, KNOB_RADIUS, 0, TAU, 32, Color(1, 1, 1, 0.8), 3.0, true)
	# jump
	var jr := _jump_rect()
	var jc := jr.get_center()
	draw_circle(jc, 80, Color(accent.r, accent.g, accent.b, 0.55 if _jump_id == -1 else 0.85))
	draw_arc(jc, 80, 0, TAU, 48, Color(1, 1, 1, 0.8), 3.0, true)
	var f := ThemeDB.fallback_font
	draw_string(f, jc + Vector2(-34, 10), "JUMP", HORIZONTAL_ALIGNMENT_CENTER, 68, 26, Color(0.1, 0.1, 0.1))
	# run toggle
	var rr := _run_rect()
	var rc := rr.get_center()
	var on := run_toggle
	draw_circle(rc, 65, Color(0.07, 0.38, 0.40, 0.85) if on else Color(0, 0, 0, 0.35))
	draw_arc(rc, 65, 0, TAU, 40, Color(1, 1, 1, 0.8), 3.0, true)
	draw_string(f, rc + Vector2(-28, 10), "RUN", HORIZONTAL_ALIGNMENT_CENTER, 56, 24, Color(1, 1, 1))

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("run") or Input.is_action_just_released("run"):
		queue_redraw()
