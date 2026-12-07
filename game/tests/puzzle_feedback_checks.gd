extends SceneTree
## Stage 3: real R5/R7 interactions, timed feedback, recovery and demonstrations.
## godot --headless --path game -s res://tests/puzzle_feedback_checks.gd

var world: VerticalSlice
var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: " + label)


func load_slice() -> void:
	if is_instance_valid(world):
		world.queue_free()
		await process_frame
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await process_frame
	world.set_physics_process(false)
	for child in world.find_children("*", "", true, false):
		child.set_physics_process(false)
	world.player.invulnerability = 1000.0


func layer(value: int) -> void:
	world.current_layer = value
	world.player.current_layer = value
	world.player.collision_mask = world.body_mask(value)
	world.apply_layer()
	world.layer_changed.emit(value)


func spot(room: SliceRoom, id: StringName) -> SliceInteractable:
	for item in world.interactables:
		if item.get_parent() == room and item.id == id:
			return item
	return null


func prompt(room: SliceRoom, id: StringName) -> String:
	var item := spot(room, id)
	return item.prompt if item else ""


func use(room: SliceRoom, id: StringName) -> void:
	room.call("_operate", null, id)


func tick_room(room: SliceRoom, count := 1) -> void:
	for i in count:
		# AnimatableBody2D commits requested transforms on the physics step.
		await physics_frame
		room.call("_physics_process", 1.0 / 60.0)
		for zone in world.triggers:
			zone.test(world.player.hurt_rect(), world.current_layer)
		await process_frame
	# Let the final requested transform reach the physics server as well.
	await physics_frame
	await process_frame


func wait_seconds(seconds: float) -> void:
	await create_timer(seconds).timeout


func sparks_at(at: Vector2) -> bool:
	for effect in world.fx.get_children():
		if effect is CPUParticles2D and effect.global_position.distance_to(at) < 16.0:
			return true
	return false


func test_camera_hint() -> void:
	await load_slice()
	var room = world.rooms[&"r5"]
	world.current_room = &"r5"
	check(room.has_method("hint_camera"), "Room camera hint is available")
	if not room.has_method("hint_camera"):
		return
	var original: Node2D = world.camera.target
	world.camera.bounds = room.frame_rect
	var original_bounds: Rect2 = world.camera.bounds
	var at := Vector2(room.DOOR_X, room.ground - 100)
	world.player.move_speed_scale = 0.7
	room.call("hint_camera", at, 0.1)
	check(world.camera.target == original and is_equal_approx(world.player.move_speed_scale, 0.7), "Testing mode skips camera and movement lock")
	world.testing = false
	world.reduced_motion = true
	room.call("hint_camera", at, 0.1)
	check(world.camera.target == original and is_equal_approx(world.player.move_speed_scale, 0.7), "Reduced motion skips camera and movement lock")
	world.reduced_motion = false
	room.call("hint_camera", at, 0.1)
	check(world.camera.target != original and world.camera.target.global_position == at and is_zero_approx(world.player.move_speed_scale), "Camera hint targets the requested object and holds movement")
	world.camera.snap_to_target()
	var target_offset: Vector2 = at - world.camera.global_position
	var central_half: Vector2 = world.camera.get_viewport_rect().size / world.camera.zoom / 4.0
	check(absf(target_offset.x) <= central_half.x and absf(target_offset.y) <= central_half.y, "Camera hint frames the remote door in the central half of the viewport")
	await wait_seconds(0.2)
	check(world.camera.target == original and is_equal_approx(world.player.move_speed_scale, 0.7), "Camera hint restores the original target and movement scale")
	check(world.camera.bounds == original_bounds, "Camera hint restores original room framing bounds")
	world.testing = true


