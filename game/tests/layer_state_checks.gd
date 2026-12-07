extends SceneTree
## State art survives layer changes; hidden Memory demonstrations stay hidden.
## godot --headless --path game -s res://tests/layer_state_checks.gd

var failures: Array[String] = []
var checks := 0
var world: VerticalSlice


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		if failures.size() <= 24:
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
	world.player.set_physics_process(false)
	for child in world.find_children("*", "", true, false):
		child.set_physics_process(false)


func layer(value: int) -> void:
	world.current_layer = value
	world.player.current_layer = value
	world.player.collision_mask = 1 << value
	world.apply_layer()


func until(condition: Callable, limit := 120) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
		await process_frame
	return false


func pair_art(pair: Array, selected: int, active: bool, label: String) -> void:
	check(pair[0].visible == (selected == 0) and pair[1].visible == (selected == 1), label + ": exactly one local state")
	check(pair[0].is_visible_in_tree() == (active and selected == 0) and pair[1].is_visible_in_tree() == (active and selected == 1), label + ": visible only in its layer")


func r5_state(label: String) -> void:
	var r5 = world.rooms[&"r5"]
	for id: StringName in r5.BREAKERS:
		var closed: bool = r5.is_powered and id in [&"a", &"c"] or r5.progress.has(id)
		pair_art(r5.breaker_art[id], 1 if closed else 0, world.current_layer == 0, label + " breaker " + str(id))
		var expected := "Breaker " + str(id).to_upper() + " · " + str(r5.BREAKERS[id][0]) + " · " + ("closed" if closed else "open")
		check(spot(r5, StringName("breaker_" + str(id))).prompt == expected, label + ": breaker prompt " + str(id))
	pair_art([r5.lever_up, r5.lever_down], 1 if r5.is_powered or r5.powering else 0, world.current_layer == 0, label + " lever")
	check(r5.door_body.collision_layer == (0 if r5.is_powered else 3), label + ": service door collision")
	check(r5.door_closed_art.visible == not r5.is_powered, label + ": service door is hidden when fully retracted")
	var visible_panels := 0
	for panel in r5.door_closed_art.get_children():
		if panel.is_visible_in_tree():
			visible_panels += 1
	check(visible_panels == (0 if r5.is_powered else 1), label + ": one closed panel is visible in the active layer")
	check(spot(r5, &"main_lever").prompt == ("Main lever · power restored" if r5.is_powered else "Main lever · pull"), label + ": lever prompt")


func spot(room: SliceRoom, id: StringName) -> SliceInteractable:
	for item in world.interactables:
		if item.get_parent() == room and item.id == id:
			return item
	return null


func test_r5() -> void:
	var r5 = world.rooms[&"r5"]
	for stage in 4:
		if stage > 0:
			r5._operate(null, [&"a", &"c", &"lever"][stage - 1])
		if stage == 3:
			check(await until(func() -> bool: return r5.is_powered, 240), "R5 power pulse completes before powered layer checks")
		for change in 20:
			layer(change % 2)
			var label := "R5 stage %d change %d" % [stage, change]
			r5_state(label)
			# The staff loop continues even while Elias is in the Present.
			r5._memory_action(&"reset")
			for id: StringName in r5.BREAKERS:
				pair_art(r5.memory_breaker_art[id], 0, world.current_layer == 1, label + " memory reset " + str(id))
			for action: StringName in [&"a", &"c"]:
				r5._memory_action(action)
				pair_art(r5.memory_breaker_art[action], 1, world.current_layer == 1, label + " memory action " + str(action))
	r5.reset_room()
	layer(0)
	check(not r5.is_powered and r5.progress.is_empty(), "R5 respawn clears completed power")
	r5_state("R5 respawn after completing power")


func test_r5_reset_and_direct_power() -> void:
	var r5 = world.rooms[&"r5"]
	r5._operate(null, &"a")
	r5._operate(null, &"b")
	check(await until(func() -> bool: return not r5.resetting), "R5 wrong-order reset completes")
	check(r5.progress.is_empty(), "R5 wrong order clears procedure")
	for value in [1, 0]:
		layer(value)
		r5_state("R5 wrong-order reset")
	r5._operate(null, &"a")
	r5.reset_room()
	check(r5.progress.is_empty(), "R5 unpowered respawn clears procedure")
	r5_state("R5 unpowered respawn")
	r5._power_on()
	for value in [1, 0]:
		layer(value)
		r5_state("R5 direct power-on")


func test_r2() -> void:
	var r2 = world.rooms[&"r2"]
	for state in 2:
		if state == 1:
			r2._spring(null)
			r2.hound.set_physics_process(false)
		for change in 20:
			layer(change % 2)
			pair_art([r2.vent_intact, r2.vent_burst], state, world.current_layer == 0, "R2 vent %d change %d" % [state, change])
	world.current_room = &"r2"
	layer(0)
	world.hud.clear_head()
	r2.hound._start_tell(world.player)
	r2._physics_process(0.0)
	check(world.hud.head_id() == &"", "R2 tell leaves the head-hint slot empty")
	r2.hound._set_state(PatrolHound.State.PIN)
	r2._physics_process(0.0)
	check(world.hud.head_id() == &"pin" and world.hud.head_text() == "K  shake it off", "R2 pin teaches K only after being pinned")


