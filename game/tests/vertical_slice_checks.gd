extends SceneTree
## Vertical slice graybox: room mechanics against the level doc
## (design/levels/vertical-slice-outer-core.md). Headless.
##   godot --headless --path game -s res://tests/vertical_slice_checks.gd
var failures: Array[String] = []
var checks := 0
var world: VerticalSlice


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: " + label)


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func until(condition: Callable, limit: int = 900) -> int:
	for i in limit:
		if condition.call():
			return i
		await physics_frame
	return -1


func release_all() -> void:
	for action in ["move_left", "move_right", "jump", "attack", "dodge", "push", "switch_layer", "interact"]:
		if InputMap.has_action(action): Input.action_release(action)


func load_slice(room: StringName = &"r1") -> void:
	if is_instance_valid(world):
		world.queue_free()
		await frames(2)
	release_all()
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(2)
	if room != &"r1":
		world.begin_at(room)
	await frames(3)


## Puts Elias standing at [param x] on [param ground] in [param layer].
func place(x: float, ground: float, layer := 0) -> void:
	var p := world.player
	world.current_layer = layer
	p.current_layer = layer
	p.collision_mask = 1 << layer
	world.apply_layer()
	p.position = Vector2(x, ground - p.body_size.y / 2.0)
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	world.cooldown_remaining = 0.0


func hold(action: StringName, count: int) -> void:
	Input.action_press(action)
	await frames(count)
	Input.action_release(action)


func run() -> void:
	SliceWorld.new().configure_input()
	check(SliceLayout.DOOR_HEIGHT >= 1.5 * SliceLayout.EH, "doorways are at least 1.5 EH")
	check(SliceLayout.CORRIDOR_HEIGHT >= 2.5 * SliceLayout.EH, "corridors are at least 2.5 EH clear")
	await test_kit_dressing()
	await test_anchor_gates_switching()
	await test_r1_cable_needs_a_slide()
	await test_r3_refused_then_valid_exit()
	await test_r4_fault_needs_the_mid_air_switch()
	await test_r4_collapse_switch_lands_on_memory()
	await test_r5_procedure_powers_r6()
	await test_r6_puddle_shocks_a_pushed_hound()
	await test_r6_bulwark_front_and_rear()
	await test_r6_hatch_drops_the_bulwark()
	await test_r6_death_restarts_room()
	await test_r7_pressure_bridge_rules()
	await test_r8_ending()
	if failures.is_empty():
		print("VERTICAL SLICE CHECKS PASSED (%d)" % checks)
		quit(0)
	else:
		print("VERTICAL SLICE CHECKS FAILED %d/%d" % [failures.size(), checks])
		quit(1)


