extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	var world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await process_frame
	world.new_game()
	world.camera.position_smoothing_enabled = false
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("../builds/present.png")
	world.anchor_acquired = true
	world.player.position = Vector2(720,570)
	world.cooldown_remaining = 0
	world.try_switch_layer()
	for i in 15: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("../builds/memory.png")
	world.hud.show_log(tr("ANCHOR_TITLE"),tr("ANCHOR_TEXT"))
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("../builds/record.png")
	quit()
