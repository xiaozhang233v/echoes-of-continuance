extends "res://tests/capture_r1_depth.gd"
## godot --path game --windowed --fixed-fps 60 -s res://tests/capture_rooms_kit.gd -- --out=<directory>


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = ProjectSettings.globalize_path(arg.trim_prefix("--out="))
	if out.is_empty() or DisplayServer.get_name() == "headless":
		push_error("Capture requires a window renderer and --out=<directory>.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		push_error("Cannot create capture directory " + out)
		quit(1)
		return

	Engine.max_physics_steps_per_frame = 1
	root.size = Vector2i(1280, 720)
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	root.get_node("PixelDisplay").adopt(world)
	world.hud._canvas.draw.disconnect(world.hud._draw_hud)
	world.hud._canvas.queue_redraw()
	world.camera.set_physics_process(false)

	var previous: StringName
	for id: StringName in SliceLayout.ROOMS:
		world.begin_at(id)
		var room: SliceRoom = world.rooms[id]
		var centre := world.camera._framed(room.frame_rect.get_center())
		for layer in 2:
			set_layer(layer)
			await capture_at(centre, "%s_%s.png" % [id, "present" if layer == 0 else "memory"])
			if layer == 0 and not previous.is_empty():
				# The R6 entrance is on R7's lower floor; the R8 entrance is on its upper floor.
				var seam := Vector2(room.x0, SliceLayout.frame(id).get_center().y)
				await capture_at(seam, "seam_%s_%s_present.png" % [previous, id])
			if layer == 0 and id == &"r4":
				var crack: Vector2 = world.rooms[id].CRACK
				await capture_at(Vector2((crack.x + crack.y) * 0.5, room.ground), "r4_crack_present.png")
		previous = id

	world.queue_free()
	await process_frame
	print("ROOM KIT CAPTURE ", "FAILED" if failed else "PASSED", " -> ", out)
	quit(1 if failed else 0)


func capture_at(centre: Vector2, filename: String) -> void:
	world.camera.global_position = centre
	world.camera.offset = Vector2.ZERO
	world.camera.reset_physics_interpolation()
	world.camera.force_update_scroll()
	await tick()
	if not world.camera.get_screen_center_position().is_equal_approx(centre):
		push_error("Camera did not reach %s for %s" % [centre, filename])
		failed = true
	save(filename)