func test_demo(room: SliceRoom, actor: BehaviorModel, id: StringName) -> void:
	world.current_room = id
	world.player.position = Vector2(room.x0 + 180, room.ground - 60)
	layer(0)
	actor._index = 2
	actor._x = -100.0
	room.entered()
	check(actor._index == 0 and is_equal_approx(actor._x, actor.routine[0].x), str(id) + " entered restarts the first demonstration step")
	actor._index = 2
	layer(1)
	check(actor._index == 0, str(id) + " first Memory visit restarts demonstration")
	actor._index = 2
	layer(0)
	layer(1)
	check(actor._index == 2, str(id) + " second Memory visit preserves demonstration progress")
	var replay: SliceInteractable
	for item in world.interactables:
		if item.get_parent() == room and item.layers == 2:
			replay = item
	check(replay != null, str(id) + " has a Memory-only replay terminal")
	if replay:
		replay.used.emit(replay)
		check(actor._index == 0, str(id) + " replay terminal restarts demonstration")
	layer(0)


func visible_rect(art: Sprite2D) -> Rect2:
	if not art.is_visible_in_tree():
		return Rect2()
	return art.global_transform * art.get_rect()


func check_door_reveal(id: String, focus: Vector2, head: float, art: Sprite2D, body: CollisionObject2D) -> void:
	var rate := Engine.physics_ticks_per_second
	var arrived := -1
	var opening := -1
	var opened := -1
	var returned := -1
	var closed := visible_rect(art)
	var clipped := true
	var released := -1
	var intermediate_heights := {}
	var quarter_travel := -1.0
	var three_quarter_travel := -1.0
	for frame in range(rate * 3):
		await physics_frame
		if arrived < 0 and world.camera.get_screen_center_position().distance_to(focus) <= 8.0:
			arrived = frame
		var rect := visible_rect(art)
		clipped = clipped and (not rect.has_area() or rect.position.y >= head - 0.01)
		if body.collision_layer == 0 and released < 0:
			released = frame
		if rect != closed and opening < 0:
			opening = frame
		if rect.has_area() and rect != closed:
			intermediate_heights[snappedf(rect.end.y, 0.1)] = true
			var travel := (closed.end.y - rect.end.y) / (closed.end.y - head)
			if frame - opening == roundi(rate * 0.25):
				quarter_travel = travel
			if frame - opening == roundi(rate * 0.75):
				three_quarter_travel = travel
		if not rect.has_area() and opened < 0:
			opened = frame
		if opening >= 0 and world.camera.target == world.player:
			returned = frame
			break
	var timeout := ceili(0.8 * rate)
	var due := mini(arrived, timeout) if arrived >= 0 else timeout
	# A physics observer can see the camera callback and a committed gate transform on adjacent ticks.
	check(opening >= due - 1 and opening <= due + 2, id + " door starts at camera arrival or the 0.8 s timeout")
	if id != "R7":
		check(arrived >= 0 and arrived < timeout - 2, id + " camera reaches the door before the timeout")
		check(quarter_travel > 0.0 and quarter_travel < 0.23 and three_quarter_travel > 0.77 and three_quarter_travel < 1.0, id + " eases into and out of the slide")
	else:
		check((arrived < 0 or arrived >= timeout) and absi(opening - timeout) <= 2, "R7 starts at the timeout when the camera stays outside the arrival radius")
	check(released >= due - 1 and absi(released - opening) <= 2, id + " releases collision as the slide starts")
	check(clipped, id + " visible art stays below the head throughout opening")
	check(intermediate_heights.size() >= 10 and opening >= 0 and opened - opening >= ceili(0.95 * rate), id + " shows a continuous slide lasting at least 0.95 s")
	check(opened >= 0 and returned - opened >= ceili(0.8 * rate), "%s camera holds the fully open door for 0.8 s (open frame %d, return %d)" % [id, opened, returned])


func centre_camera() -> void:
	world.camera.look_ahead = 0.0
	world.camera.frame_offset = Vector2.ZERO
	world.camera.vertical_dead_zone = 0.0
	world.camera.snap_to_target()
	world.camera.set_physics_process(true)


func door_sprite(at_x: float) -> Sprite2D:
	for art: Sprite2D in world.find_children("*", "Sprite2D", true, false):
		if art.texture and "prop_blast_door_closed_" in art.texture.resource_path and art.is_visible_in_tree():
			var rect := visible_rect(art)
			if rect.position.x <= at_x and at_x < rect.end.x:
				return art
	return null


