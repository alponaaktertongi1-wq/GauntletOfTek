extends SceneTree
## Headless Stage 1 test:  godot --headless --path . -s tests/stage1_test.gd

var fails := 0
func check(name: String, cond: bool, info := "") -> void:
	print(("PASS  " if cond else "FAIL  ") + name + ("  (" + info + ")" if info != "" else ""))
	if not cond: fails += 1

func wait_physics(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await wait_physics(30)
	var p: Player = main.player
	var rig: CameraRig = main.rig
	var tc: TouchControls = main.controls

	check("player exists", p != null)
	check("humanoid has meshes", p.model.find_children("*", "MeshInstance3D", true, false).size() > 40,
		str(p.model.find_children("*", "MeshInstance3D", true, false).size()) + " meshes")
	check("player settled on floor", p.is_on_floor(), "y=%.2f" % p.position.y)

	# camera-relative walking (joystick up = forward = -Z at yaw 0)
	var start := p.position
	tc.move_vector = Vector2(0, -1)
	tc.run_toggle = false
	await wait_physics(60)
	var walked := start.distance_to(p.position)
	check("walks forward", p.position.z < start.z - 1.5, "moved %.2f m, speed %.2f" % [walked, p.h_speed])
	check("walk speed ~ WALK_SPEED", absf(p.h_speed - Player.WALK_SPEED) < 0.4)
	var walk_thigh := absf(p.model.thigh_l.rotation.x) + absf(p.model.thigh_r.rotation.x)

	# run
	tc.run_toggle = true
	await wait_physics(60)
	check("runs faster", p.h_speed > Player.WALK_SPEED + 2.0, "speed %.2f" % p.h_speed)
	check("character faces movement", absf(wrapf(p.model.rotation.y, -PI, PI)) < 0.3, "yaw %.2f" % p.model.rotation.y)
	check("camera FOV widens when running", rig.cam.fov > rig.base_fov + 1.0, "fov %.1f" % rig.cam.fov)

	# camera rotation + camera-relative movement
	tc.move_vector = Vector2.ZERO
	await wait_physics(30)
	rig.add_look(Vector2(-300, 0))   # yaw by 300*0.0042 = 1.26 rad
	var y0 := rig.yaw
	check("camera yaw changes with drag", absf(y0) > 1.0, "yaw %.2f" % y0)
	var pos_before := p.position
	tc.move_vector = Vector2(0, -1)
	await wait_physics(40)
	var d := p.position - pos_before
	var fwd := Vector3(-sin(rig.yaw), 0, -cos(rig.yaw))
	check("movement follows camera direction", d.normalized().dot(fwd) > 0.9, "dot %.2f" % d.normalized().dot(fwd))
	tc.move_vector = Vector2.ZERO
	await wait_physics(40)

	# jump
	check("grounded before jump", p.is_on_floor())
	var base_y := p.position.y
	tc.jump_pressed.emit()
	var peak := base_y
	var left_ground := false
	for i in 70:
		await physics_frame
		peak = maxf(peak, p.position.y)
		if not p.is_on_floor(): left_ground = true
	check("jump leaves ground", left_ground)
	var expect := Player.JUMP_VELOCITY * Player.JUMP_VELOCITY / (2.0 * Player.GRAVITY)
	check("jump height ~%.2f m" % expect, peak - base_y > expect * 0.7 and peak - base_y < expect * 1.3, "%.2f m" % (peak - base_y))
	check("lands again", p.is_on_floor())

	# animation: run stride must be bigger than walk stride
	tc.move_vector = Vector2(0, -1)
	tc.run_toggle = true
	var max_run := 0.0
	for i in 40:
		await physics_frame
		max_run = maxf(max_run, absf(p.model.thigh_l.rotation.x))
	tc.run_toggle = false
	var max_walk := 0.0
	for i in 60:
		await physics_frame
	for i in 40:
		await physics_frame
		max_walk = maxf(max_walk, absf(p.model.thigh_l.rotation.x))
	check("run stride larger than walk stride", max_run > max_walk * 1.3, "run %.2f vs walk %.2f" % [max_run, max_walk])

	# airborne pose: arms raised while rising
	tc.move_vector = Vector2.ZERO
	await wait_physics(30)
	tc.jump_pressed.emit()
	await wait_physics(8)
	check("airborne pose raises arm", p.model.upper_l.rotation.x < -0.8, "arm %.2f" % p.model.upper_l.rotation.x)
	await wait_physics(60)

	# real wall collision: run straight at the north wall (z=-60) from z=-50
	p.position = Vector3(0, 0.05, -50)
	p.velocity = Vector3.ZERO
	rig.yaw = 0.0
	tc.move_vector = Vector2(0, -1)
	tc.run_toggle = true
	await wait_physics(260)
	check("wall blocks player", p.position.z > -59.5, "z=%.2f" % p.position.z)
	tc.move_vector = Vector2.ZERO

	# climbing the jump course steps
	p.position = Vector3(10, 0.05, -1)
	p.velocity = Vector3.ZERO
	await wait_physics(20)
	tc.move_vector = Vector2(0, -1)
	tc.run_toggle = false
	var top := 0.0
	for i in 300:
		await physics_frame
		if i % 25 == 5 and p.is_on_floor(): tc.jump_pressed.emit()
		top = maxf(top, p.position.y)
	check("can climb obstacle course with jumps", top > 1.1, "max height %.2f" % top)
	print("\nRESULT: %s" % ("ALL PASSED" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
