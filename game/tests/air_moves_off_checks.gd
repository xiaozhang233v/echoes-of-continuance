extends "res://tests/hound_interaction_checks.gd"
## Slice air attacks are ignored; the opening and ground combo keep their rules.
##   godot --headless --path game --fixed-fps 60 -s res://tests/air_moves_off_checks.gd


func run() -> void:
	var input_setup := SliceWorld.new()
	input_setup.configure_input()
	input_setup.free()
	var opening: EchoPlayer = load("res://player/player.tscn").instantiate()
	check(opening.get("air_moves_enabled") == true, "the opening keeps air moves enabled by default")
	opening.free()
	await test_disabled_requests()
	for down in [false, true]:
		await test_air_input(down, false)
		await test_air_input(down, true)
	await test_jump_and_layer()
	await test_head_slide()
	await test_ground_combo()
	test_pause_help()
	print("AIR MOVES OFF CHECKS PASSED (%d)" % checks if failures.is_empty() else "AIR MOVES OFF CHECKS FAILED %d/%d" % [failures.size(), checks])
	quit(0 if failures.is_empty() else 1)


func lift(height: float) -> void:
	var p := world.player
	p.position.y = FLOOR_Y - p.body_size.y / 2.0 - height
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	await frames(1)


func test_disabled_requests() -> void:
	await load_world(600)
	var p := world.player
	check(p.get("air_moves_enabled") == false, "the slice player disables air moves")
	await lift(150)
	var state := p.action_state()
	var clip: StringName = p.visual.clip_name
	p.request_attack(-1.0)
	check(p.action_state() == state and p.combo_step == 0 and not p.attack_queued, "an airborne request neither starts nor queues a strike")
	check(p.visual.clip_name == clip and p.facing == 1, "an ignored request changes neither animation nor facing")
	p.cancel_attack()
	p.jump_buffer_remaining = p.jump_buffer_time
	var velocity_before := p.velocity
	check(not p.request_plunge(), "request_plunge returns false when air moves are disabled")
	check(p.action_state() == state and p.plunge == EchoPlayer.Plunge.NONE and not p.plunge_used, "a refused plunge leaves the action and airtime unchanged")
	check(p.velocity == velocity_before and p.jump_buffer_remaining == p.jump_buffer_time, "a refused plunge preserves motion and buffered jump input")