func solid_at(at: Vector2, bits: int) -> StaticBody2D:
	for body: StaticBody2D in world.find_children("*", "StaticBody2D", true, false):
		if body.collision_layer == bits:
			for child in body.get_children():
				if child is CollisionShape2D and child.shape is RectangleShape2D:
					var bounds: Rect2 = child.global_transform * child.shape.get_rect()
					if bounds.has_point(at):
						return body
	return null


func test_combat_door(id: StringName) -> void:
	await load_slice()
	world.begin_at(id)
	var room = world.rooms[id]
	var head: float = room.ground - SliceLayout.DOOR_HEIGHT
	var focus := Vector2(room.x1, (room.ground + head) / 2.0)
	var body := solid_at(focus, 3)
	var art := door_sprite(room.x1)
	check(body != null and art != null, str(id) + " starts with closed art and a solid two-layer exit")
	if not body or not art:
		return
	world.player.position = focus - Vector2(220, 0)
	centre_camera()
	world.testing = false
	world.reduced_motion = false
	room.set_physics_process(true)
	if id == &"r2":
		room._spring(null)
		room.scout.state = HoundVariant.State.GONE
		world._check_encounter_cleared()
		await physics_frame
		check(body.collision_layer == 3 and not world.cleared_encounters.has(&"c1"), "R2 remains locked while the ambush hound survives")
		room.hound.state = PatrolHound.State.GONE
		world._check_encounter_cleared()
	else:
		world.cleared_encounters[&"c2"] = true
		await physics_frame
		await physics_frame
		check(body.collision_layer == 3 and visible_rect(art).has_area() and world.camera.target == world.player, "R6 remains shut with only c2 cleared")
		world.cleared_encounters[&"c3"] = true
	await check_door_reveal(str(id).to_upper(), focus, head, art, body)
	world.respawn()
	check(body.collision_layer == 0 and not visible_rect(art).has_area(), str(id) + " exit remains open after respawn")
	world.testing = true
	world.begin_at(&"r3")
	world.begin_at(id)
	check(body.collision_layer == 0 and not visible_rect(art).has_area() and world.camera.target == world.player, str(id) + " re-entry preserves the open exit")


func test_combat_door_interruptions() -> void:
	for id: StringName in [&"r2", &"r6"]:
		await load_slice()
		world.begin_at(id)
		var room = world.rooms[id]
		var focus := Vector2(room.x1, room.ground - SliceLayout.DOOR_HEIGHT / 2.0)
		var body := solid_at(focus, 3)
		var art := door_sprite(room.x1)
		if not body or not art:
			continue
		var closed := visible_rect(art)
		room.set_physics_process(true)
		world.testing = false
		world.reduced_motion = false
		centre_camera()
		if id == &"r2":
			world.cleared_encounters[&"c1"] = true
			await physics_frame
			await physics_frame
			check(world.camera.target != world.player and body.collision_layer == 3, "R2 interrupted pan starts with the door shut")
			world.player.health = 0
			world.player.died.emit()
			await physics_frame
			await physics_frame
			check(body.collision_layer == 0 and not visible_rect(art).has_area(), "Death during the R2 pan immediately finishes the exit")
			world.respawn()
		else:
			world.cleared_encounters[&"c2"] = true
			world.cleared_encounters[&"c3"] = true
			for frame in range(Engine.physics_ticks_per_second * 2):
				await physics_frame
				if body.collision_layer == 0 and visible_rect(art) != closed:
					break
			check(body.collision_layer == 0 and visible_rect(art).has_area(), "R6 interruption occurs during the slide")
			world.begin_at(&"r7")
			check(body.collision_layer == 0 and not visible_rect(art).has_area() and world.camera.target == world.player, "Leaving R6 during the slide finishes the exit and restores the camera")


