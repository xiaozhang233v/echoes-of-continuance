extends SceneTree
var world: Node
var folder := ProjectSettings.globalize_path("res://../builds/task-tracker-art")
func _initialize() -> void:
	call_deferred("run")
func snapshot(label: String, at: Vector2, layer: int) -> void:
	world.player.position = at
	world.player.reset_physics_interpolation()
	world.player.current_layer = layer
	world.current_layer = layer
	world.player.collision_mask = 1 << layer
	world.camera.position.x = 320 if at.x >= 3120 else 0
	world.camera.force_update_scroll()
	world.camera.reset_smoothing()
	world.elapsed = 12
	world.hud.set_status(world.player.health,layer,0)
	world.hud.set_objective("OBJECTIVE_PRESSURE" if at.x >= 3120 else world.objective_key())
	world.hud.set_prompt("")
	world.hud.message_label.text = ""
	world.get_node("InteractiveScenery").queue_redraw()
	world.scenery.queue_redraw()
	world.pressure.draw_to = Vector2(world.pressure.bridge.position.y,world.pressure.door.position.y)
	world.pressure.draw_from = world.pressure.draw_to
	world.pressure.queue_redraw()
	world.carrier.queue_redraw()
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(folder + "/" + label + ".png")
	if error != OK:
		push_error("Cannot save scenery preview")
		quit(1)
func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await process_frame
	world.new_game()
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	world.camera.position_smoothing_enabled = false
	world.anchor_acquired = false
	await snapshot("opening-present",Vector2(390,586),0)
	await snapshot("opening-memory",Vector2(390,586),1)
	world.anchor_acquired = true
	await snapshot("transfer-present",Vector2(720,586),0)
	await snapshot("transfer-memory",Vector2(720,586),1)
	await snapshot("carrier-present",Vector2(1390,562),0)
	world.carrier.reset()
	await snapshot("carrier-memory-dock",Vector2(1342,496),1)
	for i in 160:
		world.carrier.advance(1.0 / 60.0)
		await physics_frame
	await snapshot("carrier-memory-moving",Vector2(world.carrier.deck.position.x + 52,496),1)
	await snapshot("approach-present",Vector2(1230,541),0)
	await snapshot("approach-memory",Vector2(1230,541),1)
	await snapshot("ramp-present",Vector2(3670,586),0)
	await snapshot("ramp-memory",Vector2(3670,586),1)
	await snapshot("corridor-present",Vector2(1990,586),0)
	await snapshot("corridor-memory",Vector2(1990,586),1)
	await snapshot("circuit-present",Vector2(1795,441),0)
	await snapshot("circuit-memory",Vector2(1795,441),1)
	await snapshot("pump-present",Vector2(3340,586),0)
	await snapshot("pump-memory",Vector2(3340,586),1)
	await snapshot("well-present",Vector2(2350,586),0)
	await snapshot("well-memory",Vector2(2350,586),1)
	world.activate_item(&"circuit")
	await snapshot("circuit-powered",Vector2(1795,441),0)
	world.pressure.a_open = false
	world.pressure.b_open = true
	world.pressure.pump_on = true
	world.pressure.to_bridge = true
	world.pressure.advance(2.0)
	for i in 3: await physics_frame
	await snapshot("pressure-present",Vector2(3990,406),0)
	await snapshot("pressure-memory",Vector2(3990,406),1)
	await snapshot("pin-present",Vector2(4788,226),0)
	await snapshot("pin-memory",Vector2(4788,226),1)
	world.pressure.latched = true
	world.pressure.to_bridge = false
	world.pressure.advance(2.0)
	for i in 3: await physics_frame
	await snapshot("exit-present",Vector2(5050,406),0)
	await snapshot("exit-memory",Vector2(5050,406),1)
	world.get_node("InteractiveScenery").hide()
	# Separate depth passes at the same view help review actual layer coverage.
	world.pressure.hide()
	world.player.hide()
	for band in world.scenery.get_children(): band.hide()
	for band in world.scenery.get_children():
		band.show()
		await snapshot("plane-" + band.name,Vector2(390,586),0)
		band.hide()
	print("SCENERY CAPTURE COMPLETE")
	quit()
