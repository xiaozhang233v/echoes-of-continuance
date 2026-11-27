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
	var sources: Array[Sprite2D] = []
	for node in world.find_children("*", "Sprite2D", true, false):
		if node.has_meta("natural_prop_depth"):
			sources.append(node)
	check(sources.size() == 10, "the two assembled R1 props are polished in their existing layers")
	for sprite in sources:
		var shadow := sprite.get_node_or_null("SilhouetteShadow") as Sprite2D
		check(shadow != null and shadow.texture == sprite.texture, "shadow follows the original alpha silhouette")
		check(sprite.material is ShaderMaterial and sprite.material.shader.resource_path.ends_with("natural_prop_depth.gdshader"), "prop uses interior material shading rather than an outline")
	for layer in 2:
		world.current_layer = layer
		world.player.current_layer = layer
		world.player.collision_mask = world.body_mask(layer)
		world.apply_layer()
		for sprite in sources:
			check(sprite.is_visible_in_tree() == sprite.get_node("SilhouetteShadow").is_visible_in_tree(), "prop and shadow share layer visibility")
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
