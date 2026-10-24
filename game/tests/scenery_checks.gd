extends SceneTree
# Catches flat/same-speed scenery, inverted depth, and artwork moving gameplay geometry.
var failures: Array[String] = []
var checks := 0
var world: Node

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures.append(label)
		print("FAIL: ",label)

func settle() -> void:
	# Teleports must flush interpolation and allow the physics-driven camera to tick.
	world.player.reset_physics_interpolation()
	world.update_camera_framing()
	world.camera.force_update_scroll()
	for i in 2: await physics_frame
	for i in 4: await process_frame

func run() -> void:
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await process_frame
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	world.camera.position_smoothing_enabled = false
	var bands: Array[Node2D] = []
	for label in ["FarBackground","MidBackground","Foreground"]:
		var band = world.scenery.get_node_or_null(label)
		check(band != null, label + " is available in the scene")
		if band != null: bands.append(band)
	if bands.size() == 3:
		check(bands[0].z_index < bands[1].z_index and bands[1].z_index < world.scenery.z_index and bands[2].z_index > world.player.z_index,"backgrounds and foreground bracket gameplay")
		world.player.position = Vector2(1400,560)
		await settle()
		var before: Array[float] = []
		for band in bands: before.append(band.get_global_transform_with_canvas().origin.x)
		var collision_poses: Array[Transform2D] = []
		for body in world.bodies: collision_poses.append(body.transform)
		world.player.position.x += 300
		await settle()
		var movement: Array[float] = []
		for i in 3: movement.append(before[i] - bands[i].get_global_transform_with_canvas().origin.x)
		check(movement[0] > 0 and movement[0] < movement[1] and is_equal_approx(movement[1],300.0) and movement[2] > 300,"distant view moves slowly, room shell matches world, and foreground overtakes")
		for i in world.bodies.size(): check(world.bodies[i].transform == collision_poses[i],"parallax keeps collider %d fixed" % i)
		world.player.position = Vector2(720,575)
		world.anchor_acquired = true
		await settle()
		var old_position: Vector2 = world.player.position
		var initial_scenery: Array[Node] = world.scenery.get_children()
		for layer in 6:
			world.cooldown_remaining = 0
			check(world.try_switch_layer(),"scene permits repeated valid era switches")
			await settle()
			check(world.player.position == old_position,"era artwork keeps player position")
		check(world.scenery.get_children() == initial_scenery,"era switches reuse the existing scenery nodes")
		var front = bands[2]
		check(front.foreground_alpha(front.to_local(world.player.global_position)) < 0.3,"foreground fades around Elias")
		check(front.has_method("supported"),"foreground rubble checks actual terrain after parallax")
		if front.has_method("supported"):
			check(not front.supported(front.to_local(Vector2(1500,660)).x,90),"rubble never bridges the Present pit")
			check(front.supported(front.to_local(Vector2(300,660)).x,90),"foreground remains on intact floor")
			check(not front.supported(front.to_local(Vector2(4700,660)).x,90),"floor rubble never floats on the side face of a higher platform")
			world.cooldown_remaining = 0
			world.try_switch_layer()
			check(not front.supported(front.to_local(Vector2(1500,660)).x,90),"thin Memory span does not create floating props on the shaft wall")

	print("SCENERY CHECKS PASSED (%d)" % checks if failures.is_empty() else "SCENERY CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
