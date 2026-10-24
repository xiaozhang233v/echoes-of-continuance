extends "res://tests/action_checks.gd"

func run() -> void:
	await test_slopes()
	await test_rubble_limits()
	await test_carrier()
	await test_boarding()
	await test_carrier_departure()
	print("TRAVERSAL CHECKS PASSED (%d)" % checks if failures.is_empty() else "TRAVERSAL CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)

func place(at: Vector2, layer: int) -> void:
	world.current_layer = layer
	world.player.current_layer = layer
	world.player.collision_mask = 1 << layer
	world.player.position = at
	world.player.velocity = Vector2.ZERO
	await frames(10)

func walk(x: float, budget: int = 200) -> bool:
	var dir := 1 if x > world.player.position.x else -1
	var action := "move_right" if dir > 0 else "move_left"
	Input.action_press(action)
	while (x - world.player.position.x) * dir > 0 and budget > 0:
		await physics_frame
		budget -= 1
	Input.action_release(action)
	await frames(10)
	return budget > 0

func test_slopes() -> void:
	await reset_world()
	await place(Vector2(1080,586),1)
	check(await walk(1224),"Memory transfer ramp can be ascended without jumping")
	check(world.player.is_on_floor() and world.player.position.y < 545,"Memory transfer slope raises the actual player")
	var stopped: Vector2 = world.player.position
	await frames(35)
	check(world.player.position.distance_to(stopped) < 1,"releasing input on ramp stops without sliding")
	check(await walk(1060),"Memory transfer ramp can be descended")
	check(world.player.is_on_floor() and absf(world.player.position.y - 586) < 2,"descent joins the floor without hovering")
	await place(Vector2(3680,586),1)
	check(await walk(4000),"west maintenance ramp can be walked continuously")
	check(world.player.is_on_floor() and absf(world.player.position.y - 406) < 2,"west ramp reaches distributor landing at correct height")
	check(await walk(3680),"west ramp can be walked downhill")
	check(world.player.is_on_floor() and world.player.position.y > 580,"downhill ramp keeps feet attached")
	await place(Vector2(720,586),0)
	check(await walk(875),"Present rubble is an actual walkable incline")
	check(world.player.is_on_floor() and world.player.position.y < 541,"rubble raises the player rather than hiding a rectangular wall")
	await place(Vector2(1300,586),0)
	check(await walk(1390),"fallen carrier deck is walkable rubble")
	check(world.player.is_on_floor() and world.player.position.y < 578,"fallen deck has matching slope collision")

func test_rubble_limits() -> void:
	await reset_world()
	await place(Vector2(880,532),0)
	Input.action_press("jump")
	Input.action_press("move_right")
	await frames(80)
	Input.action_release("jump")
	Input.action_release("move_right")
	check(world.player.position.x < 1026,"new rubble cannot bypass the steep fallen ceiling beam")
	await place(Vector2(4460,406),0)
	world.anchor_acquired = true
	world.cooldown_remaining = 0
	check(world.try_switch_layer(),"east common landing remains safe for switching to Memory")
	await frames(30)
	world.cooldown_remaining = 0
	check(world.try_switch_layer(),"east common landing remains safe for returning to Present")
	await place(Vector2(1230,541),0)
	world.cooldown_remaining = 0
	check(world.try_switch_layer(),"surviving transfer ramp occupies the same position in both eras")

func test_carrier() -> void:
	await reset_world()
	check(world.get("carrier") != null,"transport bay has an animated carrier")
	if world.get("carrier") == null: return
	var carrier = world.carrier
	world.set_physics_process(false)
	carrier.reset()
	await frames(3)
	await place(Vector2(carrier.deck.position.x + 52,475),1)
	await frames(25)
	check(world.player.is_on_floor() and absf(world.player.position.y - 496) < 2,"Memory carrier has a standable physical deck")
	var initial: Vector2 = world.player.position
	for i in 150:
		carrier.advance(1.0 / 60.0)
		await physics_frame
	check(world.player.position.x > initial.x + 65,"carrier transports a standing player horizontally")
	check(absf(world.player.position.y - 496) < 2,"carried player remains seated on platform surface")
	Input.action_press("jump")
	Input.action_press("move_right")
	for i in 30:
		carrier.advance(1.0 / 60.0)
		await physics_frame
	check(world.player.position.y < 486,"player can jump from moving carrier")
	Input.action_release("jump")
	Input.action_release("move_right")
	await frames(60)
	check(world.player.health == 5,"carrier jump-off has a safe floor below")
	world.set_physics_process(true)
	var before: Vector2 = carrier.deck.position
	var dock_wait: float = carrier.dwell
	world.pause_game()
	await frames(20)
	check(carrier.deck.position.is_equal_approx(before),"pause freezes transport animation and collision")
	world.resume_game()
	await frames(10)
	check(carrier.dwell < dock_wait or not carrier.deck.position.is_equal_approx(before),"transport resumes its preserved dock or travel phase immediately")
	await frames(ceili(carrier.DWELL * 60) + 5)
	check(not carrier.deck.position.is_equal_approx(before),"transport leaves the dock after its bounded dwell following pause")
	world.restore_checkpoint()
	await frames(2)
	check(is_equal_approx(carrier.deck.position.x,1290),"checkpoint restores carrier to its dock")
	world.set_physics_process(false)
	world.anchor_acquired = true
	await place(Vector2(1330,526),0)
	world.player.set_physics_process(false)
	world.player.position = Vector2(1330,526)
	world.cooldown_remaining = 0
	check(not world.try_switch_layer(),"switch rejects a Memory carrier overlapping the destination body")
	check(carrier.blocks_switch(Rect2(carrier.next_position - Vector2(0,4),Vector2(24,48)),1),"switch reserves the queued moving-platform pose")
	world.player.set_physics_process(true)
	await place(Vector2(1450,586),1)
	check(await walk(1650),"intact Memory floor remains a safe route under carrier")

func test_boarding() -> void:
	await reset_world()
	if world.get("carrier") == null: return
	world.set_physics_process(false)
	world.carrier.reset()
	await place(Vector2(1230,541),1)
	Input.action_press("jump")
	Input.action_press("move_right")
	var landed := false
	for i in 85:
		world.carrier.advance(1.0 / 60.0)
		await physics_frame
		if world.player.position.x > world.carrier.deck.position.x + 38: Input.action_release("move_right")
		if i > 5 and world.player.is_on_floor() and absf(world.player.position.y - 496) < 2:
			landed = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	check(landed,"ordinary jump from approach ramp boards the carrier through real physics")
	if not landed: return
	var offset: float = world.player.position.x - world.carrier.deck.position.x
	var reversed := false
	for i in 440:
		world.carrier.advance(1.0 / 60.0)
		await physics_frame
		if world.carrier.direction == -1 and world.carrier.dwell == 0: reversed = true
	check(reversed,"carrier reaches far dock, dwells and returns")
	check(absf(world.player.position.x - world.carrier.deck.position.x - offset) < 8,"standing rider stays aboard through a direction reversal")
	check(world.player.is_on_floor() and absf(world.player.position.y - 496) < 2,"reversing carrier does not drop or launch the rider")
	world.anchor_acquired = true
	world.cooldown_remaining = 0
	check(world.try_switch_layer(),"rider can leave Memory without being trapped by the absent Present carrier")
	await frames(60)
	check(world.current_layer == 0,"leaving the carrier keeps the requested time layer")

func test_carrier_departure() -> void:
	for direction in [1,-1]:
		await reset_world()
		world.set_physics_process(false)
		var carrier = world.carrier
		var budget := 500
		while (carrier.direction != direction or carrier.dwell > 0) and budget > 0:
			carrier.advance(1.0 / 60.0)
			await physics_frame
			budget -= 1
		await place(Vector2(carrier.deck.position.x + 52,472),1)
		await frames(25)
		for i in 20:
			carrier.advance(1.0 / 60.0)
			await physics_frame
		await process_frame
		var before: Vector2 = world.player.position
		world.pause_game()
		await frames(12)
		check(world.player.position.distance_to(before) < 0.01,"paused rider does not drift in direction %d" % direction)
		var platform_before: Vector2 = carrier.deck.position
		var rider_offset: Vector2 = world.player.position - platform_before
		world.resume_game()
		carrier.advance(1.0 / 60.0)
		await physics_frame
		await process_frame
		check(carrier.deck.position.distance_to(platform_before) <= carrier.SPEED / 60 + 0.1,"resuming does not jump the carrier on the first frame")
		check((world.player.position - carrier.deck.position).distance_to(rider_offset) < carrier.SPEED / 60 + 0.1 and world.player.is_on_floor(),"first resumed frame preserves rider position relative to deck")
		before = world.player.position
		world.anchor_acquired = true
		world.cooldown_remaining = 0
		var velocity: Vector2 = world.player.velocity
		check(world.try_switch_layer(),"rider can switch off carrier in direction %d" % direction)
		check(world.player.position == before and world.player.velocity == velocity,"Q itself preserves rider pose and velocity in direction %d" % direction)
		for i in 10:
			carrier.advance(1.0 / 60.0)
			await physics_frame
			await process_frame
		check(absf(world.player.position.x - before.x) < carrier.SPEED * carrier.SPEED / 3800.0 + carrier.SPEED / 60.0 + 1,"leaving carrier inherits bounded motion once without teleport in direction %d" % direction)
		# Restore while standing on a moving platform, not just after jumping off it.
		await place(Vector2(carrier.deck.position.x + 52,472),1)
		await frames(25)
		for i in 20:
			carrier.advance(1.0 / 60.0)
			await physics_frame
		world.restore_checkpoint()
		await frames(8)
		check(absf(world.player.position.x - world.CHECKPOINTS.pod.x) < 1,"checkpoint from carrier does not carry old platform displacement to the pod: %s" % world.player.position)
