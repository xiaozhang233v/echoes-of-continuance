extends "res://tests/slice_route_playthrough.gd"
## Walk to the three intact-looking Memory controls and press E beside each.
func run() -> void:
	world=load("res://slice/vertical_slice.tscn").instantiate()
	world.testing=true
	root.add_child(world)
	world.begin_at(&"r7")
	world.player.invulnerability=10000
	world.current_layer=1
	world.player.current_layer=1
	world.player.collision_mask=world.body_mask(1)
	world.apply_layer()
	world.layer_changed.emit(1)
	await frames(5)
	var r=world.rooms[&"r7"]
	await try_memory_control(&"power", r.POWER)
	check(await walk_to(r.WEST_STAIRS.x - 40), "walk to the intact west stairs")
	check(await walk_to(r.WEST_STAIRS.y + 60) and world.player.position.y < r.F2,
		"climb the Memory west stairs to F2")
	await try_memory_control(&"distributor", r.DISTRIBUTOR)
	await try_memory_control(&"pin", r.PIN)
	await frames(601)
	check(r.memory_bridge.position == Vector2(r.BRIDGE.x, r.F1), "Memory deck stays below after input and ten seconds")
	check(r.memory_gate.position == r.GATE.position, "Memory exit gate stays closed")
	check(not r.power_on and not r.latched and not r.to_bridge, "Memory interactions leave Present untouched")
	world.queue_free()
	await process_frame
	print("MEMORY MACHINE ROUTE ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)


func try_memory_control(id: StringName, x: float) -> void:
	check(await walk_to(x), "walk to the Memory %s" % id)
	var focus := world.nearest_interactable()
	check(focus == null or focus.id != id, "E cannot target the Memory %s" % id)
	await use()