func test_existing_holders() -> void:
	var r1 = world.rooms[&"r1"]
	var r3 = world.rooms[&"r3"]
	var r6 = world.rooms[&"r6"]
	var r7 = world.rooms[&"r7"]
	for opened in [false, true]:
		if opened:
			r6.hatch.open()
			r6.memory_hatch.open()
		else:
			r6.hatch.close()
			r6.memory_hatch.close()
		for change in 20:
			layer(change % 2)
			pair_art([r6.hatch._closed_art, r6.hatch._open_art], 1 if opened else 0, world.current_layer == 0, "R6 hatch")
			check(r6.hatch.lid.collision_layer == (0 if opened else 1), "R6 hatch collision matches open state")
			pair_art([r6.memory_hatch._closed_art,r6.memory_hatch._open_art],1 if opened else 0,world.current_layer==1,"R6 Memory hatch")
			check(r6.memory_hatch.lid.collision_layer==(0 if opened else 2),"R6 Memory hatch collision matches its own lid")
			check(not r1.pod_closed.is_visible_in_tree() and r1.pod_open.is_visible_in_tree(), "R1 open pod survives layer changes")
			check(r3.bench.is_visible_in_tree() and not r3.bench_empty.is_visible_in_tree(), "R3 occupied bench survives layer changes")
			check(r7.gate_art.is_visible_in_tree() == (world.current_layer == 0), "R7 gate art follows only its layer")
	# The Anchor pickup changes an ungrouped BOTH holder, too.
	world.rooms[&"r3"]._take_anchor(spot(r3, &"anchor"))
	world.hud.close_card()
	for value in [1, 0]:
		layer(value)
		check(not r3.bench.is_visible_in_tree() and r3.bench_empty.is_visible_in_tree(), "R3 empty bench survives layer changes")


func check_memory_platform(rect: Rect2, label: String) -> void:
	var spans: Array[Vector2] = []
	var has_slab := false
	for art: Sprite2D in world.find_children("*", "Sprite2D", true, false):
		if not art.texture or not art.is_visible_in_tree():
			continue
		var bounds := art.global_transform * art.get_rect()
		if not rect.intersects(bounds):
			continue
		var file := art.texture.resource_path.get_file()
		if file.ends_with("floor_slab_b.png"):
			has_slab = true
		elif file == "env_outerlab_mem_gantry_platform_a.png" and art.is_in_group(SliceBuilder.MEMORY):
			check(bounds.position.y == rect.position.y - 25 and art.global_scale == Vector2.ONE, label + ": native gantry at deck height")
			spans.append(Vector2(bounds.position.x, bounds.end.x))
	check(not has_slab, label + ": no visible slab")
	var has_face := false
	for face: FoundationFace in world.find_children("FoundationFace", "", true, false):
		if face.is_visible_in_tree() and rect.intersects(face.area):
			has_face = true
			break
	check(not has_face, label + ": no visible FoundationFace")

	spans.sort()
	var pieces := ceili(rect.size.x / 300.0)
	check(spans.size() == pieces, label + ": gantry piece count")
	for i in mini(pieces, spans.size()):
		var start := rect.position.x + 300 * i
		var end := minf(start + 300, rect.end.x)
		check(absf(spans[i].x - start) <= 2 and absf(spans[i].y - end) <= 2, label + ": gantry x span %d–%d" % [start, end])
		if i > 0:
			check(absf(spans[i].x - spans[i - 1].y) <= 2, label + ": adjoining gantry pieces meet")

	var solid_layers: Array[int] = []
	for shape: CollisionShape2D in world.find_children("*", "CollisionShape2D", true, false):
		var body := shape.get_parent() as StaticBody2D
		if body and not shape.disabled and shape.shape is RectangleShape2D and shape.global_transform * shape.shape.get_rect() == rect:
			solid_layers.append(body.collision_layer)
	solid_layers.sort()
	check(solid_layers == [1, 2], label + ": original rect has exactly one solid per layer")


func run() -> void:
	await load_slice()
	await test_r5()
	await load_slice()
	await test_r5_reset_and_direct_power()
	test_r2()
	test_existing_holders()
	layer(1)
	check_memory_platform(Rect2(16335, 300, 225, 40), "R7 west F2 landing")
	check_memory_platform(Rect2(17130, 300, 330, 40), "R7 east F2 landing")
	check_memory_platform(Rect2(17895, 0, 281, 40), "R7 F3 span")
	check_memory_platform(Rect2(13300, 480, 260, 120), "R6 combat platform")
	if failures.size() > 24:
		print("... %d further failures retained in the count" % (failures.size() - 24))
	print("LAYER STATE CHECKS PASSED (%d)" % checks if failures.is_empty() else "LAYER STATE CHECKS FAILED %d/%d" % [failures.size(), checks])
	quit(0 if failures.is_empty() else 1)
