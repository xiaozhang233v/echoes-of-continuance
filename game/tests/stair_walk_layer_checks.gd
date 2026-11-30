extends SceneTree
## Walk the real ramp colliders in both directions, without jump input.
var failures: Array[String] = []
var checks := 0
var world: VerticalSlice
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ",label," at ",world.player.position)
func frames(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	world.begin_at(&"r7")
	var room = world.rooms[&"r7"]
	world.current_layer = 1
	world.player.current_layer = 1
	world.player.collision_mask = world.body_mask(1)
	world.apply_layer()
	for spec in [[room.WEST_STAIRS,room.F1,room.F2],[room.EAST_STAIRS,room.F2,room.F3]]:
		for direction in [1,-1]:
			var span: Vector2 = spec[0]
			world.player.position = Vector2(span.x-50,spec[1]-54) if direction == 1 else Vector2(span.y+60,spec[2]-54)
			world.player.velocity = Vector2.ZERO
			world.player.reset_physics_interpolation()
			await frames(8)
			var key := &"move_right" if direction == 1 else &"move_left"
			Input.action_press(key)
			var reached := false
			for i in 150:
				await physics_frame
				if world.player.position.x >= span.y+28 if direction == 1 else world.player.position.x <= span.x-28:
					reached = true
					break
			Input.action_release(key)
			check(reached,"stair flight %s walks %s without a collision frame" % [span,"up" if direction==1 else "down"])
			check(absf(world.player.position.y - (spec[2]-54 if direction==1 else spec[1]-54)) < 16,"walking reaches the actual landing height")
			if direction == 1:
				world.cooldown_remaining = 0
				check(world.try_switch_layer() and world.current_layer == 0,"top landing permits the intended switch to Present")
				world.cooldown_remaining = 0
				check(world.try_switch_layer() and world.current_layer == 1,"landing permits a safe return to Memory")
	world.queue_free()
	await process_frame
	print("STAIR WALK LAYER CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
