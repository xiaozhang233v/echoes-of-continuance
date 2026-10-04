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
	Input.action_press("move_right")
	var budget := 900
	while world.player.position.x < x and budget > 0:
		await get_tree().physics_frame
		budget -= 1
	Input.action_release("move_right")
	check(budget > 0,"walk reached %.0f, actual %s" % [x,str(world.player.position)])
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
	get_tree().create_timer(45.0).timeout.connect(func():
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
	await walk_to(525)
	await interact()
	check(world.anchor_acquired,"anchor picked up through actual input")
	await walk_to(810)
	await switch_layer()
	await walk_to(1035)
	Input.action_press("jump")
	await walk_to(1265)
	Input.action_release("jump")
	await walk_to(2145)
	await frames(10)
	await switch_layer()
	await interact()
	check(world.progress.local_power_restored,"Present power cabinet operated")
	await walk_to(2530)
	Input.action_press("jump")
	await walk_to(2590)
	await switch_layer()
	Input.action_release("jump")
	await walk_to(2890)
	await frames(12)
	await switch_layer()
	await walk_to(3560)
	await interact()
	check(world.finished and world.progress.exit_opened,"exit reached without teleporting or modifying progress")
	print("PLAYTHROUGH " + ("FAILED" if failed else "PASSED") + " | position=" + str(world.player.position) + " | health=" + str(world.player.health))
	get_tree().quit(1 if failed else 0)
