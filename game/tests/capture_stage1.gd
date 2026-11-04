extends "res://tests/capture_seam_sweep.gd"
## Stage 1 evidence only; reuses the existing tiled-camera capture helpers.
##   godot --path game --windowed -s res://tests/capture_stage1.gd
## Optional user args: --r7-barrier-only, --hitstop-only, --label=old (or new).
var hitstop_only := false
var r7_barrier_only := false
var evidence_label := "new"


func run() -> void:
	headless = DisplayServer.get_name() == "headless"
	out_dir = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/slice-review-2026-11-03/stage-1")
	for arg in OS.get_cmdline_user_args():
		if arg == "--hitstop-only": hitstop_only = true
		elif arg == "--r7-barrier-only": r7_barrier_only = true
		elif arg.begins_with("--label="): evidence_label = arg.trim_prefix("--label=")
	if not headless:
		DirAccess.make_dir_recursive_absolute(out_dir)
		root.size = Vector2i(1280, 720)
	debug_collisions_hint = true
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	await load_slice()
	if r7_barrier_only:
		var r7: Node = world.rooms[&"r7"]
		await shoot("r7-memory-bridge-gates", Vector2((r7.BRIDGE.x + r7.BRIDGE.y) / 2.0, 280), 1)
		print("CAPTURE_STAGE1 %d shots %s -> %s" % [shots.size(), "planned (headless)" if headless else "saved", out_dir])
		quit()
		return
	if not hitstop_only:
		await panel_states()
		for id: StringName in SliceLayout.ROOMS:
			for layer in 2:
				var k := 0
				for centre in views(world.rooms[id].frame_rect):
					k += 1
					await shoot("collision-%s-%s-%d" % [id, layer_name(layer), k], centre, layer)
	await bridge_hitstop()
	await r2_hint()
	print("CAPTURE_STAGE1 %d shots %s -> %s" % [shots.size(), "planned (headless)" if headless else "saved", out_dir])
	quit()


func load_slice() -> void:
	for action in ["move_left", "move_right", "jump", "attack", "dodge", "push", "pulse", "switch_layer", "interact"]:
		Input.action_release(action)
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	world.skip_intro = true
	root.add_child(world)
	if not headless:
		current_scene = world
		display.adopt(world)
	await physics(3)
	world.anchor_acquired = true
	for enemy in world.enemies:
		if is_instance_valid(enemy): enemy.set_physics_process(false)
	world.camera.set_physics_process(false)
	park()
	await physics(60)
	world.hud.hint = ""


func panel_states() -> void:
	var r5: Node = world.rooms[&"r5"]
	for powered in 2:
		if powered == 1:
			for id: StringName in [&"a", &"c", &"lever"]:
				r5._operate(null, id)
			await physics(240)
		for layer in 2:
			await shoot("r5-%s-%s-panel" % ["powered" if powered else "unpowered", layer_name(layer)], Vector2(r5.PANEL_X + 120, 360), layer)
			await shoot("r5-%s-%s-door" % ["powered" if powered else "unpowered", layer_name(layer)], Vector2(r5.DOOR_X - 380, 360), layer)


func bridge_hitstop() -> void:
	var r7: Node = world.rooms[&"r7"]
	set_layer(0)
	world.player.visible = true
	place((r7.BRIDGE.x + r7.BRIDGE.y) / 2.0, r7.F1)
	world.player.invulnerability = 999.0
	look(Vector2((r7.BRIDGE.x + r7.BRIDGE.y) / 2.0, 300))
	await physics(12)
	r7.a_open = false
	r7.b_open = true
	r7.pump_on = true
	r7.to_bridge = true
	await physics(8)
	await hitstop_shot("before")
	world.fx.hit_stop_enabled = true
	world.fx.sparks(world.player.global_position + Vector2(50, 0), Vector2.RIGHT, 0.6)
	world.fx.hit_stop(6)
	await hitstop_shot("during-1")
	await hitstop_shot("during-2")
	await create_timer(0.14, true, false, true).timeout
	await hitstop_shot("resumed")
	await physics(8)
	await hitstop_shot("after")
	world.fx.hit_stop_enabled = false


func hitstop_shot(moment: String) -> void:
	world.hud.hint = "R7 bridge hit-stop: " + moment
	print("CAPTURE_HITSTOP %s %s usec=%d player=%s bridge=%s scale=%.3f" % [evidence_label, moment, Time.get_ticks_usec(), world.player.global_position, world.rooms[&"r7"].bridge.position, Engine.time_scale])
	await save("hitstop-%s-%s" % [evidence_label, moment], world.camera.global_position, 0)


func r2_hint() -> void:
	var r2 = world.rooms[&"r2"]
	set_layer(0)
	place(r2.VENT_X - 260, r2.ground)
	r2._spring(null)
	r2.hound.set_physics_process(false)
	r2.hound._start_tell(world.player)
	r2._physics_process(0.0)
	await shoot("r2-pounce-hint", Vector2(r2.VENT_X - 200, 360), 0)
