extends SceneTree
var world: Node
func _initialize() -> void:
	call_deferred("run")
func snapshot(name: String, at: Vector2, layer: int) -> void:
	world.player.position = at
	world.player.current_layer = layer
	world.current_layer = layer
	world.player.collision_mask = 1 << layer
	world.hud.set_status(world.player.health,layer,0)
	world.hud.set_objective("OBJECTIVE_PRESSURE")
	var target = world.nearest_interactable()
	world.hud.set_prompt(world.pressure.prompt(target.interaction_id) if target and world.pressure.CONTROLS.has(target.interaction_id) else "")
	world.camera.position.x = 320
	world.camera.reset_smoothing()
	world.queue_redraw()
	world.scenery.queue_redraw()
	world.pressure.queue_redraw()
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../builds/pressure-" + name + ".png")
	var error := root.get_texture().get_image().save_png(path)
	if error != OK: quit(1)
func run() -> void:
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	for i in 10: await physics_frame
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	world.camera.position_smoothing_enabled = false
	await snapshot("pump",Vector2(3450,586),0)
	await snapshot("memory-pump",Vector2(3450,586),1)
	world.pressure.a_open = false
	world.pressure.b_open = true
	world.pressure.pump_on = true
	world.pressure.to_bridge = true
	world.pressure.advance(2.0)
	await snapshot("bridge",Vector2(3990,406),0)
	await snapshot("memory-stairs",Vector2(4460,406),1)
	world.pressure.latched = true
	world.pressure.to_bridge = false
	world.pressure.advance(2.0)
	await snapshot("pin",Vector2(4830,226),0)
	await snapshot("solved",Vector2(3990,406),0)
	quit()
