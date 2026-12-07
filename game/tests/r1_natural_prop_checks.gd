extends SceneTree
var world: VerticalSlice
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ", label)

func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func until(condition: Callable, count := 120) -> bool:
	for i in count:
		if condition.call():
			return true
		await frames(1)
	return false

func brightness(item: CanvasItem) -> float:
	var tint := item.self_modulate
	var current := item
	while current:
		tint *= current.modulate
		current = current.get_parent() as CanvasItem
	return tint.get_luminance()

func check_new_art() -> void:
	var room: SliceRoom = world.rooms[&"r1"]
	var depth = room.get("depth")
	check(depth != null, "R1 props have projected volume art")
	if not depth:
		return
	var obstacles := []
	for volume in depth.volumes:
		if not volume.front_source.is_empty():
			obstacles.append(volume)
	check(obstacles.size() == 2, "Present cable assembly and Memory counter have volumes")
	for layer in 2:
		world.current_layer = layer
		world.player.current_layer = layer
		world.player.collision_mask = world.body_mask(layer)
		world.apply_layer()
		var group := SliceBuilder.PRESENT if layer == 0 else SliceBuilder.MEMORY
		var bed: CanvasItem
		for piece in depth.back_wall.find_children("*", "Sprite2D", true, false):
			if str(piece.get_meta("authored_kit_file", "")).ends_with("prop_gurney_a.png") and piece.is_visible_in_tree():
				bed = piece
				break
		check(bed != null, "current era has a visible rear-row bed")
		for volume in obstacles:
			check(volume.is_visible_in_tree() == (volume.group == group), "volume and contact shadow follow their era")
			if volume.group != group:
				continue
			var shadow: PackedVector2Array = volume.contact_shadow
			check(shadow.size() == 4, "each obstacle casts a floor quad")
			if shadow.size() == 4:
				var floor_shadow := Rect2(shadow[0], Vector2.ZERO)
				for point in shadow:
					floor_shadow = floor_shadow.expand(point)
				check(floor_shadow.position.y == room.ground + SliceLayout.DEPTH_OFFSET.y and floor_shadow.end.y == room.ground, "shadow spans the full floor depth")
			for face in volume.front_source:
				check(face.is_visible_in_tree(), "front art is visible with its projected volume")
				if bed:
					check(brightness(face) > brightness(bed), "obstacle front reads brighter than the rear-row bed")


func run() -> void:
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(5)
	var expected: Array[Rect2] = [Rect2(760, 507, 94, 93), Rect2(1180, 168, 56, 340)]
	for rect in expected:
		var found := false
		for node in world.get_children():
			if node is StaticBody2D and node.has_meta("rect") and node.get_meta("rect") == rect:
				found = true
				check(node.has_meta("natural_prop_depth"), "R1 physical obstacle opts out of the rectangular overlay")
		check(found, "original R1 collision rectangle is preserved")
		for node in world.find_children("*", "", true, false):
			if node is ObstacleVolume:
				check(node.get_meta("collision_rect") != rect, "no decorative collision-box frame surrounds either R1 prop")
	check_new_art()
	world.current_layer = 0
	world.player.current_layer = 0
	world.player.collision_mask = world.body_mask(0)
	world.apply_layer()
	world.player.position = Vector2(690, 546)
	world.player.velocity = Vector2.ZERO
	world.player.reset_physics_interpolation()
	await frames(8)
	Input.action_press(&"move_right")
	await frames(28)
	check(world.player.position.x < 760, "walking is still blocked by the cabinet stack")
	Input.action_press(&"jump")
	await frames(16)
	Input.action_release(&"jump")
	check(await until(func() -> bool: return world.player.position.x > 890), "the original jump still clears the cabinet stack")
	Input.action_release(&"move_right")
	check(await until(func() -> bool: return world.player.is_on_floor()), "Elias lands after jumping the stack")
	check(world.player.health == world.player.MAX_HEALTH, "R1 polish introduces no damage or respawn")
	print("R1 NATURAL PROP CHECKS ", "PASSED" if failures.is_empty() else "FAILED", " (", checks, "), failures=", failures.size())
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
