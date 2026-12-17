class_name Humanoid
extends Node3D
## Procedurally modelled + animated human contestant (~1.75 m tall).
## Faces -Z (Godot forward). Feet rest at y = 0.
## Call set_motion() every physics frame to drive animation.

const SUIT_COLOR := Color(0.07, 0.38, 0.40)      # deep teal tracksuit
const STRIPE_COLOR := Color(0.96, 0.69, 0.16)    # amber stripes
const SHOE_COLOR := Color(0.93, 0.93, 0.90)

@export var player_number: int = 7
@export var skin_tone: Color = Color(0.86, 0.66, 0.52)
@export var hair_color: Color = Color(0.07, 0.05, 0.04)
@export var build_scale: float = 1.0

var hips: Node3D
var torso: Node3D
var head_pivot: Node3D
var thigh_l: Node3D
var thigh_r: Node3D
var shin_l: Node3D
var shin_r: Node3D
var foot_l: Node3D
var foot_r: Node3D
var upper_l: Node3D
var upper_r: Node3D
var fore_l: Node3D
var fore_r: Node3D

var _phase := 0.0
var _crouch := 0.0
var _blink_t := 2.0
var _eyelids: Array[MeshInstance3D] = []
var _t := 0.0
# animation inputs
var speed01 := 0.0       # 0 idle .. 1 walk .. 2 run (normalised to run speed)
var grounded := true
var vel_y := 0.0
var _was_grounded := true
var _land_timer := 0.0

static var _mat_cache := {}

