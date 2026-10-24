extends "res://tests/action_checks.gd"

func run() -> void:
	await reset_world()
	var layout = load("res://opening/facility_layout.gd")
	check(layout.get_script_constant_map().has("FLOOR_BAYS"),"both eras derive floor openings from the same architectural bays")
	for layer in 2:
		world.current_layer = layer
		world.player.collision_mask = 1 << layer
		world.player.position = Vector2(2680,550)
		world.player.velocity = Vector2.ZERO
		await frames(35)
		check(world.player.is_on_floor() and absf(world.player.position.y - 586) < 2,"former arbitrary gap at x2680 is solid in era %d" % layer)
	world.current_layer = 1
	world.player.collision_mask = 2
	world.player.position = Vector2(2500,550)
	world.player.velocity = Vector2.ZERO
	await frames(35)
	check(world.player.is_on_floor(),"Memory service hatch is safely covered before the disaster")
	var links := 0
	for body in world.bodies:
		if body.has_meta("structure_id"): links += 1
	check(links >= 8,"intact and broken structural pieces have explicit shared source identities")
	check(world.carrier.SPEED >= 120,"transport speed is usable rather than crawling")
	check(world.carrier.deck.get_child_count() > 1,"moving cargo artwork follows the collision body as a single assembly")
	print("STRUCTURE CHECKS PASSED (%d)" % checks if failures.is_empty() else "STRUCTURE CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
