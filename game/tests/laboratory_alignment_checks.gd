extends SceneTree
var failures: Array[String] = []
var checks := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)
func run() -> void:
	var world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	for i in 5: await process_frame
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	var constants: Dictionary = world.Layout.get_script_constant_map()
	var frontage: Rect2 = constants.get("LAB_FRONTAGE",Rect2())
	check(frontage.position.x <= -500 and frontage.end.x >= 3660 and frontage.size.y >= 400,"frontage spans the prototype bench, puzzle and stair bay")
	var glass = world.scenery.get_node_or_null("LabFrontage")
	check(glass != null,"observation glass exists between room and exterior freight")
	var freight = world.scenery.get_node("Foreground/Freight")
	check(freight.START < -500 and freight.END > 3660,"freight travel extends beyond both ends of the whole laboratory")
	var art = load("res://opening/medical_wing_art.gd")
	check(art.POD_CENTRES.size() == 4,"ward has four treatment pods")
	for i in range(1,art.POD_CENTRES.size()):
		check(art.POD_CENTRES[i] - art.POD_CENTRES[i-1] >= 300,"treatment pods are generously spaced")
	var original: Array[Transform2D] = []
	for body in world.bodies:
		if int(body.get_meta("layer",0)) == 3: original.append(body.global_transform)
	if glass != null:
		check(glass.z_index > world.player.z_index and glass.z_index < freight.z_index,"glass is in front of gameplay and behind the conveyor")
		var initial_geometry: Array = glass.layout_geometry()
		check(initial_geometry.size() >= 4,"observation glazing is continuous across multiple structural bays")
		for camera_x in [-90,1180,1820,2950]:
			world.player.position = Vector2(camera_x,586)
			world.player.reset_physics_interpolation()
			world.update_camera_framing()
			world.camera.force_update_scroll()
			for layer in [0,1,0,1]:
				world.current_layer = layer
				for i in 3: await process_frame
				check(glass.global_transform == Transform2D.IDENTITY,"glass stays in world coordinates at x=%s layer=%s" % [camera_x,layer])
				check(freight.global_transform == Transform2D.IDENTITY,"exterior conveyor anchors stay fixed at x=%s layer=%s" % [camera_x,layer])
				check(glass.layout_geometry() == initial_geometry,"pane bounds are identical after camera motion and layer changes")
				var belt_pixel: Vector2 = world.get_global_transform_with_canvas()*Vector2(camera_x,freight.BASE_Y+34)
				check(belt_pixel.y <= root.get_visible_rect().size.y,"camera includes the exterior belt at x=%s" % camera_x)
				var index := 0
				for body in world.bodies:
					if int(body.get_meta("layer",0)) != 3: continue
					check(body.global_transform == original[index],"shared collision transform does not change across eras")
					index += 1
	check(art.bench_rect(false) == art.bench_rect(true),"bench uses one exact drawing rectangle in both eras")
	print("LABORATORY ALIGNMENT CHECKS PASSED (%d)" % checks if failures.is_empty() else "LABORATORY ALIGNMENT CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
