extends "res://tests/combat_checks.gd"

func run() -> void:
	await reset_world()
	var puzzle = world.get("pressure")
	check(puzzle != null, "opening includes the pressure bridge puzzle")
	if puzzle != null:
		await test_pressure_rules()
		await test_latch_motion()
		await test_control_inputs()
		await test_pressure_recovery()
		await test_gate_contract()
		test_pressure_saves()
		await test_motion_and_pause()
		await test_rising_bridge_rider()
		await test_boundary_switches()
		await test_moving_destination()
		await test_open_gate_fall_recovery()
		await test_lowered_bridge_escape()
		await test_unlatched_routes()
		await test_continue_and_motion_recovery()
	print("PRESSURE CHECKS PASSED (%d)" % checks if failures.is_empty() else "PRESSURE CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)

func test_pressure_rules() -> void:
	var p = world.pressure
	# Literal expected outputs: pressure, supported bridge, supplied gate.
	var fixtures := [
		[[false,true,false,false,false],[false,false,false]],
		[[true,true,false,false,false],[false,false,false]],
		[[true,true,true,false,false],[false,false,false]],
		[[true,false,false,false,false],[false,false,false]],
		[[false,false,true,false,false],[false,false,false]],
		[[true,false,true,false,false],[true,false,true]],
		[[true,false,true,true,false],[true,true,false]],
		[[false,true,false,false,true],[false,true,false]],
		[[true,true,true,true,true],[false,true,false]],
		[[true,false,true,false,true],[true,true,true]],
		[[true,false,true,true,true],[true,true,false]]
	]
	for fixture in fixtures:
		var state = fixture[0]
		p.pump_on = state[0]
		p.a_open = state[1]
		p.b_open = state[2]
		p.to_bridge = state[3]
		p.latched = state[4]
		check([p.has_pressure(),p.bridge_supported(),p.gate_supplied()] == fixture[1], "pressure routing honors fixture " + str(state))
	p.restore_state({})
	p.operate(&"pump")
	p.operate(&"valve_a")
	p.operate(&"valve_b")
	check(p.has_pressure() and p.gate_supplied(),"correcting valves with the pump already on establishes supply")
	world.current_layer = 1
	var before: Dictionary = p.snapshot()
	var running: bool = p.pump_on
	p.operate(&"valve_a")
	p.operate(&"pump")
	check(p.snapshot() == before and p.pump_on == running,"Memory operations cannot mutate physical equipment")
	world.current_layer = 0

func test_latch_motion() -> void:
	var p = world.pressure
	p.restore_state({})
	p.operate(&"pin")
	check(not p.latched,"pin cannot insert with bridge lowered")
	p.operate(&"valve_a")
	p.operate(&"valve_b")
	p.operate(&"pump")
	p.operate(&"distributor")
	await frames(8)
	p.operate(&"pin")
	check(not p.latched,"moving bridge cannot be locked before upper stop")
	await frames(60)
	check(is_equal_approx(p.bridge.position.y,430),"physical bridge reaches its upper landing")
	p.operate(&"pin")
	check(p.latched,"aligned pin latches bridge")
	p.operate(&"pin")
	p.operate(&"distributor")
	p.operate(&"pump")
	await frames(60)
	check(p.latched and is_equal_approx(p.bridge.position.y,430),"latch survives repeated E, rerouting and pump shutdown")

func test_control_inputs() -> void:
	await reset_world()
	var p = world.pressure
	world.player.position = Vector2(3260,586)
	await frames(4)
	var target = world.nearest_interactable()
	check(target != null and target.interaction_id == &"valve_a","E selects the nearby A valve")
	Input.action_press("interact")
	await frames(30)
	check(not p.a_open,"held E toggles a valve only once")
	Input.action_release("interact")
	await frames(2)
	world.anchor_acquired = true
	tap(KEY_E)
	tap(KEY_Q)
	await frames(2)
	check(p.a_open and world.current_layer == 0,"successful valve operation consumes a simultaneous Q")
	world.cooldown_remaining = 0
	check(world.try_switch_layer(),"W0 has a safe counterpart")
	var before: Dictionary = p.snapshot()
	tap(KEY_E)
	await frames(2)
	check(p.snapshot() == before and world.nearest_interactable() == null,"Memory equipment does not accept Present interactions")

func test_pressure_recovery() -> void:
	await reset_world()
	world.anchor_acquired = true
	world.progress.local_power_restored = true
	world.player.position = Vector2(3190,586)
	await frames(5)
	check(world.checkpoint_id == "pressure","entering the shaft captures a safe W0 checkpoint")
	var p = world.pressure
	p.restore_state({"a_open":false,"b_open":true,"to_bridge":true,"latched":true})
	p.pump_on = true
	world.player.position = Vector2(4770,225)
	world.player.invulnerability = 0
	world.player.take_damage(5)
	await frames(48)
	check(world.player.health == 5 and world.current_layer == 0 and world.player.position.x < 3250,"death returns to safe W0 with full health")
	check(p.latched and not p.pump_on and not p.a_open and p.b_open and p.to_bridge,"recovery retains routing and latch but stops pump")
	check(is_equal_approx(p.bridge.position.y,430) and is_equal_approx(p.door.position.y,0),"recovery snaps mechanisms to valid stopped state")
	world.new_game()
	check(p.snapshot() == {"a_open":true,"b_open":false,"to_bridge":false,"latched":false} and not p.pump_on,"new game clears all previous pressure progress")

func test_gate_contract() -> void:
	await reset_world()
	world.anchor_acquired = true
	world.progress.local_power_restored = true
	check(not world.activate_item(&"exit") and not world.finished,"unpowered pressure gate cannot finish the game")
	world.finished = false
	world.progress.exit_opened = false
	var p = world.pressure
	p.a_open = false
	p.b_open = true
	p.pump_on = true
	p.to_bridge = false
	await frames(55)
	world.player.position = Vector2(5090,406)
	await frames(4)
	check(not p.latched and world.interact() and world.finished,"exit accepts physical gate supply without an artificial latch flag")

func test_pressure_saves() -> void:
	var save = load("res://save_game.gd")
	var path := "user://pressure_bridge_checks.json"
	var data := {"version":2,"checkpoint_id":"pressure","flags":{"anchor_acquired":true,"log_read":true,"local_power_restored":true,"exit_opened":false},"pressure":{"a_open":false,"b_open":true,"to_bridge":false,"latched":true}}
	check(save.write_checkpoint(data,path) == OK,"pressure checkpoint writes v2")
	check(save.read_checkpoint(path) == data,"pressure checkpoint roundtrip retains mechanical progress")
	for invalid in [null,{},{"a_open":false,"b_open":true,"to_bridge":false,"latched":"yes"},{"a_open":false,"b_open":true,"to_bridge":false,"latched":true,"pump_on":true}]:
		var bad := data.duplicate(true)
		bad.pressure = invalid
		check(save.write_checkpoint(bad,path) != OK,"malformed pressure data is rejected")
		check(save.read_checkpoint(path) == data,"invalid write leaves prior valid checkpoint intact")
	# Invalid version types must also produce no runtime diagnostics in the engine log.
	for version in [true,false,"2",[],{},null,2.5]:
		save.write_checkpoint(data,path)
		var bad := data.duplicate(true)
		bad.version = version
		check(save.write_checkpoint(bad,path) == ERR_INVALID_DATA,"invalid version rejected: " + str(version))
		check(save.read_checkpoint(path) == data,"invalid version write preserves previous checkpoint")
		var corrupt := FileAccess.open(path,FileAccess.WRITE)
		corrupt.store_string(JSON.stringify(bad))
		corrupt.close()
		check(save.read_checkpoint(path).is_empty(),"invalid version read fails safely: " + str(version))
	var legacy := {"version":1,"checkpoint_id":"exit","flags":{"anchor_acquired":true,"log_read":true,"local_power_restored":true,"exit_opened":true}}
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	var migrated: Dictionary = save.read_checkpoint(path)
	check(migrated.get("version") == 2 and migrated.get("pressure") == {"a_open":true,"b_open":false,"to_bridge":false,"latched":false},"legacy save migrates to an unsolved new puzzle")
	check(not migrated.get("flags",{}).get("exit_opened",true),"old completed save exposes new content instead of returning immediately to ending")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_motion_and_pause() -> void:
	await reset_world()
	world.anchor_acquired = true
	world.progress.local_power_restored = true
	var p = world.pressure
	p.restore_state({"a_open":false,"b_open":true,"to_bridge":true,"latched":false})
	p.pump_on = true
	await frames(12)
	var before: Vector2 = p.bridge.position
	check(before.y > 430 and before.y < 680,"bridge uses physical intermediate positions")
	world.pause_game()
	await frames(30)
	check(p.bridge.position == before,"pause freezes moving mechanism")
	world.resume_game()
	world.testing = false
	world.show_log("RECORD_TITLE","RECORD_TEXT")
	world.testing = true
	await frames(20)
	check(p.bridge.position == before,"record modal also freezes moving mechanism")
	world.resume_game()
	await frames(45)
	check(is_equal_approx(p.bridge.position.y,430),"resumed bridge completes remaining travel")
	p.to_bridge = false
	await frames(50)
	world.player.position = Vector2(4914,406)
	await frames(4)
	p.pump_on = false
	await frames(50)
	check(not Rect2(p.door.position,p.GATE_RECT.size).intersects(p.player_rect()),"closing gate never embeds the player")
	check(p.door.position.y < 0 and world.player.health == 5,"closing gate waits for occupied doorway without crushing")
	Input.action_press("move_right")
	await frames(25)
	Input.action_release("move_right")
	await frames(40)
	check(is_equal_approx(p.door.position.y,0),"gate finishes closing after player clears doorway")

func test_boundary_switches() -> void:
	await reset_world()
	world.anchor_acquired = true
	var player = world.player
	player.set_physics_process(false)
	world.pressure.restore_state({"a_open":false,"b_open":true,"to_bridge":true,"latched":true})
	for at in [Vector2(3990,406),Vector2(4460,406),Vector2(4830,226),Vector2(3260,586)]:
		player.position = at
		world.cooldown_remaining = 0
		check(world.try_switch_layer(),"common landing accepts Q at " + str(at))
		world.cooldown_remaining = 0
		check(world.try_switch_layer(),"common landing returns safely at " + str(at))
	player.position = Vector2(4260,406)
	world.cooldown_remaining = 0
	check(not world.try_switch_layer() and world.current_layer == 0,"Memory partition prevents crossing the raised bridge in Memory")
	player.position = Vector2(4914,406)
	world.pressure.pump_on = true
	world.pressure.to_bridge = false
	await frames(55)
	world.cooldown_remaining = 0
	check(not world.try_switch_layer() and world.current_layer == 0,"Memory exit remains blocked even when Present gate is open")
	player.set_physics_process(true)

func attempt_cross(reroute: bool, jump_delay: int, use_dodge: bool, use_switch: bool) -> void:
	await reset_world()
	world.anchor_acquired = true
	world.progress.local_power_restored = true
	world.checkpoint_id = "pressure"
	var p = world.pressure
	p.restore_state({"a_open":false,"b_open":true,"to_bridge":reroute,"latched":false})
	p.pump_on = reroute
	await frames(45)
	world.player.position = Vector2(3990 if reroute else 4075,406)
	world.player.velocity = Vector2.ZERO
	await frames(4)
	if reroute:
		tap(KEY_E)
		await frames(2)
	Input.action_press("move_right")
	if use_dodge: tap(KEY_SHIFT)
	var crossed := false
	for i in 95:
		if i == jump_delay: Input.action_press("jump")
		if use_switch and i == jump_delay: tap(KEY_Q)
		await physics_frame
		if i == 2 and use_dodge:
			check(world.player.dodge_remaining > 0,"bypass fixture actually starts a dodge")
		if world.player.position.x >= 4432 and world.player.position.y <= 406.1:
			crossed = true
			break
	check(not crossed and not p.latched,"no unlatched bypass: reroute=%s delay=%d dodge=%s switch=%s" % [reroute,jump_delay,use_dodge,use_switch])

func test_unlatched_routes() -> void:
	for reroute in [false,true]:
		for delay in [0,6,12,18,24]:
			await attempt_cross(reroute,delay,false,false)
			await attempt_cross(reroute,delay,true,false)
			await attempt_cross(reroute,delay,false,true)

func test_continue_and_motion_recovery() -> void:
	await reset_world()
	world.save_path = "user://pressure_continue_checks.json"
	var save = load("res://save_game.gd")
	var data := {"version":2,"checkpoint_id":"pressure","flags":{"anchor_acquired":true,"log_read":false,"local_power_restored":true,"exit_opened":false},"pressure":{"a_open":false,"b_open":true,"to_bridge":false,"latched":true}}
	check(save.write_checkpoint(data,world.save_path) == OK,"continuation fixture saves safely")
	world.continue_game()
	await frames(5)
	check(world.checkpoint_id == "pressure" and world.player.position.x == 3160 and world.pressure.latched and not world.pressure.pump_on,"Continue restores mechanical progress at W0 with pump stopped")
	world.pressure.restore_state({"a_open":false,"b_open":true,"to_bridge":true,"latched":false})
	world.pressure.pump_on = true
	await frames(8)
	world.player.invulnerability = 0
	world.player.take_damage(5)
	await frames(45)
	check(not world.pressure.pump_on and world.pressure.bridge.position.y == 680 and world.player.health == 5,"death during bridge travel restores stopped unlatched mechanism")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.save_path))


