extends SceneTree
## Stage 4: room art coverage and player-visible teaching/end-card behavior.
## godot --headless --path game -s res://tests/room_readability_checks.gd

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
	await physics_frame
	await process_frame
	world.set_physics_process(false)
	for child in world.find_children("*", "", true, false):
		child.set_physics_process(false)
	world.hud.set_process(false)
	world.player.invulnerability = 1000.0


func has_property(object: Object, property: StringName) -> bool:
	for entry in object.get_property_list():
		if entry.name == property:
			return true
	return false


func layer(value: int) -> void:
	world.current_layer = value
	world.player.current_layer = value
	world.player.collision_mask = world.body_mask(value)
	world.apply_layer()
	world.layer_changed.emit(value)


func art_rect(sprite: Sprite2D) -> Rect2:
	return sprite.global_transform * sprite.get_rect()


func art_named(fragment: String) -> Array[Sprite2D]:
	var result: Array[Sprite2D] = []
	for node in world.find_children("*", "Sprite2D", true, false):
		var art := node as Sprite2D
		if art.texture != null and fragment in art.texture.resource_path:
			result.append(art)
	return result


## Subtract each actual art rectangle from the uncovered portions. A bounding
## box around disjoint pieces would incorrectly accept gaps in the blockade.
func union_covers(target: Rect2, rectangles: Array[Rect2]) -> bool:
	var uncovered: Array[Rect2] = [target]
	for cover in rectangles:
		var next: Array[Rect2] = []
		for piece in uncovered:
			var hit := piece.intersection(cover)
			if not hit.has_area():
				next.append(piece)
				continue
			for remainder in [Rect2(piece.position, Vector2(piece.size.x, hit.position.y - piece.position.y)), Rect2(piece.position.x, hit.end.y, piece.size.x, piece.end.y - hit.end.y), Rect2(piece.position.x, hit.position.y, hit.position.x - piece.position.x, hit.size.y), Rect2(hit.end.x, hit.position.y, piece.end.x - hit.end.x, hit.size.y)]:
				if remainder.has_area():
					next.append(remainder)
		uncovered = next
	return uncovered.is_empty()


func test_r4() -> void:
	var room = world.rooms[&"r4"]
	layer(0)
	var barrier := Rect2()
	for node in world.get_children():
		if node is StaticBody2D and node.collision_layer == 1 and node.has_meta("rect"):
			var rect: Rect2 = node.get_meta("rect")
			if is_equal_approx(rect.position.x, room.FAR_BURIED.x) and is_equal_approx(rect.size.x, room.FAR_BURIED.y - room.FAR_BURIED.x):
				barrier = rect
	check(barrier.has_area(), "R4 FAR_BURIED retains its Present collision")
	var covers: Array[Rect2] = []
	for art in art_named("collapse_block") + art_named("collapse_doorway"):
		if art.is_visible_in_tree():
			covers.append(art_rect(art))
	check(union_covers(barrier, covers), "R4 burial art union covers the whole FAR_BURIED collision to the roof")
	for column: float in room.COLUMNS:
		check((column < room.CRACK.x or column > room.CRACK.y) and (column < room.FAULT.x or column > room.FAULT.y), "R4 column %.0f stands outside CRACK and FAULT" % column)
	var fault_fragments := 0
	for art in art_named("collapse_") + art_named("prop_panel_fallen_") + art_named("girder_broken_") + art_named("prop_rubble_"):
		var rect := art_rect(art)
		# Hanging roof fragments end above the ground and are not pit debris.
		if not art.is_visible_in_tree() or rect.end.x <= room.FAULT.x or rect.position.x >= room.FAULT.y or rect.end.y <= room.ground:
			continue
		fault_fragments += 1
		check(rect.position.y >= room.ground + 90.0, "R4 fault debris %s starts at least 90 px below ground (top %.0f)" % [art.texture.resource_path.get_file(), rect.position.y])
	check(fault_fragments > 0, "R4 fault retains visible Present debris below its standing edges")
	var rubble: Array[Sprite2D] = []
	for art in art_named("collapse_heap"):
		if art_rect(art).get_center().x >= room.PLATFORM.x and art_rect(art).get_center().x <= room.PLATFORM.y:
			rubble.append(art)
	check(not rubble.is_empty(), "R4 platform has lasting collapse rubble")
	for art in rubble:
		check(not art.is_visible_in_tree(), "R4 platform rubble is hidden before collapse")
	room._collapse()
	check(room.collapsed and room.platform_body.collision_layer == 0, "R4 collapse removes the standing platform")
	for art in rubble:
		check(art.is_visible_in_tree(), "R4 platform rubble appears after collapse")
	layer(1)
	for art in rubble:
		check(not art.is_visible_in_tree(), "R4 collapse rubble stays out of intact Memory")
	layer(0)
	for art in rubble:
		check(art.is_visible_in_tree(), "R4 collapse rubble survives a layer round trip")
	world.current_room = &"r4"
	world.set_checkpoint(&"r4_collapse", Vector2(room.GATE_X + 120, room.ground - 60))
	world.respawn()
	check(not room.collapsed and room.platform_body.collision_layer == 1, "R4 respawn restores the standing platform")
	for art in rubble:
		check(not art.is_visible_in_tree(), "R4 respawn hides rubble with the restored platform")