func test_kit_dressing() -> void:
	check(KitCatalog.level_at([["on", 2], ["dim", 1], ["off", 1]], 0) == 1.0 and is_equal_approx(KitCatalog.level_at([["on", 2], ["dim", 1], ["off", 1]], 2), 0.45) and KitCatalog.level_at([["on", 2], ["dim", 1], ["off", 1]], 3) == 0.0, "flicker rhythms map on / dim / off to 1 / 0.45 / 0")
	check(KitCatalog.level_at([["on", 2], ["off", 1]], 5) == 0.0, "flicker rhythms loop")
	await load_slice()
	var r1 = world.rooms[&"r1"]
	var pod: Node2D = r1.pod_open
	var groups := []
	for child in pod.get_children():
		groups.append(child.get_groups())
	check(pod.get_child_count() == 2 and groups.has([&"present_only"]) and groups.has([&"memory_only"]), "a BOTH piece places the Present art and its Memory twin")
	var present_lamps: Array[float] = []
	var memory_lit := 0
	var shafts_in_memory := 0
	for node in world.find_children("*", "", true, false):
		if node is KitLamp:
			if node.memory:
				if node.light != null: memory_lit += 1
			else:
				present_lamps.append(node.global_position.x)
		if node is LightShaft and node.is_in_group(&"memory_only"):
			shafts_in_memory += 1
	var crowded := 0
	for x in present_lamps:
		var near := 0
		for other in present_lamps:
			if absf(other - x) < 640.0: near += 1
		if near > 2: crowded += 1
	check(crowded == 0, "at most two lamps within any screen width (%d crowded)" % crowded)
	check(memory_lit == 0 and shafts_in_memory == 0, "Memory has no lit fixtures and no shafts")
	var lamp: KitLamp = world.rooms[&"r2"].get_parent().find_children("*", "KitLamp", true, false).filter(func(l: KitLamp) -> bool: return not l.memory and l.lit)[0]
	var levels := {}
	for i in 600:
		levels[snappedf(lamp.level(), 0.05)] = true
		await physics_frame
	check(levels.has(1.0) and levels.size() >= 2, "a Present lamp follows its flicker rhythm (levels %s)" % [levels.keys()])
	var strip_lights := 0
	for node in world.find_children("*", "FlickerSprite", true, false):
		if node.get_parent() is KitStrip: strip_lights += 1
	check(strip_lights > 10, "wall bays with tube lights flicker too (%d)" % strip_lights)
	# Lead 2026-10-27: Memory corresponds to Present. Every Present-only kit
	# piece whose Memory twin exists has Memory art over the same spot, except
	# Present-only structures (floor breaks, the collapsing platform, the
	# collapsed stair ramp, the closed gate, the pressure bridge).
	var structures := ["floor_fill_a", "floor_end_a", "gantry_platform_a", "ramp_slab_a", "prop_blast_door_closed_c", "bridge_deck_a"]
	var memory_rects: Array[Rect2] = []
	var present_pieces: Array[Sprite2D] = []
	for node in world.find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		# Pieces only: walls, floors, tiled fills and the sky would cover any spot.
		if sprite.texture == null or sprite.centered or sprite.region_enabled or not sprite.texture.resource_path.contains("/kit_v1/"):
			continue
		if sprite.get_parent() is KitStrip or is_in_backdrop(sprite):
			continue
		var layer := layer_of(sprite)
		if layer == &"present_only":
			present_pieces.append(sprite)
		else:
			memory_rects.append(Rect2(sprite.global_position, sprite.get_rect().size))
	var unmatched: Array[String] = []
	for sprite in present_pieces:
		var file := sprite.texture.resource_path.get_file()
		var short := file.trim_prefix("env_outerlab_pre_").trim_suffix(".png")
		if KitCatalog.twin(file).is_empty() or short in structures:
			continue
		# Stage 4: the R4 fault and R7 missing flights are ruined only in Present.
		var x := sprite.global_position.x
		# Intentional temporal differences: H-01 is a ruined trap only in
		# Present, and the requested drum is absent from the intact Memory.
		if short in ["floor_hatch_closed_a","floor_hatch_open_a"] and is_equal_approx(x,world.rooms[&"r6"].HATCH.x):
			continue
		if short == "prop_drum_a" and is_equal_approx(x,world.rooms[&"r6"].x0+300):
			continue
		# Spec §5.5: Memory shows the intact table where Present has the toppled locker and cabinet.
		if short == "prop_locker_oblique_a" and is_equal_approx(x, r1.LOCKER_X):
			continue
		if short == "prop_cabinet_oblique_a" and is_equal_approx(x, r1.LOCKER_X + 18):
			continue
		var fault_far: float = world.rooms[&"r4"].FAULT.y
		var west_stair_end: float = world.rooms[&"r7"].WEST_STAIRS.y
		var east_stair_end: float = world.rooms[&"r7"].EAST_STAIRS.y
		if (short == "floor_end_b" and is_equal_approx(x, fault_far)) or (short == "girder_broken_b" and (is_equal_approx(x, fault_far - 88.0) or is_equal_approx(x, fault_far - 58.0) or is_equal_approx(x, west_stair_end - 92.0) or is_equal_approx(x, east_stair_end - 92.0))):
			continue
		# A twin may differ in size (an intact duct is shorter than a sagging
		# one): it counts when it covers a third of the smaller of the two.
		var rect := Rect2(sprite.global_position, sprite.get_rect().size)
		# In R1 the Memory twins of the cable assembly are mounted on the back wall (§5.5).
		if ((short == "duct_b" and is_equal_approx(x, r1.CABLE_X - 18))
				or (short == "prop_pipe_vertical_a" and is_equal_approx(x, r1.CABLE_X))):
			rect.position = r1.depth.back_point(rect.position)
		var covered := func(r: Rect2) -> bool:
			var overlap := r.intersection(rect)
			return overlap.get_area() >= minf(r.get_area(), rect.get_area()) / 3.0
		if not memory_rects.any(covered):
			unmatched.append("%s@%d" % [short, int(sprite.global_position.x)])
	check(unmatched.is_empty(), "Memory art stands where every twinned Present piece stands (missing: %s)" % [unmatched])


