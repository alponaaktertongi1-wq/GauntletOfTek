extends Node3D
## Stage 1 sandbox arena: ground, perimeter walls, trees, jump obstacles,
## lighting, sky, HUD. Everything is generated in code (no external assets needed).

var player: Player
var rig: CameraRig
var controls: TouchControls
var fps_label: Label

func _ready() -> void:
	_build_environment()
	_build_world()
	_build_player_and_ui()

func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.32, 0.52, 0.85)
	sm.sky_horizon_color = Color(0.86, 0.80, 0.70)
	sm.ground_horizon_color = Color(0.86, 0.80, 0.70)
	sm.ground_bottom_color = Color(0.55, 0.50, 0.42)
	sm.sun_angle_max = 25.0
	sky.sky_material = sm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.82, 0.78, 0.70)
	env.fog_density = 0.006
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.2
	add_child(sun)

func _ground_material() -> StandardMaterial3D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.04
	n.fractal_octaves = 4
	var img := n.get_image(512, 512)
	var out := Image.create(512, 512, false, Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var v := img.get_pixel(x, y).r
			var grain := randf() * 0.07
			var c := Color(0.80, 0.69, 0.50).lerp(Color(0.66, 0.54, 0.38), v) * (0.93 + grain)
			out.set_pixel(x, y, c)
	out.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(out)
	m.uv1_scale = Vector3(30, 30, 1)
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func _static_box(size: Vector3, pos: Vector3, mat: Material, rot_y := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	add_child(body)
	return body

func _build_world() -> void:
	# --- ground ---
	var ground := StaticBody3D.new()
	var gm := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(160, 160)
	gm.mesh = plane
	gm.material_override = _ground_material()
	ground.add_child(gm)
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(160, 2, 160)
	gs.shape = gb
	gs.position.y = -1.0
	ground.add_child(gs)
	add_child(ground)

	# --- perimeter walls (pastel concrete with trim) ---
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.80, 0.74, 0.68)
	wall_mat.roughness = 0.92
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.58, 0.32, 0.30)
	trim_mat.roughness = 0.8
	var R := 60.0
	_static_box(Vector3(R * 2 + 2, 9, 1.5), Vector3(0, 4.5, -R), wall_mat)
	_static_box(Vector3(R * 2 + 2, 9, 1.5), Vector3(0, 4.5, R), wall_mat)
	_static_box(Vector3(1.5, 9, R * 2 + 2), Vector3(-R, 4.5, 0), wall_mat)
	_static_box(Vector3(1.5, 9, R * 2 + 2), Vector3(R, 4.5, 0), wall_mat)
	_static_box(Vector3(R * 2 + 2, 0.5, 1.8), Vector3(0, 9.2, -R), trim_mat)
	_static_box(Vector3(R * 2 + 2, 0.5, 1.8), Vector3(0, 9.2, R), trim_mat)
	_static_box(Vector3(1.8, 0.5, R * 2 + 2), Vector3(-R, 9.2, 0), trim_mat)
	_static_box(Vector3(1.8, 0.5, R * 2 + 2), Vector3(R, 9.2, 0), trim_mat)

	# --- jump course: steps, platform, low walls ---
	var step_mat := StandardMaterial3D.new()
	step_mat.albedo_color = Color(0.55, 0.60, 0.62)
	step_mat.roughness = 0.85
	for i in 4:
		_static_box(Vector3(3, 0.35 * (i + 1), 2), Vector3(10, 0.175 * (i + 1), -6 - i * 2.0), step_mat)
	_static_box(Vector3(6, 1.2, 6), Vector3(10, 0.6, -18), step_mat)
	_static_box(Vector3(6, 0.6, 0.6), Vector3(-8, 0.3, -10), step_mat)
	_static_box(Vector3(6, 1.0, 0.6), Vector3(-8, 0.5, -14), step_mat)
	_static_box(Vector3(1.2, 1.2, 1.2), Vector3(-4, 0.6, -6), step_mat, 0.5)

	# --- painted ground markings (start line) ---
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.95, 0.92, 0.85)
	line_mat.roughness = 1.0
	var line := MeshInstance3D.new()
	var lp := PlaneMesh.new()
	lp.size = Vector2(16, 0.4)
	line.mesh = lp
	line.material_override = line_mat
	line.position = Vector3(0, 0.01, 6)
	add_child(line)

	# --- trees ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	var trunk_mesh := MeshFactory.loft([Vector3(0, 0.14, 0.14), Vector3(0.3, 0.2, 0.2), Vector3(1, 0.3, 0.3)], 4.0, 8)
	var leaf_mesh := MeshFactory.ellipsoid(2.0, 1.7, 2.0, 7, 10)
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.32, 0.22, 0.14)
	trunk_mat.roughness = 1.0
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.20, 0.38, 0.18)
	leaf_mat.roughness = 0.95
	for i in 26:
		var ang := rng.randf() * TAU
		var rad := rng.randf_range(34.0, 55.0)
		var p := Vector3(cos(ang) * rad, 0, sin(ang) * rad)
		var s := rng.randf_range(0.85, 1.5)
		var tr := Node3D.new()
		tr.position = p
		tr.scale = Vector3.ONE * s
		var t := MeshInstance3D.new(); t.mesh = trunk_mesh; t.material_override = trunk_mat; t.position.y = 4.0
		tr.add_child(t)
		for j in 3:
			var l := MeshInstance3D.new(); l.mesh = leaf_mesh; l.material_override = leaf_mat
			l.position = Vector3(rng.randf_range(-0.5, 0.5), 4.2 + j * 1.0, rng.randf_range(-0.5, 0.5))
			l.scale = Vector3.ONE * (1.0 - j * 0.22)
			tr.add_child(l)
		# trunk collision
		var tb := StaticBody3D.new()
		var tc := CollisionShape3D.new()
		var cyl := CylinderShape3D.new(); cyl.radius = 0.3; cyl.height = 4.0
		tc.shape = cyl; tc.position.y = 2.0
		tb.add_child(tc); tr.add_child(tb)
		add_child(tr)

	# --- rocks ---
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.45, 0.43, 0.40)
	rock_mat.roughness = 1.0
	for i in 18:
		var rm := MeshFactory.ellipsoid(rng.randf_range(0.5, 1.2), rng.randf_range(0.35, 0.8), rng.randf_range(0.5, 1.1), 6, 9)
		var r := MeshInstance3D.new()
		r.mesh = rm; r.material_override = rock_mat
		var a := rng.randf() * TAU
		var d := rng.randf_range(14.0, 50.0)
		r.position = Vector3(cos(a) * d, 0.1, sin(a) * d)
		r.rotation.y = rng.randf() * TAU
		add_child(r)

func _build_player_and_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	controls = TouchControls.new()
	layer.add_child(controls)

	rig = CameraRig.new()
	player = Player.new()
	player.position = Vector3(0, 0.05, 12)
	player.camera_rig = rig
	player.controls = controls
	add_child(player)
	rig.target = player
	rig.yaw = 0.0
	add_child(rig)

	fps_label = Label.new()
	fps_label.position = Vector2(20, 14)
	fps_label.add_theme_font_size_override("font_size", 22)
	fps_label.add_theme_color_override("font_color", Color(1, 1, 1))
	fps_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	fps_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(fps_label)

func _process(_d: float) -> void:
	if fps_label:
		fps_label.text = "FPS %d   |   Stage 1: Movement Test" % Engine.get_frames_per_second()
