extends SceneTree
var world: Node
var folder := ProjectSettings.globalize_path("res://../builds/vertical-tracker-art/tracker-motion")
var route_step := 0
var wait_frames := 0
func _initialize() -> void: call_deferred("run")
func toggle() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_T
	key.keycode = KEY_T
	key.pressed = true
	root.push_input(key,true)
	key = key.duplicate()
	key.pressed = false
	root.push_input(key,true)
func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	world.anchor_acquired = true
	world.progress.local_power_restored = true
	world.checkpoint_id = "pressure"
	world.restore_checkpoint()
	world.player.position = Vector2(3260,586)
	world.player.reset_physics_interpolation()
	world.camera.position_smoothing_enabled = false
	world.camera.force_update_scroll()
	world.camera.reset_smoothing()
	world.hud.message_label.text = ""
	for frame in 400:
		Input.action_release("interact")
		if frame == 35:
			Input.action_press("interact")
			route_step = 1
		if route_step == 1 and frame >= 70:
			Input.action_press("move_right")
			if world.player.position.x >= 3435:
				Input.action_release("move_right")
				Input.action_press("interact")
				route_step = 2
				wait_frames = 30
		elif route_step == 2:
			wait_frames -= 1
			if wait_frames <= 0:
				Input.action_press("move_right")
				if world.player.position.x >= 3615:
					Input.action_release("move_right")
					Input.action_press("interact")
					route_step = 3
		if frame in [270,330]: toggle()
		await RenderingServer.frame_post_draw
		var result := root.get_texture().get_image().save_png(folder + "/%04d.png" % frame)
		if result != OK:
			push_error("Cannot save task tracker motion")
			quit(1)
			return
	Input.action_release("interact")
	Input.action_release("move_right")
	var passed: bool = not world.pressure.a_open and world.pressure.b_open and world.pressure.pump_on and world.hud.objective_panel.displayed.id == "bridge" and not world.hud.objective_panel.collapsed
	print("TRACKER MOTION real_interactions=3 fold_inputs=2 route_step=%d passed=%s" % [route_step,passed])
	quit(0 if passed else 1)