func is_in_backdrop(node: Node) -> bool:
	while node != null and node != world:
		if node is KitBackdrop:
			return true
		node = node.get_parent()
	return false


## "present_only", "memory_only" or "" (both) for a node, from its own group
## or the nearest grouped parent.
func layer_of(node: Node) -> StringName:
	while node != null and node != world:
		for group: StringName in [&"present_only", &"memory_only"]:
			if node.is_in_group(group):
				return group
		node = node.get_parent()
	return &""


func test_anchor_gates_switching() -> void:
	await load_slice()
	var rejected := []
	world.switch_rejected.connect(func(reason: StringName) -> void: rejected.append(reason))
	check(not world.try_switch_layer() and rejected.has(&"ANCHOR_REQUIRED"), "Q does nothing before the Echo Anchor is taken")
	await load_slice(&"r3")
	var r3 = world.rooms[&"r3"]
	place(r3.BENCH_X, 600)
	await frames(2)
	check(world.interact() and world.anchor_acquired, "taking the Anchor at the bench enables switching")
	if not world.hud.is_card_open():
		failures.append("the Anchor opens its record card")
	world.hud.close_card()
	check(world.try_switch_layer() and world.current_layer == 1, "the first switch takes Elias to Memory")


func test_r1_cable_needs_a_slide() -> void:
	await load_slice()
	var r1 = world.rooms[&"r1"]
	place(r1.CABLE_X - 120, 600)
	world.player.facing = 1
	await hold(&"move_right", 50)
	check(world.player.global_position.x < r1.CABLE_X, "walking into the cable bundle is stopped (%.0f)" % world.player.global_position.x)
	await frames(20)
	place(r1.CABLE_X - 110, 600)
	world.player.facing = 1
	world.player.dodge_cooldown_remaining = 0.0
	world.player.request_dodge(1.0)
	await frames(70)
	check(world.player.global_position.x > r1.CABLE_X + 60, "a slide passes under the cable bundle (%.0f)" % world.player.global_position.x)
	check(not world.player.body_low, "Elias stands up once clear of the cables")


func test_r3_refused_then_valid_exit() -> void:
	await load_slice(&"r3")
	world.anchor_acquired = true
	var r3 = world.rooms[&"r3"]
	place(r3.SLAB_X + 120, 600, 1)
	var rejected := []
	world.switch_rejected.connect(func(reason: StringName) -> void: rejected.append(reason))
	check(not world.try_switch_layer() and rejected.has(&"DESTINATION_BLOCKED"), "switching back inside the fallen slabs is refused")
	check(not world.refusal.rects.is_empty() and world.hud.refusal_time > 0.0, "a refusal shows the dashed amber outline and pulses")
	check(world.current_layer == 1 and world.player.health == world.player.MAX_HEALTH, "a refusal costs nothing and moves nothing")
	place(r3.CLEAR_X + 60, 600, 1)
	await frames(2)
	check(world.try_switch_layer() and world.current_layer == 0, "two steps on, the switch back succeeds")
	place(r3.SHUTTER_X - 60, 600, 1)
	await hold(&"move_right", 30)
	check(world.player.global_position.x < r3.SHUTTER_X, "Memory's shutter ends the corridor")


## Runs at full speed off the fault's edge in the Present.
func _run_jump_at(edge: float, double_jump: bool, switch_after := -1) -> void:
	place(edge - 380, 600)
	world.player.facing = 1
	Input.action_press(&"move_right")
	await until(func() -> bool: return world.player.global_position.x >= edge - 20, 200)
	Input.action_press(&"jump")
	await frames(2)
	if double_jump:
		await until(func() -> bool: return world.player.velocity.y > -60.0, 60)
		Input.action_release(&"jump")
		await frames(1)
		Input.action_press(&"jump")
		await frames(2)
	if switch_after >= 0:
		await frames(switch_after)
		world.cooldown_remaining = 0.0
		world.try_switch_layer()
	await until(func() -> bool: return world.player.is_on_floor() or world.player.global_position.y > 900, 240)
	Input.action_release(&"jump")
	Input.action_release(&"move_right")


