extends SceneTree
## Regression: touching a room boundary and turning back must not strand
## the camera in the next room while Elias walks out of the viewport.

var world: VerticalSlice
var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		if failures.size() <= 16:
			print("FAIL: ", label)


func visit(at: Vector2) -> void:
	world.player.position = at
	world.player.velocity = Vector2.ZERO
	world.player.reset_physics_interpolation()
	for zone in world.triggers:
		if str(zone.id).begins_with("enter_"):
			zone.test(world.player.hurt_rect(), world.current_layer)


func assert_room(id: StringName, label: String) -> void:
	check(world.current_room == id, label + ": room follows body centre")
	check(world.camera.bounds == world.rooms[id].frame_rect, label + ": camera bounds follow room")
	check(world.camera.target == world.player, label + ": camera follows Elias")
	check(world.player.is_visible_in_tree() and world.player.visual.is_visible_in_tree(), label + ": actor and art visible")
	check(world.player.position.is_finite(), label + ": position is finite")


func test_boundaries() -> void:
	var ids: Array = SliceLayout.ROOMS.keys()
	for layer in 2:
		world.current_layer = layer
		world.player.current_layer = layer
		world.player.collision_mask = world.body_mask(layer)
		world.apply_layer()
		world.layer_changed.emit(layer)
		for i in range(ids.size() - 1):
			var left: StringName = ids[i]
			var right: StringName = ids[i + 1]
			var edge: float = SliceLayout.room(right).x0
			var y: float = SliceLayout.room(left).ground - world.player.body_size.y / 2.0
			for repeat in 20:
				var label := "%s/%s layer=%d repeat=%d" % [left, right, layer, repeat]
				visit(Vector2(edge - 64, y))
				assert_room(left, label + " left approach")
				visit(Vector2(edge - 8, y))
				assert_room(left, label + " touch next room")
				visit(Vector2(edge - 64, y))
				assert_room(left, label + " turn back before crossing")
				visit(Vector2(edge - 800, y))
				world.camera.snap_to_target()
				var screen := world.player.global_position - world.camera.global_position + Vector2(640, 360)
				check(Rect2(0, 0, 1280, 720).has_point(screen), label + ": player stays in viewport after return")
				visit(Vector2(edge + 64, y))
				assert_room(right, label + " cross right")
				visit(Vector2(edge + 8, y))
				assert_room(right, label + " touch previous room")
				visit(Vector2(edge - 1, y))
				assert_room(left, label + " cross left while body overlaps both")
				visit(Vector2(edge, y))
				assert_room(right, label + " exact boundary belongs to right room")


func test_other_triggers() -> void:
	var zone := SliceTrigger.new()
	zone.rect = Rect2(100, 0, 100, 100)
	zone.layers = 1
	zone.once = true
	root.add_child(zone)
	var body := Rect2(80, 20, 32, 40)
	zone.test(body, 1)
	check(not zone.fired and not zone.inside, "ordinary trigger rejects the inactive layer")
	zone.test(body, 0)
	check(zone.fired and zone.inside, "ordinary trigger still activates on body-edge overlap")
	zone.test(Rect2(0, 0, 32, 40), 0)
	check(zone.fired and not zone.inside, "ordinary one-shot remembers firing after exit")
	zone.rearm()
	check(not zone.fired and not zone.inside, "ordinary trigger can still rearm")
	zone.queue_free()


func run() -> void:
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	# This test probes ownership synchronously at exact coordinates. The
	# transition suite samples the animated cover and reveal frame by frame.
	world.room_wipe_cover = 0.0
	world.room_wipe_reveal = 0.0
	root.add_child(world)
	await process_frame
	for node in world.find_children("*", "", true, false):
		node.set_physics_process(false)
	world.set_physics_process(false)
	test_boundaries()
	test_other_triggers()
	print("ROOM RETURN VISIBILITY CHECKS ", "PASSED" if failures.is_empty() else "FAILED", " (", checks, "), failures=", failures.size())
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
