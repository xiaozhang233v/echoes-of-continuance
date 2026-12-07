extends SceneTree
## Head hints, focus art and the two hydraulic layers in the playable slice.

var world
var checks := 0
var failures: Array[String] = []

class DrawProbe extends SliceHud:
	var labels := {}

	func _centered_text(text: String, at: Vector2, size: int, color: Color, panel := false) -> void:
		labels[text] = {"at": at, "size_px": size, "color": color, "panel": panel}

	func _draw_card(_size: Vector2) -> void:
		pass

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: " + label)

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func load_slice() -> void:
	if is_instance_valid(world):
		world.free()
	world = load("res://slice/vertical_slice.tscn").instantiate()
	root.add_child(world)
	world.testing = true
	world.room_wipe_cover = 0.0
	world.room_wipe_reveal = 0.0
	await frames(2)

func spot(id: StringName) -> SliceInteractable:
	for item: SliceInteractable in world.interactables:
		if item.id == id and item.get_parent() == world.rooms[world.current_room]:
			return item
	return null

func use(id: StringName) -> void:
	var item := spot(id)
	world.player.position = item.global_position
	check(world.nearest_interactable() == item and world.interact(), "%s is used via the world's E interaction" % id)

func head(id: StringName, label: String) -> void:
	check(world.hud.head_id() == id, label + " (actual '%s')" % world.hud.head_id())

func persists(id: StringName, expected: String) -> void:
	head(id, "%s appears" % id)
	check(world.hud.head_text() == expected, "%s has its expected text" % id)
	# Hold the triggering state fixed while the HUD's ordinary clock advances.
	# The R4 platform normally collapses before 10 seconds of room physics.
	for frame in 630:
		world.hud._process(1.0 / 60.0)
	head(id, "%s persists for 10.5 seconds without a dismissing action" % id)

func test_r1() -> void:
	var r = world.rooms[&"r1"]
	check(not r.intro_done and world.hud.head_id() == &"", "move is absent before awakening")
	r._physics_process(5.0)
	await frames(6)
	persists(&"move", "A / D  move     Space  jump")
	var before: Vector2 = world.hud.head_anchor
	var transform: Transform2D = world.get_viewport().get_canvas_transform()
	var at: Vector2 = transform * before
	var top: Vector2 = world.player.global_position - Vector2(0, world.player.body_size.y / 2.0)
	var expected := transform * (top - Vector2(0, 36))
	check(is_equal_approx(at.y, expected.y) and absf(at.x - expected.x) <= 2.0, "canvas head anchor is centered 36 px above Elias's body")
	var start_x: float = world.player.position.x
	# Movement while the controls are locked does not satisfy the walk lesson.
	world.player.controls_enabled = false
	for i in 40:
		world.player.velocity.x = 800.0
		await frames(1)
		if world.player.position.x - start_x >= 130.0:
			break
	check(world.player.position.x - start_x >= 120.0, "locked player travelled at least 120 px")
	world.player.velocity = Vector2.ZERO
	world.player.controls_enabled = true
	Input.action_press("jump")
	await frames(4)
	Input.action_release("jump")
	check(world.player.velocity.y < 0.0, "Elias actually jumped")
	head(&"move", "jump plus locked movement keeps move")
	await frames(45)
	start_x = world.player.position.x
	Input.action_press("move_right")
	await frames(13)
	Input.action_release("move_right")
	await frames(8)
	var turn_x: float = world.player.position.x
	check(turn_x > start_x and turn_x - start_x < 120, "first leg is below 120 px")
	check(absf(world.hud.head_anchor.x - turn_x) <= 2.0 and world.hud.head_anchor.x > before.x + 120, "head anchor follows the moving player")
	head(&"move", "jump plus a short walk keeps move")
	Input.action_press("move_left")
	await frames(25)
	Input.action_release("move_left")
	await frames(8)
	check(turn_x - start_x + absf(world.player.position.x - turn_x) >= 120 and absf(world.player.position.x - start_x) < 120, "switchback meets cumulative distance with smaller displacement")
	head(&"", "jump and cumulative walking dismiss move")
	world.player.position = Vector2(r.CABLE_X - 5, r.ground - r.CABLE_GAP)
	world._physics_process(0.016)
	persists(&"slide", TranslationServer.translate(&"R1_SLIDE_HINT"))
	world.player.set_low_body(true)
	r._physics_process(0.016)
	head(&"", "low slide dismisses cable hint")
	world.player.set_low_body(false)
	world.player.position.x = r.CABLE_X - 150
	world._physics_process(0.016)
	r._physics_process(0.65)
	world.player.position.x = r.CABLE_X - 5
	world._physics_process(0.016)
	head(&"slide", "touching cable again shows slide")
	world.player.position.x = r.CABLE_X + 57
	r._physics_process(0.016)
	head(&"", "crossing cable right edge dismisses slide")
	world.begin_at(&"r1")
	r._physics_process(5.0)
	await frames(5)
	start_x = world.player.position.x
	Input.action_press("move_right")
	await frames(40)
	Input.action_release("move_right")
	check(world.player.position.x - start_x >= 120.0, "Elias walked 120 px without jumping")
	head(&"move", "walking without a jump keeps move")
	world.player.position = Vector2(r.CABLE_X - 5, r.ground - r.CABLE_GAP)
	world._physics_process(0.016)
	head(&"slide", "cable contact replaces the unfinished move lesson")

