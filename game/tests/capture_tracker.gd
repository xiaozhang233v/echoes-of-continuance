extends SceneTree
var world: Node
var folder := ProjectSettings.globalize_path("res://../builds/clean-tracker-art")
func _initialize() -> void: call_deferred("run")
func frames(count: int) -> void:
	for i in count: await process_frame
func snapshot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(folder + "/" + name + ".png")
	if result != OK:
		push_error("Cannot save task tracker preview")
		quit(1)
func toggle() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_T
	key.keycode = KEY_T
	key.pressed = true
	root.push_input(key,true)
	key = key.duplicate()
	key.pressed = false
	root.push_input(key,true)
func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	world.anchor_acquired = true
	world.progress.local_power_restored = true
	world.checkpoint_id = "pressure"
	world.restore_checkpoint()
	world.player.position = Vector2(3370,586)
	world.player.set_physics_process(false)
	world.camera.position_smoothing_enabled = false
	world.camera.force_update_scroll()
	world.hud.message_label.text = ""
	await frames(20)
	await snapshot("tasks-parallel-active")
	toggle()
	await frames(5)
	await snapshot("tasks-folding-vertical")
	await frames(15)
	await snapshot("tasks-collapsed-parallel")
	toggle()
	await frames(20)
	world.activate_item(&"valve_a")
	await frames(28)
	world.hud.message_label.text = ""
	await snapshot("tasks-one-complete-waiting")
	world.activate_item(&"valve_b")
	await frames(28)
	world.hud.message_label.text = ""
	await snapshot("tasks-two-complete-waiting")
	world.activate_item(&"pump")
	await frames(14)
	world.hud.message_label.text = ""
	await snapshot("tasks-group-complete")
	await frames(28)
	await snapshot("tasks-next-objective")
	toggle()
	await frames(20)
	await snapshot("tasks-collapsed")
	toggle()
	await frames(20)
	await snapshot("tasks-reopened")
	print("TASK TRACKER CAPTURE COMPLETE")
	quit()