func test_r4_fault_needs_the_mid_air_switch() -> void:
	await load_slice(&"r4")
	world.anchor_acquired = true
	var r4 = world.rooms[&"r4"]
	check(r4.FAULT.y - r4.FAULT.x >= SliceLayout.UNJUMPABLE_GAP, "the fault is at least 3.2 EH wide")
	await _run_jump_at(r4.FAULT.x, true)
	check(world.player.global_position.y > 700 or world.player.global_position.x < r4.FAULT.y, "a full-speed double jump does not clear the fault (%s)" % world.player.global_position)
	await load_slice(&"r4")
	world.anchor_acquired = true
	r4 = world.rooms[&"r4"]
	await _run_jump_at(r4.FAULT.x, false, 10)
	var p := world.player
	check(world.current_layer == 1 and p.is_on_floor() and p.global_position.x > r4.FAULT.x and p.global_position.x < r4.GATE_X, "a mid-air switch lands Elias on the Memory floor over the fault (%s)" % p.global_position)
	place(r4.GATE_X - 80, 600, 1)
	await frames(2)
	check(world.try_switch_layer() and world.current_layer == 0, "switching back before the gate puts Elias on the far Present ledge")
	await frames(10)
	check(world.player.is_on_floor(), "the far ledge holds him")


func test_r4_collapse_switch_lands_on_memory() -> void:
	await load_slice(&"r4")
	world.anchor_acquired = true
	var r4 = world.rooms[&"r4"]
	place((r4.PLATFORM.x + r4.PLATFORM.y) / 2.0, 600)
	await frames(2)
	check(r4.creak > 0.0, "stepping onto the transfer platform starts the creak")
	await until(func() -> bool: return r4.collapsed, 200)
	check(r4.collapsed and r4.platform_body.collision_layer == 0, "the Present platform drops after 2 s")
	await frames(6)
	var falling := world.player.velocity.y > 0.0 and not world.player.is_on_floor()
	check(falling, "Elias falls with it")
	check(world.try_switch_layer(), "switching while falling is accepted onto the Memory twin")
	await frames(8)
	check(world.current_layer == 1 and world.player.is_on_floor() and absf(world.player.global_position.y - (600 - world.player.body_size.y / 2.0)) < 3.0, "he lands on the intact Memory platform (%s)" % world.player.global_position)
	place(r4.FAR_BURIED.y + 60, 600, 1)
	await frames(2)
	check(world.try_switch_layer() and world.current_layer == 0, "past the buried end he switches back to the Present")


func test_r5_procedure_powers_r6() -> void:
	await load_slice(&"r5")
	var r5 = world.rooms[&"r5"]
	var r6 = world.rooms[&"r6"]
	r5._operate(null, &"c")
	check(r5.progress.is_empty(), "a breaker out of order trips the panel back to the start")
	await until(func() -> bool: return not r5.resetting, 60)
	r5._operate(null, &"a")
	r5._operate(null, &"c")
	check(not r5.is_powered, "two breakers without the lever do not power anything")
	var dark := 0
	for light in r6.lights: if not light.powered: dark += 1
	check(r6.lights.size() >= 4 and dark == r6.lights.size(), "before the power the R6 lights are all off (%d/%d)" % [dark, r6.lights.size()])
	r5._operate(null, &"lever")
	check(r5.powering and not r5.is_powered, "the lever starts the power pulse before supplying the service door")
	check(await until(func() -> bool: return r5.is_powered, 120) >= 0, "the full power pulse finishes")
	check(r5.is_powered and r5.door_body.collision_layer == 0, "A, C, lever restores power and opens the service door")
	check(r6.powered and r6.puddle.powered, "power reaches R6")
	await frames(int(r6.LAMP_STEP * 60) + 2)
	check(r6.lights[0].powered and not r6.lights[r6.lights.size() - 1].powered, "the R6 lights come on near to far")
	await frames(int(r6.LAMP_STEP * 60 * r6.lights.size()) + 60)
	var lit := 0
	for light in r6.lights: if light.powered: lit += 1
	check(lit == r6.lights.size(), "every R6 light is on after the sequence")
	check(r6.hounds[0].state != PatrolHound.State.DORMANT and r6.hounds[1].state != PatrolHound.State.DORMANT, "both hounds wake as the lights reach them")
	var staff: BehaviorModel = r5.staff
	var actions := []
	staff.acted.connect(func(action: StringName) -> void: actions.append(action))
	staff.restart()
	await frames(60 * 26)
	check(actions.slice(0, 4) == [&"card", &"a", &"c", &"lever"], "the Memory shift lead shows card, A, C, lever: %s" % [actions])