func test_r2_r3() -> void:
	world.begin_at(&"r2")
	var r = world.rooms[&"r2"]
	r._spring(null)
	r.hound._set_state(PatrolHound.State.PIN)
	r._physics_process(0.016)
	persists(&"pin", TranslationServer.translate(&"R2_PIN_HINT"))
	r.hound.break_pin(world.player.global_position)
	r._physics_process(0.016)
	head(&"", "leaving pin clears its hint")
	world.begin_at(&"r3")
	await frames(2)
	use(&"anchor")
	check(world.hud.is_card_open(), "taking the anchor opens its original card")
	world.hud.close_card()
	persists(&"switch", "Q  switch layer")
	world.cooldown_remaining = 1.0
	check(not world.try_switch_layer(), "cooldown refuses the first switch attempt")
	head(&"switch", "refused switch keeps the hint")
	world.cooldown_remaining = 0.0
	check(world.try_switch_layer(), "R3 switches successfully")
	head(&"", "successful switch dismisses switch")

func test_past() -> void:
	for id: StringName in [&"r4", &"r5", &"r7"]:
		world.begin_at(id)
		persists(&"past", "The past may hold the answer")
		world.player.invulnerability = 0.0
		world.player.take_damage(world.player.health)
		head(&"", "%s death clears the hint" % id)
		world.respawn()
		head(&"past", "%s respawn restores unfinished past" % id)
		check(world.try_switch_layer(), "%s can enter Memory" % id)
		head(&"", "%s first visit to Memory clears past" % id)
		world.begin_at(&"r3")
		world.begin_at(id)
		head(&"", "%s completed past stays clear on re-entry" % id)
	await load_slice()
	world.begin_at(&"r3")
	world.anchor_acquired = true
	check(world.try_switch_layer(), "entering the puzzle rooms already in Memory is possible")
	for id: StringName in [&"r4", &"r5", &"r7"]:
		world.player.position = world.room_entry(id)
		world.rooms[id].enter_at_spawn()
		check(world.current_room == id and world.current_layer == 1, "%s entered in Memory" % id)
		head(&"", "%s skips past when first entered in Memory" % id)
	for id: StringName in [&"r4", &"r5", &"r7"]:
		world.begin_at(id)
		head(&"", "%s Memory-first entry records completion" % id)

func test_creak() -> void:
	world.begin_at(&"r4")
	var r = world.rooms[&"r4"]
	for leave in [true, false]:
		world.player.position = Vector2(r.PLATFORM.x + 100, r.ground - 60)
		r._start_creak(null)
		persists(&"creak", "The platform shifts under him…")
		if leave:
			world.player.position.x = r.PLATFORM.y + 1
			r._physics_process(0.016)
			head(&"", "stepping outside the platform span clears creak")
			r.reset_room()
		else:
			r._physics_process(r.CREAK_SECONDS + 0.02)
			check(r.collapsed, "platform collapsed")
			head(&"", "collapse clears creak")

