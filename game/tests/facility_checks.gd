extends SceneTree
var failures: Array[String] = []
var checks := 0
var world: Node
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		print("FAIL: ",message)
func run() -> void:
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await process_frame
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	var far = world.scenery.get_node("FarBackground")
	check(far.has_method("exterior_openings"),"exterior visibility is bounded by actual architectural openings")
	if far.has_method("exterior_openings"):
		for layer in 2:
			world.current_layer = layer
			var closed: Array = far.exterior_openings()
			var no_early_city := true
			for hole in closed: no_early_city = no_early_city and hole.position.x >= 4900
			check(no_early_city,"medical wing and maintenance shaft are enclosed in era %d" % layer)
			if layer == 0: check(closed.is_empty(),"Present exterior shutter stays closed without gate supply")
		world.current_layer = 0
		world.pressure.a_open = false
		world.pressure.b_open = true
		world.pressure.pump_on = true
		world.pressure.to_bridge = false
		check(far.exterior_openings().size() == 1,"supplying the exit exposes exactly one observation window")
		world.pressure.pump_on = false
		check(far.exterior_openings().is_empty(),"loss of supply restores the exterior shutter")
	var near_sites: Array = far.city_lots(true).filter(func(site): return not site.distant)
	near_sites.sort_custom(func(a,b): return a.base.x < b.base.x)
	var spaced := true
	for i in range(1,near_sites.size()): spaced = spaced and near_sites[i].base.x - (near_sites[i-1].base.x + near_sites[i-1].width) >= 70
	check(spaced,"near skyline buildings leave at least a service-street width between footprints")
	check(near_sites.size() <= 12,"one composed skyline replaces endless dense repeated sectors")
	check(world.scenery.has_method("routine_positions"),"Memory routines have authored indoor positions")
	if world.scenery.has_method("routine_positions"):
		var safe_routines := true
		for time in [0.0,4.0,12.0,30.0,60.0]:
			for at in world.scenery.routine_positions(time):
				safe_routines = safe_routines and at.x >= 1270 and at.x < 2300 and at.y < 520
		check(safe_routines,"routine workers stay behind the internal observation glass, away from gameplay pits")
	check(not tr("CIRCUIT_TEXT").contains("Someone has survived"),"power cabinet does not announce an unseen settlement")
	check(not tr("ANCHOR_TEXT").contains("You enter it"),"acquisition text does not claim a layer crossing before Q")
	print("FACILITY CHECKS PASSED (%d)" % checks if failures.is_empty() else "FACILITY CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
