extends SceneTree
## ONE windowed launch that captures every review screenshot of the slice
## graybox and quits by itself (the lead's rule: no repeated windows).
## Headless, it runs the same staging and prints the shot list without
## saving, so the script can be fixed without opening a window.
##   godot --path game --windowed -s res://tests/capture_vertical_slice.gd -- --window=1920x1080
## Output: production/qa/evidence/vertical-slice-graybox/NN-name.png
## Stage 3 only: -- --stage3 --window=1280x720 (real renderer required).
## Staging: Elias is placed with begin_at() and given invulnerability where a
## shot needs a moment of combat; layer switches, puzzles and enemies are the
## real game.

var out_dir := ""
var world: VerticalSlice
var display: Node
var shots: Array[String] = []
var headless := false
var stage3 := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	headless = DisplayServer.get_name() == "headless"
	var window := Vector2i(1920, 1080)
	for arg in OS.get_cmdline_user_args():
		if arg == "--stage3":
			stage3 = true
		elif arg.begins_with("--window="):
			var parts := arg.trim_prefix("--window=").split("x")
			window = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	if out_dir.is_empty():
		out_dir = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/slice-review-2026-11-03/stage-3" if stage3 else "../production/qa/evidence/vertical-slice-graybox")
	if stage3 and headless:
		push_error("Stage 3 evidence requires a real window renderer.")
		quit(1)
		return
	if not headless:
		DirAccess.make_dir_recursive_absolute(out_dir)
		root.get_window().size = window
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	if stage3:
		await shoot_stage3_r5()
		await shoot_stage3_r7()
		print("CAPTURE_STAGE3 %d window-rendered shots saved -> %s" % [shots.size(), out_dir])
		quit()
		return
	await shoot_r1()
	await shoot_r2()
	await shoot_r3()
	await shoot_r4()
	await shoot_r5()
	await shoot_r6()
	await shoot_r7()
	await shoot_pairs_late()
	await shoot_r8()
	print("CAPTURE_VERTICAL_SLICE %d shots %s -> %s" % [shots.size(), "planned (headless)" if headless else "saved", out_dir])
	quit()


func load_slice(room: StringName) -> void:
	if is_instance_valid(world):
		world.queue_free()
		await process_frame
	Engine.time_scale = 1.0
	for action in ["move_left", "move_right", "jump", "attack", "dodge", "push", "switch_layer", "interact"]:
		Input.action_release(action)
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = stage3
	if room != &"r1":
		world.skip_intro = true
	if display.container == null and not headless:
		root.add_child(world)
		current_scene = world
		display.adopt(world)
	elif not headless:
		display.viewport.add_child(world)
	else:
		root.add_child(world)
	await physics(3)
	if room != &"r1":
		world.begin_at(room)
	await physics(3)
	if stage3:
		world.testing = false
		world.player.invulnerability = 999.0
		world.hud.message_time = 0.0


func physics(count: int) -> void:
	for i in count:
		await physics_frame


func until(condition: Callable, limit := 900) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
	print("CAPTURE_VERTICAL_SLICE timeout")
	return false


func save(shot: String) -> void:
	shots.append(shot)
	if headless:
		print("shot ", shots.size(), " ", shot, "  @ ", world.player.global_position, " layer ", world.current_layer)
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(out_dir.path_join("%02d-%s.png" % [shots.size(), shot]))


func place(x: float, ground: float, facing := 1, layer := 0) -> void:
	var p := world.player
	world.current_layer = layer
	p.current_layer = layer
	p.collision_mask = 1 << layer
	world.apply_layer()
	world.backdrop.memory = layer == 1
	p.position = Vector2(x, ground - p.body_size.y / 2.0)
	p.velocity = Vector2.ZERO
	p.facing = facing
	p.reset_physics_interpolation()
	world.camera.snap_to_target()


func walk(action: StringName, count: int) -> void:
	Input.action_press(action)
	await physics(count)
	Input.action_release(action)


func shoot_r1() -> void:
	await load_slice(&"r1")
	var r = world.rooms[&"r1"]
	await physics(50)
	await save("r1-intro-lamps-failing")
	await until(func() -> bool: return r.intro_done, 400)
	await save("r1-pod-open-awake")
	place(r.CABLE_X - 150, 600)
	await walk(&"move_right", 30)
	await physics(4)
	await save("r1-cable-bounce-slide-hint")


## The same spot in both layers (kit twins line up piece for piece).
func pair(room: StringName, x: float, ground: float, shot: String) -> void:
	await load_slice(room)
	world.anchor_acquired = true
	for enemy in world.enemies:
		enemy.set_physics_process(false)
	place(x, ground, 1, 0)
	await physics(40)
	await save(shot + "-present")
	place(x, ground, 1, 1)
	await physics(40)
	await save(shot + "-memory")