func test_r6_puddle_shocks_a_pushed_hound() -> void:
	await load_slice(&"r6")
	var r6 = world.rooms[&"r6"]
	r6.power_on()
	await frames(150)
	var hound: PatrolHound = r6.hounds[0]
	r6.hounds[1].set_physics_process(false)
	r6.hounds[1].position.x += 4000
	place(r6.PUDDLE.y + 120, 600)
	world.player.facing = -1
	hound.position = Vector2(r6.PUDDLE.y + 30, 560)
	hound.velocity = Vector2.ZERO
	await frames(4)
	hound.stagger(world.player.global_position)
	check(await until(func() -> bool: return hound.action_state() == &"shocked", 60) >= 0, "a hound pushed into the live puddle is shocked")
	check(hound.weak_point_open(), "a shocked hound's weak point is open")
	var stun := await until(func() -> bool: return hound.action_state() != &"shocked", 200)
	check(stun >= 85 and stun <= 95, "the shock lasts about 1.5 s (%d ticks)" % stun)
	place(r6.PUDDLE.x + 60, 600)
	world.player.invulnerability = 0.0
	var before := world.player.health
	await frames(4)
	check(world.player.health == before - 1, "Elias standing in the water takes 1 damage")


func test_r6_bulwark_front_and_rear() -> void:
	await load_slice(&"r6")
	var r6 = world.rooms[&"r6"]
	# These C3-only checks begin after the preceding Gun encounter is clear.
	world.cleared_encounters[&"c2"] = true
	r6._physics_process(0.0)
	var bulwark: BulwarkHound = r6.bulwark
	place(bulwark.global_position.x - 140, 600)
	await frames(2)
	check(not bulwark.take_hit(1, world.player.global_position) and bulwark.health == bulwark.max_health, "a strike from the front does nothing")
	check(bulwark.vent_flash > 0.0, "the vent flashes to hint at the rear")
	bulwark.stagger(world.player.global_position)
	check(bulwark.action_state() != &"stagger", "a push from the front does not stagger it")
	place(bulwark.global_position.x + 140, 600)
	await frames(2)
	check(bulwark.take_hit(1, world.player.global_position) and bulwark.health == bulwark.max_health - 1, "a strike on the rear vent deals damage")
	await load_slice(&"r6")
	r6 = world.rooms[&"r6"]
	world.cleared_encounters[&"c2"] = true
	r6._physics_process(0.0)
	bulwark = r6.bulwark
	world.anchor_acquired = true
	place(bulwark.global_position.x - 260, 600)
	await frames(2)
	world.try_switch_layer()
	check(world.current_layer == 1, "Elias can switch to Memory in C3")
	await hold(&"move_right", 70)
	check(world.player.global_position.x > bulwark.global_position.x + bulwark.body_size.x, "in Memory he walks past where the Bulwark stands (%.0f)" % world.player.global_position.x)
	world.cooldown_remaining = 0.0
	check(world.try_switch_layer() and world.current_layer == 0, "he switches back behind it")
	await until(func() -> bool: return bulwark.action_state() == &"turn", 120)
	check(bulwark.action_state() == &"turn" and bulwark.weak_point_open(), "it turns slowly with the vent exposed")


func test_r6_hatch_drops_the_bulwark() -> void:
	await load_slice(&"r6")
	var r6 = world.rooms[&"r6"]
	# These C3-only checks begin after the preceding Gun encounter is clear.
	world.cleared_encounters[&"c2"] = true
	r6._physics_process(0.0)
	var bulwark: BulwarkHound = r6.bulwark
	place(r6.LEVER_X, 600)
	world.player.invulnerability = 30.0
	check(await until(func() -> bool: return bulwark.hurtbox().position.x < r6.HATCH.y - 20 and bulwark.hurtbox().end.x > r6.HATCH.x, 900) >= 0, "the Bulwark advances onto the hatch")
	r6.hatch.open()
	# The 120 px body clears the supporting floor and falls at about tick 128;
	# allow 150 ticks (2.5 s at 60 Hz), still before the hatch closes at 3 s.
	check(await until(func() -> bool: return bulwark.action_state() == &"falling", 150) >= 0, "the open hatch drops it")
	check(await until(func() -> bool: return bulwark.action_state() == &"gone", 200) >= 0, "it overloads in the pit")


