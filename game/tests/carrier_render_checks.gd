extends SceneTree
var world: Node
func _initialize() -> void: call_deferred("run")
func run() -> void:
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	world.current_layer = 1
	world.player.current_layer = 1
	world.player.collision_mask = 2
	world.player.position = Vector2(1342,476)
	world.player.reset_physics_interpolation()
	world.scenery.hide()
	world.get_node("InteractiveScenery").hide()
	world.hud.hide()
	var camera := Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position = Vector2(1400,360)
	root.add_child(camera)
	camera.make_current()
	var previous := -1
	var stalls := 0
	var samples := 0
	var largest := 0
	for i in 700:
		await RenderingServer.frame_post_draw
		var frame: Image = root.get_texture().get_image()
		var left := -1
		for x in range(400,1050):
			var c := frame.get_pixel(x,521)
			if c.r > 0.56 and c.g > 0.78 and c.b > 0.75:
				left = x
				break
		var moving: bool = world.carrier.dwell <= 0
		if world.carrier.get("motion_speed") != null: moving = moving and absf(world.carrier.motion_speed) >= 125
		if moving and left >= 0:
			if previous >= 0:
				samples += 1
				var change := absi(left - previous)
				if change == 0: stalls += 1
				largest = maxi(largest,change)
			previous = left
		else: previous = -1
	var ratio := float(stalls) / maxi(samples,1)
	print("CARRIER RENDER samples=%d stalled=%d ratio=%.3f maximum_step=%d" % [samples,stalls,ratio,largest])
	var ok := samples > 90 and ratio < 0.25 and largest <= 3
	var pause_budget := 600
	while absf(world.carrier.motion_speed) < 125 and pause_budget > 0:
		await RenderingServer.frame_post_draw
		pause_budget -= 1
	world.pause_game()
	# Ignore the modal canvas; compare the actual assembly and rider behind it.
	world.hud.hide()
	await RenderingServer.frame_post_draw
	var paused_pixels: PackedByteArray = root.get_texture().get_image().get_region(Rect2i(400,435,680,110)).get_data()
	var frozen := true
	for i in 24:
		await RenderingServer.frame_post_draw
		var pixels: PackedByteArray = root.get_texture().get_image().get_region(Rect2i(400,435,680,110)).get_data()
		if pixels != paused_pixels: frozen = false
	print("CARRIER PAUSE rendered_assembly_frozen=%s" % frozen)
	world.resume_game()
	ok = ok and pause_budget > 0 and frozen
	print("CARRIER RENDER CHECKS PASSED (4)" if ok else "CARRIER RENDER CHECKS FAILED")
	quit(0 if ok else 1)