func test_r3() -> void:
	var room = world.rooms[&"r3"]
	world.current_room = &"r3"
	world.anchor_acquired = true
	layer(1)
	world.player.position = Vector2((room.SLAB_X + room.CLEAR_X) / 2.0, room.ground - world.player.body_size.y / 2.0)
	await physics_frame
	world.cooldown_remaining = 0.0
	check(not world.try_switch_layer(), "R3 slabs reject the real layer-switch attempt")
	check(world.hud.message == "Blocked here — walk a few steps to open floor", "R3 denied switch explains how to reach open floor")
	check(world.hud.refusal_time > 0.0, "R3 denied switch pulses the Anchor HUD")
	var constants: Dictionary = room.get_script().get_script_constant_map()
	check(constants.has("TRIAL_X"), "R3 provides an authored safe trial location")
	if not constants.has("TRIAL_X"):
		return
	var trial_x := float(constants.TRIAL_X)
	check(trial_x > room.BENCH_X and trial_x <= room.BENCH_X + 1280.0, "R3 trial lies one screen right of the Anchor bench")
	world.anchor_acquired = false
	var anchor: SliceInteractable
	for item in world.interactables:
		if item.get_parent() == room and item.id == &"anchor":
			anchor = item
	room._take_anchor(anchor)
	world.hud.close_card()
	check(has_property(room, &"trial_indicator"), "R3 safe trial has a visible instruction indicator")
	var indicator: CanvasItem = room.get("trial_indicator") if has_property(room, &"trial_indicator") else null
	if indicator:
		check(indicator.is_visible_in_tree(), "R3 trial indicator appears once the Anchor is collected")
	for value in [0, 1]:
		layer(value)
		world.player.position = Vector2(trial_x, room.ground - world.player.body_size.y / 2.0)
		world.cooldown_remaining = 0.0
		await physics_frame
		check(world.try_switch_layer() and world.current_layer == 1 - value, "R3 trial successfully switches from layer %d" % value)
	if indicator:
		check(not indicator.is_visible_in_tree(), "R3 trial indicator disappears after the first successful switch")


func test_r2() -> void:
	var hound: PatrolHound = world.rooms[&"r2"].hound
	if not is_instance_valid(hound):
		world.rooms[&"r2"]._spring(null)
		hound = world.rooms[&"r2"].hound
		hound.set_physics_process(false)
	layer(0)
	var observed: Array[int] = []
	hound.visual.event_fired.connect(func(event: Dictionary) -> void:
		if event.type == &"explode": observed.append(hound.visual.tick))
	var durations: Array[float] = []
	var explosion_ticks: Array[int] = []
	for attempt in 2:
		hound.reset_enemy()
		hound.set_physics_process(false)
		hound._die(world.player.position)
		observed.clear()
		hound._update_tell_light()
		check(hound.tell_light.energy > 0.0, "R2 warning begins at death, before the overload animation")
		var warned := 0
		var dark_gaps := 0
		var started := false
		for tick in 600:
			hound._update_tell_light()
			if hound.tell_light.energy > 0.0:
				started = true
				warned += 1
			elif started and observed.is_empty():
				dark_gaps += 1
			hound.visual.step()
			if not observed.is_empty():
				break
		check(not observed.is_empty(), "R2 overload reliably reaches the explosion event")
		explosion_ticks.append(observed[0] if not observed.is_empty() else -1)
		var warning_seconds := warned / float(hound.manifest.tick_rate)
		durations.append(warning_seconds)
		check(warning_seconds >= 0.6, "R2 overload shows at least 0.6 s of warning (%.3f s)" % warning_seconds)
		check(dark_gaps == 0, "R2 overload warning stays visible from its onset until explosion")
	check(is_equal_approx(durations[0], durations[1]) and explosion_ticks[0] == explosion_ticks[1] and explosion_ticks[0] >= 0, "R2 death-to-explosion warning duration is fixed across deaths")