func test_combat_door_shortcuts() -> void:
	await load_slice()
	var r2 = world.rooms[&"r2"]
	var focus := Vector2(r2.x1, r2.ground - SliceLayout.DOOR_HEIGHT / 2.0)
	var art := door_sprite(r2.x1)
	var body := solid_at(focus, 3)
	if art and body:
		world.cleared_encounters[&"c1"] = true
		world.begin_at(&"r2")
		check(body.collision_layer == 0 and not visible_rect(art).has_area() and world.camera.target == world.player, "R2 loads open when c1 is already cleared")
	await load_slice()
	world.begin_at(&"r6")
	var r6 = world.rooms[&"r6"]
	focus = Vector2(r6.x1, r6.ground - SliceLayout.DOOR_HEIGHT / 2.0)
	body = solid_at(focus, 3)
	art = door_sprite(r6.x1)
	if not art or not body:
		return
	world.testing = false
	world.reduced_motion = true
	r6.set_physics_process(true)
	world.enter_encounter(&"c3")
	r6.bulwark.state = BulwarkHound.State.GONE
	world._check_encounter_cleared()
	await physics_frame
	await physics_frame
	check(body.collision_layer == 3 and world.camera.target == world.player, "Clearing c3 first leaves the exit shut")
	r6.gun.state = HoundVariant.State.GONE
	for hound in r6.hounds:
		hound.state = PatrolHound.State.GONE
	await physics_frame
	await physics_frame
	check(body.collision_layer == 0 and not visible_rect(art).has_area() and world.camera.target == world.player, "Reduced motion opens R6 immediately when the remaining c2 fighters are gone")


func test_memory_gantry() -> void:
	await load_slice()
	var room = world.rooms[&"r4"]
	var positions: Array[Vector2] = []
	layer(1)
	for art: Sprite2D in world.find_children("*", "Sprite2D", true, false):
		if art.texture and art.texture.resource_path.ends_with("env_outerlab_mem_gantry_platform_a.png") and art.is_visible_in_tree() and art.z_index == -1:
			positions.append(art.global_position)
	for x in [room.PLATFORM.x, room.PLATFORM.x + 300.0]:
		check(positions.has(Vector2(x, room.ground - 25)), "R4 Memory gantry platform at x=%d" % x)
	var expected := Rect2(room.PLATFORM.x, room.ground, room.PLATFORM.y - room.PLATFORM.x, 40)
	var body := solid_at(expected.get_center(), 2)
	var shape: CollisionShape2D = body.get_child(0) if body else null
	check(shape != null and shape.global_transform * shape.shape.get_rect() == expected, "R4 Memory gantry retains its original collider")


func test_machine_door_reveals() -> void:
	await load_slice()
	world.begin_at(&"r5")
	var room = world.rooms[&"r5"]
	world.testing = false
	world.reduced_motion = false
	world.player.position = Vector2(room.LEVER_X, room.ground - 60)
	# Centre this pan on its target to exercise arrival before the timeout.
	centre_camera()
	use(room, &"a")
	use(room, &"c")
	use(room, &"lever")
	await room.powered
	check(room.is_powered and world.rooms[&"r6"].powered and world.checkpoint_id == &"r5_power", "R5 restores R6 power and the checkpoint on the powered signal")
	var art := door_sprite(room.DOOR_X)
	check(art != null and room.door_body.collision_layer == 3, "R5 door is shut and solid on the powered signal")
	var focus := Vector2(room.DOOR_X, room.ground - SliceLayout.DOOR_HEIGHT / 2.0)
	if art:
		await check_door_reveal("R5", focus, room.ground - SliceLayout.DOOR_HEIGHT, art, room.door_body)

	await load_slice()
	world.begin_at(&"r7")
	room = world.rooms[&"r7"]
	world.player.position = Vector2(room.DISTRIBUTOR, room.F2 - 60)
	use(room, &"power")
	use(room, &"distributor")
	await tick_room(room, 65)
	use(room, &"pin")
	world.testing = false
	world.reduced_motion = false
	world.camera.snap_to_target()
	world.camera.set_physics_process(true)
	room.set_physics_process(true)
	use(room, &"distributor")
	await check_door_reveal("R7", room.GATE.get_center(), room.GATE.position.y, room.gate_art, room.gate)
	use(room, &"power")
	var clipped := true
	for frame in range(Engine.physics_ticks_per_second + 2):
		await physics_frame
		var rect := visible_rect(room.gate_art)
		clipped = clipped and (not rect.has_area() or rect.position.y >= room.GATE.position.y - 0.01)
	check(clipped and visible_rect(room.gate_art).has_area(), "R7 visible art stays below the head throughout closing")


