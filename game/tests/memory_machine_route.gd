extends "res://tests/slice_route_playthrough.gd"
## Physical R7 Memory route using the actual E/movement inputs; no teleports
## after spawn and no assistance from the Present machine.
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
	check(await use_target(&"power") and r.memory_power_on,"Memory main lever is reachable and operates via E")
	check(await walk_to(r.WEST_STAIRS.x-40),"walk to the intact west stairs")
	check(await walk_to(r.WEST_STAIRS.y+60),"climb west stairs in the same world")
	check(await use_target(&"distributor") and r.memory_to_bridge,"Memory selector operates via E")
	await until(func() -> bool: return is_equal_approx(r.memory_bridge.position.y,r.F2),200)
	check(is_equal_approx(r.memory_bridge.position.y,r.F2),"independent physical Memory deck reaches the upper stop")
	check(await use_target(&"pin") and r.memory_latched,"Memory pin is accessible and locks via E")
	check(await use_target(&"distributor") and r.memory_gate_supplied(),"selector reroutes the pinned Memory supply to the gate")
	check(await walk_to(r.F2_EAST.x+40),"cross the raised Memory bridge without switching")
	check(await walk_to(r.EAST_STAIRS.x-30),"reach the east flight")
	check(await walk_to(r.EAST_STAIRS.y+60),"walk up to F3 in Memory")
	await until(func() -> bool: return r.memory_gate.position.y<=r.GATE.position.y-r.GATE.size.y+1,200)
	check(await walk_to(r.x1+80) and world.current_room==&"r8","manual Memory sequence reaches the actual exit")
	check(not r.power_on and not r.latched and not r.to_bridge,"Present machine remains completely untouched")
	world.queue_free()
	await process_frame
	print("MEMORY MACHINE ROUTE ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