func test_r6() -> void:
	var room = world.rooms[&"r6"]
	world.current_room = &"r6"
	layer(0)
	check(art_named("decal_puddle_long").is_empty() and room.puddle.width==room.PUDDLE.y-room.PUDDLE.x, "R6 floor fissure replaces the water decal without changing the electrical fault span")
	var bulwark: BulwarkHound = room.bulwark
	world.player.position = Vector2(room.C3_X - 70, room.ground - 60)
	world.cleared_encounters.erase(&"c2")
	room._physics_process(0.0)
	check(bulwark.dormant, "R6 Bulwark waits while player remains in the earlier encounter")
	world.player.position.x = room.C3_X + 70
	room._physics_process(0.0)
	check(not bulwark.dormant and bulwark.is_hittable(), "R6 entering defender corridor wakes it even with surviving C2 enemies")
	world.cleared_encounters[&"c2"] = true
	room._physics_process(0.0)
	check(has_property(bulwark, &"dormant") and not bool(bulwark.get("dormant")) and bulwark.is_hittable(), "R6 clearing C2 releases the Bulwark encounter")
	bulwark.reset_enemy()
	bulwark.set_physics_process(false)
	var front := bulwark.position + Vector2(bulwark.facing * 80, 0)
	var rear := bulwark.position - Vector2(bulwark.facing * 80, 0)
	world.hud.message = "front sentinel"
	check(not bulwark.take_hit(1, front) and world.hud.message == "front sentinel", "R6 blocked front strike does not claim a rear-hit solution")
	check(bulwark.take_hit(1, rear), "R6 rear strike hits the actual Bulwark vent")
	check(world.hud.message == "Rear vent hit \u2014 that is its weak point", "R6 first rear hit explicitly acknowledges the solution")
	world.hud.message = "rear sentinel"
	bulwark.take_hit(1, rear)
	check(world.hud.message == "rear sentinel", "R6 repeated rear hits do not repeat the solution hint")
	world.hud.message = "empty hatch sentinel"
	room.hatch.open()
	check(world.hud.message == "empty hatch sentinel", "R6 opening an empty hatch does not claim a trap hit")
	for attempt in 2:
		bulwark.reset_enemy()
		bulwark.set_physics_process(false)
		bulwark.position = Vector2((room.HATCH.x + room.HATCH.y) / 2.0, room.ground - bulwark.body_size.y / 2.0 - 2)
		bulwark.velocity = Vector2.ZERO
		bulwark.room_span = Vector2(room.C3_X, room.x1)
		world.player.position = Vector2(room.C3_X + 50, room.ground - 60)
		room.hatch.open()
		world.hud.message = "trap sentinel"
		for tick in 90:
			await physics_frame
			bulwark._physics_process(1.0 / 60.0)
			if bulwark.state == BulwarkHound.State.FALLING: break
		check(bulwark.state == BulwarkHound.State.FALLING, "R6 real open hatch drops the Bulwark")
		if attempt == 0:
			check(world.hud.message == "Trap worked \u2014 the Bulwark is falling", "R6 first trap hit explicitly acknowledges the solution")
		else:
			check(world.hud.message == "trap sentinel", "R6 trap hint stays once-only after an enemy reset")


