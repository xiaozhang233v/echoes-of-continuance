extends "res://tests/capture_seam_sweep.gd"
## Same window-rendered framing for the current game and stage2-old/game.
## -- --out=<absolute folder> --panoramas-only captures the old comparison.
## --fix-only refreshes the eight reviewed shots and the gameplay-camera view.


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Stage 4 evidence requires a real window renderer.")
		quit(1)
		return
	var panoramas_only := false
	var fix_only := false
	out_dir = ProjectSettings.globalize_path("res://../production/qa/evidence/slice-review-2026-11-03/stage-4/new")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg == "--panoramas-only":
			panoramas_only = true
		elif arg == "--fix-only":
			fix_only = true
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1280, 720)
	display = root.get_node("PixelDisplay")
	var input_setup := SliceWorld.new()
	input_setup.configure_input()
	input_setup.free()
	await load_slice()
	world.testing = true
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	world.hud.visible = false
	world.rooms[&"r7"].engineer.set_physics_process(false)
	var shot_id := 0
	for id: StringName in SliceLayout.ROOMS:
		var frame: Rect2 = world.rooms[id].frame_rect
		for layer in 2:
			shot_id += 1
			if fix_only and shot_id not in [1, 2, 7, 8, 13, 14]:
				continue
			shots.resize(shot_id - 1)
			await framed("%s-%s" % [id, layer_name(layer)], frame, layer)
	if not panoramas_only:
		if fix_only:
			shots.resize(16)
			await framed("r4-fault-chain", Rect2(7110, 80, 1080, 1040), 0)
			world.rooms[&"r4"]._collapse()
			await physics(65)
			shots.resize(18)
			await framed("r4-far-buried", Rect2(8580, 100, 800, 660), 0)
		else:
			await details()
		await gameplay_view()
		compare_panoramas(fix_only)
	var captured := 0
	for shot in shots:
		if not shot.is_empty(): captured += 1
	print("CAPTURE_STAGE4 %d window-rendered shots saved -> %s" % [captured, out_dir])
	world.queue_free()
	await process_frame
	await process_frame
	quit()


func framed(label: String, frame: Rect2, layer: int) -> void:
	world.camera.zoom = Vector2.ONE * minf(1.0, minf(VIEW.x / frame.size.x, VIEW.y / frame.size.y))
	await shoot(label, frame.get_center(), layer)


func details() -> void:
	var r4: Node = world.rooms[&"r4"]
	await framed("r4-fault-chain", Rect2(7110, 80, 1080, 1040), 0)
	r4._collapse()
	await physics(65)
	await framed("r4-platform-collapsed", Rect2(8140, 140, 1100, 820), 0)
	await framed("r4-far-buried", Rect2(8580, 100, 800, 660), 0)
	var r6: Node = world.rooms[&"r6"]
	r6.puddle._arc_time = 0.0
	r6.puddle._physics_process(0.0)
	r6.puddle.set_physics_process(false)
	await framed("r6-puddle-powered", Rect2(r6.PUDDLE.x - 160, 180, r6.PUDDLE.y - r6.PUDDLE.x + 320, 560), 0)
	r6.puddle.set_physics_process(true)
	await framed("r8-overlook", world.rooms[&"r8"].frame_rect, 0)
	world.hud.visible = true
	world.hud.prompt = ""
	world.hud.hint = ""
	world.hud.message_time = 0.0
	world.rooms[&"r8"]._end(null)
	await create_timer(0.65).timeout
	await save("ending-card", world.camera.global_position, 0)
	# Exercise the actual button/reload path in a real window as well.
	world.hud.get("replay_button").pressed.emit()
	await scene_changed
	await process_frame
	await process_frame
	world = display.viewport.get_child(0)
	world.testing = true
	world.rooms[&"r1"].skip_intro()
	await physics(12)
	await save("replay-restored", world.camera.global_position, 0)


## The actual follow camera at the fault lip, with Elias standing on collision.
func gameplay_view() -> void:
	var r4: Node = world.rooms[&"r4"]
	world.set_physics_process(false)
	world.current_room = &"r4"
	set_layer(0)
	world.hud.visible = true
	world.hud.prompt = ""
	world.hud.hint = ""
	world.hud.message_time = 0.0
	world.player.visible = true
	world.player.facing = 1
	place(r4.FAULT.x - 50.0, r4.ground)
	world.player.set_physics_process(true)
	world.camera.target = world.player
	world.camera.bounds = r4.frame_rect
	world.camera.zoom = Vector2.ONE
	world.camera.trauma = 0.0
	world.camera.snap_to_target()
	world.camera.set_physics_process(true)
	await physics(60)
	world.camera.force_update_scroll()
	print("CAPTURE_STAGE4 gameplay player=%s grounded=%s camera=%s zoom=%s viewport=%s" % [world.player.global_position, world.player.is_on_floor(), world.camera.global_position, world.camera.zoom, display.viewport.size])
	shots.resize(23)
	await save("r4-fault-gameplay-view", world.camera.global_position, 0)


## Preserve native pixels: old panoramas / pre-fix details left, new right.
func compare_panoramas(fix_only := false) -> void:
	var evidence := out_dir.get_base_dir()
	var files: Array[String] = []
	if fix_only:
		files.assign(["01-r1-present.png", "02-r1-memory.png", "07-r4-present.png", "08-r4-memory.png", "13-r7-present.png", "14-r7-memory.png", "17-r4-fault-chain.png", "19-r4-far-buried.png"])
	else:
		for i in 16:
			files.append("%02d-%s.png" % [i + 1, shots[i]])
	for file in files:
		var baseline := "before-fix" if file.begins_with("17-") or file.begins_with("19-") else "old"
		var old_image := Image.load_from_file(evidence.path_join(baseline).path_join(file))
		var new_image := Image.load_from_file(out_dir.path_join(file))
		if old_image == null or new_image == null:
			push_error("Missing comparison input: " + file)
			continue
		old_image.convert(Image.FORMAT_RGBA8)
		new_image.convert(Image.FORMAT_RGBA8)
		var comparison := Image.create(2560, 720, false, Image.FORMAT_RGBA8)
		comparison.blit_rect(old_image, Rect2i(0, 0, 1280, 720), Vector2i.ZERO)
		comparison.blit_rect(new_image, Rect2i(0, 0, 1280, 720), Vector2i(1280, 0))
		comparison.save_png(evidence.path_join("compare-" + file))
