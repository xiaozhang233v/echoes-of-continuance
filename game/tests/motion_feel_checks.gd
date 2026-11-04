extends SceneTree
## Real texel-1 body and sprite, sampled after each fixed physics step.
const PLAYER := preload("res://player/player_texel1.tscn")
const DT := 1.0 / 60.0
# Measured from the unmodified 98c5274 player with this fixture.
const OLD_JUMP_TICKS := 37
const OLD_JUMP_APEX := 114.035706
const MAX_TICKS := 240
var checks := 0
var failures: Array[String] = []
var fixture: Node2D
var p: EchoPlayer

func _initialize() -> void:
	for action in [&"move_left", &"move_right", &"jump", &"attack", &"dodge"]:
		if not InputMap.has_action(action): InputMap.add_action(action)
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ", label)

func release_inputs() -> void:
	for action in [&"move_left", &"move_right", &"jump", &"attack", &"dodge"]:
		Input.action_release(action)

func ticks(count := 1) -> void:
	for i in count:
		await physics_frame
		p._physics_process(DT)

func reset_fixture() -> void:
	release_inputs()
	if is_instance_valid(fixture):
		fixture.queue_free()
		await physics_frame
	fixture = Node2D.new()
	root.add_child(fixture)
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(20000, 80)
	shape.shape = rectangle
	shape.position.y = 40
	floor_body.add_child(shape)
	fixture.add_child(floor_body)
	p = PLAYER.instantiate()
	fixture.add_child(p)
	p.set_physics_process(false)
	p.position = Vector2(0, -p.body_size.y / 2.0)
	await ticks(3)
	check(p.is_on_floor(), "fixture starts on its real floor")

func accelerate(direction := 1) -> void:
	Input.action_press(&"move_right" if direction > 0 else &"move_left")
	for i in MAX_TICKS:
		await ticks()
		if is_equal_approx(absf(p.velocity.x), p.speed) and p.visual.clip_name == &"run":
			return
	check(false, "running fixture reaches full speed before timeout")

func run() -> void:
	await test_start_stop()
	await test_wall_idle()
	await test_direction_and_turn()
	await test_landings()
	await test_jump()
	await test_slide()
	await test_opening_defaults()
	release_inputs()
	print("MOTION FEEL CHECKS PASSED (%d)" % checks if failures.is_empty() else "MOTION FEEL CHECKS FAILED %d/%d" % [failures.size(), checks])
	quit(0 if failures.is_empty() else 1)

func test_start_stop() -> void:
	await reset_fixture()
	Input.action_press(&"move_right")
	var saw_start := false
	for i in MAX_TICKS:
		await ticks()
		if p.visual.clip_name == &"run_start":
			saw_start = true
			check(is_equal_approx(p.visual.rate, 1.0), "run_start stays at authored rate")
		if p.visual.clip_name == &"run":
			break
	check(saw_start and p.visual.clip_name == &"run", "run_start completes into run")
	await accelerate()
	Input.action_release(&"move_right")
	var start := p.position.x
	var stopped_at := 0
	var stop_ticks: Array[int] = []
	for i in MAX_TICKS:
		await ticks()
		if p.visual.clip_name == &"run_stop": stop_ticks.append(p.visual.tick)
		if is_zero_approx(p.velocity.x):
			stopped_at = i + 1
			break
	var distance := p.position.x - start
	print("MEASURE stop ticks=%d distance=%.4f" % [stopped_at, distance])
	check(stopped_at >= 5 and stopped_at <= 6, "full-speed release stops in 5-6 ticks")
	check(distance >= 10 and distance <= 16, "full-speed release slides 10-16 px")
	check(not stop_ticks.is_empty() and stop_ticks[0] == 8, "run_stop starts at tick 8")
	for i in MAX_TICKS:
		await ticks()
		if p.visual.clip_name != &"run_stop": break
		stop_ticks.append(p.visual.tick)
	check(stop_ticks == [8, 9, 10, 11, 12, 13] and p.visual.clip_name == &"idle", "braking displays only the final six authored ticks then idle")

func add_wall(x: float) -> void:
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(20, 400)
	shape.shape = rectangle
	wall.position = Vector2(x, -200)
	wall.add_child(shape)
	fixture.add_child(wall)

func test_wall_idle() -> void:
	for direction in [-1, 1]:
		await reset_fixture()
		add_wall(direction * (p.body_size.x / 2.0 + 10.0))
		Input.action_press(&"move_right" if direction > 0 else &"move_left")
		for i in 30:
			await ticks()
			check(p.is_on_wall() and is_zero_approx(p.velocity.x), "stationary wall fixture stays blocked")
			check(p.visual.clip_name in [&"idle", &"idle_armed"], "holding toward a wall stays idle tick %d direction %d" % [i + 1, direction])
		await reset_fixture()
		await accelerate(direction)
		add_wall(p.position.x + direction * 80.0)
		for i in MAX_TICKS:
			await ticks()
			if p.is_on_wall(): break
		check(p.is_on_wall() and is_zero_approx(p.velocity.x), "full-speed run reaches a solid wall")
		var stop_ticks: Array[int] = []
		for i in 30:
			if p.visual.clip_name == &"run_stop": stop_ticks.append(p.visual.tick)
			else: check(p.visual.clip_name in [&"idle", &"idle_armed"], "wall impact settles to idle while input stays held")
			await ticks()
		check(stop_ticks == [8, 9, 10, 11, 12, 13] and p.visual.clip_name in [&"idle", &"idle_armed"], "full-speed wall impact plays braking then idle")

