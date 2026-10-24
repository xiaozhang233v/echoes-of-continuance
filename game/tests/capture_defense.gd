extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	var world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	for i in 12: await physics_frame
	world.player.position = Vector2(1845,586)
	world.camera.position_smoothing_enabled = false
	for i in 3: await physics_frame
	world.player.request_push()
	for i in 8: await physics_frame
	await snapshot("push")
	for i in 25: await physics_frame
	world.player.facing = -1
	world.player.request_dodge()
	for i in 3: await physics_frame
	await snapshot("dodge")
	world.pause_game()
	await snapshot("defense-help")
	quit()
func snapshot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("../builds/" + name + ".png")