func test_r5() -> void:
	await load_slice()
	var room = world.rooms[&"r5"]
	await test_demo(room, room.staff, &"r5")
	use(room, &"a")
	check(room.breaker_art[&"a"][1].visible, "R5 A closes visually on the interaction frame")
	check(sparks_at(Vector2(room.PANEL_X + room.BREAKERS[&"a"][1], room.ground - 50)), "R5 correct breaker sparks at its own contact")
	use(room, &"c")
	use(room, &"lever")
	check(room.get("powering") == true and not room.is_powered, "R5 lever starts a pending power pulse")
	check(room.lever_down.visible and not room.lever_up.visible, "R5 lever art drops immediately while powering")
	check(room.door_body.collision_layer == 3, "R5 service door stays closed before the pulse completes")
	var before: Array = room.progress.duplicate()
	use(room, &"b")
	check(room.progress == before, "R5 ignores breaker input while powering")
	await wait_seconds(0.45)
	check(not room.is_powered, "R5 power is not restored halfway through the pulse")
	await wait_seconds(0.8)
	check(room.is_powered and room.get("powering") == false, "R5 pulse completion restores power and ends input lock")
	check(room.door_body.collision_layer == 0, "R5 completion opens service door collision")
	room.reset_room()
	check(not room.is_powered and room.progress.is_empty(), "R5 respawn clears completed power")

	await load_slice()
	room = world.rooms[&"r5"]
	use(room, &"a")
	use(room, &"c")
	var prior_hint := world.hud.head_id()
	use(room, &"b")
	check(room.get("resetting") == true, "R5 wrong breaker begins a visible reset")
	check(world.hud.head_id() == prior_hint, "R5 wrong-breaker feedback preserves the active hint")
	check(sparks_at(Vector2(room.PANEL_X + room.BREAKERS[&"b"][1], room.ground - 50)), "R5 wrong-breaker sparks occur at B instead of panel center")
	check(room.progress == [&"a", &"c"], "R5 closed breakers remain visible at reset start")
	use(room, &"lever")
	check(not room.is_powered and room.progress == [&"a", &"c"], "R5 ignores lever input while resetting")
	await wait_seconds(0.23)
	check(room.progress == [&"a"] and room.breaker_art[&"a"][1].visible and not room.breaker_art[&"c"][1].visible, "R5 reset releases C before A")
	use(room, &"c")
	check(room.progress == [&"a"], "R5 ignores breaker input between reset steps")
	await wait_seconds(0.23)
	check(room.progress.is_empty() and room.get("resetting") == false, "R5 reset finishes after both visible steps")

	use(room, &"a")
	use(room, &"c")
	use(room, &"lever")
	room.reset_room()
	check(room.get("powering") == false and room.get("resetting") == false, "R5 respawn clears pending power and reset flags")
	await wait_seconds(1.25)
	check(not room.is_powered and room.progress.is_empty(), "R5 canceled power pulse cannot complete after respawn")
	use(room, &"a")
	use(room, &"c")
	use(room, &"b")
	room.reset_room()
	use(room, &"a")
	await wait_seconds(0.45)
	check(room.progress == [&"a"] and room.get("resetting") == false, "R5 canceled reset cannot erase new progress after respawn")


