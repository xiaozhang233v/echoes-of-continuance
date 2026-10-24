extends SceneTree
var failures: Array[String] = []
var checks := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: " + label)
func run() -> void:
	var world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	var freight = world.scenery.get_node("Foreground").get_node_or_null("Freight")
	check(freight != null,"foreground freight is independent of the boardable shuttle")
	if freight == null:
		print("FOREGROUND FREIGHT CHECKS FAILED")
		quit(1)
		return
	check(world.carrier.deck is AnimatableBody2D,"gameplay shuttle remains physically boardable")
	check(not freight is CollisionObject2D and freight.get_child_count() == 0,"foreground transport cannot collide with or carry the player")
	check(freight.SPEED < 240 and freight.SPEED > 120,"foreground speed is slower than the previous 320 px/s")
	world.current_layer = 1
	world.player.current_layer = 1
	world.player.collision_mask = 2
	for i in 3: await process_frame
	var previous: PackedFloat32Array = freight.current_positions()
	var continuous := true
	var hidden_reset := true
	var resets := 0
	for frame in 720:
		await process_frame
		var positions: PackedFloat32Array = freight.current_positions()
		for i in positions.size():
			var step := positions[i] - previous[i]
			if step > 0:
				resets += 1
				hidden_reset = hidden_reset and previous[i] + freight.WIDTH <= freight.START + freight.SPEED / 60.0 + 0.01 and positions[i] >= freight.END - freight.SPEED / 60.0 - 0.01
			else:
				continuous = continuous and absf(step + freight.SPEED / 60.0) < 0.02
		previous = positions
	check(continuous,"foreground cargo moves left at constant speed without dwell or reversal")
	check(resets >= 3 and hidden_reset,"all cargo resets occur beyond the visible observation frontage")
	var before: float = freight.travel
	paused = true
	for i in 20: await process_frame
	check(freight.travel == before,"pause freezes foreground freight too")
	paused = false
	for i in 3: await process_frame
	check(freight.travel > before,"foreground freight resumes immediately")
	world.current_layer = 0
	await process_frame
	before = freight.travel
	for i in 20: await process_frame
	check(freight.travel == before,"damaged Present freight remains unpowered")
	print("FOREGROUND FREIGHT CHECKS PASSED (%d)" % checks if failures.is_empty() else "FOREGROUND FREIGHT CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
