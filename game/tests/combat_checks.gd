extends "res://tests/action_checks.gd"

func run() -> void:
	await test_quick_taps()
	await test_quick_directional_actions()
	await test_queued_pause()
	await test_event_priority()
	await test_combat_pause()
	await test_real_combo()
	await test_enemy_timing()
	await test_enemy_escape_and_interrupt()
	await test_enemy_obstruction()
	await test_enemy_ledge()
	await test_enemy_approach()
	await test_held_key_events()
	await test_active_strike_cancellation()
	print("COMBAT CHECKS PASSED (%d)" % checks if failures.is_empty() else "COMBAT CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)

func tap(key: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func test_quick_taps() -> void:
	await reset_world()
	tap(KEY_J)
	await frames(2)
	check(world.player.combo_step == 1,"attack tap entirely between physics frames is retained")
	await reset_world()
	tap(KEY_SPACE)
	await frames(2)
	check(world.player.velocity.y < -50,"quick jump tap is retained as a short jump")
	await reset_world()
	world.anchor_acquired = true
	tap(KEY_Q)
	await frames(2)
	check(world.current_layer == 1,"quick layer tap is retained")
	await reset_world()
	world.player.position = Vector2(world.Layout.LOG_POSITION.x,580)
	await frames(4)
	tap(KEY_E)
	await frames(2)
	check(world.progress.log_read,"quick interaction tap is retained")

func test_queued_pause() -> void:
	await reset_world()
	tap(KEY_J)
	tap(KEY_SPACE)
	world.pause_game()
	world.resume_game()
	await frames(3)
	check(world.player.combo_step == 0 and world.player.is_on_floor(),"pause discards unconsumed event taps")

func encounter(distance: float = 52) -> void:
	await reset_world()
	var unit = world.units[0]
	unit.position = Vector2(1910,589)
	unit.direction = -1
	world.player.set_physics_process(false)
	world.player.position = Vector2(1910 - distance,586)
	world.player.invulnerability = 0

func test_enemy_timing() -> void:
	await encounter(32)
	await frames(8)
	check(world.player.health == 5,"close contact gives warning before damage")
	await frames(28)
	check(world.player.health == 4,"committed enemy strike hits after windup")
	world.player.invulnerability = 0
	await frames(8)
	check(world.player.health == 4,"one enemy swing does not deal repeated damage")
	await frames(60)
	check(world.player.health < 4,"enemy can attack again after recovery")

func test_enemy_escape_and_interrupt() -> void:
	await encounter()
	await frames(8)
	world.player.position.x += 104
	await frames(28)
	check(world.player.health == 5,"enemy windup locks facing so moving behind evades")
	await encounter()
	await frames(8)
	world.player.position.x -= 110
	await frames(28)
	check(world.player.health == 5,"moving out of range evades committed strike")
	await encounter()
	await frames(8)
	var unit = world.units[0]
	unit.take_damage(1)
	await frames(20)
	check(world.player.health == 5,"hitting enemy interrupts windup")
	await encounter()
	await frames(8)
	world.anchor_acquired = true
	check(world.try_switch_layer(),"switch during windup remains available")
	await frames(40)
	check(world.player.health == 5,"enemy cannot strike across layers")
	world.cooldown_remaining = 0
	check(world.try_switch_layer(),"return to enemy layer is possible")
	await frames(8)
	check(world.player.health == 5,"returning to layer grants fresh attack warning")
	unit = world.units[0]
	check(unit.has_method("action_state"),"enemy exposes animation state")
	if unit.has_method("action_state"):
		unit.take_damage(99)
		check(unit.action_state() == &"dead","dead enemy stops attack state")
		world.restore_checkpoint()
		check(unit.action_state() == &"patrol","checkpoint clears enemy combat state")

func test_enemy_obstruction() -> void:
	await encounter(32)
	world.create_floor(Rect2(1888,530,6,80),1)
	await frames(65)
	check(world.player.health == 5,"enemy cannot damage through thin wall")

func test_enemy_ledge() -> void:
	await reset_world()
	var unit = world.units[0]
	unit.position = Vector2(1400,589)
	unit.home_x = 1440
	unit.direction = 1
	await frames(180)
	check(unit.position.y < 620 and unit.position.x < 1450,"patrol turns at a floor edge instead of falling")

func test_event_priority() -> void:
	await reset_world()
	world.player.position = Vector2(world.Layout.ANCHOR_POSITION.x,580)
	await frames(4)
	tap(KEY_J)
	tap(KEY_Q)
	tap(KEY_E)
	await frames(2)
	check(world.anchor_acquired and world.current_layer == 0 and world.player.combo_step == 0,"quick taps retain interaction priority regardless of event order")
	await reset_world()
	world.anchor_acquired = true
	tap(KEY_Q)
	world.pause_game()
	world.resume_game()
	await frames(2)
	check(world.current_layer == 0,"pause discards unconsumed layer switch")
	await reset_world()
	world.player.position = Vector2(world.Layout.LOG_POSITION.x,580)
	await frames(4)
	world.testing = false
	world.save_path = "user://combat_modal_test.json"
	tap(KEY_SPACE)
	tap(KEY_E)
	await frames(2)
	check(paused and world.hud.modal_kind == "log","quick interaction opens real modal")
	world.resume_game()
	world.testing = true
	await frames(4)
	check(world.player.is_on_floor(),"opening a record discards pending jump")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.save_path))

