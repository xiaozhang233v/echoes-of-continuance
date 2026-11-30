extends SceneTree
var out := ""
var world: VerticalSlice
var samples: Array[Dictionary] = []
func _initialize() -> void:
	call_deferred("run")
func frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame
func shot(label: String, room: StringName, at: Vector2, layer: int) -> void:
	world.begin_at(room)
	world.current_layer = layer
	world.player.current_layer = layer
	world.player.collision_mask = world.body_mask(layer)
	world.apply_layer()
	world.layer_changed.emit(layer)
	world.player.position = at
	world.player.velocity = Vector2.ZERO
	world.player.reset_physics_interpolation()
	world.camera.bounds = world.rooms[room].frame_rect
	world.camera.snap_to_target()
	if label == "r5-memory-connected":
		for action in [&"a",&"c",&"lever"]:
			world.rooms[&"r5"]._memory_action(action)
	await frames(8)
	world.camera.snap_to_target()
	world.hud.message_time = 0
	world.hud.hint = ""
	world.hud.prompt = ""
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(out.path_join(label + ".png"))
	var luminance := 0.0
	for x in range(256,1200,32):
		var pixel := image.get_pixel(x,44)
		luminance += pixel.r * 0.2126 + pixel.g * 0.7152 + pixel.b * 0.0722
	samples.append({"label":label,"roof_luminance":luminance / 30.0})
	print("CAPTURE ", label)
func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	if out.is_empty() or DisplayServer.get_name() == "headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	world.player.invulnerability = 10000
	await frames(4)
	for enemy in world.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
	var locations := [["r1", Vector2(400,546)], ["r3",Vector2(4930,546)], ["r3-blocked",Vector2(6230,546)], ["r4-fault",Vector2(7340,546)], ["r4-platform",Vector2(9240,546)], ["r5",Vector2(10750,546)], ["r7-power",Vector2(15780,546)], ["r7-deck",Vector2(16410,246)]]
	for spec in locations:
		var room := StringName(str(spec[0]).split("-")[0])
		for layer in 2:
			await shot(str(spec[0])+ ("-present" if layer == 0 else "-memory"),room,spec[1],layer)
	var r5=world.rooms[&"r5"]
	r5._operate(null,&"a")
	r5._operate(null,&"c")
	r5._operate(null,&"lever")
	await frames(90)
	await shot("r5-powered",&"r5",Vector2(10750,546),0)
	await shot("r5-memory-connected",&"r5",Vector2(10750,546),1)
	var r7=world.rooms[&"r7"]
	r7._operate(null,&"power")
	await frames(60)
	await shot("r7-power-on",&"r7",Vector2(15780,546),0)
	print("SCENE REVIEW CAPTURE PASSED")
	var file := FileAccess.open(out.path_join("capture-result.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(samples,"\t"))
	world.queue_free()
	await process_frame
	quit(0)
