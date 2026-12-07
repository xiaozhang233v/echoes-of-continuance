extends SceneTree
var world: VerticalSlice
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures.append(label)
		print("FAIL: ", label)

func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func run() -> void:
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(3)
	world.set_physics_process(false)
	for node in world.find_children("*", "", true, false):
		node.set_physics_process(false)
	var foundations := 0
	var volumes := 0
	var windows := 0
	for node in world.find_children("*", "", true, false):
		if node is FoundationFace:
			foundations += 1
			check(node.area.has_area() and node.top_lip >= 0, "foundation stays within its existing floor region")
		elif node is ObstacleVolume:
			volumes += 1
			var matching := false
			for body in world.get_children():
				if body is StaticBody2D and body.has_meta("rect") and body.get_meta("rect") == node.get_meta("collision_rect"):
					matching = true
					break
			check(matching, "obstacle bevel corresponds to an actual existing solid")
		elif node is Sprite2D and node.material is ShaderMaterial:
			if node.material.shader == EnvironmentSurface.SURFACE and int(node.material.get_shader_parameter("opening_count")) > 0:
				windows += 1
	check(foundations > 30, "foundation variation covers the full slice, not only the sample room")
	check(volumes == 0, "authored props and stair ramps never acquire collision-bounds frames")
	check(windows > 30, "both layers contain real window apertures")
	var unique := {}
	for x in 24:
		var a := FoundationFace.noise(x, 7)
		check(a == FoundationFace.noise(x, 7), "world seed remains deterministic")
		unique[a] = true
	check(unique.size() > 20, "neighbouring foundation seeds do not repeat")
	world.player.position = Vector2(5000, 546)
	world.camera.bounds = world.rooms[&"r3"].frame_rect
	world.camera.snap_to_target()
	world.camera.force_update_scroll()
	await frames(2)
	world.backdrop._process(0)
	var far: Dictionary = world.backdrop._sets[&"present"][0]
	var near: Dictionary = world.backdrop._sets[&"present"][1]
	var far_before: Vector2 = far.sprite.position
	var near_before: Vector2 = near.sprite.position
	world.player.position.x += 240
	world.camera.snap_to_target()
	world.camera.force_update_scroll()
	await frames(2)
	world.backdrop._process(0)
	var far_distance := absf(far.sprite.position.x - far_before.x)
	var near_distance := absf(near.sprite.position.x - near_before.x)
	print("PARALLAX camera=", world.camera.global_position, " centre=", world.camera.get_screen_center_position(), " far=", far_distance, " near=", near_distance)
	check(far_distance >= 27 and far_distance <= 31, "far city moves at its camera-relative depth")
	check(near_distance >= 65 and near_distance <= 69 and near_distance > far_distance, "near city moves faster than far city")
	world.backdrop.memory = true
	world.backdrop._process(0)
	check(not far.sprite.visible and not near.sprite.visible, "switching hides both Present city planes")
	for i in 2:
		var twin: Dictionary = world.backdrop._sets[&"memory"][i]
		check(twin.sprite.visible, "Memory city plane becomes visible")
		check(twin.sprite.position == world.backdrop._sets[&"present"][i].sprite.position, "layer switch preserves city registration")
	check(far.width == 3884.0 and near.width == 3884.0, "mirrored city wrapping spans two canonical image widths")
	check(far.sprite.region_rect.size.x >= 1280 + far.width and near.sprite.region_rect.size.x >= 1280 + near.width, "horizontal overscan cannot expose a gap at the wrap")
	var city := load("res://assets/environment/visual_v2/city_near.png") as Texture2D
	check(city != null and city.get_image().detect_alpha() != Image.ALPHA_NONE, "near city preserves actual transparency")
	for id: StringName in SliceLayout.ROOMS:
		var bounds: Rect2 = world.rooms[id].frame_rect
		for camera_y: float in [bounds.position.y + 360, bounds.end.y - 360]:
			var top: float = far.top - (camera_y - 360.0) * far.vertical
			check(top <= 0 and top + far.sprite.region_rect.size.y >= 720, "city overscan covers room " + str(id) + " at either vertical bound")
	var cable: PowerLine = world.rooms[&"r5"].power_line
	check(cable.get_child_count() == 4 and not cable._clamps.is_empty(), "power cable has a physical jacket and wall clamps")
	check(cable.points.size() > 4, "physical cable uses rounded bends")
	cable.set_lit(true)
	check(cable.default_color == PowerLine.LIT, "powered cable carries the live state")
	cable.set_lit(false)
	check(cable.default_color == PowerLine.DARK and cable.get_child_count() == 4, "unpowered cable retains its physical jacket")
	var completed: Array[bool] = []
	cable.pulse_finished.connect(func() -> void: completed.append(true))
	cable.run_pulse(0.1)
	await frames(20)
	check(completed.size() == 1 and not cable._pulsing, "energy pulse still completes exactly once")
	cable.run_pulse(0.1)
	cable.cancel_pulse()
	await frames(20)
	check(completed.size() == 1, "cancelled pulse cannot power a mechanism")
	print("VISUAL ENVIRONMENT CHECKS ", "PASSED" if failures.is_empty() else "FAILED", " (", checks, "), failures=", failures.size())
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
