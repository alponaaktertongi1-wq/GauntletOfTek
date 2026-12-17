class_name Player
extends CharacterBody3D
## Third-person player: camera-relative movement, walk/run, jump with coyote time
## and input buffering, smooth turning. Drives the Humanoid animation.

const WALK_SPEED := 2.6
const RUN_SPEED := 6.4
const ACCEL := 22.0
const AIR_ACCEL := 7.0
const JUMP_VELOCITY := 6.2
const GRAVITY := 18.0
const COYOTE := 0.12
const JUMP_BUFFER := 0.14

@export var camera_rig: CameraRig
@export var controls: TouchControls
@export var player_number := 456

var model: Humanoid
var _coyote_t := 0.0
var _jump_buf := 0.0
var h_speed := 0.0

func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.75
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 0.875
	add_child(col)
	model = Humanoid.new()
	model.player_number = player_number
	add_child(model)
	floor_snap_length = 0.3
	if controls:
		controls.jump_pressed.connect(func(): _jump_buf = JUMP_BUFFER)
		controls.look_dragged.connect(func(r): camera_rig.add_look(r))

func _unhandled_input(event: InputEvent) -> void:
	# desktop mouse-look for editor testing (right mouse button drag)
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and camera_rig:
		camera_rig.add_look(event.relative)

func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	var running := false
	if controls:
		input = controls.get_move()
		running = controls.is_running()
	var basis := camera_rig.flat_basis() if camera_rig else Basis.IDENTITY
	var dir := (basis * Vector3(input.x, 0, input.y))
	dir.y = 0
	var mag := clampf(input.length(), 0.0, 1.0)
	if dir.length() > 0.001:
		dir = dir.normalized()
	var top := RUN_SPEED if running else WALK_SPEED
	# analog: gentle joystick push = slow walk
	var target_speed := top * (mag if mag < 0.98 else 1.0)
	if not running:
		target_speed = WALK_SPEED * mag
	var target_vel := dir * target_speed
	var a := ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, target_vel.x, a * delta)
	velocity.z = move_toward(velocity.z, target_vel.z, a * delta)

	if is_on_floor():
		_coyote_t = COYOTE
	else:
		_coyote_t -= delta
		velocity.y -= GRAVITY * delta
	_jump_buf -= delta
	if _jump_buf > 0.0 and _coyote_t > 0.0:
		velocity.y = JUMP_VELOCITY
		_jump_buf = 0.0
		_coyote_t = 0.0
	move_and_slide()

	h_speed = Vector2(velocity.x, velocity.z).length()
	if h_speed > 0.4:
		var want_yaw := atan2(-velocity.x, -velocity.z)
		model.rotation.y = lerp_angle(model.rotation.y, want_yaw, 1.0 - exp(-12.0 * delta))
	model.set_motion(h_speed, is_on_floor(), velocity.y, delta)
	if camera_rig:
		camera_rig.set_speed(h_speed)
