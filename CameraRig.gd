class_name CameraRig
extends Node3D
## Third-person orbit camera: yaw/pitch, smooth follow, collision-aware spring arm,
## speed-based FOV kick. Attach as a sibling of the target, set `target`.

@export var target: Node3D
@export var distance := 4.0
@export var height := 1.55
@export var min_pitch := deg_to_rad(-55.0)
@export var max_pitch := deg_to_rad(30.0)
@export var look_sensitivity := 0.0042
@export var follow_lag := 14.0
@export var base_fov := 68.0
@export var run_fov := 78.0

var yaw := 0.0
var pitch := deg_to_rad(-12.0)
var _focus := Vector3.ZERO
var _cur_dist := 4.0
var _fov := 68.0
var spring: SpringArm3D
var cam: Camera3D
var _speed_for_fov := 0.0

func _ready() -> void:
	spring = SpringArm3D.new()
	spring.spring_length = distance
	spring.margin = 0.3
	spring.shape = SphereShape3D.new()
	(spring.shape as SphereShape3D).radius = 0.25
	add_child(spring)
	cam = Camera3D.new()
	cam.fov = base_fov
	cam.near = 0.1
	cam.far = 400.0
	cam.current = true
	spring.add_child(cam)
	_cur_dist = distance
	if target:
		_focus = target.global_position + Vector3(0, height, 0)
		global_position = _focus

func add_look(rel: Vector2) -> void:
	yaw -= rel.x * look_sensitivity
	pitch = clampf(pitch - rel.y * look_sensitivity, min_pitch, max_pitch)

func set_speed(s: float) -> void:
	_speed_for_fov = s

func _process(delta: float) -> void:
	if target == null:
		return
	var want := target.global_position + Vector3(0, height, 0)
	_focus = _focus.lerp(want, 1.0 - exp(-follow_lag * delta))
	global_position = _focus
	rotation = Vector3(pitch, yaw, 0)
	spring.add_excluded_object(target.get_rid()) if target is CollisionObject3D else null
	var k := clampf((_speed_for_fov - 3.0) / 4.0, 0.0, 1.0)
	_fov = lerpf(_fov, lerpf(base_fov, run_fov, k), 1.0 - exp(-5.0 * delta))
	cam.fov = _fov

## Yaw-only basis, used to make movement camera-relative.
func flat_basis() -> Basis:
	return Basis(Vector3.UP, yaw)
