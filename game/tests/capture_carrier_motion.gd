extends SceneTree
## Capture both transport systems with the real follow camera, including foreground scrolling.
var world: Node
var folder := ProjectSettings.globalize_path("res://../builds/puzzle-art/motion")
func _initialize() -> void: call_deferred("run")
func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	world.new_game()
	world.anchor_acquired = true
	world.hud.message_label.text = ""
	world.current_layer = 1
	world.player.current_layer = 1
	world.player.collision_mask = 2
	world.hud.set_status(world.player.health,1,0)
	world.hud.set_objective(world.objective_key())
	world.player.position = Vector2(1230,541)
	world.player.reset_physics_interpolation()
	world.camera.position_smoothing_enabled = true
	world.camera.force_update_scroll()
	world.camera.reset_smoothing()
	var boarded := false
	var stage := 0
	var switch_frame := -1
	for frame in 900:
		if frame == 34:
			Input.action_press("jump")
			Input.action_press("move_right")
		if frame > 34 and not boarded:
			if world.player.position.x > world.carrier.deck.position.x + 38: Input.action_release("move_right")
			if frame > 42 and world.player.is_on_floor() and absf(world.player.position.y - 496) < 2:
				boarded = true
				Input.action_release("move_right")
				Input.action_release("jump")
		if boarded and stage == 0 and world.carrier.direction == -1 and world.carrier.dwell > 0.5:
			Input.action_press("jump")
			Input.action_press("move_right")
			stage = 1
		if stage == 1 and world.player.position.x >= 1795:
			Input.action_release("move_right")
			Input.action_release("jump")
			stage = 2
		if stage == 2 and world.player.is_on_floor() and absf(world.player.position.y - 441) < 2:
			Input.action_press("switch_layer")
			switch_frame = frame
			stage = 3
		if stage == 3 and frame > switch_frame + 5:
			Input.action_release("switch_layer")
			if world.current_layer == 0:
				Input.action_press("interact")
				stage = 4
		if stage == 4 and world.progress.local_power_restored:
			Input.action_release("interact")
			stage = 5
		await RenderingServer.frame_post_draw
		if frame % 2 == 0:
			var error := root.get_texture().get_image().save_png(folder + "/%04d.png" % frame)
			if error != OK:
				quit(1)
				return
	Input.action_release("move_right")
	Input.action_release("jump")
	print("FIRST PUZZLE MOTION CAPTURE boarded=%s restored=%s stage=%d" % [boarded,world.progress.local_power_restored,stage])
	quit(0 if boarded and world.progress.local_power_restored else 1)