func test_direction_and_turn() -> void:
	await reset_fixture()
	await accelerate()
	# Each new input must face immediately even during braking; velocity may
	# retain its previous sign until the physical braking finishes.
	for direction in [-1, 1, -1, 1, -1]:
		release_inputs()
		Input.action_press(&"move_right" if direction > 0 else &"move_left")
		await ticks()
		check(p.facing == direction and p.visual.facing == direction, "reversal immediately aligns input, body and sprite")
		check(p.visual.clip_name == &"turn" and p.visual.tick == 3, "reversal restarts turn at tick 3")
		check(signf(p.visual.scale.x) == float(direction * p.visual.manifest.art_facing), "rendered sprite mirrors the latest direction")
	var turn_ticks := 1
	while p.visual.clip_name == &"turn" and turn_ticks < MAX_TICKS:
		await ticks()
		if p.visual.clip_name == &"turn": turn_ticks += 1
	check(turn_ticks <= 5 and p.visual.clip_name == &"run", "turn displays at most five ticks before run")
	for direction in [1, -1, 1, -1]:
		p.cancel_attack()
		release_inputs()
		await accelerate(-direction)
		release_inputs()
		Input.action_press(&"move_right" if direction > 0 else &"move_left")
		await ticks()
		check(p.visual.clip_name == &"turn", "attack fixture starts during a reversal")
		p.request_attack()
		check(p.facing == direction, "attack onset samples the latest directional input")
		for i in ceili(p.strike_durations[0] / DT):
			await ticks()
			if p.combo_step == 0: break
			var hit: Vector2 = p.visual.art_point(p.active_hit_point()) - p.visual.position
			check(p.visual.facing == p.facing and signf(hit.x) == float(p.facing), "every attack tick aligns sprite, facing and hit point")

func fall_to_floor(drop: float, moving: bool) -> void:
	await reset_fixture()
	p.position.y -= drop
	p.air_apex_y = p.position.y
	if moving: Input.action_press(&"move_right")
	var airborne := false
	for i in MAX_TICKS:
		await ticks()
		if not p.is_on_floor(): airborne = true
		if airborne and p.is_on_floor(): return
	check(false, "fall fixture lands before timeout")

func test_landings() -> void:
	await fall_to_floor(p.body_size.y if is_instance_valid(p) else 108.0, true)
	check(p.visual.clip_name == &"jump_land" and p.visual.tick == 4, "moving light landing starts jump_land tick 4")
	var land_ticks := 0
	while p.visual.clip_name == &"jump_land" and land_ticks < MAX_TICKS:
		await ticks()
		land_ticks += 1
	print("MEASURE moving light landing ticks=%d" % land_ticks)
	check(land_ticks <= 3 and p.visual.clip_name == &"run", "moving light landing returns to run within three ticks")
	await fall_to_floor(p.body_size.y, false)
	check(p.visual.clip_name == &"jump_land" and p.visual.tick == 0, "stationary light landing starts its full clip")
	var length: int = p.visual.manifest.clip(&"jump_land").ticks
	for i in range(1, length):
		await ticks()
		check(p.visual.clip_name == &"jump_land" and p.visual.tick == i, "stationary landing displays every authored tick")
	await ticks()
	check(p.visual.clip_name == &"idle", "complete stationary landing returns to idle without sticking")
	var heavy_drop: float = p.visual.body_height_px() * float(p.visual.manifest.physics_reference.heavy_land_drop_body_heights) + p.body_size.y
	await fall_to_floor(heavy_drop, false)
	check(p.visual.clip_name == &"heavy_land" and p.visual.tick == 0, "heavy fall starts heavy_land")
	var heavy_length: int = p.visual.manifest.clip(&"heavy_land").ticks
	for i in range(1, heavy_length):
		await ticks()
		check(p.visual.clip_name == &"heavy_land" and p.visual.tick == i, "stationary heavy landing preserves its full clip")
	await ticks()
	check(p.visual.clip_name == &"idle", "stationary heavy landing finishes into idle")
	await fall_to_floor(heavy_drop, true)
	for i in range(1, 7):
		await ticks()
		check(p.visual.clip_name == &"heavy_land", "moving heavy landing retains its first seven ticks")
	await ticks()
	check(p.visual.clip_name == &"run", "moving heavy landing enters run on tick seven")

