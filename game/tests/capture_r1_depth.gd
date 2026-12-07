extends SceneTree
## godot --path game --windowed --fixed-fps 60 -s res://tests/capture_r1_depth.gd -- --out=<directory>
## One physics tick per render keeps PNG compression from advancing the camera or wipe.

const CENTRES := [640, 832, 1024]
const VIEWS := ["left", "mid", "right"]
const PAN_PX_PER_TICK := 4

var world: VerticalSlice
var out := ""
var failed := false


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = ProjectSettings.globalize_path(arg.trim_prefix("--out="))
	if out.is_empty() or DisplayServer.get_name() == "headless":
		push_error("Capture requires a window renderer and --out=<directory>.")
		quit(1)
		return
	for folder in ["pan", "door_right", "door_back"]:
		if DirAccess.make_dir_recursive_absolute(out.path_join(folder)) != OK:
			push_error("Cannot create capture directory in " + out)
			quit(1)
			return
	Engine.max_physics_steps_per_frame = 1
	root.size = Vector2i(1280, 720)
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	root.get_node("PixelDisplay").adopt(world)
	# Wipe is a child ColorRect. Only disconnect the HUD's painted text and pips.
	world.hud._canvas.draw.disconnect(world.hud._draw_hud)
	world.hud._canvas.queue_redraw()
	var ground: float = world.rooms[&"r1"].ground
	world.player.position = Vector2(680, ground - world.player.body_size.y / 2.0)
	world.player.reset_physics_interpolation()
	world.camera.snap_to_target()
	world.camera.set_physics_process(false)
	for layer in 2:
		set_layer(layer)
		for i in CENTRES.size():
			await aim(CENTRES[i])
			save("%s_%s.png" % ["present" if layer == 0 else "memory", VIEWS[i]])
	set_layer(0)
	var tick_index := 0
	for x in range(CENTRES[0], CENTRES[-1] + 1, PAN_PX_PER_TICK):
		await aim(x)
		if tick_index % 2 == 0:
			save("pan/frame_%03d.png" % floori(tick_index / 2.0))
		tick_index += 1
	world.camera.set_physics_process(true)
	await door("door_right", &"r2", 1)
	await door("door_back", &"r1", -1)
	world.queue_free()
	await process_frame
	print("R1 DEPTH CAPTURE ", "FAILED" if failed else "PASSED", " -> ", out)
	quit(1 if failed else 0)


func set_layer(layer: int) -> void:
	world.current_layer = layer
	world.player.current_layer = layer
	world.player.collision_mask = world.body_mask(layer)
	world.apply_layer()
	world.layer_changed.emit(layer)
	for enemy in world.enemies:
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		enemy.hide()


func aim(x: int) -> void:
	var room: SliceRoom = world.rooms[&"r1"]
	var centre := Vector2(x, room.frame_rect.get_center().y)
	world.camera.global_position = centre
	world.camera.offset = Vector2.ZERO
	world.camera.reset_physics_interpolation()
	world.camera.force_update_scroll()
	await tick()
	if not world.camera.get_screen_center_position().is_equal_approx(centre):
		push_error("Camera did not reach %s" % centre)
		failed = true


func tick() -> void:
	await physics_frame
	await RenderingServer.frame_post_draw


func save(path: String) -> void:
	var image := root.get_texture().get_image()
	if image == null or image.get_size() != Vector2i(1280, 720) or image.save_png(out.path_join(path)) != OK:
		push_error("Cannot save a 1280x720 frame to " + path)
		failed = true


func door(folder: String, destination: StringName, direction: int) -> void:
	var room: SliceRoom = world.rooms[&"r1"]
	world.player.position = Vector2(room.x1 - direction * 35, room.ground - world.player.body_size.y / 2.0)
	world.player.velocity = Vector2.ZERO
	world.player.reset_physics_interpolation()
	world.camera.snap_to_target()
	world.camera.reset_physics_interpolation()
	world.camera.force_update_scroll()
	await tick()
	save(folder + "/frame_000.png")
	var action := &"move_right" if direction > 0 else &"move_left"
	Input.action_press(action)
	var saw_black := false
	for frame in range(1, 91):
		await tick()
		save("%s/frame_%03d.png" % [folder, frame])
		saw_black = saw_black or world.hud.wipe == 1.0
		if world.room_wipe_active:
			Input.action_release(action)
		elif saw_black and world.current_room == destination:
			return
	Input.action_release(action)
	push_error("Did not capture the complete crossing into " + str(destination))
	failed = true
