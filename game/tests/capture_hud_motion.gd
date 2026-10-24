extends SceneTree
var world: Node
var switches := 0
var folder := ProjectSettings.globalize_path("res://../builds/task-tracker-art/motion")
func _initialize() -> void: call_deferred("run")
func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	world.new_game()
	world.anchor_acquired = true
	world.player.position = Vector2(1230,541)
	world.player.reset_physics_interpolation()
	world.camera.position_smoothing_enabled = false
	world.camera.force_update_scroll()
	world.camera.reset_smoothing()
	world.hud.message_label.text = ""
	world.layer_changed.connect(func(_layer): switches += 1)
	for frame in 300:
		if frame in [25,125,225]: Input.action_press("switch_layer")
		if frame in [28,128,228]: Input.action_release("switch_layer")
		await RenderingServer.frame_post_draw
		var error := root.get_texture().get_image().save_png(folder + "/%04d.png" % frame)
		if error != OK:
			push_error("Cannot save HUD motion preview")
			quit(1)
			return
	Input.action_release("switch_layer")
	print("HUD MOTION CAPTURE actual_switches=%d" % switches)
	quit(0 if switches == 3 else 1)