static func _mat(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [c.to_html(), rough, metal]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_BACK
	_mat_cache[key] = m
	return m

static var _mesh_cache := {}

static func _cached(key: String, builder: Callable) -> ArrayMesh:
	if not _mesh_cache.has(key):
		_mesh_cache[key] = builder.call()
	return _mesh_cache[key]

func _ready() -> void:
	_build()

func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(m)
	return m

func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = pos
	parent.add_child(j)
	return j

func _build() -> void:
	scale = Vector3.ONE * build_scale
	var suit := _mat(SUIT_COLOR, 0.88)
	var stripe := _mat(STRIPE_COLOR, 0.7)
	var skin := _mat(skin_tone, 0.6)
	var shoe := _mat(SHOE_COLOR, 0.55)
	var sole := _mat(Color(0.12, 0.12, 0.13), 0.9)
	var hair := _mat(hair_color, 0.45)

	# ---------- Hips / pelvis ----------
	hips = _joint(self, Vector3(0, 0.97, 0))
	var pelvis_prof := [Vector3(0, 0.15, 0.10), Vector3(0.25, 0.185, 0.125), Vector3(0.7, 0.175, 0.125), Vector3(1, 0.13, 0.11)]
	_mi(hips, _cached("pelvis", func(): return MeshFactory.loft(pelvis_prof, 0.22, 16, Vector3(0, 0.08, 0))), suit)

	# ---------- Torso ----------
	torso = _joint(hips, Vector3(0, 0.08, 0))
	var torso_prof := [
		Vector3(0.0, 0.07, 0.06),   # neck base
		Vector3(0.08, 0.185, 0.10),  # shoulders
		Vector3(0.22, 0.205, 0.125),  # chest
		Vector3(0.45, 0.175, 0.115),
		Vector3(0.7, 0.155, 0.105), # waist
		Vector3(1.0, 0.165, 0.11)]
	_mi(torso, _cached("torso", func(): return MeshFactory.loft(torso_prof, 0.50, 18, Vector3(0, 0.50, 0))), suit)
	# zip-up jacket collar + amber chest stripe
	_mi(torso, _cached("collar", func(): return MeshFactory.loft([Vector3(0, 0.085, 0.075), Vector3(1, 0.095, 0.085)], 0.06, 14, Vector3(0, 0.55, 0))), suit)
	_mi(torso, _cached("zip", func(): return MeshFactory.loft([Vector3(0, 0.008, 0.004), Vector3(1, 0.008, 0.004)], 0.42, 6, Vector3(0, 0.46, -0.121))), stripe)
	# number patch front + back
	for side in [-1, 1]:
		var lbl := Label3D.new()
		lbl.text = str(player_number)
		lbl.font_size = 64
		lbl.pixel_size = 0.0016 if side == -1 else 0.0038
		lbl.modulate = Color(1, 1, 1)
		lbl.outline_size = 0
		lbl.no_depth_test = false
		lbl.double_sided = false
		lbl.position = Vector3(-0.07 if side == -1 else 0.0, 0.40 if side == -1 else 0.30, -0.128 if side == -1 else 0.122)
		if side == 1:
			lbl.rotation.y = PI
			lbl.position.y = 0.30
		torso.add_child(lbl)
	# back patch backing
	_mi(torso, _cached("patch", func(): return MeshFactory.rounded_slab(0.20, 0.03, 0.01, 12)), _mat(Color(0.05, 0.12, 0.13), 0.9), Vector3(0, 0.33, 0.118), Vector3(PI / 2, 0, 0))

	# ---------- Neck & head ----------
	_mi(torso, _cached("neck", func(): return MeshFactory.loft([Vector3(0, 0.048, 0.050), Vector3(1, 0.054, 0.056)], 0.10, 12, Vector3(0, 0.56, 0))), skin)
	head_pivot = _joint(torso, Vector3(0, 0.60, 0))
	_build_head(head_pivot, skin, hair)

	# ---------- Arms ----------
	for side in [-1, 1]:
		var sh := _joint(torso, Vector3(0.205 * side, 0.45, 0))
		var upper := sh
		_mi(sh, _cached("shoulder", func(): return MeshFactory.ellipsoid(0.058, 0.058, 0.058)), suit)
		var up_prof := [Vector3(0, 0.058, 0.058), Vector3(0.4, 0.056, 0.056), Vector3(1, 0.046, 0.046)]
		_mi(sh, _cached("uarm", func(): return MeshFactory.loft(up_prof, 0.29, 12)), suit)
		_mi(sh, _cached("uarm_stripe", func(): return MeshFactory.loft([Vector3(0, 0.012, 0.014), Vector3(1, 0.012, 0.014)], 0.28, 6, Vector3(0, -0.005, 0))), stripe, Vector3(0.057 * side, 0, 0))
		var el := _joint(sh, Vector3(0, -0.29, 0))
		var fore_prof := [Vector3(0, 0.046, 0.046), Vector3(0.5, 0.043, 0.043), Vector3(1, 0.034, 0.034)]
		_mi(el, _cached("farm", func(): return MeshFactory.loft(fore_prof, 0.26, 12)), suit)
		_mi(el, _cached("elbow", func(): return MeshFactory.ellipsoid(0.047, 0.047, 0.047)), suit)
		# hand
		var hand := _joint(el, Vector3(0, -0.28, 0))
		_mi(hand, _cached("hand", func(): return MeshFactory.ellipsoid(0.034, 0.065, 0.045, 8, 10, Vector3(0, -0.02, 0))), skin)
		_mi(hand, _cached("thumb", func(): return MeshFactory.ellipsoid(0.014, 0.035, 0.016, 6, 8)), skin, Vector3(-0.026 * side, -0.02, -0.02), Vector3(0, 0, 0.3 * side))
		if side == -1:
			upper_l = sh; fore_l = el
		else:
			upper_r = sh; fore_r = el

	# ---------- Legs ----------
	for side in [-1, 1]:
		var hp := _joint(hips, Vector3(0.10 * side, 0.0, 0))
		var th_prof := [Vector3(0, 0.105, 0.105), Vector3(0.35, 0.098, 0.098), Vector3(1, 0.066, 0.066)]
		_mi(hp, _cached("thigh", func(): return MeshFactory.loft(th_prof, 0.46, 14)), suit)
		_mi(hp, _cached("thigh_stripe", func(): return MeshFactory.loft([Vector3(0, 0.012, 0.016), Vector3(1, 0.012, 0.016)], 0.44, 6, Vector3(0, -0.01, 0))), stripe, Vector3(0.098 * side, 0, 0))
		var kn := _joint(hp, Vector3(0, -0.46, 0))
		_mi(kn, _cached("knee", func(): return MeshFactory.ellipsoid(0.066, 0.066, 0.066)), suit)
		var sh_prof := [Vector3(0, 0.066, 0.066), Vector3(0.3, 0.068, 0.068), Vector3(1, 0.048, 0.048)]
		_mi(kn, _cached("shin", func(): return MeshFactory.loft(sh_prof, 0.44, 14)), suit)
		_mi(kn, _cached("shin_stripe", func(): return MeshFactory.loft([Vector3(0, 0.012, 0.016), Vector3(1, 0.012, 0.016)], 0.42, 6, Vector3(0, -0.01, 0))), stripe, Vector3(0.066 * side, 0, 0))
		var ank := _joint(kn, Vector3(0, -0.44, 0))
		_mi(ank, _cached("shoe", func(): return MeshFactory.ellipsoid(0.055, 0.045, 0.125, 9, 12, Vector3(0, -0.025, -0.05))), shoe)
		_mi(ank, _cached("sole", func(): return MeshFactory.rounded_slab(0.115, 0.022, 0.285, 14, Vector3(0, -0.055, -0.045))), sole)
		if side == -1:
			thigh_l = hp; shin_l = kn; foot_l = ank
		else:
			thigh_r = hp; shin_r = kn; foot_r = ank
	_apply_pose(0.0)

func _build_head(parent: Node3D, skin: Material, hair: Material) -> void:
	_mi(parent, _cached("head", func(): return MeshFactory.ellipsoid(0.092, 0.118, 0.105, 14, 20, Vector3(0, 0.10, 0))), skin)
	# jaw/chin softening
	_mi(parent, _cached("jaw", func(): return MeshFactory.ellipsoid(0.07, 0.06, 0.08, 8, 12)), skin, Vector3(0, 0.03, -0.018))
	# ears
	for s in [-1, 1]:
		_mi(parent, _cached("ear", func(): return MeshFactory.ellipsoid(0.014, 0.032, 0.022, 6, 8)), skin, Vector3(0.091 * s, 0.10, 0.0))
	# nose
	_mi(parent, _cached("nose", func(): return MeshFactory.ellipsoid(0.014, 0.026, 0.022, 6, 8)), skin, Vector3(0, 0.085, -0.103), Vector3(0.35, 0, 0))
	# eyes
	var eye_white := _mat(Color(0.95, 0.95, 0.93), 0.2)
	var iris := _mat(Color(0.10, 0.06, 0.04), 0.15)
	var brow := _mat(hair_color, 0.6)
	var lid := skin
	for s in [-1, 1]:
		var ex: float = 0.036 * s
		_mi(parent, _cached("eye", func(): return MeshFactory.ellipsoid(0.017, 0.012, 0.010, 8, 10)), eye_white, Vector3(ex, 0.115, -0.094))
		_mi(parent, _cached("iris", func(): return MeshFactory.ellipsoid(0.0085, 0.0085, 0.004, 6, 8)), iris, Vector3(ex, 0.115, -0.1035))
		_mi(parent, _cached("brow", func(): return MeshFactory.ellipsoid(0.024, 0.006, 0.008, 6, 8)), brow, Vector3(ex, 0.142, -0.092), Vector3(0, 0, 0.12 * s))
		var l := _mi(parent, _cached("lid", func(): return MeshFactory.ellipsoid(0.019, 0.013, 0.012, 6, 8)), lid, Vector3(ex, 0.126, -0.094))
		l.scale = Vector3(1, 0.01, 1)
		_eyelids.append(l)
	# mouth
	_mi(parent, _cached("mouth", func(): return MeshFactory.ellipsoid(0.026, 0.004, 0.006, 6, 8)), _mat(Color(0.45, 0.18, 0.18), 0.5), Vector3(0, 0.040, -0.093))
	# hair cap + fringe
	var hair_cap := _cached("hair", func(): return MeshFactory.ellipsoid(0.098, 0.12, 0.110, 12, 18, Vector3(0, 0.113, 0.012)))
	_mi(parent, hair_cap, hair, Vector3(0, 0.014, 0.0))
	_mi(parent, _cached("fringe", func(): return MeshFactory.ellipsoid(0.085, 0.03, 0.05, 8, 12)), hair, Vector3(0, 0.195, -0.055), Vector3(-0.35, 0, 0))

## Drive the animation. speed_ratio: 0 idle, 0.5 walk, 1 run (relative).
func set_motion(horizontal_speed: float, on_floor: bool, vertical_velocity: float, delta: float) -> void:
	speed01 = horizontal_speed
	grounded = on_floor
	vel_y = vertical_velocity
	_t += delta
	if on_floor and not _was_grounded:
		_land_timer = 0.22
	_was_grounded = on_floor
	_land_timer = maxf(0.0, _land_timer - delta)
	# cadence scales with speed
	if on_floor and horizontal_speed > 0.15:
		_phase += delta * lerpf(5.5, 13.0, clampf((horizontal_speed - 2.2) / 4.2, 0.0, 1.0))
	_apply_pose(delta)
	_update_blink(delta)

func _update_blink(delta: float) -> void:
	_blink_t -= delta
	var closed := 0.0
	if _blink_t < 0.0:
		var k := -_blink_t / 0.14
		closed = sin(clampf(k, 0.0, 1.0) * PI)
		if k >= 1.0:
			_blink_t = randf_range(2.0, 5.0)
	for l in _eyelids:
		l.scale.y = lerpf(0.01, 1.0, closed)

func _apply_pose(delta: float) -> void:
	var run_k := clampf((speed01 - 2.2) / 4.2, 0.0, 1.0)   # 0 = walk .. 1 = full sprint
	var move_k := clampf(speed01 / 2.5, 0.0, 1.0)      # 0 idle .. 1 jogging
	var w := 1.0 - exp(-18.0 * delta) if delta > 0.0 else 1.0

	var thigh_amp := lerpf(0.42, 1.0, run_k) * move_k
	var knee_amp := lerpf(0.35, 1.4, run_k) * move_k
	var arm_amp := lerpf(0.38, 1.1, run_k) * move_k
	var elbow_base := lerpf(0.12, 1.45, run_k) * move_k + 0.1

	var tl := 0.0; var tr := 0.0; var kl := 0.0; var kr := 0.0
	var al := 0.0; var ar := 0.0; var el := elbow_base; var er := elbow_base
	var lean := lerpf(0.0, 0.32, run_k) * move_k
	var bob := 0.0
	var breathe := sin(_t * 1.8) * 0.012
	var arm_out := 0.05
	var crouch := 0.0

	if grounded:
		tl = sin(_phase) * thigh_amp
		tr = sin(_phase + PI) * thigh_amp
		kl = -(maxf(0.0, cos(_phase - 0.2)) * knee_amp + 0.05 * move_k)
		kr = -(maxf(0.0, cos(_phase + PI - 0.2)) * knee_amp + 0.05 * move_k)
		al = sin(_phase + PI) * arm_amp
		ar = sin(_phase) * arm_amp
		bob = -absf(sin(_phase)) * lerpf(0.02, 0.07, run_k) * move_k
		if _land_timer > 0.0:
			var lk := _land_timer / 0.22
			crouch = sin(lk * PI) * 0.5
			lean += 0.15 * lk
	else:
		if vel_y > 0.0:   # rising: one knee up, arms swing up
			tl = 0.9; kl = -1.2
			tr = -0.25; kr = -0.5
			al = -1.9; ar = 0.9; el = 0.5; er = 0.6
			arm_out = 0.35
		else:             # falling: legs reaching, arms out
			tl = 0.35; kl = -0.35
			tr = -0.1; kr = -0.2
			al = -0.9; ar = -0.9; el = 0.3; er = 0.3
			arm_out = 0.7
		lean = 0.08

	hips.position.y = 0.97 + bob - crouch * 0.20
	torso.rotation.x = lerpf(torso.rotation.x, -lean - crouch * 0.4, w)
	torso.scale.y = lerpf(torso.scale.y, 1.0 + breathe, w)
	head_pivot.rotation.x = lerpf(head_pivot.rotation.x, lean * 0.7 + crouch * 0.2, w)
	head_pivot.rotation.z = lerpf(head_pivot.rotation.z, sin(_phase) * 0.04 * move_k, w)
	thigh_l.rotation.x = lerpf(thigh_l.rotation.x, tl + crouch * 1.0, w)
	thigh_r.rotation.x = lerpf(thigh_r.rotation.x, tr + crouch * 1.0, w)
	shin_l.rotation.x = lerpf(shin_l.rotation.x, kl - crouch * 1.1, w)
	shin_r.rotation.x = lerpf(shin_r.rotation.x, kr - crouch * 1.1, w)
	foot_l.rotation.x = lerpf(foot_l.rotation.x, -(tl + kl) * 0.5 + 0.0, w)
	foot_r.rotation.x = lerpf(foot_r.rotation.x, -(tr + kr) * 0.5 + 0.0, w)
	upper_l.rotation.x = lerpf(upper_l.rotation.x, al, w)
	upper_r.rotation.x = lerpf(upper_r.rotation.x, ar, w)
	upper_l.rotation.z = lerpf(upper_l.rotation.z, arm_out, w)
	upper_r.rotation.z = lerpf(upper_r.rotation.z, -arm_out, w)
	fore_l.rotation.x = lerpf(fore_l.rotation.x, el, w)
	fore_r.rotation.x = lerpf(fore_r.rotation.x, er, w)
