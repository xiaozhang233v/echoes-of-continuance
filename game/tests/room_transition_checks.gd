extends "res://tests/hound_interaction_checks.gd"
## Exercise the real vertical-slice entry triggers and sample both wipe phases.

var slice
var changes: Array = []


func run() -> void:
	slice = load("res://slice/vertical_slice.tscn").instantiate()
	slice.testing = true
	root.add_child(slice)
	if not slice.has_method("play_room_wipe"):
		check(false, "room transitions provide a black wipe")
	else:
		slice.room_changed.connect(func(old: StringName, next: StringName) -> void:
			changes.append([old, next, slice.hud.wipe]))
		await test_first_entry_no_wipe()
		await test_camera_shake_at_door()
		await test_total_duration()
		await test_right_door_wipes()
		await test_back_door_wipes_left_to_right()
		await test_door_during_dodge()
		await test_door_during_hit_stop()
		await test_door_oscillation()
		await test_inputs_ignored_during_wipe()
		await test_enemy_stays_behind()
		await test_room_mechanisms_pause()
		await test_scene_exit_during_wipe()
	print("ROOM TRANSITION CHECKS ", "PASSED" if failures.is_empty() else "FAILED", " (", checks, ")")
	if is_instance_valid(slice):
		slice.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)


func view_inside_current_room() -> bool:
	var camera: GameCamera = slice.camera
	var size := camera.get_viewport_rect().size
	var view := Rect2(camera.get_screen_center_position() - size / 2.0, size)
	return slice.rooms[slice.current_room].frame_rect.grow(0.01).encloses(view)


func test_first_entry_no_wipe() -> void:
	for i in 5:
		await physics_frame
		check(not slice.room_wipe_active and slice.hud.wipe == 0.0, "first entry has no covering wipe")
	check(slice.current_room == &"r1" and changes.is_empty(), "initial room is R1")


func test_camera_shake_at_door() -> void:
	slice.player.position.x = slice.rooms[&"r1"].x1 - 40
	slice.camera.snap_to_target()
	slice.camera.add_trauma(1.0)
	for i in 18:
		await physics_frame
		check(view_inside_current_room(), "impact shake stays inside the current room at the door")


func test_total_duration() -> void:
	# Start timing at the call itself. A physics-frame observer of a crossed
	# door can first see it several physics ticks into a busy render frame.
	await process_frame
	var start := Engine.get_physics_frames()
	await slice.play_room_wipe(func() -> void: pass)
	var ticks := Engine.get_physics_frames() - start
	var expected := ceili((slice.room_wipe_cover + slice.room_wipe_reveal) * 60.0)
	check(absi(ticks - expected) <= 2, "wipe lasts %d ticks (expected %d +/- 2)" % [ticks, expected])


func walk_across(id: StringName, direction: int) -> void:
	var room: SliceRoom = slice.rooms[id]
	var edge := room.x0 if direction > 0 else room.x1
	var action := &"move_right" if direction > 0 else &"move_left"
	slice.player.position = Vector2(edge - direction * 35, room.ground - slice.player.body_size.y / 2.0)
	slice.player.velocity = Vector2.ZERO
	slice.player.reset_physics_interpolation()
	slice.camera.snap_to_target()
	Input.action_press(action)
	for i in 90:
		await physics_frame
		if slice.room_wipe_active:
			break
		check(view_inside_current_room(), "approach stays within the current frame")
	Input.action_release(action)
	check(slice.room_wipe_active, "crossing starts the wipe into %s" % id)