func shoot_r2() -> void:
	await pair(&"r2", 2420.0, 600, "r2-same-spot")
	await load_slice(&"r2")
	var r = world.rooms[&"r2"]
	place(r.AMBUSH_X - 60, 600)
	await walk(&"move_right", 20)
	await physics(10)
	await save("r2-vent-ambush")
	world.player.invulnerability = 60.0
	await until(func() -> bool: return is_instance_valid(r.hound) and r.hound.action_state() == &"tell" and r.hound.visual.event_active(&"flash_amber"), 600)
	await save("r2-hound-tell-dodge-hint")


func shoot_r3() -> void:
	await load_slice(&"r3")
	var r = world.rooms[&"r3"]
	place(r.x0 + 200, 600)
	await physics(20)
	await save("r3-doorway-sees-anchor")
	place(r.BENCH_X - 60, 600)
	world.interact()
	world.hud.close_card()
	await physics(10)
	place(r.DOORWAY_X - 80, 600)
	await physics(10)
	world.try_switch_layer()
	for t in [0.3]:
		world.seam.hold_at(t)
		await process_frame
		await save("r3-first-switch-seam")
	world.seam.resume()
	await physics(30)
	await save("r3-memory-lab-researchers")
	place(r.SLAB_X + 120, 600, 1, 1)
	await physics(4)
	world.cooldown_remaining = 0.0
	world.try_switch_layer()
	await physics(2)
	await save("r3-refused-switch-outline")


func shoot_r4() -> void:
	await load_slice(&"r4")
	var r = world.rooms[&"r4"]
	world.anchor_acquired = true
	place(r.FAULT.x - 300, 600)
	Input.action_press(&"move_right")
	await until(func() -> bool: return world.player.global_position.x >= r.FAULT.x - 12, 200)
	Input.action_press(&"jump")
	await physics(12)
	world.cooldown_remaining = 0.0
	world.try_switch_layer()
	world.seam.hold_at(0.25)
	await process_frame
	await save("r4-mid-air-switch-over-fault")
	world.seam.resume()
	Input.action_release(&"jump")
	await until(func() -> bool: return world.player.is_on_floor(), 120)
	Input.action_release(&"move_right")
	await physics(10)
	await save("r4-memory-floor-gate-ahead")
	place((r.PLATFORM.x + r.PLATFORM.y) / 2.0, 600)
	await physics(40)
	await save("r4-platform-creak")
	await until(func() -> bool: return r.collapsed, 200)
	await physics(6)
	await save("r4-platform-collapse")


func shoot_r5() -> void:
	await load_slice(&"r5")
	var r = world.rooms[&"r5"]
	place(r.PANEL_X - 200, 600)
	await physics(10)
	await save("r5-present-panel")
	place(r.PANEL_X - 200, 600, 1, 1)
	r.staff.restart()
	await until(func() -> bool: return r.staff.pose() == "reach", 600)
	await physics(20)
	await save("r5-memory-shift-lead-at-panel")


func shoot_r6() -> void:
	await load_slice(&"r6")
	var r = world.rooms[&"r6"]
	place(r.x0 + 200, 600)
	await physics(20)
	r.power_on()
	await physics(int(r.LAMP_STEP * 60 * 3))
	await save("r6-lights-coming-on")
	await physics(90)
	await save("r6-hounds-awake")
	world.player.invulnerability = 60.0
	var hound: PatrolHound = r.hounds[0]
	r.hounds[1].set_physics_process(false)
	hound.position = Vector2(r.PUDDLE.y + 30, 560)
	place(r.PUDDLE.y + 130, 600, -1)
	await physics(3)
	hound.stagger(world.player.global_position)
	await until(func() -> bool: return hound.action_state() == &"shocked", 60)
	await physics(10)
	await save("r6-hound-shocked-in-puddle")
	await load_slice(&"r6")
	r = world.rooms[&"r6"]
	world.anchor_acquired = true
	world.player.invulnerability = 60.0
	place(r.BULWARK_X - 200, 600)
	await until(func() -> bool: return r.bulwark.action_state() == &"tell", 400)
	await physics(20)
	await save("r6-bulwark-tell")
	place(r.LEVER_X - 40, 600)
	await until(func() -> bool: return r.bulwark.hurtbox().position.x < r.HATCH.y - 20, 900)
	r.hatch.open()
	await physics(12)
	await save("r6-hatch-drops-bulwark")
	await until(func() -> bool: return r.bulwark.action_state() == &"gone", 200)
	await physics(3)
	await save("r6-overload-in-pit")


func shoot_pairs_late() -> void:
	await pair(&"r6", 14080.0, 600, "r6-hatch-same-spot")
	await pair(&"r8", 18700.0, 0, "r8-overlook-same-spot")


func shoot_r7() -> void:
	await load_slice(&"r7")
	var r = world.rooms[&"r7"]
	for id in [&"power", &"distributor"]:
		r._operate(null, id)
	await until(func() -> bool: return is_equal_approx(r.bridge.position.y, r.F2), 200)
	place(r.BRIDGE.x + 100, r.F2)
	await physics(30)
	await save("r7-on-the-raised-bridge")
	place(r.WEST_STAIRS.x + 120, r.F1, 1, 1)
	await physics(60)
	await save("r7-memory-engineer-stairs")


