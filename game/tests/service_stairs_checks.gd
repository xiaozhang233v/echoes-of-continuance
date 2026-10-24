extends "res://tests/action_checks.gd"

func key_action(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(2)

func walk(x: float) -> bool:
	var direction := signf(x-world.player.position.x)
	var action := "move_right" if direction > 0 else "move_left"
	Input.action_press(action)
	var budget := 300
	while (x-world.player.position.x)*direction > 0 and budget > 0:
		await physics_frame
		budget -= 1
	Input.action_release(action)
	await frames(12)
	return budget > 0

func switch_on_stairs(label: String) -> void:
	var at: Vector2 = world.player.position
	var velocity: Vector2 = world.player.velocity
	world.cooldown_remaining = 0
	check(world.try_switch_layer(),"Q succeeds on "+label)
	check(world.player.position == at and world.player.velocity == velocity,"Q preserves exact pose and velocity on "+label)
	await frames(10)
	check(world.player.is_on_floor() and world.player.position.distance_to(at)<0.25,"Q does not drop or displace the player on "+label)

func board_stairs(held_frames: int = 25) -> void:
	Input.action_press("move_right")
	Input.action_press("jump")
	await frames(held_frames)
	Input.action_release("jump")
	await frames(maxi(0,30-held_frames))
	Input.action_release("move_right")
	await frames(35)
	check(world.player.is_on_floor() and world.player.position.y<560,"jump boards the lower flight")

func tap_drop() -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = KEY_S
		event.physical_keycode = KEY_S
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await frames(3)

func prepare_entry(layer: int) -> void:
	await reset_world()
	world.anchor_acquired = true
	world.current_layer = layer
	world.player.current_layer = layer
	world.player.collision_mask = 1 << layer
	world.player.position = Vector2(3115,586)
	world.player.velocity = Vector2.ZERO
	await frames(15)

func test_drop_and_edge_cases() -> void:
	for layer in 2:
		for spot in ["lower","turn","upper","top"]:
			await prepare_entry(layer)
			await board_stairs()
			if spot=="lower":
				check(await walk(3300),"reach lower drop point")
			else:
				check(await walk(3570),"reach turning platform for drop test")
				if spot=="upper": check(await walk(3300),"reach upper drop point")
				if spot=="top": check(await walk(3120),"reach top drop point beyond the gate")
			var at: Vector2 = world.player.position
			await tap_drop()
			check(world.player.position.y>at.y and not world.player.is_on_floor(),"brief S drops from %s in era %d" % [spot,layer])
			var falling: Vector2 = world.player.position
			var speed: Vector2 = world.player.velocity
			world.cooldown_remaining = 0
			check(world.try_switch_layer() and world.player.position==falling and world.player.velocity==speed,"Q preserves falling pose and speed from "+spot)
			world.pause_game()
			await frames(4)
			check(world.player.position==falling,"pause freezes S descent")
			world.resume_game()
			await frames(75)
			check(world.player.is_on_floor() and absf(world.player.position.y-586)<1,"S bypasses every lower stair surface from "+spot)
			check(absf(world.player.position.x-at.x)<0.2,"S drops vertically without teleporting sideways")
			check(await walk(3260),"ground is walkable after drop")

		# Turn as soon as the body center crosses the seam, without settling inside the landing.
		await prepare_entry(layer)
		await board_stairs(2)
		Input.action_press("move_right")
		var budget := 200
		while world.player.position.x<3523 and budget>0:
			await physics_frame
			budget -= 1
		Input.action_release("move_right")
		check(budget>0,"reach the switchback seam")
		world.cooldown_remaining = 0
		var seam: Vector2 = world.player.position
		check(world.try_switch_layer() and world.player.position==seam,"Q is aligned at the switchback seam")
		check(await walk(3320),"immediate reversal enters the upper flight")
		check(world.player.is_on_floor() and world.player.position.y<330,"no W is needed at the seam")
		# Pause input must not become a delayed drop after resuming.
		world.pause_game()
		await tap_drop()
		world.resume_game()
		await frames(12)
		check(world.player.is_on_floor() and world.player.position.y<330,"paused S tap is not replayed")
		# S wins over a buffered jump and its coyote window.
		Input.action_press("jump")
		await tap_drop()
		await frames(75)
		check(world.player.is_on_floor() and absf(world.player.position.y-586)<1,"S plus Space drops without an accidental rebound")
		Input.action_release("jump")
		await frames(3)

		await prepare_entry(layer)
		check(await walk(3380),"reach ground underneath the higher part of the lower flight")
		Input.action_press("jump")
		await frames(25)
		Input.action_release("jump")
		await frames(60)
		check(world.player.is_on_floor() and absf(world.player.position.y-586)<1,"jumping below unreachable stairs does not pull the player onto them")

		await prepare_entry(layer)
		await board_stairs()
		check(await walk(3570),"reach landing for recovery test")
		await tap_drop()
		world.checkpoint_id = "pressure"
		world.restore_checkpoint()
		await frames(20)
		check(world.player.is_on_floor() and absf(world.player.position.y-586)<1,"checkpoint during drop restores ordinary ground support")
		check(await walk(3115),"return to entrance after checkpoint")
		await board_stairs()
		check(await walk(3570),"landing collision is restored after checkpoint")
		check(world.player.is_on_floor() and absf(world.player.position.y-416)<1,"checkpoint restores platforms after a drop")

func run() -> void:
	await reset_world()
	var stairs = world.get_node_or_null("ServiceStairs")
	check(stairs != null,"double-flight staircase has a physical traversal component")
	if stairs == null:
		print("SERVICE STAIRS CHECKS FAILED %d/%d" % [failures.size(),checks])
		quit(1)
		return
	for layer in 2:
		await reset_world()
		stairs = world.get_node("ServiceStairs")
		world.anchor_acquired = true
		world.current_layer = layer
		world.player.current_layer = layer
		world.player.collision_mask = 1 << layer
		world.player.position = Vector2(3115,586)
		world.player.velocity = Vector2.ZERO
		await frames(15)
		# The ground corridor remains available without selecting the stairs.
		check(await walk(3635),"ground corridor remains traversable in era %d" % layer)
		check(absf(world.player.position.y-586)<1,"walking below stairs stays on the ground")
		check(await walk(3115),"ground corridor can also be walked back")
		await board_stairs()
		check(await walk(3330),"jump boarding continues into ordinary uphill walking")
		check(world.player.is_on_floor() and world.player.position.y<515 and world.player.position.y>470,"first flight supports the actual player")
		await switch_on_stairs("lower flight")
		Input.action_press("move_right")
		await frames(8)
		var walking_position: Vector2 = world.player.position
		var walking_velocity: Vector2 = world.player.velocity
		world.cooldown_remaining = 0
		check(world.try_switch_layer(),"Q succeeds during actual stair movement")
		check(world.player.position == walking_position and world.player.velocity == walking_velocity,"moving Q preserves position and velocity exactly")
		await frames(8)
		Input.action_release("move_right")
		await frames(12)
		check(world.player.is_on_floor() and world.player.position.x>walking_position.x,"walking continues on the same flight after Q")
		var stopped: Vector2 = world.player.position
		await frames(35)
		check(world.player.position.distance_to(stopped)<0.2,"releasing input does not slide down the flight")
		check(await walk(3570),"first flight meets the turning landing")
		check(world.player.is_on_floor() and absf(world.player.position.y-416)<1,"turning landing has the shared y=440 support surface")
		await switch_on_stairs("turning landing")
		check(await walk(3300),"return flight can be climbed in the opposite direction")
		check(world.player.is_on_floor() and world.player.position.y<330,"second flight raises the player")
		await switch_on_stairs("upper flight")
		check(await walk(3075),"upper flight joins the upper platform")
		check(world.player.is_on_floor() and absf(world.player.position.y-246)<1,"upper platform supports feet at y=270")
		await switch_on_stairs("upper landing")
		Input.action_press("jump")
		await frames(12)
		world.cooldown_remaining = 0
		var in_air: Vector2 = world.player.position
		check(world.try_switch_layer() and world.player.position == in_air,"jumping Q keeps the upper-platform position")
		Input.action_release("jump")
		await frames(55)
		check(world.player.is_on_floor() and absf(world.player.position.y-246)<1,"jump lands back on the shared upper platform")
		var before_pause: Vector2 = world.player.position
		world.pause_game()
		await frames(8)
		check(world.player.position == before_pause,"pause holds the player on the upper platform")
		world.resume_game()
		check(await walk(3570),"upper flight can be descended without jumping")
		check(absf(world.player.position.y-416)<1,"descent reaches the same turning platform")
		await tap_drop()
		await frames(65)
		check(absf(world.player.position.y-586)<1,"brief S tap drops directly from the turning platform")
		check(await walk(3115),"ground route remains accessible after dropping")
		check(world.player.is_on_floor() and absf(world.player.position.y-586)<1,"descent meets the original ground without a gap")
		check(await walk(3260),"leaving the staircase restores the ground route")
		check(absf(world.player.position.y-586)<1,"the ground route does not recapture the returning player")
		# Every physical piece is a single shared object, never swapped or repositioned by Q.
		var anchors: Array[Transform2D] = []
		var shapes: Array[Shape2D] = []
		for body in stairs.solids:
			check(body.collision_layer == 3,"stair/landing collision is present in both eras")
			anchors.append(body.global_transform)
			shapes.append(body.get_child(0).shape)
		for repeat in 4:
			world.cooldown_remaining = 0
			check(world.try_switch_layer(),"switch below the staircase remains legal")
			for i in stairs.solids.size():
				check(stairs.solids[i].global_transform == anchors[i] and stairs.solids[i].get_child(0).shape == shapes[i],"Q reuses identical stair and platform geometry")
		# Existing destination blockers still reject an occupied target.
		var blocker = world.create_floor(Rect2(world.player.position-Vector2(8,18),Vector2(16,36)),1 << (1-world.current_layer))
		await frames(3)
		world.cooldown_remaining = 0
		check(not world.try_switch_layer(),"stair exclusions do not bypass other target-layer walls")
		blocker.queue_free()
		await frames(3)
		check(await walk(3115),"can return to the staircase after traversing the corridor")
		await board_stairs(2)
		check(await walk(3570),"turning landing can be revisited")
		Input.action_press("jump")
		check(await walk(3770),"jumping off the stair landing returns to the adjacent room")
		Input.action_release("jump")
		check(stairs.route == 0 and stairs.prompt().is_empty(),"leaving the staircase clears route selection and stair-only hints")
		stairs.select_route(2)
		world.checkpoint_id = "pressure"
		world.restore_checkpoint()
		await frames(15)
		check(stairs.route == 0 and absf(world.player.position.y-586)<1,"checkpoint recovery clears the selected stair route")
	await test_drop_and_edge_cases()
	print("SERVICE STAIRS CHECKS PASSED (%d)" % checks if failures.is_empty() else "SERVICE STAIRS CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)