func test_combat_pause() -> void:
	await encounter()
	await frames(8)
	var unit = world.units[0]
	if not unit.has_method("action_state"): return
	check(unit.action_state() == &"windup","nearby enemy starts readable windup")
	world.pause_game()
	var before: float = unit.phase_remaining
	await frames(40)
	check(unit.phase_remaining == before and world.player.health == 5,"pause freezes enemy attack warning")
	world.resume_game()
	await frames(24)
	check(world.player.health == 4,"resuming completes the remaining warning before damage")

func test_real_combo() -> void:
	await reset_world()
	world.player.position = Vector2(1845,585)
	await frames(4)
	var unit = world.units[0]
	for i in 6:
		tap(KEY_J)
		await frames(15)
	check(unit.health == 0,"real attack taps chain into combat victory")
	check(world.player.health == 5,"well-timed player strikes interrupt enemy retaliation")

func test_enemy_approach() -> void:
	for distance in [70,78]:
		await encounter(distance)
		await frames(55)
		check(world.player.health == 4,"enemy approaches target at %d px before committing to attack" % distance)

func test_held_key_events() -> void:
	await reset_world()
	var press := InputEventKey.new()
	press.keycode = KEY_J
	press.physical_keycode = KEY_J
	press.pressed = true
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	await frames(3)
	check(world.player.combo_step == 1,"held event starts exactly one strike")
	var repeat := press.duplicate() as InputEventKey
	repeat.echo = true
	Input.parse_input_event(repeat)
	Input.flush_buffered_events()
	await frames(30)
	check(world.player.combo_step == 0,"held event and key repeat do not auto-chain")
	Input.parse_input_event(repeat)
	Input.flush_buffered_events()
	await frames(3)
	check(world.player.combo_step == 0,"key repeat cannot restart a completed attack")
	press.pressed = false
	Input.parse_input_event(press)
	Input.flush_buffered_events()

func test_active_strike_cancellation() -> void:
	await encounter()
	var unit = world.units[0]
	var budget := 40
	while unit.phase != &"strike" and budget > 0:
		await physics_frame
		budget -= 1
	check(unit.phase == &"strike","fixture reaches active enemy strike")
	var health_before: int = world.player.health
	world.player.invulnerability = 0
	unit.take_damage(1)
	await frames(8)
	check(unit.phase == &"recovery" and world.player.health == health_before,"hit during active strike cancels remaining attack")
	await encounter()
	unit = world.units[0]
	budget = 40
	while unit.phase != &"strike" and budget > 0:
		await physics_frame
		budget -= 1
	world.anchor_acquired = true
	health_before = world.player.health
	world.player.invulnerability = 0
	check(world.try_switch_layer(),"switch during active strike accepted")
	await frames(3)
	check(unit.phase == &"patrol" and world.player.health == health_before,"switch cancels remaining active strike")

func physical_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func test_quick_directional_actions() -> void:
	for pair in [[KEY_J,&"attack_1"],[KEY_K,&"push"],[KEY_SHIFT,&"dodge"]]:
		await reset_world()
		world.player.facing = 1
		physical_key(KEY_A,true)
		tap(pair[0])
		physical_key(KEY_A,false)
		await frames(2)
		check(world.player.action_state() == pair[1],"short directional tap starts %s" % pair[1])
		check(world.player.facing == -1,"%s retains direction held when action was pressed" % pair[1])
