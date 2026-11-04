extends SceneTree
## Plays the whole vertical slice graybox R1 -> R8 headless with key presses
## (move, jump, slide, strike, switch, use). Proves the rooms connect and
## every puzzle is solvable by the intended route.
## Staging, stated plainly: during the three fights Elias is made
## invulnerable, because this checks the route, not combat skill (combat is
## covered by slice_foundation_checks).
##   godot --headless --path game -s res://tests/slice_route_playthrough.gd
var failures: Array[String] = []
var checks := 0
var world: VerticalSlice
var log_steps := true


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: " + label + "  @ " + str(world.player.global_position if is_instance_valid(world) else Vector2.ZERO))


func step(label: String) -> void:
	if log_steps:
		print("ROUTE ", label, "  x=%.0f y=%.0f layer=%d" % [world.player.global_position.x, world.player.global_position.y, world.current_layer])


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func until(condition: Callable, limit: int = 900) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
	return false


func tap(action: StringName) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(1)


## Walks (or runs) until Elias's x passes [param x]; jumps on request.
func walk_to(x: float, limit := 900) -> bool:
	var p := world.player
	var right := x > p.global_position.x
	var key := &"move_right" if right else &"move_left"
	Input.action_press(key)
	var ok := await until(func() -> bool: return (p.global_position.x >= x) == right, limit)
	Input.action_release(key)
	await until(func() -> bool: return absf(p.velocity.x) < 20.0, 60)
	return ok


func jump_while_walking(right := true, hold := 18) -> void:
	var key := &"move_right" if right else &"move_left"
	Input.action_press(key)
	Input.action_press(&"jump")
	await frames(hold)
	Input.action_release(&"jump")
	await until(func() -> bool: return world.player.is_on_floor(), 120)
	Input.action_release(key)


func double_jump_while_walking() -> void:
	# Walking off the platform can stop horizontally before the fall ends.
	await until(func() -> bool: return world.player.is_on_floor(), 120)
	Input.action_press(&"move_right")
	Input.action_press(&"jump")
	await frames(10)
	Input.action_release(&"jump")
	await until(func() -> bool: return world.player.velocity.y > -80.0, 60)
	await tap(&"jump")
	await until(func() -> bool: return world.player.is_on_floor(), 120)
	Input.action_release(&"move_right")


func switch_layer() -> bool:
	var before := world.current_layer
	world.cooldown_remaining = 0.0
	await tap(&"switch_layer")
	return world.current_layer != before


func use() -> void:
	await tap(&"interact")
	world.hud.close_card()


## Steps left or right until E targets [param id], then uses it.
func use_target(id: StringName) -> bool:
	for spot in world.interactables:
		if spot.id == id and absf(spot.global_position.x - world.player.global_position.x) > 40.0:
			await walk_to(spot.global_position.x)
	for i in 40:
		var focus := world.nearest_interactable()
		if focus and focus.id == id:
			await use()
			return true
		var target_x := 0.0
		for spot in world.interactables:
			if spot.id == id: target_x = spot.global_position.x
		var key := &"move_right" if target_x > world.player.global_position.x else &"move_left"
		Input.action_press(key)
		await frames(2)
		Input.action_release(key)
		await frames(4)
	return false


## Strikes until [param enemy] is down (Elias invulnerable: staging).
func fight(enemy: Node, limit := 1500) -> bool:
	var p := world.player
	var flanks := 0
	var started := Engine.get_physics_frames()
	for i in limit:
		if enemy.action_state() in [&"dead", &"gone", &"falling"]:
			return true
		p.invulnerability = 5.0
		if p.pinned_by != null:
			await tap(&"push")
			continue
		if enemy is BulwarkHound:
			# The approved longer third windup lets the shield turn before the
			# finisher. Use the same real Q/walk/Q route again; never hit the
			# shield forever or alter its health/facing to satisfy the check.
			if Engine.get_physics_frames() - started >= limit * 3: return false
			if not enemy.weak_point_open() and p.combo_step == 0 and p.can_act():
				if flanks >= 3: return false
				flanks += 1
				if not await switch_layer(): return false
				if not await walk_to(enemy.global_position.x - enemy.facing * 160.0, 120): return false
				if not await switch_layer(): return false
				continue
		var dx: float = enemy.global_position.x - p.global_position.x
		var dy: float = enemy.global_position.y - p.global_position.y
		if dy < -60.0 and p.is_on_floor():
			# The enemy holds a ledge: run at it with a double jump.
			Input.action_press(&"move_right" if dx > 0 else &"move_left")
			Input.action_press(&"jump")
			await frames(10)
			Input.action_release(&"jump")
			await until(func() -> bool: return p.velocity.y > -80.0, 40)
			await tap(&"jump")
			await until(func() -> bool: return p.is_on_floor(), 90)
			Input.action_release(&"move_right")
			Input.action_release(&"move_left")
		elif absf(dx) > 90.0:
			Input.action_press(&"move_right" if dx > 0 else &"move_left")
			await frames(3)
			Input.action_release(&"move_right")
			Input.action_release(&"move_left")
		else:
			p.facing = 1 if dx > 0 else -1
			await tap(&"attack")
	return false


