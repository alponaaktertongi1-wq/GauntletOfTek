extends SceneTree
## Renders screenshots of the actual game (needs a GPU/software Vulkan): godot --path . -s tests/screenshot.gd

func shot(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("/home/claude/shots/%s.png" % name)
	print("saved ", name, " ", img.get_size())

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/home/claude/shots")
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	for i in 30: await physics_frame
	var p: Player = main.player
	var rig: CameraRig = main.rig
	var tc: TouchControls = main.controls
	# idle, camera behind
	rig.yaw = 0.0
	await shot("01_idle_behind")
	# front-on close-up of character
	rig.yaw = PI
	rig.distance = 2.6
	rig.spring.spring_length = 2.6
	rig.pitch = -0.05
	for i in 20: await process_frame
	await shot("02_closeup_front")
	# side view run
	rig.yaw = PI * 0.5
	rig.distance = 4.0
	rig.spring.spring_length = 4.0
	tc.move_vector = Vector2(0, -1); tc.run_toggle = true
	rig.yaw = 0.0
	for i in 50: await physics_frame
	rig.yaw = -PI * 0.5
	for i in 5: await process_frame
	await shot("03_run_side")
	# jump
	rig.yaw = 0.35; rig.pitch = -0.15
	tc.move_vector = Vector2(0, -1)
	for i in 5: await physics_frame
	tc.jump_pressed.emit()
	for i in 14: await physics_frame
	await shot("04_jump")
	quit()
