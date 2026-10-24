extends SceneTree
# Rendered acceptance: a softly lit clinical ward leads continuously into a dark ruined lab.
var world: Node
var failures: Array[String] = []
var checks := 0
var folder := ProjectSettings.globalize_path("res://../production/qa/evidence/medical-wing-v019")

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		print("FAIL: ", message)

func capture(label: String, layer: int) -> Image:
	world.current_layer = layer
	world.player.current_layer = layer
	world.player.collision_mask = 1 << layer
	world.hud.set_status(world.player.health,layer,0)
	world.scenery.queue_redraw()
	world.get_node("InteractiveScenery").queue_redraw()
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var frame: Image = root.get_texture().get_image()
	check(frame.save_png(folder + "/" + label + ".png") == OK, "save " + label)
	return frame

func mean_light(frame: Image, area: Rect2) -> float:
	var canvas: Transform2D = world.get_global_transform_with_canvas()
	var total := 0.0
	var count := 0
	for y in range(int(area.position.y), int(area.end.y), 5):
		for x in range(int(area.position.x), int(area.end.x), 5):
			var p := canvas * Vector2(x,y)
			if p.x < 0 or p.y < 0 or p.x >= frame.get_width() or p.y >= frame.get_height(): continue
			var c := frame.get_pixel(int(p.x), int(p.y))
			total += c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
			count += 1
	return total / maxf(count,1)

