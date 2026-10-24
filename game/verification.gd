extends Node
var world: Node
var failed := false
func _ready() -> void:
	call_deferred("run")
func frames(count: int) -> void:
	for i in count: await get_tree().physics_frame
func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		print("FAIL: " + message)
func walk_to(x: float) -> void:
	var direction := 1 if x > world.player.position.x else -1
	var action := "move_right" if direction == 1 else "move_left"
	Input.action_press(action)
	var budget := 900
	while (x - world.player.position.x) * direction > 0 and budget > 0:
		await get_tree().physics_frame
		budget -= 1
	Input.action_release(action)
	check(budget > 0,"walk reached %.0f, actual %s" % [x,str(world.player.position)])
	await frames(6)

func jump_to(x: float) -> void:
	var budget := 100
	while not world.player.is_on_floor() and budget > 0:
		await get_tree().physics_frame
		budget -= 1
	check(budget > 0,"jump begins from a real landing")
	Input.action_press("jump")
	await walk_to(x)
	Input.action_release("jump")
	await frames(30)

func ride_carrier() -> void:
	# Board from the approach ramp through the same inputs as a player, then ride a moving deck.
	var budget := 800
	while not (world.carrier.deck.position.x < 1300 and world.carrier.dwell > 0.3 and world.carrier.direction == 1) and budget > 0:
		await get_tree().physics_frame
		budget -= 1
	check(budget > 0,"carrier returns to its boarding dock")
	Input.action_press("jump")
	Input.action_press("move_right")
	var boarded := false
	for i in 100:
		await get_tree().physics_frame
		if world.player.position.x > world.carrier.deck.position.x + 38: Input.action_release("move_right")
		if i > 5 and world.player.is_on_floor() and absf(world.player.position.y - 496) < 2:
			boarded = true
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	check(boarded,"real jump input boards the Memory carrier")
	await get_tree().process_frame
	tap_key(KEY_ESCAPE)
	check(get_tree().paused,"Escape pauses while riding the carrier")
	var paused_position: Vector2 = world.player.position
	await frames(12)
	check(world.player.position == paused_position,"paused carrier rider remains fixed")
	tap_key(KEY_ESCAPE)
	check(not get_tree().paused,"Escape resumes the carrier without losing input")
	var start_x: float = world.player.position.x
	await frames(120)
	check(world.player.position.x > start_x + 50 and world.player.is_on_floor(),"animated carrier physically transports the player")

func switch_layer() -> void:
	var previous: int = world.current_layer
	while world.cooldown_remaining > 0: await get_tree().physics_frame
	Input.action_press("switch_layer")
	await frames(2)
	Input.action_release("switch_layer")
	await frames(2)
	check(world.current_layer != previous,"input switches active layer")
func interact() -> void:
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")
	await frames(2)
func tap_key(key: Key, direction: Key = KEY_NONE) -> void:
	var events := [[key,true],[key,false]]
	if direction != KEY_NONE:
		events.push_front([direction,true])
		events.append([direction,false])
	for pair in events:
		var event := InputEventKey.new()
		event.physical_keycode = pair[0]
		event.keycode = pair[0]
		event.pressed = pair[1]
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func run() -> void:
	world = get_parent()
	get_tree().create_timer(120.0).timeout.connect(func():
		printerr("PLAYTHROUGH TIMEOUT")
		get_tree().quit(1))
	await frames(12)
	tap_key(KEY_K,KEY_A)
	await frames(3)
	check(world.player.action_state() == &"push" and world.player.facing == -1,"exported push retains brief directional input")
	await frames(24)
	var dodge_start: float = world.player.position.x
	tap_key(KEY_SHIFT,KEY_D)
	await frames(3)
	check(world.player.action_state() == &"dodge" and world.player.facing == 1,"exported dodge retains brief directional input")
	await frames(18)
	check(world.player.position.x > dodge_start + 60 and world.player.dodge_cooldown_remaining > 0,"exported dodge moves body and retains cooldown")
	tap_key(KEY_J,KEY_A)
	await frames(3)
	check(world.player.combo_step == 1 and world.player.facing == -1,"exported attack retains brief directional input")
	await frames(24)
	await walk_to(world.Layout.ANCHOR_POSITION.x - 10)
	await interact()
	check(world.anchor_acquired,"anchor picked up through actual input")
	await walk_to(810)
	await switch_layer()
	await walk_to(1035)
	await walk_to(1230)
	check(world.player.is_on_floor() and world.player.position.y < 545,"transfer ramp ascended without jumping")
	await ride_carrier()
	var dock_budget := 500
	while not (world.carrier.direction == -1 and world.carrier.dwell > 0.5) and dock_budget > 0:
		await get_tree().physics_frame
		dock_budget -= 1
	check(dock_budget > 0,"carrier reaches the raised electrical service bay")
	await jump_to(1795)
	check(world.player.is_on_floor() and absf(world.player.position.y - 441) < 2,"carrier is used to reach the raised circuit landing")
	await switch_layer()
	await interact()
	check(world.progress.local_power_restored,"Present power cabinet operated")
	await switch_layer()
	await walk_to(2350)
	await walk_to(2700)
	check(world.player.is_on_floor(),"same service hatch has an intact Memory cover at its original position")
	await walk_to(2890)
	await frames(12)
	await switch_layer()
	await walk_to(3115)
	await jump_to(3230)
	await walk_to(3330)
	check(world.player.is_on_floor() and world.player.position.y<515,"lower service stair flight is physically walkable")
	await switch_layer()
	await walk_to(3570)
	check(absf(world.player.position.y-416)<1,"service turning landing supports the player")
	await walk_to(3075)
	check(world.player.is_on_floor() and absf(world.player.position.y-246)<1,"return flight reaches the upper service platform")
	await switch_layer()
	await walk_to(3570)
	tap_key(KEY_S)
	await frames(65)
	await walk_to(3115)
	check(world.player.is_on_floor() and absf(world.player.position.y-586)<1,"brief S input drops from the stairs to the original ground route")
	await walk_to(3260)
	await interact()
	await walk_to(3440)
	await interact()
	await walk_to(3620)
	await interact()
	check(world.pressure.has_pressure() and world.pressure.gate_supplied(),"real E inputs isolate leak and establish gate supply")
	await frames(45)
	await switch_layer()
	await walk_to(3680)
	await walk_to(4010)
	await walk_to(3990)
	await switch_layer()
	check(world.player.position.y < 435,"west Memory ramp reaches W1 without jumping")
	await interact()
	await frames(45)
	check(world.pressure.bridge_supported() and not world.pressure.gate_supplied(),"distributor exchanges gate supply for bridge")
	await walk_to(4460)
	await switch_layer()
	for step_x in [4560,4640,4720,4820]:
		await jump_to(step_x)
	await switch_layer()
	check(world.player.position.y < 255,"east Memory stairs reach E2")
	await interact()
	check(world.pressure.latched,"real interaction inserts aligned pin")
	# Drop from the west edge of the upper landing onto the fixed east bank.
	await walk_to(4450)
	await frames(35)
	await walk_to(3990)
	await interact()
	await frames(50)
	check(world.pressure.latched and world.pressure.gate_supplied(),"returning to V opens gate while pin retains bridge")
	await walk_to(5070)
	await interact()
	check(world.finished and world.progress.exit_opened,"exit reached through the puzzle without teleporting or granting progress")
	print("PLAYTHROUGH " + ("FAILED" if failed else "PASSED") + " | position=" + str(world.player.position) + " | health=" + str(world.player.health))
	get_tree().quit(1 if failed else 0)