func test_r6_death_restarts_room() -> void:
	await load_slice(&"r6")
	var r6 = world.rooms[&"r6"]
	r6.power_on()
	await frames(150)
	var c2_enemies := [r6.hounds[0], r6.hounds[1], r6.gun]
	var c2_health := c2_enemies.map(func(enemy) -> int: return enemy.health)
	for hound in r6.hounds:
		hound.take_hit(99, Vector2.ZERO)
	r6.gun.take_hit(99, Vector2.ZERO)
	await until(func() -> bool: return r6.hounds[0].action_state() == &"gone" and r6.hounds[1].action_state() == &"gone" and r6.gun.action_state() == &"gone", 400)
	world.enter_encounter(&"c2")
	await frames(2)
	check(world.cleared_encounters.has(&"c2"), "C2 is cleared once both hounds and the Gun hound are gone")
	place(r6.C3_X + 30, 600)
	await frames(3)
	check(world.active_encounter == &"c3" and world.checkpoint_id == &"r6_c3", "entering C3 sets its checkpoint and encounter")
	r6.bulwark.health = 1
	world.player.invulnerability = 0.0
	world.player.take_damage(99)
	check(await until(func() -> bool: return world.player.health == world.player.MAX_HEALTH and not world.room_wipe_active, 200) >= 0, "R6 death wipe completes")
	check(r6.bulwark.health == r6.bulwark.max_health, "dying in C3 restarts the Bulwark")
	for i in c2_enemies.size():
		check(c2_enemies[i].health == c2_health[i] and c2_enemies[i].action_state() != &"gone", "R6 death revives C2 enemy %d" % i)
	check(not world.cleared_encounters.has(&"c2"), "R6 death reopens the cleared C2 encounter")
	check(absf(world.player.global_position.x - (r6.x0 + 140)) < 2.0, "Elias returns to the R6 entrance")


func test_r7_pressure_bridge_rules() -> void:
	await load_slice(&"r7")
	var r7 = world.rooms[&"r7"]
	r7._operate(null, &"power")
	check(r7.power_on and not r7.gate_supplied(), "power alone cannot bypass the load-pin interlock")
	r7._operate(null, &"pin")
	check(not r7.latched, "the pin refuses while the bridge is down")
	r7._operate(null, &"distributor")
	await until(func() -> bool: return is_equal_approx(r7.bridge.position.y, r7.F2), 200)
	check(is_equal_approx(r7.bridge.position.y, r7.F2), "pressure to the bridge raises it to F2")
	r7._operate(null, &"distributor")
	check(r7.to_bridge and not r7.gate_supplied(), "rerouting before the pin is refused without dropping the bridge")
	r7._operate(null, &"pin")
	check(r7.latched, "at the upper stop the load pin goes in")
	r7._operate(null, &"distributor")
	await frames(90)
	check(is_equal_approx(r7.bridge.position.y, r7.F2) and r7.gate.position.y < r7.GATE.position.y - r7.GATE.size.y + 1, "with the pin in, pressure to the gate opens it and the bridge stays up")
	world.respawn()
	await frames(2)
	check(not r7.power_on and not r7.latched and not r7.to_bridge, "recovery resets power, distributor and pin")
	check(is_equal_approx(r7.bridge.position.y, r7.F1) and r7.gate.position == r7.GATE.position, "recovery lowers the bridge and closes the gate")


func test_r8_ending() -> void:
	await load_slice(&"r8")
	var r8 = world.rooms[&"r8"]
	await hold(&"move_right", 240)
	check(r8.ended and world.hud.ending, "walking out to the overlook's end finishes the slice")
	check(r8._prints.get_child_count() > 0, "Elias leaves footprints in the dust")
	check(r8.argus.aim > 0.0, "the ARGUS camera turns toward him")