## Frames the mechanism without changing gameplay state or collision.
func stage3_view(centre: Vector2, scale := 1.0) -> void:
	world.camera.set_physics_process(false)
	world.camera.zoom = Vector2.ONE * scale
	world.camera.global_position = centre
	world.camera.offset = Vector2.ZERO
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()


func shoot_stage3_r5() -> void:
	await load_slice(&"r5")
	var r = world.rooms[&"r5"]
	place(r.PANEL_X - 160, r.ground)
	stage3_view(Vector2(r.PANEL_X + 120, 360))
	await physics(60)
	await save("r5-initial")
	r._operate(null, &"a")
	await physics(2)
	await save("r5-a-closed")
	r._operate(null, &"c")
	await physics(2)
	await save("r5-a-c-closed")
	stage3_view(Vector2((r.PANEL_X + r.DOOR_X) / 2.0, 360), 0.7)
	r._operate(null, &"lever")
	await physics(30)
	await save("r5-power-pulse-halfway")
	assert(await until(func() -> bool: return r.is_powered, 120), "R5 power pulse did not finish")
	await physics(80)
	await save("r5-power-restored")
	# A fresh unsolved panel is required to show the real trip sequence.
	await load_slice(&"r5")
	r = world.rooms[&"r5"]
	place(r.PANEL_X - 160, r.ground)
	stage3_view(Vector2(r.PANEL_X + 120, 360))
	await physics(60)
	r._operate(null, &"a")
	r._operate(null, &"c")
	r._operate(null, &"b")
	await physics(2)
	await save("r5-breaker-b-tripped")
	place(r.PANEL_X - 180, r.ground, 1, 1)
	r.staff.restart()
	r._memory_action(&"reset")
	stage3_view(Vector2(r.PANEL_X + 120, 360))
	assert(await until(func() -> bool: return r.staff.pose() == "reach", 600), "R5 demonstration did not reach the panel")
	await physics(20)
	await save("r5-memory-demonstration")


func shoot_stage3_r7() -> void:
	await load_slice(&"r7")
	var r = world.rooms[&"r7"]
	place(r.POWER - 90, r.F1)
	stage3_view(Vector2(r.POWER + 200, 350))
	await physics(60)
	await save("r7-initial")
	r._operate(null, &"power")
	await physics(75)
	await save("r7-power-on")
	place(r.DISTRIBUTOR - 20, r.F2)
	stage3_view(Vector2(r.PIN + 180, 210))
	r._operate(null, &"distributor")
	assert(await until(func() -> bool: return is_equal_approx(r.bridge.position.y, r.F2), 200), "R7 bridge did not reach F2")
	await physics(4)
	await save("r7-bridge-raised")
	r._operate(null, &"distributor")
	await physics(2)
	await save("r7-reroute-refused")
	r._operate(null, &"pin")
	await physics(24)
	await save("r7-pin-inserted")
	# Enable the real hint camera for the first gate opening.
	world.camera.set_physics_process(true)
	world.camera.snap_to_target()
	r._operate(null, &"distributor")
	assert(await until(func() -> bool: return world.camera.target != world.player, 150), "R7 first opening did not start the camera hint")
	await physics(30)
	await save("r7-gate-camera-hint")
	assert(await until(func() -> bool: return world.camera.target == world.player, 150), "R7 camera hint did not restore its target")
	stage3_view(Vector2(r.GATE.position.x - 280, -130))
	await physics(4)
	await save("r7-gate-open")
	stage3_view(Vector2(16870, 100), 0.48)
	await physics(4)
	await save("r7-supplied-lines-overview")
	r._operate(null, &"power")
	await physics(75)
	await save("r7-power-off-bridge-held-gate-closed")
	place(r.DISTRIBUTOR - 20, r.F2, 1, 1)
	stage3_view(Vector2(r.PIN + 180, 210))
	# Replay the actual engineer routine, capturing while the demo bridge is up.
	r.engineer.restart()
	r._memory_action(&"reset")
	var actions: Array[StringName] = []
	r.engineer.acted.connect(func(action: StringName) -> void: actions.append(action))
	assert(await until(func() -> bool: return actions.has(&"pin"), 1500), "R7 engineer did not demonstrate the raised bridge and pin")
	await physics(24)
	await save("r7-memory-bridge-demonstration")
	stage3_view(Vector2(16870, 100), 0.48)
	await physics(4)
	await save("r7-memory-lines-overview")


func shoot_r8() -> void:
	await load_slice(&"r8")
	var r = world.rooms[&"r8"]
	await walk(&"move_right", 150)
	await physics(10)
	await save("r8-overlook-city-argus")
	Input.action_press(&"move_right")
	await until(func() -> bool: return r.ended, 400)
	Input.action_release(&"move_right")
	await until(func() -> bool: return world.hud.fade >= 1.0, 200)
	await save("r8-end-card")