func color_distance(a: Color, b: Color) -> float:
	return Vector3(a.r,a.g,a.b).distance_to(Vector3(b.r,b.g,b.b))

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
	world.player.position = Vector2(world.CHECKPOINTS.pod.x,586)
	world.player.reset_physics_interpolation()
	world.update_camera_framing()
	world.camera.force_update_scroll()
	world.camera.reset_smoothing()
	world.elapsed = 12
	world.hud.hide()
	var present: Image = await capture("present-before-power",0)
	var memory: Image = await capture("memory",1)
	var area := Rect2(world.CHECKPOINTS.pod.x-130,470,240,100)
	var present_light := mean_light(present,area)
	var memory_light := mean_light(memory,area)
	print("Wing luminance: present=%.4f memory=%.4f ratio=%.2f" % [present_light,memory_light,memory_light / maxf(present_light,0.001)])
	check(memory_light >= present_light * 1.25, "Memory ward is brighter while Present retains soft reserve lighting")
	check(present_light >= 0.025, "Present retains readable silhouettes rather than blacking out")
	world.progress.local_power_restored = true
	var powered: Image = await capture("present-after-power",0)
	check(absf(mean_light(powered,area)-present_light) < 0.004, "downstream maintenance power does not relight the isolated medical wing")
	world.player.position = Vector2(world.Layout.ANCHOR_POSITION.x-55,586)
	world.player.reset_physics_interpolation()
	world.update_camera_framing()
	world.camera.force_update_scroll()
	world.camera.reset_smoothing()
	var bench_before: Image = await capture("lab-before-pickup",0)
	world.anchor_acquired = true
	var taken: Image = await capture("present-anchor-taken",0)
	var anchor_area := Rect2(world.Layout.ANCHOR_POSITION + load("res://opening/medical_wing_art.gd").ANCHOR_SEAT - Vector2(9,9),Vector2(18,18))
	check(absf(mean_light(taken,anchor_area) - mean_light(bench_before,anchor_area)) > 0.008,"the acquired Anchor disappears from its physical clamp")
	world.anchor_acquired = false
	world.progress.local_power_restored = false
	world.hud.show()
	world.hud.set_status(world.player.health,0,0)
	world.hud.set_objective(world.objective_key())
	world.hud.set_prompt("")
	world.hud.message_label.text = ""
	var lab_present: Image = await capture("lab-present-gameplay",0)
	var lab_memory: Image = await capture("lab-memory-gameplay",1)
	var lab_area := Rect2(-320,470,300,100)
	var lab_light := mean_light(lab_present,lab_area)
	check(mean_light(lab_memory,lab_area) >= lab_light * 2.5,"Memory laboratory is substantially brighter than the ruined Present laboratory")
	check(present_light > lab_light * 2.5,"Present ward remains softly lit compared with the ruined laboratory")
	world.player.position = Vector2(world.CHECKPOINTS.pod.x,586)
	world.player.reset_physics_interpolation()
	world.update_camera_framing()
	world.camera.force_update_scroll()
	world.camera.reset_smoothing()
	await capture("present-gameplay",0)
	await capture("memory-gameplay",1)
	world.player.position = Vector2(world.Layout.WARD_END,586)
	world.player.reset_physics_interpolation()
	world.update_camera_framing()
	world.camera.force_update_scroll()
	world.camera.reset_smoothing()
	await capture("threshold-present-gameplay",0)
	await capture("threshold-memory-gameplay",1)
	world.player.position = Vector2(600,586)
	world.player.reset_physics_interpolation()
	world.update_camera_framing()
	world.camera.force_update_scroll()
	world.camera.reset_smoothing()
	world.hud.hide()
	world.scenery.get_node("Foreground").hide()
	world.camera.zoom = Vector2.ONE
	world.camera.position.y = -175
	world.camera.force_update_scroll()
	var boundary: Image = await capture("structure-boundary",0)
	var canvas: Transform2D = world.get_global_transform_with_canvas()
	var floor_at := canvas * Vector2(1047,701)
	var source_at := canvas * Vector2(764,174)
	var floor_color := boundary.get_pixel(int(floor_at.x),int(floor_at.y))
	var source_color := boundary.get_pixel(int(source_at.x),int(source_at.y))
	print("Boundary pixels: floor=",floor_color.to_html()," source=",source_color.to_html())
	check(color_distance(floor_color,Color("323729")) < 0.02,"floor beyond x=850 retains its grounded surface in the darker transfer area")
	check(color_distance(source_color,Color("17231f")) < 0.02,"the fallen CL-04 panel still has its dark missing ceiling source")
	world.player.position = Vector2(world.Layout.WARD_END,586)
	world.player.reset_physics_interpolation()
	world.update_camera_framing()
	world.camera.force_update_scroll()
	var hall: Image = await capture("corridor-without-columns",1)
	canvas = world.get_global_transform_with_canvas()
	var left_at := canvas * Vector2(world.Layout.WARD_END-3,524)
	var right_at := canvas * Vector2(world.Layout.WARD_END+3,524)
	check(color_distance(hall.get_pixelv(left_at),hall.get_pixelv(right_at)) < 0.055,"corridor background joins continuously even with foreground columns removed")
	world.player.position = Vector2(245,586)
	world.player.reset_physics_interpolation()
	world.update_camera_framing()
	world.camera.force_update_scroll()
	world.elapsed = 0
	var light_on: Image = await capture("lab-emergency-high",0)
	world.elapsed = 3.7
	var light_low: Image = await capture("lab-emergency-low",0)
	check(mean_light(light_on,Rect2(245,448,26,2))-mean_light(light_low,Rect2(245,448,26,2)) > 0.04,"a local failed lamp changes brightness over time")
	world.elapsed = 12
	world.scenery.get_node("Foreground").show()
	world.hud.show()
	for spot in [{"name":"lab-exit","at":Vector2(600,586)},{"name":"transfer","at":Vector2(1050,586)},{"name":"maintenance","at":Vector2(2130,586)},{"name":"pressure","at":Vector2(3370,586)}]:
		world.player.position = spot.at
		world.player.reset_physics_interpolation()
		world.update_camera_framing()
		world.camera.force_update_scroll()
		world.camera.reset_smoothing()
		await capture(spot.name + "-present-gameplay",0)
		await capture(spot.name + "-memory-gameplay",1)
	print("MEDICAL WING RENDER CHECKS PASSED (%d)" % checks if failures.is_empty() else "MEDICAL WING RENDER CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
