extends SceneTree
## Drives the R5/R6 boundary with movement actions, then checks camera,
## actual layer switches, airborne switches and death/respawn recovery.
## -- --capture=<absolute directory> captures one real rendered return.

var world: VerticalSlice
var failures: Array[String] = []
var checks := 0
var observations: Array[Dictionary] = []
var capture_dir := ""
var report_path := ""


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ", label)


func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func until(condition: Callable, limit := 300) -> bool:
	for i in limit:
		if condition.call():
			return true
		await frames(1)
	return false


func screen_position() -> Vector2:
	return world.player.get_global_transform_with_canvas().origin


func observe(label: String) -> void:
	var body := world.player.visual.get_node("Body") as Sprite2D
	var screen := screen_position()
	var visible := Rect2(Vector2.ZERO, root.get_visible_rect().size).has_point(screen)
	observations.append({"label": label, "player": str(world.player.global_position), "screen": str(screen), "room": str(world.current_room), "layer": world.current_layer, "health": world.player.health, "camera": str(world.camera.global_position), "camera_bounds": str(world.camera.bounds), "clip": str(world.player.visual.clip_name), "body_visible": body.is_visible_in_tree(), "texture": body.texture.resource_path if body.texture else "", "in_viewport": visible})
	print("OBSERVATION ", JSON.stringify(observations.back()))
	check(world.player.global_position.is_finite(), label + ": finite position")
	check(body.is_visible_in_tree() and body.texture != null, label + ": sprite has visible texture")
	check(visible, label + ": Elias inside viewport")
	check(world.camera.target == world.player, label + ": camera follows Elias")


func capture(label: String) -> void:
	if capture_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image != null and image.save_png(capture_dir.path_join(label + ".png")) == OK, label + ": viewport saved")


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture_dir = arg.trim_prefix("--capture=")
		elif arg.begins_with("--report="):
			report_path = arg.trim_prefix("--report=")
	if not capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(capture_dir)
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(3)
	world.rooms[&"r5"]._power_on()
	for enemy in world.enemies:
		enemy.set_physics_process(false)
	world.anchor_acquired = true
	world.player.invulnerability = 10000.0
	var edge: float = SliceLayout.room(&"r6").x0
	var repeats := 1 if not capture_dir.is_empty() else 20
	for repeat in repeats:
		Input.action_release(&"move_left")
		Input.action_release(&"move_right")
		world.player.position = Vector2(edge - 120, 540)
		world.player.velocity = Vector2.ZERO
		world.player.reset_physics_interpolation()
		world.camera.snap_to_target()
		await frames(8)
		if repeat == 0 and capture_dir.is_empty():
			var health_before := world.player.health
			world.player.invulnerability = 0.0
			world.player.take_damage(1, world.player.global_position + Vector2(120, 0))
			check(world.player.health == health_before - 1, "hit reaction applies real damage before the return route")
			await frames(30)
			observe("after-hit-before-return")
			world.player.invulnerability = 10000.0
		# Slow action strength lets the body enter R6 while its centre and
		# stopping distance stay on the R5 side of the shared boundary.
		Input.action_press(&"move_right", 0.2)
		check(await until(func() -> bool: return world.player.position.x >= edge - 9), "approach shared edge")
		Input.action_release(&"move_right")
		await frames(8)
		check(world.player.position.x < edge and world.player.hurt_rect().end.x > edge, "body straddles edge before reversing")
		if repeat == 0:
			observe("touch-before-turn")
			await capture("01-touch-before-turn")
		Input.action_press(&"move_left")
		check(await until(func() -> bool: return world.player.position.x <= edge - 800), "walk back into R5")
		Input.action_release(&"move_left")
		await frames(100)
		check(world.current_room == &"r5", "return %d selects R5" % repeat)
		observe("return-%d" % repeat)
		if repeat == 0:
			await capture("02-after-return")
		world.cooldown_remaining = 0.0
		check(world.try_switch_layer(), "return %d switches layer" % repeat)
		await frames(30)
		observe("layer-switch-%d" % repeat)
		if repeat == 0:
			await capture("03-layer-switch")
		world.cooldown_remaining = 0.0
		check(world.try_switch_layer(), "return %d switches back" % repeat)
		await frames(30)
	# Exercise an airborne layer change using the ordinary jump action.
	Input.action_press(&"jump")
	await frames(8)
	Input.action_release(&"jump")
	check(not world.player.is_on_floor(), "jump input makes Elias airborne")
	world.cooldown_remaining = 0.0
	check(world.try_switch_layer(), "airborne layer switch accepted")
	await frames(4)
	observe("airborne-switch")
	if not capture_dir.is_empty():
		await capture("04-airborne-switch")
	await until(func() -> bool: return world.player.is_on_floor())
	world.cooldown_remaining = 0.0
	check(world.try_switch_layer(), "return to Present before death")
	world.set_checkpoint(&"r5_return_regression", Vector2(edge - 800, 540))
	world.player.invulnerability = 0.0
	world.player.take_damage(world.player.health)
	check(world.player.health == 0, "damage triggers death")
	check(await until(func() -> bool: return world.player.health > 0 and world.death_timer < 0.0), "death reaches respawn")
	await frames(30)
	observe("respawn")
	if not capture_dir.is_empty():
		await capture("05-after-respawn")
	var result := {"checks": checks, "failures": failures, "observations": observations}
	var result_path := capture_dir.path_join("results.json") if not capture_dir.is_empty() else report_path
	if not result_path.is_empty():
		var file := FileAccess.open(result_path, FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(result, "\t"))
	print("ROOM RETURN INPUT CHECKS ", "PASSED" if failures.is_empty() else "FAILED", " (", checks, "), failures=", failures.size())
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
