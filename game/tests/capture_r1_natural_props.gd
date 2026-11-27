extends SceneTree
var out := ""
func _initialize() -> void:
	call_deferred("run")
func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame
func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	if out.is_empty() or DisplayServer.get_name() == "headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	var world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(5)
	for layer in 2:
		world.current_layer = layer
		world.player.current_layer = layer
		world.player.collision_mask = world.body_mask(layer)
		world.apply_layer()
		world.layer_changed.emit(layer)
		world.player.position = Vector2(1090, 546)
		world.player.velocity = Vector2.ZERO
		world.player.reset_physics_interpolation()
		world.camera.bounds = world.rooms[&"r1"].frame_rect
		world.camera.snap_to_target()
		await frames(12)
		world.hud.message_time = 0
		world.hud.prompt = ""
		world.hud.hint = ""
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var name := "present" if layer == 0 else "memory"
		image.save_png(out.path_join(name + ".png"))
		image.get_region(Rect2i(330, 150, 590, 480)).save_png(out.path_join(name + "-detail.png"))
	print("R1 PROP CAPTURE PASSED")
	world.queue_free()
	await process_frame
	quit(0)