func observe_wipe(old: StringName, next: StringName) -> void:
	var at: Vector2 = slice.player.position
	var last := 0.0
	var black_seen := false
	var reveal_seen := false
	for i in 300:
		if not slice.room_wipe_active:
			break
		var wipe: float = slice.hud.wipe
		check(wipe >= last, "wipe always moves left to right")
		check(slice.gameplay_frozen and slice.player.position == at, "wipe freezes Elias")
		var overlay: ColorRect = slice.hud._wipe_rect
		var size: Vector2 = overlay.get_parent_control().size
		var left := maxf(wipe - 1.0, 0.0) * size.x
		var right := minf(wipe, 1.0) * size.x
		check(overlay.color == Color.BLACK and overlay.visible == (wipe > 0.0)
				and overlay.get_rect().is_equal_approx(Rect2(left, 0.0, right - left, size.y))
				and overlay.get_index() > slice.hud.quit_button.get_index(), "black rectangle covers HUD from the left")
		if wipe < 1.0:
			check(slice.current_room == old, "old room remains until black")
		else:
			check(slice.current_room == next and slice.camera.bounds == slice.rooms[next].frame_rect,
					"camera and room switch together under black")
			black_seen = black_seen or wipe == 1.0
			reveal_seen = reveal_seen or wipe > 1.0
		last = wipe
		await process_frame
	check(black_seen and reveal_seen, "both full black and reveal were sampled")
	check(not changes.is_empty() and changes.back() == [old, next, 1.0], "room_changed fires at black")
	check(not slice.gameplay_frozen and slice.hud.wipe == 0.0, "wipe releases gameplay")
	check(view_inside_current_room() and slice.player.is_visible_in_tree(), "destination view and player visible")


func test_right_door_wipes() -> void:
	await walk_across(&"r2", 1)
	await observe_wipe(&"r1", &"r2")
	var edge: float = slice.rooms[&"r2"].x0
	check(slice.player.position.x >= edge and slice.player.position.x <= edge + 200, "R2 entry position")


func test_back_door_wipes_left_to_right() -> void:
	slice.reduced_motion = true
	await walk_across(&"r1", -1)
	await observe_wipe(&"r2", &"r1")
	var edge: float = slice.rooms[&"r1"].x1
	check(slice.player.position.x < edge and slice.player.position.x >= edge - 200, "R1 return position")
	slice.reduced_motion = false


func test_door_during_dodge() -> void:
	for state in [&"dodge", &"attack", &"air"]:
		var room: SliceRoom = slice.rooms[&"r1"]
		slice.player.position = Vector2(room.x1 - 30, room.ground - slice.player.body_size.y / 2.0)
		await frames(3)
		match state:
			&"dodge": slice.player.request_dodge(1)
			&"attack": slice.player.request_attack(1)
			&"air":
				Input.action_press(&"jump")
				await frames(3)
				Input.action_release(&"jump")
		# Move the centre just across the real entry trigger with the action active.
		slice.player.position.x = room.x1 + 2
		check(await until(func() -> bool: return slice.room_wipe_active, 3) >= 0, "%s crossing starts" % state)
		var action: StringName = slice.player.action_state()
		var clock: float = slice.player.dodge_remaining if state == &"dodge" else slice.player.attack_time
		var velocity: Vector2 = slice.player.velocity
		check(action in [&"dodge", &"attack_1", &"rising"], "action was active at crossing: %s (%s)" % [state, action])
		await observe_wipe(&"r1", &"r2")
		check(slice.player.action_state() == action and slice.player.velocity == velocity, "action survives wipe: %s" % state)
		check(clock == (slice.player.dodge_remaining if state == &"dodge" else slice.player.attack_time),
				"action clock survives wipe: %s" % state)
		await frames(70)
		check(slice.player.can_act(), "input recovers after %s" % state)
		await walk_across(&"r1", -1)
		await observe_wipe(&"r2", &"r1")


func test_door_during_hit_stop() -> void:
	for release_early in [true, false]:
		slice.fx.hit_stop_changed.emit(true)
		slice.rooms[&"r2"]._on_entered(null)
		check(slice.room_wipe_active and slice.gameplay_frozen, "door overlaps active hit-stop")
		if release_early:
			slice.fx.hit_stop_changed.emit(false)
			check(slice.gameplay_frozen, "hit-stop ending early preserves the wipe freeze")
		await until(func() -> bool: return not slice.room_wipe_active, 120)
		check(slice.gameplay_frozen == (not release_early), "only outstanding hit-stop keeps freeze")
		slice.fx.hit_stop_changed.emit(false)
		check(not slice.gameplay_frozen and slice.player.is_physics_processing(), "both freezes released")
		slice.rooms[&"r1"]._on_entered(null)
		await until(func() -> bool: return not slice.room_wipe_active, 120)


