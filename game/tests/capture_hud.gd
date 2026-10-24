extends SceneTree
var world: Node
var folder := ProjectSettings.globalize_path("res://../builds/task-tracker-art")
func _initialize() -> void: call_deferred("run")
func snapshot(name: String) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(folder + "/" + name + ".png")
	if error != OK:
		push_error("Cannot save HUD preview")
		quit(1)
func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await process_frame
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	world.anchor_acquired = true
	world.player.position = Vector2(1795,441)
	world.player.reset_physics_interpolation()
	world.camera.position_smoothing_enabled = false
	world.camera.force_update_scroll()
	world.camera.reset_smoothing()
	world.hud.message_label.text = ""
	world.hud.set_status(5,0,0)
	world.hud.set_objective(world.objective_key())
	world.hud.set_prompt("")
	await snapshot("hud-gameplay")
	paused = true
	await snapshot("hud-transparent-on")
	world.hud.hide()
	await snapshot("hud-transparent-off")
	world.hud.show()
	world.hud.set_status(3,0,0.6)
	world.hud.set_prompt(tr("RESTORE_CIRCUIT"))
	await snapshot("hud-damage-and-cooldown")
	world.hud.set_prompt("")
	var branches: Array[String] = [
		"01 / RECOVERY\nCompare the medical records in both time layers.",
		"02 / MAINTENANCE\nTrace the severed cable to the isolated gate.",
		"03 / SECURITY\nFind surviving evidence near the security station."]
	world.hud.set_objectives(branches)
	await snapshot("hud-three-branches-layout")
	var long_branches: Array[String] = []
	for branch in branches:
		long_branches.append(branch + "\n" + "Further evidence remains to be checked in both time layers. ".repeat(10))
	world.hud.set_objectives(long_branches)
	await snapshot("hud-long-objectives-top")
	world.hud.objective_scroll.scroll_vertical = 100000
	await snapshot("hud-long-objectives-scrolled")
	world.hud.set_objective(world.objective_key())
	world.hud.show_pause()
	await snapshot("hud-pause")
	print("PAUSE MODAL BOUNDS ",world.hud.modal.get_global_rect())
	world.hud.show_log(tr("ANCHOR_TITLE"),tr("ANCHOR_TEXT"))
	await snapshot("hud-record")
	print("RECORD MODAL BOUNDS ",world.hud.modal.get_global_rect())
	print("HUD CAPTURE COMPLETE")
	quit()