func outlined(art: Sprite2D) -> bool:
	for child in art.get_children():
		if child is Sprite2D and child.texture == art.texture and child.material is ShaderMaterial and child.is_visible_in_tree():
			return true
	return false

func test_hud_layout() -> void:
	# Observe the drawing call itself under a translated and scaled camera.
	var probe = DrawProbe.new()
	world.add_child(probe)
	probe.max_health = 0
	probe.anchor_owned = false
	probe.head_anchor = world.hud.head_anchor
	probe.focus_anchor = world.hud.focus_anchor
	probe.show_head(&"move", "head")
	probe.focus_prompt = "focus"
	var viewport: Viewport = world.get_viewport()
	var previous := viewport.canvas_transform
	var transform := Transform2D(0.0, Vector2(1.5, 1.5), 0, Vector2(-220, -85))
	viewport.canvas_transform = transform
	probe._process(0.075)
	probe._draw_hud()
	var head_draw: Dictionary = probe.labels.get("head", {})
	var focus_draw: Dictionary = probe.labels.get("focus", {})
	check(not head_draw.is_empty() and head_draw.at.is_equal_approx(transform * probe.head_anchor)
		and head_draw.size_px == 16 and not head_draw.panel and head_draw.color.is_equal_approx(Color(1, 1, 1, 0.3)),
		"draw projects unboxed white 16 px head text at alpha 0.3 after 75 ms")
	check(not focus_draw.is_empty() and focus_draw.at.is_equal_approx(transform * probe.focus_anchor)
		and focus_draw.size_px == 16 and not focus_draw.panel and focus_draw.color.is_equal_approx(Color(1, 1, 1, 0.85)),
		"draw projects the unboxed machine text at alpha 0.85")
	probe._process(0.075)
	probe.show_card("Test card", "")
	probe.labels.clear()
	probe._draw_hud()
	check(probe.labels.is_empty(), "card hides both HUD labels")
	probe.close_card()
	probe._draw_hud()
	check(probe.labels.has("focus") and probe.labels.has("head") and probe.labels.head.color.is_equal_approx(Color(1, 1, 1, 0.6)), "closing the card restores both labels with head alpha 0.6")
	probe.clear_head()
	probe._process(0.075)
	probe.labels.clear()
	probe._draw_hud()
	check(probe.labels.has("head") and is_equal_approx(probe.labels.head.color.a, 0.3), "head fade-out reaches alpha 0.3 in 75 ms")
	probe._process(0.075)
	probe.labels.clear()
	probe._draw_hud()
	check(not probe.labels.has("head"), "head fade-out finishes in 150 ms")
	viewport.canvas_transform = previous
	probe.free()

func test_focus() -> void:
	world.begin_at(&"r5")
	var r = world.rooms[&"r5"]
	var lever := spot(&"main_lever")
	var breaker := spot(&"breaker_a")
	var original: Material = r.lever_up.material
	world.player.position = lever.global_position
	world._physics_process(0.016)
	world._process(0.016)
	check(world.hud.focus_prompt == "[ E ]  " + lever.prompt, "focused lever publishes its E prompt")
	var bounds: Rect2 = r.lever_up.global_transform * r.lever_up.get_rect()
	var expected := Vector2(bounds.get_center().x, bounds.position.y - 10)
	check(world.hud.focus_anchor.distance_to(expected) <= 1.0, "prompt is centered 10 px above visible lever art")
	check(outlined(r.lever_up) and not outlined(r.lever_down) and r.lever_up.material == original, "only visible lever art receives the outline and keeps its material")
	test_hud_layout()
	world.player.position = breaker.global_position
	world._physics_process(0.016)
	world._process(0.016)
	check(not outlined(r.lever_up) and outlined(r.breaker_art[&"a"][0]), "focus moves the outline from the lever to breaker A")
	world.player.position = world.room_entry(&"r5")
	world._physics_process(0.016)
	world._process(0.016)
	check(world.hud.focus_prompt.is_empty() and not outlined(r.breaker_art[&"a"][0]), "leaving range removes the prompt and highlight")