func test_door_oscillation() -> void:
	var before := changes.size()
	for i in 4:
		var next := &"r2" if i % 2 == 0 else &"r1"
		await walk_across(next, 1 if next == &"r2" else -1)
		slice.rooms[next]._on_entered(null)
		await until(func() -> bool: return not slice.room_wipe_active, 120)
		check(changes.size() == before + i + 1 and not slice.gameplay_frozen,
				"each boundary crossing commits once and releases the freeze")


func test_inputs_ignored_during_wipe() -> void:
	var uses := [0]
	var spot: SliceInteractable = slice.rooms[&"r2"].interactable(&"wipe_test", slice.player.position,
			"", func(_item: SliceInteractable) -> void: uses[0] += 1, 3, 400.0)
	slice.anchor_acquired = true
	for action in [&"interact", &"switch_layer", &"attack"]:
		slice.play_room_wipe(func() -> void: pass)
		await frames(2)
		var press := InputEventAction.new()
		press.action = action
		press.pressed = true
		slice._unhandled_input(press)
		Input.action_press(action)
		check(not slice.pending_actions.has(action), "%s tap is not buffered" % action)
		await until(func() -> bool: return not slice.room_wipe_active, 120)
		await frames(3)
		check(uses[0] == 0 and slice.current_layer == 0 and slice.player.combo_step == 0,
				"%s held through reveal has no effect" % action)
		Input.action_release(action)
		await frames(2)
	slice.interactables.erase(spot)
	spot.queue_free()


func test_enemy_stays_behind() -> void:
	# Reload a cleared room: the exit stays open while its scout respawns.
	slice.cleared_encounters[&"c1"] = true
	slice.begin_at(&"r2")
	await frames(4)
	var scout: HoundVariant = slice.rooms[&"r2"].scout
	var edge: float = slice.rooms[&"r3"].x0
	slice.player.position.x = edge - 40.0
	scout.position = Vector2(edge - 300, slice.rooms[&"r2"].ground - scout.body_size.y / 2.0)
	check(await until(func() -> bool: return scout.action_state() == &"chase", 120) >= 0, "R2 scout pursues Elias")
	await walk_across(&"r3", 1)
	await until(func() -> bool: return not slice.room_wipe_active, 120)
	await frames(60)
	check(scout.action_state() in [&"guard", &"search"] and scout.position.x < edge,
			"old-room scout loses pursuit and stays in R2 (%s)" % scout.action_state())


func test_room_mechanisms_pause() -> void:
	slice.begin_at(&"r5")
	var staff = slice.rooms[&"r5"]
	var transfer = slice.rooms[&"r4"]
	transfer._collapse()
	staff.power_pulse_seconds = 0.05
	for action in staff.SEQUENCE:
		staff._operate(null, action)
	var floor_y: float = transfer.platform_art[0].position.y
	slice.play_room_wipe(func() -> void: pass)
	for i in 8:
		await physics_frame
		check(not staff.is_powered and transfer.platform_art[0].position.y == floor_y,
				"power pulse and falling platform hold during wipe")
	await until(func() -> bool: return not slice.room_wipe_active, 120)
	await frames(10)
	check(staff.is_powered and transfer.platform_art[0].position.y > floor_y, "room mechanisms resume")


func test_scene_exit_during_wipe() -> void:
	var holder := Node2D.new()
	root.add_child(holder)
	slice.play_room_wipe(func() -> void: pass)
	slice.reparent(holder, false)  # PixelDisplay adopts the live starting scene.
	check(paused and slice.room_wipe_active, "reparenting keeps the wipe freeze")
	holder.queue_free()
	await process_frame
	await process_frame
	check(not paused, "removing the world releases the wipe's tree pause")
