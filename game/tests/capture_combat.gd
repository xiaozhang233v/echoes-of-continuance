extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	var world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	for i in 12: await physics_frame
	world.player.position = Vector2(1835,586)
	world.player.set_physics_process(false)
	world.camera.position_smoothing_enabled = false
	var unit = world.units[0]
	unit.position = Vector2(1910,589)
	unit.direction = -1
	unit.set_physics_process(false)
	for phase in [&"windup",&"strike",&"recovery"]:
		unit.phase = phase
		unit.phase_remaining = 0.1
		unit.queue_redraw()
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("../builds/combat-" + phase + ".png")
	quit()
