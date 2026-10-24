extends SceneTree
# Catches skyline relocation and Present controls contaminating Memory reference visuals.
var world: Node
var failures: Array[String] = []
var checks := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)
func run() -> void:
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await process_frame
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	var far = world.scenery.get_node("FarBackground")
	check(far.has_method("city_lots"),"both eras use one per-building site map")
	if far.has_method("city_lots"):
		var present: Array = far.city_lots(false)
		var memory: Array = far.city_lots(true)
		check(present.size() == memory.size() and present.size() > 10,"both city states cover the same sites")
		var aligned := true
		var only_damage := true
		var empty_sites := 0
		var varied_heights := 0
		for i in mini(present.size(),memory.size()):
			aligned = aligned and present[i].id == memory[i].id and present[i].base == memory[i].base and present[i].width == memory[i].width
			only_damage = only_damage and present[i].height <= memory[i].height and present[i].height >= 0
			if present[i].height == 0 and memory[i].height > 0: empty_sites += 1
			if present[i].height > 0 and present[i].height < memory[i].height: varied_heights += 1
		check(aligned,"every far and near building retains its footprint and base coordinate")
		check(only_damage and empty_sites > 0 and varied_heights > 0,"Present supports partial ruin and demolished sites")
		world.camera.position_smoothing_enabled = false
		for at in [Vector2(390,586),Vector2(1990,586),Vector2(3990,406)]:
			world.player.position = at
			world.player.reset_physics_interpolation()
			world.camera.position.x = 320 if at.x > 3120 else 0
			world.update_camera_framing()
			world.camera.force_update_scroll()
			for i in 2: await physics_frame
			for i in 4: await process_frame
			world.current_layer = 0
			var projected: Vector2 = far.get_global_transform_with_canvas() * present[12].base
			world.current_layer = 1
			for i in 2: await physics_frame
			for i in 4: await process_frame
			check(projected.is_equal_approx(far.get_global_transform_with_canvas() * memory[12].base),"Q keeps building base on the same screen point at x=%d" % at.x)
	world.current_layer = 0
	var props = world.get_node_or_null("InteractiveScenery")
	check(props != null,"paired interactive artwork is in the world plane")
	if props != null:
		var memory_before: Array = []
		var ids := [&"anchor",&"log",&"circuit",&"valve_a",&"valve_b",&"pump",&"distributor",&"pin",&"exit"]
		for id in ids: memory_before.append(props.display_state(id,true).duplicate(true))
		check(not props.display_state(&"circuit",false).powered,"unrestored physical cabinet is not shown as powered")
		check(not props.display_state(&"pump",false).running,"stopped physical pump is not animated as running")
		world.activate_item(&"circuit")
		world.anchor_acquired = true
		world.progress.log_read = true
		world.pressure.operate(&"valve_a")
		world.pressure.operate(&"valve_b")
		world.pressure.operate(&"pump")
		world.pressure.operate(&"distributor")
		check(props.display_state(&"circuit",false).powered,"cabinet lamp follows restored local power")
		check(props.display_state(&"pump",false).running and props.display_state(&"pump",false).pressure,"pump animation and gauge follow effective pressure")
		check(props.display_state(&"distributor",false).to_bridge and props.display_state(&"distributor",false).pressure,"selector separates chosen route from pressure")
		world.pressure.operate(&"pump")
		check(props.display_state(&"distributor",false).to_bridge and not props.display_state(&"distributor",false).pressure,"unpowered selection does not light an energized route")
		world.pressure.latched = true
		check(props.display_state(&"pin",false).locked,"pin artwork follows the mechanical latch")
		var unchanged := true
		for i in ids.size(): unchanged = unchanged and props.display_state(ids[i],true) == memory_before[i]
		check(unchanged,"Present actions never alter the intact Memory reference")
		var roots_aligned := true
		for item in world.interactables:
			var present_at: Vector2 = props.display_state(item.interaction_id,false).at
			var memory_at: Vector2 = props.display_state(item.interaction_id,true).at
			roots_aligned = roots_aligned and present_at == item.position and memory_at == item.position
		check(roots_aligned,"paired hardware draws at each real interaction target")
	print("ERA ART CHECKS PASSED (%d)" % checks if failures.is_empty() else "ERA ART CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
