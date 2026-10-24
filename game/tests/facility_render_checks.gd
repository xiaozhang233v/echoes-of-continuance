extends SceneTree
class ExteriorProbe:
	extends "res://opening/environment_layer.gd"
	func skyline(_memory: bool) -> void:
		draw_rect(Rect2(-8000,-8000,20000,20000),Color.MAGENTA)
var world: Node
var failures: Array[String] = []
var checks := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		print("FAIL: ",message)
func inspect(at: Vector2, layer: int, outside_expected: bool) -> void:
	world.player.position = at
	world.current_layer = layer
	world.player.current_layer = layer
	world.camera.position.x = 320 if at.x >= 3120 else 0
	world.update_camera_framing()
	world.camera.force_update_scroll()
	world.scenery.queue_redraw()
	world.pressure.queue_redraw()
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var frame: Image = root.get_texture().get_image()
	var far = world.scenery.get_node("FarBackground")
	var openings: Array = far.exterior_openings()
	var canvas: Transform2D = world.get_global_transform_with_canvas()
	var leaks := 0
	var visible := 0
	for y in range(94,frame.get_height(),4):
		for x in range(0,frame.get_width(),4):
			var color := frame.get_pixel(x,y)
			if color.r > 0.8 and color.b > 0.8 and color.g < 0.25:
				visible += 1
				var contained := false
				for aperture: Rect2 in openings:
					contained = contained or aperture.has_point(canvas.affine_inverse() * Vector2(x,y))
				if not contained: leaks += 1
	check(leaks == 0,"no exterior leaks beyond wall openings at x=%d layer=%d" % [at.x,layer])
	check((visible > 0) == outside_expected,"expected exterior reveal at x=%d layer=%d" % [at.x,layer])
func run() -> void:
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await process_frame
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	world.camera.position_smoothing_enabled = false
	var far = world.scenery.get_node("FarBackground")
	far.set_script(ExteriorProbe)
	far.world = world
	far.scroll_scale = Vector2(0.18,0.12)
	for at in [Vector2(world.CHECKPOINTS.pod.x,586),Vector2(world.Layout.WARD_END,586),Vector2(world.Layout.ANCHOR_POSITION.x,586),Vector2(160,586),Vector2(820,586),Vector2(1990,586),Vector2(2350,586),Vector2(3340,586),Vector2(3990,406)]:
		for layer in 2: await inspect(at,layer,false)
	await inspect(Vector2(5050,406),0,false)
	await inspect(Vector2(5050,406),1,true)
	world.pressure.a_open = false
	world.pressure.b_open = true
	world.pressure.pump_on = true
	world.pressure.to_bridge = false
	await inspect(Vector2(5050,406),0,true)
	print("FACILITY RENDER CHECKS PASSED (%d)" % checks if failures.is_empty() else "FACILITY RENDER CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