func key(hud: SliceHud, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	hud._input(event)


func test_r8() -> void:
	var room = world.rooms[&"r8"]
	world.current_room = &"r8"
	var constants: Dictionary = room.get_script().get_script_constant_map()
	var span := Vector2(room.x0 + 140, room.x1 - 140)
	check(constants.has("OVERLOOK"), "R8 defines its wide scenic opening")
	if constants.has("OVERLOOK"):
		var opening: Variant = constants.OVERLOOK
		span = Vector2(opening.position.x, opening.end.x) if opening is Rect2 else opening
		check(span.y - span.x >= 900.0, "R8 overlook opening is at least 900 px wide")
	for value in [0, 1]:
		layer(value)
		var player := world.player
		player.position = Vector2(span.x, room.ground - player.body_size.y / 2.0 - 1)
		var safe := true
		for tick in 210:
			await physics_frame
			player.velocity = Vector2(300, 40)
			player.move_and_slide()
			if player.position.y > room.ground - player.body_size.y / 2.0 + 2:
				safe = false
			if player.position.x >= span.y: break
		check(safe and player.position.x >= span.y, "R8 layer %d lets Elias walk continuously in front of the opening without falling" % value)
	var hud := world.hud
	var has_actions := has_property(hud, &"replay_action") and has_property(hud, &"quit_action")
	check(has_actions, "R8 end actions accept injected callbacks without reloading or quitting the test")
	var buttons: Array[Button] = []
	for item in hud.find_children("*", "Button", true, false): buttons.append(item)
	check(buttons.size() == 2, "R8 end card has exactly two real mouse-operable buttons")
	if not has_actions or buttons.size() != 2:
		return
	var actions: Array[int] = [0, 0]
	hud.set("replay_action", func() -> void: actions[0] += 1)
	hud.set("quit_action", func() -> void: actions[1] += 1)
	hud.ending = true
	hud.fade = 0.0
	hud.fade_target = 1.0
	hud._process(0.25)
	for button in buttons:
		check(button.disabled, "R8 end button cannot activate before fade completes")
		button.pressed.emit()
	key(hud, KEY_ENTER)
	check(actions == [0, 0], "R8 early keyboard and button activation dispatch no actions")
	hud._process(0.5)
	await process_frame
	for button in buttons:
		check(button.is_visible_in_tree() and not button.disabled, "R8 end button appears and enables after fade")
	var replay: Button = hud.get("replay_button") if has_property(hud, &"replay_button") else buttons[0]
	check(replay.has_focus(), "R8 Replay receives default keyboard focus")
	key(hud, KEY_ENTER)
	check(actions == [1, 0], "R8 default Enter dispatches the injected replay action")
	key(hud, KEY_DOWN)
	key(hud, KEY_ENTER)
	check(actions == [1, 1], "R8 Down then Enter dispatches the injected quit action")
	key(hud, KEY_UP)
	key(hud, KEY_ENTER)
	check(actions == [2, 1], "R8 Up returns keyboard selection to Replay")
	var quit_button: Button = hud.get("quit_button") if has_property(hud, &"quit_button") else buttons[1]
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = quit_button.get_global_rect().get_center()
	mouse.global_position = mouse.position
	mouse.pressed = true
	root.push_input(mouse, true)
	mouse = mouse.duplicate()
	mouse.pressed = false
	root.push_input(mouse, true)
	await process_frame
	check(actions == [2, 2], "R8 mouse click on Quit dispatches the injected quit action")
	mouse = InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = replay.get_global_rect().get_center()
	mouse.global_position = mouse.position
	mouse.pressed = true
	root.push_input(mouse, true)
	mouse = mouse.duplicate()
	mouse.pressed = false
	root.push_input(mouse, true)
	await process_frame
	check(actions == [3, 2], "R8 mouse click on Replay dispatches the injected replay action")


func test_replay_preserves_pixel_display() -> void:
	# Headless tests normally leave PixelDisplay inactive. Establish its real
	# windowed scene hierarchy, then use the HUD's actual reload action.
	var display: Node = root.get_node("PixelDisplay")
	current_scene = world
	display.adopt(world)
	root.size = Vector2i(1920, 1080)
	await process_frame
	var viewport_id: int = display.viewport.get_instance_id()
	var shader: Shader = display.container.material.shader
	var scale_before: Vector2 = display.container.scale
	var scene_id := world.get_instance_id()
	var changes: Array[int] = [0]
	check(has_signal("scene_changed"), "Replay uses the pinned engine's SceneTree scene_changed signal")
	if not has_signal("scene_changed"):
		return
	connect("scene_changed", func() -> void: changes[0] += 1)
	world.hud.replay_action = Callable()
	world.hud.ending = true
	world.hud.fade = 1.0
	world.hud._activate_ending(0)
	for frame in 12:
		await process_frame
		if changes[0] > 0:
			break
	# Allow a deferred scene-change adoption to finish before inspecting it.
	await process_frame
	check(changes[0] == 1, "Replay reloads a replacement scene and emits the real scene-change event")
	var replacement: Node = display.viewport.get_node_or_null("VerticalSlice")
	if replacement == null:
		for child in display.viewport.get_children():
			if child is VerticalSlice: replacement = child
	check(replacement != null and replacement.get_instance_id() != scene_id, "Replay replacement returns to the pixel-rendering SubViewport")
	check(display.viewport.get_instance_id() == viewport_id and display.container.material.shader == shader, "Replay reuses the pixel viewport and postprocess shader")
	check(display.container.scale == scale_before and scale_before == Vector2(1.5, 1.5), "Replay preserves fitted pixel scaling at a resized window")
	world = replacement as VerticalSlice
	if world == null:
		return
	scene_id = world.get_instance_id()
	world.hud.ending = true
	world.hud.fade = 1.0
	world.hud._activate_ending(0)
	for frame in 12:
		await process_frame
		if changes[0] == 2: break
	await process_frame
	for child in display.viewport.get_children():
		if child is VerticalSlice: world = child
	check(changes[0] == 2 and is_instance_valid(world) and world.get_instance_id() != scene_id and display.viewport.get_instance_id() == viewport_id, "A second Replay again reloads through the same pixel viewport")


func run() -> void:
	await load_slice()
	test_r4()
	await test_r3()
	await load_slice()
	test_r2()
	await test_r6()
	await test_r8()
	await test_replay_preserves_pixel_display()
	print("ROOM READABILITY CHECKS PASSED (%d)" % checks if failures.is_empty() else "ROOM READABILITY CHECKS FAILED %d/%d" % [failures.size(), checks])
	quit(0 if failures.is_empty() else 1)
