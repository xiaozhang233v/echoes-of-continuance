extends "res://tests/action_checks.gd"

func circuit() -> Area2D:
	for item in world.interactables:
		if item.interaction_id == &"circuit": return item
	return null

func place(at: Vector2, layer: int) -> void:
	world.current_layer = layer
	world.player.current_layer = layer
	world.player.collision_mask = 1 << layer
	world.player.position = at
	world.player.velocity = Vector2.ZERO
	world.player.discard_platform_motion = true
	await frames(12)

func run() -> void:
	# Restoring the original floor-level cabinet makes these behavioral checks fail.
	for side in [-1,0,1]:
		await reset_world()
		world.anchor_acquired = true
		await place(Vector2(circuit().position.x + side * 98,586),0)
		Input.action_press("jump")
		for i in 65:
			await physics_frame
			world.interact()
		Input.action_release("jump")
		check(not world.progress.local_power_restored,"ground jumping cannot operate the raised cabinet from side %d" % side)
	await reset_world()
	var landing: StaticBody2D
	for body in world.bodies:
		if body.get_meta("structure_id",&"") == &"E-01": landing = body
	check(landing != null,"electrical cabinet has a physical service landing")
	if landing != null:
		check(landing.collision_layer == 3,"service landing survives at identical coordinates in both eras")
		world.anchor_acquired = true
		world.carrier.reset()
		await place(Vector2(1230,541),1)
		Input.action_press("jump")
		Input.action_press("move_right")
		var boarded := false
		for i in 100:
			await physics_frame
			if world.player.position.x > world.carrier.deck.position.x + 38: Input.action_release("move_right")
			if i > 5 and world.player.is_on_floor() and absf(world.player.position.y - 496) < 2:
				boarded = true
				break
		Input.action_release("jump")
		Input.action_release("move_right")
		check(boarded,"ramp jump boards the working service shuttle")
		var budget := 400
		while not (world.carrier.direction == -1 and world.carrier.dwell > 0.5) and budget > 0:
			await physics_frame
			budget -= 1
		check(budget > 0 and world.player.is_on_floor(),"shuttle carries player to the electrical bay")
		Input.action_press("jump")
		Input.action_press("move_right")
		budget = 80
		while world.player.position.x < circuit().position.x - 25 and budget > 0:
			await physics_frame
			budget -= 1
		Input.action_release("jump")
		Input.action_release("move_right")
		await frames(35)
		check(budget > 0 and world.player.is_on_floor() and absf(world.player.position.y + 24 - landing.position.y) < 2,"shuttle jump reaches elevated cabinet landing")
		check(not world.interact(),"Memory reference cabinet cannot restore physical power")
		world.cooldown_remaining = 0
		check(world.try_switch_layer(),"safe service landing allows switching to Present")
		await frames(4)
		check(world.interact() and world.progress.local_power_restored,"riding and switching enables the first puzzle objective")
		check(world.gate.collision_layer == 0,"completed first puzzle physically opens the onward gate")
		# A missed jump has an intact Memory deck below; walk back and board again.
		await place(Vector2(1700,550),1)
		await frames(30)
		check(world.player.is_on_floor() and world.player.health == 5,"missing the service landing in Memory has a safe recovery floor")
		Input.action_press("move_left")
		budget = 180
		while world.player.position.x > 1280 and budget > 0:
			await physics_frame
			budget -= 1
		Input.action_release("move_left")
		await frames(10)
		check(budget > 0,"failed jump can return beneath the shuttle to the boarding approach")
		Input.action_press("jump")
		Input.action_press("move_left")
		budget = 60
		while world.player.position.x > 1230 and budget > 0:
			await physics_frame
			budget -= 1
		Input.action_release("move_left")
		await frames(35)
		Input.action_release("jump")
		check(budget > 0 and world.player.is_on_floor() and world.player.position.y < 545,"recovery jump regains R-01 for another boarding attempt")
	print("FIRST PUZZLE CHECKS PASSED (%d)" % checks if failures.is_empty() else "FIRST PUZZLE CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