func test_r7() -> void:
	world.begin_at(&"r7")
	var r = world.rooms[&"r7"]
	var low := Vector2(r.BRIDGE.x, r.F1)
	var closed: Vector2 = r.GATE.position
	check(world.try_switch_layer(), "R7 switches to Memory")
	for id: StringName in [&"power", &"distributor", &"pin"]:
		var item := spot(id)
		world.player.position = item.global_position
		check(not item.usable_from(item.global_position, 1) and not world.interact(), "Memory %s cannot be operated" % id)
	await frames(630)
	check(r.memory_bridge.position == low and r.memory_gate.position == closed, "Memory bridge and gate stay in place through interactions and 10.5 seconds")
	world.player.position = world.room_entry(&"r7")
	check(world.try_switch_layer(), "R7 returns to Present")
	use(&"power")
	persists(&"r7_result", TranslationServer.translate(&"R7_GATE_INTERLOCKED"))
	var origin: Vector2 = world.player.position
	world.player.position.x += 200
	r._physics_process(0.016)
	head(&"r7_result", "result remains at the 200 px boundary")
	world.player.position.x = origin.x + 201
	r._physics_process(0.016)
	head(&"", "result clears beyond 200 px")
	use(&"distributor")
	head(&"r7_result", "distributor shows its result")
	check(world.hud.head_text() == TranslationServer.translate(&"R7_SUPPLY_BRIDGE"), "distributor replaces the last result")
	await frames(100)
	check(is_equal_approx(r.bridge.position.y, r.F2), "Present bridge reaches F2")
	use(&"pin")
	check(r.latched and world.hud.head_text() == TranslationServer.translate(&"R7_PIN_INSERTED"), "inserting pin shows its result")
	use(&"distributor")
	await frames(100)
	check(r.gate_supplied() and is_equal_approx(r.gate.position.y, r.GATE.position.y - r.GATE.size.y), "Present route opens its exit gate")
	check(r.memory_bridge.position == low and r.memory_gate.position == closed, "completing Present leaves Memory unchanged")
	world.player.position = world.room_entry(&"r6")
	world.rooms[&"r6"].enter_at_spawn()
	head(&"", "leaving R7 clears the result")

func collect_code(path: String, files: Array[String]) -> void:
	for file in DirAccess.get_files_at(path):
		if file.ends_with(".gd") and file != "head_hint_checks.gd":
			files.append(FileAccess.get_file_as_string(path.path_join(file)))
	for dir in DirAccess.get_directories_at(path):
		if not dir.begins_with("."):
			collect_code(path.path_join(dir), files)

func check_removed_keys() -> void:
	var files: Array[String] = []
	collect_code("res://", files)
	var source := "\n".join(files)
	var csv := FileAccess.get_file_as_string("res://data/text.csv")
	for key in ["R2_POUNCE_HINT", "R2_OVERLOAD_HINT", "R3_BLOCKED_HINT", "R5_POWER_RESTORED", "R5_LEVER_TRIPPED", "R5_BREAKER_TRIPPED", "R6_REAR_SUCCESS", "R6_TRAP_SUCCESS", "R7_LANDING_SWITCH", "R7_EXIT_SWITCH"]:
		check(not csv.contains(key + ","), "%s removed from text.csv" % key)
		check(not source.contains(key), "%s removed from game scripts" % key)

func run() -> void:
	TranslationServer.set_locale("en")
	check_removed_keys()
	await load_slice()
	check(world.hud.has_method("head_id") and world.hud.has_method("head_text"), "HUD exposes the active head hint")
	if world.hud.has_method("head_id") and world.hud.has_method("head_text"):
		await test_r1()
		await test_r2_r3()
		await test_past()
		test_creak()
		test_focus()
		await test_r7()
	world.free()
	print("HEAD HINT CHECKS ", "PASSED" if failures.is_empty() else "FAILED", " (%d checks, %d failures)" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