func run() -> void:
	SliceWorld.new().configure_input()
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(5)
	await r1()
	await r2()
	await r3()
	await r4()
	await r5()
	await r6()
	await r7()
	await r8()
	print("ROUTE health=%d deaths=%d" % [world.player.health, _deaths])
	if failures.is_empty():
		print("SLICE ROUTE PLAYTHROUGH PASSED (%d)" % checks)
		quit(0)
	else:
		print("SLICE ROUTE PLAYTHROUGH FAILED %d/%d" % [failures.size(), checks])
		quit(1)


var _deaths := 0


func r1() -> void:
	var r = world.rooms[&"r1"]
	step("R1 start")
	await walk_to(r.POD_X + 200)
	await use()
	check(r.label_read, "R1: the pod label is read with E")
	await walk_to(r.LOCKER_X - 70)
	await jump_while_walking()
	await walk_to(r.LOCKER_X + 180)
	check(world.player.global_position.x > r.LOCKER_X + 94 and world.player.is_on_floor(), "R1: the toppled locker is jumped")
	# Start near the cable: the stage-2 slide now travels about 105 px.
	await walk_to(r.CABLE_X - 110)
	world.player.facing = 1
	Input.action_press(&"move_right")
	await tap(&"dodge")
	await until(func() -> bool: return world.player.global_position.x > r.CABLE_X + 80, 120)
	Input.action_release(&"move_right")
	check(world.player.global_position.x > r.CABLE_X + 80, "R1: the slide passes under the cables")
	await walk_to(r.x1 + 80)
	check(world.current_room == &"r2", "R1 -> R2 through the door")


func r2() -> void:
	var r = world.rooms[&"r2"]
	step("R2")
	await walk_to(r.AMBUSH_X + 40)
	check(r.sprung and is_instance_valid(r.hound), "R2: the vent ambush springs")
	await until(func() -> bool: return world.player.controls_enabled, 120)
	check(await fight(r.hound), "R2: C1 hound is beaten")
	await until(func() -> bool: return r.hound.action_state() == &"gone", 400)
	await walk_to(r.SCOUT_X - 500)
	check(await fight(r.scout), "R2: the Scout is broken")
	await walk_to(r.x1 + 80)
	check(world.current_room == &"r3", "R2 -> R3")


func r3() -> void:
	var r = world.rooms[&"r3"]
	step("R3")
	await walk_to(r.BENCH_X)
	await use()
	check(world.anchor_acquired, "R3: the Echo Anchor is taken")
	await walk_to(r.DOORWAY_X - 60)
	check(await switch_layer() and world.current_layer == 1, "R3: first switch to Memory")
	await walk_to(r.SLAB_X + 120)
	check(not await switch_layer() and world.current_layer == 1, "R3: switching back in the slabs is refused")
	await walk_to(r.CLEAR_X + 70)
	check(await switch_layer() and world.current_layer == 0, "R3: two steps on, back to the Present")
	await walk_to(r.x1 + 80)
	check(world.current_room == &"r4", "R3 -> R4")


func r4() -> void:
	var r = world.rooms[&"r4"]
	step("R4")
	await walk_to(r.CRACK.x - 60)
	await jump_while_walking()
	check(world.player.global_position.x > r.CRACK.y and world.player.global_position.y < 620, "R4: the crack is jumped")
	# The fault: run, jump, switch in the air, land in Memory.
	await walk_to(r.FAULT.x - 300)
	Input.action_press(&"move_right")
	await until(func() -> bool: return world.player.global_position.x >= r.FAULT.x - 12, 200)
	Input.action_press(&"jump")
	await frames(12)
	world.cooldown_remaining = 0.0
	await tap(&"switch_layer")
	Input.action_release(&"jump")
	await until(func() -> bool: return world.player.is_on_floor(), 120)
	Input.action_release(&"move_right")
	check(world.current_layer == 1 and world.player.global_position.y < 620, "R4: mid-air switch lands on the Memory floor over the fault")
	await walk_to(r.GATE_X - 70)
	check(await switch_layer() and world.current_layer == 0, "R4: back to the Present before the gate")
	await walk_to((r.PLATFORM.x + r.PLATFORM.y) / 2.0)
	await until(func() -> bool: return r.collapsed, 200)
	await frames(5)
	check(await switch_layer() and world.current_layer == 1, "R4: switch while the platform drops")
	await until(func() -> bool: return world.player.is_on_floor(), 60)
	check(world.player.global_position.y < 620, "R4: lands on the intact Memory platform")
	await walk_to(r.FAR_BURIED.y + 60)
	check(await switch_layer() and world.current_layer == 0, "R4: back to the Present past the buried end")
	await walk_to(r.x1 + 80)
	check(world.current_room == &"r5", "R4 -> R5")


