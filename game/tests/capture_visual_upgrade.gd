extends SceneTree
## Window-rendered QA for every room/layer plus camera-relative city movement.
var world: VerticalSlice
var out := ""
var samples: Array[Dictionary] = []
var perf_only := false
var motion_only := false

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func position_camera(id: StringName, at: Vector2, layer: int) -> void:
	world.current_layer = layer
	world.player.current_layer = layer
	world.player.collision_mask = world.body_mask(layer)
	world.apply_layer()
	world.layer_changed.emit(layer)
	world.player.position = at
	world.player.velocity = Vector2.ZERO
	world.player.reset_physics_interpolation()
	world.camera.target = world.player
	world.camera.bounds = world.rooms[id].frame_rect
	world.camera.snap_to_target()
	await frames(8)
	world.camera.snap_to_target()
	await frames(2)

func save(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png(out.path_join(label + ".png"))
	if result != OK:
		push_error("Could not save " + label)
		quit(1)
	print("CAPTURE ", label)

func performance_sample(id: StringName) -> void:
	await frames(30)
	var elapsed: Array[float] = []
	var previous := Time.get_ticks_usec()
	for i in 120:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		elapsed.append((now - previous) / 1000.0)
		previous = now
	elapsed.sort()
	var total := 0.0
	for value in elapsed:
		total += value
	samples.append({"room": str(id), "mean_ms": total / elapsed.size(), "median_ms": elapsed[60], "p95_ms": elapsed[114], "max_ms": elapsed[-1], "frames": elapsed.size()})
	print("PERF ", JSON.stringify(samples.back()))

func motion_frame(folder: String, index: int) -> void:
	await frames(3)
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(640, 360, Image.INTERPOLATE_NEAREST)
	image.save_png(out.path_join(folder).path_join("%03d.png" % index))

func record_motion() -> void:
	DirAccess.make_dir_recursive_absolute(out.path_join("parallax"))
	DirAccess.make_dir_recursive_absolute(out.path_join("power"))
	world.begin_at(&"r3")
	await position_camera(&"r3", Vector2(4800, 546), 1)
	Input.action_press(&"move_right", 0.45)
	for i in 60:
		await motion_frame("parallax", i)
	Input.action_release(&"move_right")
	world.begin_at(&"r5")
	await position_camera(&"r5", Vector2(10850, 546), 0)
	world.rooms[&"r5"]._operate(null, &"a")
	world.rooms[&"r5"]._operate(null, &"c")
	world.rooms[&"r5"]._operate(null, &"lever")
	for i in 40:
		await motion_frame("power", i)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg == "--perf":
			perf_only = true
		elif arg == "--motion":
			motion_only = true
	if out.is_empty() or DisplayServer.get_name() == "headless":
		push_error("A real window renderer and --out=<directory> are required")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(5)
	world.player.invulnerability = 10000.0
	for enemy in world.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
	if motion_only:
		await record_motion()
		print("VISUAL CAPTURE PASSED")
		world.queue_free()
		await process_frame
		quit(0)
		return
	var shots := {&"r1": Vector2(610, 546), &"r2": Vector2(2510, 546), &"r3": Vector2(4720, 546), &"r4": Vector2(7160, 546), &"r5": Vector2(10850, 546), &"r6": Vector2(12900, 546), &"r7": Vector2(16410, 246), &"r8": Vector2(18700, -54)}
	for id: StringName in shots:
		if perf_only and id not in [&"r1", &"r4", &"r7"]:
			continue
		world.begin_at(id)
		for layer in (1 if perf_only else 2):
			await position_camera(id, shots[id], layer)
			world.hud.hint = ""
			world.hud.message_time = 0.0
			world.hud.prompt = ""
			if perf_only:
				await performance_sample(id)
			else:
				await save("%s-%s" % [id, "present" if layer == 0 else "memory"])
	if not perf_only:
		await position_camera(&"r5", shots[&"r5"], 0)
		world.rooms[&"r5"]._power_on()
		await frames(80)
		await save("r5-powered-cables")
		await position_camera(&"r3", shots[&"r3"], 1)
		await save("window-camera-a")
		await position_camera(&"r3", shots[&"r3"] + Vector2(240, 0), 1)
		await save("window-camera-b")
	var file := FileAccess.open(out.path_join("performance.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(samples, "\t"))
	print("VISUAL CAPTURE PASSED")
	world.queue_free()
	await process_frame
	quit(0)