func test_lowered_bridge_escape() -> void:
	await reset_world()
	world.anchor_acquired = true
	world.progress.local_power_restored = true
	world.checkpoint_id = "pressure"
	world.player.position = Vector2(4080,406)
	await frames(5)
	Input.action_press("move_right")
	await frames(22)
	Input.action_release("move_right")
	await frames(55)
	check(world.player.is_on_floor() and world.player.position.y > 640 and world.player.health == 5,"falling into the shaft lands on the lowered bridge")
	Input.action_press("move_left")
	Input.action_press("jump")
	await frames(55)
	Input.action_release("jump")
	Input.action_release("move_left")
	check(world.player.position.x < 4090 and world.player.position.y < 600 and world.player.health == 5,"lowered bridge has a physical west return without death or reset")

func test_moving_destination() -> void:
	await reset_world()
	world.anchor_acquired = true
	world.player.set_physics_process(false)
	var p = world.pressure
	p.restore_state({"a_open":false,"b_open":true,"to_bridge":true,"latched":false})
	p.pump_on = true
	# Controlled destination-query fixture; ordinary Memory traversal is tested separately.
	world.current_layer = 1
	world.player.current_layer = 1
	world.player.collision_mask = 2
	world.player.position = Vector2(4260,600)
	p.advance(0.2)
	var before: Vector2 = world.player.position
	check(not world.try_switch_layer() and world.player.position == before and world.player.health == 5,"same-tick moving bridge rejects occupied target without damage or displacement")
	p.restore_state({})
	await frames(2)
	world.cooldown_remaining = 0
	check(world.try_switch_layer(),"moving bridge's vacated target becomes available after physics update")
	world.player.set_physics_process(true)