func r5() -> void:
	var r = world.rooms[&"r5"]
	step("R5")
	for id in [&"a", &"c"]:
		await walk_to(r.PANEL_X + r.BREAKERS[id][1])
		check(await use_target(StringName("breaker_" + str(id))), "R5: breaker " + str(id) + " can be targeted")
	await walk_to(r.LEVER_X)
	check(await use_target(&"main_lever"), "R5: the main lever can be targeted")
	check(await until(func() -> bool: return r.is_powered, 120), "R5: the power pulse reaches the service door")
	check(r.is_powered, "R5: A, C, lever restores power")
	await walk_to(r.x1 + 80)
	check(world.current_room == &"r6", "R5 -> R6 through the powered door")


func r6() -> void:
	var r = world.rooms[&"r6"]
	step("R6 C2")
	await until(func() -> bool: return r.hounds[1].state != PatrolHound.State.DORMANT, 300)
	for hound in r.hounds:
		check(await fight(hound), "R6: C2 hound beaten")
	check(await fight(r.gun, 1500), "R6: the Gun hound on the platform is beaten")
	await until(func() -> bool: return r.hounds[0].action_state() == &"gone" and r.hounds[1].action_state() == &"gone", 500)
	step("R6 C3")
	var bulwark: BulwarkHound = r.bulwark
	await walk_to(r.PLATFORM.position.x - 70)
	await double_jump_while_walking()
	check(world.player.global_position.y < r.PLATFORM.position.y, "R6: double jump onto the 1 EH platform")
	await walk_to(r.C3_X + 60)
	await walk_to(bulwark.global_position.x - 220)
	check(await switch_layer() and world.current_layer == 1, "R6: switch to Memory before the Bulwark")
	await walk_to(bulwark.global_position.x + 160)
	check(await switch_layer() and world.current_layer == 0, "R6: switch back behind the Bulwark")
	world.player.facing = -1
	check(await fight(bulwark, 900), "R6: the vent is struck until the Bulwark overloads")
	await until(func() -> bool: return bulwark.action_state() == &"gone", 400)
	await walk_to(r.x1 + 80)
	check(world.current_room == &"r7", "R6 -> R7")


func r7() -> void:
	var r = world.rooms[&"r7"]
	step("R7")
	check(await use_target(&"power"), "R7: the F1 power switch can be targeted")
	check(r.power_on and not r.gate_supplied(), "R7: power is on and the unlatched gate stays interlocked")
	check(r.arc.action_state() == &"dormant", "R7: Arc sleeps while the mechanism is unsolved")
	await walk_to(r.WEST_STAIRS.x - 40)
	await switch_layer()
	await walk_to(r.WEST_STAIRS.y + 60)
	check(world.player.global_position.y < r.F2 + 5, "R7: Memory west stairs reach F2")
	check(world.checkpoint_id == &"r7_f2", "R7: the F2 west landing becomes the checkpoint")
	check(await switch_layer() and world.current_layer == 0, "R7: Present on F2 west")
	check(await use_target(&"distributor"), "R7: the distributor can be targeted separately from the pin")
	await until(func() -> bool: return is_equal_approx(r.bridge.position.y, r.F2), 200)
	check(is_equal_approx(r.bridge.position.y, r.F2), "R7: the bridge rises")
	check(await use_target(&"pin") and r.latched, "R7: the load pin is inserted at the F2 west bridgehead")
	check(await use_target(&"distributor") and r.gate_supplied(), "R7: the secured bridge allows supply to the gate")
	check(r.arc.action_state() == &"dormant", "R7: Arc still sleeps before Elias reaches F2 east")
	await walk_to(r.F2_EAST.x + 40)
	check(world.player.global_position.y < r.F2 + 5, "R7: the raised bridge is crossed")
	check(r.arc.action_state() != &"dormant" and world.active_encounter == &"c4", "R7: reaching F2 east starts the Arc encounter")
	check(await fight(r.arc), "R7: the Arc hound on F2 east is beaten")
	await until(func() -> bool: return r.arc.action_state() == &"gone", 400)
	await until(func() -> bool: return world.get_children().filter(func(n: Node) -> bool: return n is ArcField).is_empty(), 400)
	await walk_to(r.F2_EAST.y - 40)
	await switch_layer()
	await walk_to(r.EAST_STAIRS.y + 60)
	check(world.player.global_position.y < r.F3 + 5, "R7: Memory east stairs reach F3")
	await switch_layer()
	check(r.latched and r.gate_supplied(), "R7: F3 is reached with pin and gate complete, without backtracking")
	await until(func() -> bool: return r.gate.position.y <= r.GATE.position.y - r.GATE.size.y + 1, 200)
	await walk_to(r.x1 + 80)
	check(world.current_room == &"r8", "R7 -> R8 through the gate")


func r8() -> void:
	var r = world.rooms[&"r8"]
	step("R8")
	await walk_to(r.END_X + 40)
	check(r.ended and world.hud.ending, "R8: the slice ends at the overlook")