## Exercise both the unhandled key event and the physics polling path.
func attack_key(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_J
	event.pressed = pressed
	root.push_input(event)
	if pressed:
		Input.action_press("attack")
	else:
		Input.action_release("attack")


func test_air_input(down: bool, landing_edge: bool) -> void:
	await load_world(600)
	var p := world.player
	var hound := hound_at(660)
	hound.set_physics_process(false)
	var enemy_health := hound.health
	var enemy_state := hound.action_state()
	var enemy_position := hound.position
	var health := p.health
	var strikes: Array[int] = []
	p.strike_started.connect(func(step: int) -> void: strikes.append(step))
	await lift(40)
	if landing_edge:
		# Already airborne, with one physics step left before landing.
		p.position.y = FLOOR_Y - p.body_size.y / 2.0 - 2.0
		p.velocity.y = 600.0
	var label := "%s %s" % ["Down + J" if down else "J", "held across landing" if landing_edge else "air tap"]
	check(not p.is_on_floor(), label + ": setup is airborne")
	if down: Input.action_press("move_down")
	var before := p.action_state()
	var clip: StringName = p.visual.clip_name
	attack_key(true)
	check(not root.is_input_handled() and not world.pending_actions.has(&"attack"), label + ": the input event is not consumed or buffered")
	check(p.action_state() == before and p.combo_step == 0 and p.visual.clip_name == clip, label + ": input leaves state, combo and animation unchanged")
	var no_attack := true
	var no_attack_animation := true
	var landed_ticks := 0
	for tick in 120:
		await frames(1)
		no_attack = no_attack and p.combo_step == 0 and not p.attack_queued and not p.air_strike and p.plunge == EchoPlayer.Plunge.NONE
		no_attack_animation = no_attack_animation and not str(p.visual.clip_name).begins_with("attack_") and not str(p.visual.clip_name).begins_with("plunge_") and p.visual.clip_name != &"air_slash"
		if tick == 1 and not landing_edge: attack_key(false)
		if p.is_on_floor(): landed_ticks += 1
		if landed_ticks >= 30: break
	attack_key(false)
	Input.action_release("move_down")
	check(no_attack and strikes.is_empty(), label + ": no attack state or strike occurs through landing")
	check(no_attack_animation, label + ": no air attack, plunge or ground attack animation plays")
	check(landed_ticks >= 30 and p.combo_step == 0 and not p.attack_queued and not world.pending_actions.has(&"attack"), label + ": landing never replays the air input")
	check(p.health == health, label + ": player health stays unchanged")
	check(hound.health == enemy_health and hound.action_state() == enemy_state and hound.position == enemy_position, label + ": the nearby enemy stays unchanged")


func test_jump_and_layer() -> void:
	await load_world(600)
	var p := world.player
	Input.action_press("jump")
	await frames(8)
	Input.action_release("jump")
	await frames(2)
	attack_key(true)
	await frames(1)
	attack_key(false)
	Input.action_press("jump")
	await frames(2)
	check(p.velocity.y < 0 and p.air_jumps_left == 0 and p.combo_step == 0, "double jump still works after an ignored air attack")
	Input.action_release("jump")
	var layer := world.current_layer
	var state := p.action_state()
	check(world.try_switch_layer() and world.current_layer != layer and p.action_state() == state, "switching layer in the air preserves the movement state")


func test_head_slide() -> void:
	await load_world(600)
	var p := world.player
	var hound := hound_at(600)
	hound.set_physics_process(false)
	p.position.y = hound.hurtbox().position.y - p.body_size.y / 2.0 - 12.0
	p.velocity = Vector2(0, 200)
	check(await until(func() -> bool: return p.head_slide != 0, 30) >= 0 and p.is_on_floor(), "an enemy head can report floor contact while Elias slides off")
	var state := p.action_state()
	attack_key(true)
	check(not root.is_input_handled() and not world.pending_actions.has(&"attack"), "a head slide does not consume or buffer attack input")
	p.request_attack()
	check(p.action_state() == state and p.combo_step == 0 and not p.attack_queued, "sliding off a head does not allow a ground attack")
	attack_key(false)


func test_ground_combo() -> void:
	await load_world(600)
	var p := world.player
	var strikes: Array[int] = []
	p.strike_started.connect(func(step: int) -> void: strikes.append(step))
	check(p.is_on_floor(), "the ground combo starts on the floor")
	attack_key(true)
	await frames(1)
	attack_key(false)
	for step in [1, 2]:
		check(await until(func() -> bool: return p.combo_step == step and p.attack_time >= p.strike_buffer_from[step - 1], 60) >= 0, "ground strike %d reaches its chain input window" % step)
		attack_key(true)
		await frames(1)
		attack_key(false)
		check(await until(func() -> bool: return p.combo_step == step + 1, 60) >= 0, "ground combo reaches strike %d" % (step + 1))
	check(await until(func() -> bool: return p.combo_step == 0, 90) >= 0 and strikes == [1, 2, 3], "all three ground strikes complete in order")
	check(Array(p.strike_damage) == [1, 1, 2] and not p.air_strike, "ground combo damage remains 1, 1, 2")


func test_pause_help() -> void:
	var event := InputEventAction.new()
	event.action = &"pause"
	event.pressed = true
	world._unhandled_input(event)
	var menu := world.pause_menu
	check(paused and menu.is_visible_in_tree(), "pause opens the pause menu")
	menu.get_node("%Controls").pressed.emit()
	var help: Label = menu.get_node("%HelpText")
	check(help.is_visible_in_tree() and help.text.contains("J ground strike"), "pause help resolves its translation keys")
	check(not help.text.contains("plunge") and not help.text.contains("air slash"), "pause help advertises no disabled air attacks")
	menu.get_node("%HelpBack").pressed.emit()
	menu.get_node("%Resume").pressed.emit()
	check(not paused and not menu.visible, "Resume unpauses the game")
