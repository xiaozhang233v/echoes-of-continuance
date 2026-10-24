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
	world.player.position = Vector2(800,586)
	world.player.reset_physics_interpolation()
	world.camera.position_smoothing_enabled = true
	world.camera.force_update_scroll()
	world.camera.reset_smoothing()
	var foreground: Node2D = world.scenery.get_node("Foreground")
	var previous_canvas := 0.0
	var previous_front := 0.0
	var samples := 0
	var uneven := 0
	var largest_error := 0.0
	var frame_us: Array[int] = []
	var previous_us := Time.get_ticks_usec()
	Input.action_press("move_right")
	for i in 500:
		await RenderingServer.frame_post_draw
		var canvas_x: float = root.canvas_transform.origin.x
		var front_x: float = foreground.get_global_transform_with_canvas().origin.x
		if i > 100 and absf(canvas_x - previous_canvas) > 0.25:
			var error := absf((front_x - previous_front) - (canvas_x - previous_canvas) * 1.1)
			largest_error = maxf(largest_error,error)
			if error > 0.25: uneven += 1
			samples += 1
		var now := Time.get_ticks_usec()
		if i > 100: frame_us.append(now - previous_us)
		previous_us = now
		previous_canvas = canvas_x
		previous_front = front_x
	Input.action_release("move_right")
	frame_us.sort()
	print("FOREGROUND MOTION samples=%d uneven=%d largest_error=%.4f frame_us_median=%d p95=%d" % [samples,uneven,largest_error,frame_us[frame_us.size()/2],frame_us[int(frame_us.size()*0.95)]])
	var ok := samples > 200 and uneven == 0 and largest_error < 0.25
	print("FOREGROUND MOTION CHECKS PASSED (3)" if ok else "FOREGROUND MOTION CHECKS FAILED")
	quit(0 if ok else 1)
