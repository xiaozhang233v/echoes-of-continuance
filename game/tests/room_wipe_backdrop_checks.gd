extends "res://tests/hound_interaction_checks.gd"
## Check the camera-following visuals on every R2 frame of a real door wipe.


func run() -> void:
	var slice: VerticalSlice = load("res://slice/vertical_slice.tscn").instantiate()
	slice.testing = true
	root.add_child(slice)
	await frames(2)

	var r1: SliceRoom = slice.rooms[&"r1"]
	var last_floor_end := -INF
	for span in r1.b.floor_spans:
		var center_x: float = (span.x0 + span.x1) * 0.5
		if center_x >= r1.x0 and center_x < r1.x1:
			last_floor_end = maxf(last_floor_end, span.x1)
	var city: Sprite2D = slice.backdrop.get_node("CityPanorama")
	var near_city: Sprite2D = slice.backdrop.get_node("NearCityPlane")
	slice.player.position = Vector2(r1.x1 - 35, r1.ground - slice.player.body_size.y / 2.0)
	slice.player.velocity = Vector2.ZERO
	slice.player.reset_physics_interpolation()
	slice.camera.snap_to_target()
	check(slice.current_room == &"r1" and r1.depth.get_node("PresentFloor").is_visible_in_tree(),
			"crossing starts with the R1 floor visible")
	Input.action_press(&"move_right")
	await until(func() -> bool: return slice.room_wipe_active, 90)
	Input.action_release(&"move_right")
	check(slice.room_wipe_active, "walking across the door starts the wipe")

	var reveal_frames := 0
	for i in 300:
		if not slice.room_wipe_active:
			break
		# SceneTree timers fire after the visual nodes have processed this frame.
		await create_timer(0.0).timeout
		if slice.room_wipe_active and slice.current_room == &"r2":
			reveal_frames += 1
			var cam_x := slice.camera.get_screen_center_position().x
			var far_x := -roundf(fposmod(cam_x * 0.12, 3884.0))
			var near_x := -roundf(fposmod(cam_x * 0.28, 3884.0))
			check(city.position.x == far_x, "camera x=%s: CityPanorama x=%s, expected %s" % [cam_x, city.position.x, far_x])
			check(near_city.position.x == near_x, "camera x=%s: NearCityPlane x=%s, expected %s" % [cam_x, near_city.position.x, near_x])
			for plane in r1.depth.planes:
				check(plane.area.end.x <= last_floor_end, "R1 %s stays within the last R1 floor span during the R2 reveal" % plane.name)
	check(reveal_frames > 0, "sampled the active wipe in R2")
	check(slice.current_room == &"r2" and not slice.room_wipe_active and slice.player.position.x >= r1.x1,
			"crossing completes in R2")
	print("ROOM WIPE BACKDROP CHECKS ", "PASSED" if failures.is_empty() else "FAILED",
			" (", checks, "), R2 wipe frames=", reveal_frames, ", failures=", failures.size())
	slice.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