func test_r7() -> void:
	await load_slice()
	world.begin_at(&"r7")
	var room = world.rooms[&"r7"]
	check(room.memory_bridge.position == Vector2(room.BRIDGE.x, room.F1) and room.memory_gate.position == room.GATE.position, "R7 Memory starts with the bridge lowered and gate closed")
	check(room.get("power_on") == false, "R7 exposes the new initially-off power state")
	check(not room.to_bridge and not room.latched and not room.gate_supplied(), "R7 initial gate route is interlocked without pin")
	var power_prompt := prompt(room, &"power")
	var pin_prompt := prompt(room, &"pin")
	check(not power_prompt.is_empty(), "R7 provides a power interaction prompt")
	use(room, &"pin")
	check(not room.latched, "R7 cannot insert the pin without power and raised bridge")
	check(room.arc.action_state() == &"dormant", "R7 Arc begins dormant")
	world.player.position = Vector2(room.F2_EAST.x + 60, room.F2 - 60)
	await tick_room(room, 2)
	check(room.arc.action_state() != &"dormant", "R7 reaching F2 east wakes Arc even without Present gate supply")
	room.arc.sleep()
	world.player.position = Vector2(room.F2_WEST.x + 70, room.F2 - 60)
	await tick_room(room, 1)
	check(world.checkpoint_id == &"r7_f2", "R7 first arrival at F2 west records its checkpoint")
	use(room, &"power")
	check(room.get("power_on") == true and not room.gate_supplied(), "R7 power alone cannot bypass the gate interlock")
	check(prompt(room, &"power") != power_prompt, "R7 power prompt changes when switched on")
	use(room, &"pin")
	check(not room.latched, "R7 powered but lowered bridge still refuses pin")
	use(room, &"distributor")
	check(room.to_bridge and room.bridge_supported(), "R7 distributor supplies the bridge")
	var bridge_prompt := prompt(room, &"distributor")
	await tick_room(room, 20)
	check(room.bridge.position.y < room.F1 and room.bridge.position.y > room.F2, "R7 bridge moves upward after routing power")
	use(room, &"pin")
	check(not room.latched, "R7 moving bridge refuses pin before the upper stop")
	await tick_room(room, 60)
	check(is_equal_approx(room.bridge.position.y, room.F2), "R7 bridge reaches its upper stop")
	var raised: Vector2 = room.bridge.position
	use(room, &"distributor")
	check(room.to_bridge and not room.latched, "R7 unlatched gate request leaves distributor state unchanged")
	await tick_room(room, 20)
	check(room.bridge.position == raised, "R7 rejected gate request keeps the bridge raised")
	check(world.hud.head_id() == &"r7_result" and world.hud.head_text().to_lower().contains("bridge"), "R7 refusal explains that bridge needs securing")
	check(sparks_at(Vector2(room.DISTRIBUTOR, room.F2 - 60)), "R7 interlock sparks occur at the distributor")
	use(room, &"pin")
	check(room.latched, "R7 pin inserts at the upper stop")
	check(prompt(room, &"pin") != pin_prompt, "R7 pin prompt reflects permanent lock")
	use(room, &"pin")
	check(room.latched, "R7 inserted pin cannot be removed")
	use(room, &"distributor")
	check(not room.to_bridge and room.gate_supplied(), "R7 locked bridge permits gate supply")
	check(prompt(room, &"distributor") != bridge_prompt, "R7 distributor prompt reflects gate route")
	await tick_room(room, 60)
	check(is_equal_approx(room.gate.position.y, room.GATE.position.y - room.GATE.size.y), "R7 supplied gate reaches open position")
	check(room.arc.action_state() == &"dormant", "R7 gate supply alone does not wake Arc across the bridge")
	world.player.position = Vector2(room.F2_EAST.x + 60, room.F2 - 60)
	await tick_room(room, 2)
	check(room.arc.action_state() != &"dormant" and world.active_encounter == &"c4", "R7 supplied gate and F2 east arrival wake Arc and enter c4")
	world.respawn()
	check(room.arc.action_state() == &"dormant", "R7 respawn returns uncleared Arc to dormancy")
	check(not room.power_on and not room.to_bridge and not room.latched, "R7 respawn clears all three solved states")
	await tick_room(room, 60)
	check(is_equal_approx(room.bridge.position.y, room.F1) and room.gate.position == room.GATE.position, "R7 respawn lowers the bridge and closes the gate")
	use(room, &"power")
	use(room, &"distributor")
	await tick_room(room, 80)
	use(room, &"pin")
	use(room, &"distributor")
	await tick_room(room, 60)
	use(room, &"power")
	await tick_room(room, 30)
	check(absf(room.gate.position.y - (room.GATE.position.y - 100.0)) < 0.1, "R7 gate closes 100 px in half a second")
	await tick_room(room, 30)
	check(room.bridge.position == raised and is_equal_approx(room.gate.position.y, room.GATE.position.y), "R7 locked power loss holds bridge and closes gate")
	use(room, &"power")
	await tick_room(room, 60)
	check(is_equal_approx(room.gate.position.y, room.GATE.position.y - room.GATE.size.y), "R7 restored power reopens gate")
	world.player.position = Vector2(room.GATE.get_center().x, room.F3 - world.player.body_size.y / 2.0)
	use(room, &"power")
	await tick_room(room, 60)
	var closing_gate := Rect2(room.gate.position, room.GATE.size)
	check(room.gate.position.y < room.GATE.position.y and not closing_gate.intersects(world.player.hurt_rect()), "R7 closing gate still waits without crushing Elias")
	world.player.position = Vector2(room.F2_WEST.x + 60, room.F2 - 60)
	await tick_room(room, 60)
	check(is_equal_approx(room.gate.position.y, room.GATE.position.y), "R7 gate finishes closing after Elias clears it")
	world.respawn()
	check(not room.power_on and not room.to_bridge and not room.latched, "R7 off-state respawn also releases the pin")

	await load_slice()
	room = world.rooms[&"r7"]
	world.begin_at(&"r7")
	world.player.position = Vector2(room.F2_WEST.x + 60, room.F2 - 60)
	use(room, &"power")
	use(room, &"distributor")
	await tick_room(room, 80)
	use(room, &"power")
	use(room, &"pin")
	check(not room.latched, "R7 upper-stop pin still refuses insertion without power")
	world.player.position = Vector2((room.BRIDGE.x + room.BRIDGE.y) / 2.0, room.F2 + 30 + world.player.body_size.y / 2.0 + 1)
	var before: Vector2 = room.bridge.position
	check(is_equal_approx(before.y, room.F2), "R7 anti-crush scenario starts with an unlatched raised bridge")
	await tick_room(room, 1)
	check(room.bridge.position == before, "R7 descending bridge stops before entering Elias hurt rectangle")
	layer(1)
	await tick_room(room, 1)
	check(room.bridge.position.y > before.y, "R7 bridge descent is not blocked by Elias in Memory")
	layer(0)
	world.player.position.x = room.F2_WEST.x + 60
	await tick_room(room, 80)
	check(is_equal_approx(room.bridge.position.y, room.F1), "R7 unlocked bridge resumes lowering after Elias clears it")
	use(room, &"power")
	await tick_room(room, 80)
	check(room.power_on and room.to_bridge and not room.latched, "R7 partial route is set before dying")
	world.respawn()
	check(not room.power_on and not room.to_bridge and not room.latched, "R7 respawn clears partial progress")


func run() -> void:
	TranslationServer.set_locale("en")
	print("PUZZLE FEEDBACK: real-room interaction and timing checks")
	await test_combat_door(&"r2")
	await test_combat_door(&"r6")
	await test_combat_door_interruptions()
	await test_combat_door_shortcuts()
	await test_memory_gantry()
	await test_machine_door_reveals()
	await test_r5()
	await test_r7()
	await test_camera_hint()
	world.queue_free()
	await process_frame
	if failures.is_empty():
		print("PUZZLE FEEDBACK CHECKS PASSED (%d)" % checks)
		quit(0)
	else:
		print("PUZZLE FEEDBACK CHECKS FAILED %d/%d" % [failures.size(), checks])
		quit(1)
