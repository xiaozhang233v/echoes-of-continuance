extends SceneTree
## Stage 1 geometry regression: visible Memory gates bound their collision,
## and R7's native-pixel stair flights stop at the existing landing.
var failures: Array[String] = []
var checks := 0
var world: VerticalSlice


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: " + label)


func run() -> void:
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await physics_frame
	await physics_frame
	var gates := 0
	for node in world.get_children():
		var art := node as Sprite2D
		if art == null or art.texture == null or not art.texture.resource_path.ends_with("env_outerlab_mem_prop_security_gate_closed_a.png"):
			continue
		gates += 1
		var visible_rect := Rect2(art.global_position, art.get_rect().size)
		var body := memory_gate_body(visible_rect)
		check(body != null, "Memory gate at %.0f has a matching floor-anchored collider" % visible_rect.get_center().x)
		if body != null:
			var rect: Rect2 = body.get_meta("rect")
			check(rect.position.y >= visible_rect.position.y and rect.size.y <= visible_rect.size.y,
				"Memory gate at %.0f has no collision above its visible art" % rect.get_center().x)
	# R3 x1 and R4 x4 use this security-gate art. The R7 hydraulic gate
	# uses its own art and is covered by independent_world_checks / memory_machine_route.
	check(gates == 5, "all five static Memory gates are inspected (%d)" % gates)
	var r7: Node = world.rooms[&"r7"]
	stairs(r7.WEST_STAIRS, r7.F1, r7.F2)
	stairs(r7.EAST_STAIRS, r7.F2, r7.F3)
	if failures.is_empty():
		print("SLICE COLLISION CHECKS PASSED (%d)" % checks)
		quit(0)
	else:
		print("SLICE COLLISION CHECKS FAILED %d/%d" % [failures.size(), checks])
		quit(1)


func memory_gate_body(art: Rect2) -> StaticBody2D:
	for node in world.get_children():
		var body := node as StaticBody2D
		if body == null or body.collision_layer != 2 or not body.has_meta("rect"):
			continue
		var rect: Rect2 = body.get_meta("rect")
		if absf(rect.get_center().x - art.get_center().x) <= 1.0 and is_equal_approx(rect.end.y, art.end.y):
			return body
	return null


func stairs(span: Vector2, bottom: float, top: float) -> void:
	var flights: Array[Sprite2D] = []
	for node in world.get_children():
		var art := node as Sprite2D
		if art != null and art.texture != null and art.texture.resource_path.ends_with("env_outerlab_mem_stairs_concrete_a.png") and art.position.x >= span.x and art.position.x < span.y:
			flights.append(art)
	flights.sort_custom(func(a: Sprite2D, b: Sprite2D) -> bool: return a.position.x < b.position.x)
	check(flights.size() == 3, "R7 stairs %.0f retain three native-pixel flights" % span.x)
	var cursor := span.x
	for art in flights:
		check(is_equal_approx(art.position.x, cursor), "R7 stair flights meet without a gap")
		cursor = art.position.x + art.get_rect().size.x
		check(cursor <= span.y, "R7 stair art stops before the landing at %.0f" % span.y)
	check(is_equal_approx(cursor, span.y), "R7 stair art ends at its ramp landing")
	var ramp_found := false
	for node in world.get_children():
		var body := node as StaticBody2D
		if body != null and body.collision_layer == 2 and body.has_meta("rect"):
			ramp_found = ramp_found or body.get_meta("rect") == Rect2(span.x, top, span.y - span.x, bottom - top)
	check(ramp_found, "R7 stairs keep their existing Memory-only ramp geometry")