func test_open_gate_fall_recovery() -> void:
	await reset_world()
	world.anchor_acquired = true
	world.progress.local_power_restored = true
	world.checkpoint_id = "pressure"
	var p = world.pressure
	p.restore_state({"a_open":false,"b_open":true,"to_bridge":false,"latched":true})
	p.pump_on = true
	await frames(55)
	check(p.door.position.y < -420,"recovery fixture has actually opened the gate")
	world.player.position = Vector2(5090,830)
	await frames(48)
	check(world.player.health == 5 and world.player.position.x == 3160 and p.latched and not p.pump_on and p.door.position.y == 0,"fall with open gate restores safe W0, stopped pump and retained pin")

func test_rising_bridge_rider() -> void:
	for start_x in [3990,4060]:
		await reset_world()
		world.anchor_acquired = true
		world.progress.local_power_restored = true
		world.checkpoint_id = "pressure"
		var p = world.pressure
		p.restore_state({"a_open":false,"b_open":true,"to_bridge":false,"latched":false})
		p.pump_on = true
		await frames(50)
		world.player.position = Vector2(start_x,406)
		await frames(5)
		tap(KEY_E)
		await frames(2)
		Input.action_press("move_right")
		tap(KEY_SHIFT)
		var riding_frames := 0
		var penetrated := false
		for tick in 65:
			if tick == 20: Input.action_release("move_right")
			await physics_frame
			# Sample after bodies update, as rendered; physics_frame itself precedes node updates.
			await process_frame
			if world.player.is_on_floor() and p.bridge.position.y > 430.1 and world.player.position.x > 4112:
				riding_frames += 1
			var body := Rect2(world.player.position - Vector2(11.8,23.8),Vector2(23.6,47.6))
			penetrated = penetrated or body.intersects(Rect2(p.bridge.position,p.BRIDGE_RECT.size))
		check(riding_frames >= 4,"real dodge reaches the bridge while it is still rising from " + str(start_x))
		check(not penetrated,"rising bridge carries the player without sinking feet into its surface from " + str(start_x))
		check(world.player.is_on_floor() and world.player.position.y < 406.1 and world.player.health == 5,"rider reaches the upper stop safely")