func test_jump() -> void:
	await reset_fixture()
	var start := p.position.y
	var minimum := start
	var airtime := 0
	var airborne := false
	Input.action_press(&"jump")
	for i in MAX_TICKS:
		await ticks()
		minimum = minf(minimum, p.position.y)
		airtime += 1
		if not p.is_on_floor(): airborne = true
		if airborne and p.is_on_floor(): break
	check(airborne and p.is_on_floor(), "held full jump lands before timeout")
	var apex := start - minimum
	print("MEASURE jump ticks=%d apex=%.6f speed=%.6f gravity=%.6f" % [airtime, apex, p.jump_speed, p.gravity])
	check(airtime - OLD_JUMP_TICKS >= 3 and airtime - OLD_JUMP_TICKS <= 5, "full jump gains 4 +/- 1 ticks over 98c5274")
	check(absf(apex - OLD_JUMP_APEX) <= 1.0, "full jump apex differs from 98c5274 by at most one pixel")

func test_slide() -> void:
	await reset_fixture()
	var start := p.position.x
	p.request_dodge(1.0)
	var slide_ticks := 0
	while p.dodge_remaining > 0 and slide_ticks < MAX_TICKS:
		await ticks()
		slide_ticks += 1
	var distance := p.position.x - start
	print("MEASURE slide ticks=%d distance=%.6f" % [slide_ticks, distance])
	check(p.dodge_remaining == 0, "slide finishes before timeout")
	check(distance >= 102 and distance <= 108, "slide travels approximately 105 px")
	var slide: Dictionary = p.visual.manifest.clip(&"slide")
	check(is_equal_approx(p.dodge_duration, float(slide.cancel_from) / p.visual.manifest.tick_rate), "slide duration remains the manifest cancel window")
	var guards: Array = p.visual.manifest.events_of(&"slide", &"iframes")
	var first := int(guards[0].tick)
	var last := first
	for guard in guards:
		last = maxi(last, int(guard.tick) + int(guard.get("ticks", 1)))
	check(is_equal_approx(p.dodge_protection_delay, first * DT) and is_equal_approx(p.dodge_protection, (last - first) * DT), "slide iframe window remains authored")
	fixture.queue_free()
	await physics_frame
	await test_cable_limit()

func test_cable_limit() -> void:
	var world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	for i in 12: await physics_frame
	world.rooms[&"r1"].skip_intro()
	p = world.player
	p.set_physics_process(false)
	var cable = world.rooms[&"r1"]
	p.position = Vector2(cable.CABLE_X - p.body_size.x / 2.0 - 2.0, cable.ground - p.body_size.y / 2.0)
	p.velocity = Vector2.ZERO
	await ticks(3)
	p.request_dodge(1.0)
	for i in MAX_TICKS:
		await ticks()
		if p.dodge_remaining == 0: break
	print("MEASURE cable end=%.4f required=%.4f" % [p.position.x, cable.CABLE_X + 56.0 + p.body_size.x / 2.0])
	check(p.position.x - p.body_size.x / 2.0 > cable.CABLE_X + 56.0 and not p.body_low, "one slide clears the real R1 cable and stands up")
	var farthest := 0
	# 200 px exceeds even the old slide's free travel plus half the body width.
	# Include the existing low-ceiling crawl, but issue exactly one dodge and no walk input.
	for start_distance in range(20, 201, 10):
		release_inputs()
		p.position = Vector2(cable.CABLE_X - start_distance, cable.ground - p.body_size.y / 2.0)
		p.cancel_dodge()
		p.velocity = Vector2.ZERO
		p.dodge_cooldown_remaining = 0.0
		cable._cable_bounce = 0.0
		await ticks(3)
		check(p.is_on_floor() and not p.body_low, "cable scan starts standing on the floor at %d px" % start_distance)
		p.request_dodge(1.0)
		check(p.dodge_remaining > 0, "cable scan issues one slide at %d px" % start_distance)
		for i in MAX_TICKS:
			await ticks()
			if p.dodge_remaining == 0: break
		check(p.dodge_remaining == 0, "cable scan finishes at %d px" % start_distance)
		var cleared: bool = p.position.x - p.body_size.x / 2.0 > cable.CABLE_X + 56.0 and not p.body_low
		if cleared: farthest = start_distance
		print("MEASURE cable start=%d cleared=%s end=%.4f" % [start_distance, cleared, p.position.x])
	print("MEASURE cable farthest_start=%d px step=10 scan=20..200" % farthest)
	check(farthest >= 110, "one slide clears R1 from at least 110 px before the cable")
	check(farthest < 200, "cable scan includes a start beyond the passing limit")
	world.queue_free()
	await physics_frame

func test_opening_defaults() -> void:
	await reset_fixture()
	p.queue_free()
	await physics_frame
	p = load("res://player/player.tscn").instantiate()
	fixture.add_child(p)
	p.set_physics_process(false)
	p.position = Vector2(0, -p.body_size.y / 2.0)
	await ticks(3)
	check(p.get("run_decel") == 1900.0 and p.get("apex_gravity_scale") == 1.0 and p.get("dodge_distance_scale") == 1.0, "v0.28 defaults leave the new motion tuning disabled")
	Input.action_press(&"move_right")
	await ticks()
	check(p.visual.clip_name == &"run_start" and p.visual.rate < 1.0, "v0.28 keeps its original speed-scaled run_start")
