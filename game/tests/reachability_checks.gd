extends SceneTree
## Actual texel-1 player and room colliders: neither a full jump nor a running
## double jump (including coyote takeoffs) may bypass R4/R7's required route.
## godot --headless --fixed-fps 60 --path game -s res://tests/reachability_checks.gd
## Fixed FPS removes real-time waiting while preserving every 1/60 s physics tick.

const R4 = preload("res://slice/rooms/r4_transfer.gd")
const R7 = preload("res://slice/rooms/r7_hydraulics.gd")
## Relative to the ledge: include supported overhang and late coyote takeoffs.
const TAKEOFF_OFFSETS := [-60.0, -40.0, -20.0, -8.0, 0.0, 8.0, 16.0, 24.0, 32.0, 40.0, 48.0]
## Release for one tick, then press the second jump at this observed age.
const DOUBLE_AT := [5, 10, 15, 20, 25, 30, 32, 34, 36, 38, 40, 42, 44, 46, 48, 50]
const ATTEMPT_LIMIT := 180
const RUN_UP := 220.0

class BridgeWorld extends SliceWorld:
	var room: SliceRoom
	var room_id: StringName = &"r7"

	func build_room() -> void:
		room = R7.new() if room_id == &"r7" else R4.new()
		add_child(room)
		room.setup(self, SliceBuilder.new(self), room_id)

var world: BridgeWorld
var failures: Array[String] = []
var checks := 0
var attempts := 0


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
		await process_frame


func load_room(id: StringName) -> void:
	if is_instance_valid(world):
		if world.room_id == id:
			return
		world.queue_free()
		await process_frame
	world = BridgeWorld.new()
	world.room_id = id
	world.testing = true
	world.spawn_point = Vector2((R7.BRIDGE.x if id == &"r7" else R4.FAULT.x) - RUN_UP, 240 if id == &"r7" else 540)
	world.bounds = Rect2(15000, -800, 3500, 1800) if id == &"r7" else Rect2(6400, -100, 3100, 1800)
	root.add_child(world)
	world.anchor_acquired = true
	world.checkpoint_position.y = (R7.F2 if id == &"r7" else world.room.ground) - world.player.body_size.y / 2.0
	world.player.position = world.checkpoint_position
	if id == &"r7":
		world.room.arc.queue_free()
	await frames(3)


func reset_player(layer: int) -> void:
	Input.action_release("jump")
	Input.action_release("move_right")
	# No combat or moving platforms in these attempts; reset only the player,
	# without replaying checkpoint signals or traversing every room art node.
	var p := world.player
	# R7's F2 checkpoint may change while scanning. Every trial must keep
	# the same authored run-up and standing height as the baseline scan.
	var floor_y: float = R7.F2 if world.room_id == &"r7" else world.room.ground
	p.position = Vector2(world.spawn_point.x, floor_y - p.body_size.y / 2.0)
	p.velocity = Vector2.ZERO
	p.coyote_remaining = 0.0
	p.air_jumps_left = 1
	p.just_double_jumped = false
	p.air_apex_y = p.position.y
	p.was_on_floor = true
	p.discard_platform_motion = true
	p.synchronize_input()
	p.reset_physics_interpolation()
	if world.current_layer != layer:
		world.current_layer = layer
		p.current_layer = layer
		p.collision_mask = world.body_mask(layer)
		world.apply_layer()
	await frames(3)


func attempt(edge: float, far_edge: float, floor_y: float, layer: int, offset: float, double_at: int) -> Dictionary:
	attempts += 1
	await reset_player(layer)
	var p := world.player
	check(p.is_on_floor(), "%s layer %d starts on the run-up floor" % [world.room_id, layer])
	Input.action_press("move_right")
	var run_up_left := 120
	while p.position.x < edge + offset and run_up_left > 0:
		await frames(1)
		run_up_left -= 1
	var takeoff := p.position.x
	var coyote := not p.is_on_floor() and p.coyote_remaining > 0.0
	check(run_up_left > 0 and (p.is_on_floor() or p.coyote_remaining > 0.0), "takeoff %.2f (offset %.0f) is supported or within coyote" % [takeoff, offset])
	Input.action_press("jump")
	var airborne := false
	var double_jumped := false
	var crossed := false
	var ended := false
	var farthest := takeoff
	for tick in ATTEMPT_LIMIT:
		if double_at >= 0:
			if tick == double_at - 1:
				Input.action_release("jump")
			elif tick == double_at:
				Input.action_press("jump")
		await frames(1)
		airborne = airborne or not p.is_on_floor()
		double_jumped = double_jumped or p.just_double_jumped
		var feet := p.position.y + p.body_size.y / 2.0
		if feet <= floor_y + 2.0:
			farthest = maxf(farthest, p.position.x)
		# The body's leading half may reach the far floor before its center.
		# Count that overlap only after landing at the opposite floor's height.
		crossed = crossed or (p.is_on_floor() and p.position.x >= far_edge - p.body_size.x / 2.0 and feet <= floor_y + 2.0)
		# A late air jump can still recover height after dropping below the lip.
		# Do not end that attempt before the scheduled second press happens.
		if crossed or (airborne and p.is_on_floor()) or ((double_at < 0 or double_jumped) and feet > floor_y + p.body_size.y):
			ended = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	var label := "%s layer %d offset %.0f actual %.2f, second %d, farthest %.2f, coyote %s" % [world.room_id, layer, offset, takeoff, double_at, farthest, coyote]
	check(airborne and ended, label + " finishes")
	check(double_at < 0 or double_jumped, label + " executes the second jump")
	check(not crossed, label + " cannot reach the far ledge")
	return {"farthest": farthest, "coyote": coyote, "double": double_jumped}


func scan(id: StringName, layer: int) -> void:
	await load_room(id)
	var edge: float = R7.BRIDGE.x if id == &"r7" else R4.FAULT.x
	var far_edge: float = R7.BRIDGE.y if id == &"r7" else R4.FAULT.y
	var floor_y: float = R7.F2 if id == &"r7" else world.room.ground
	var farthest := edge
	var coyote_attempts := 0
	var double_jumps := 0
	for offset: float in TAKEOFF_OFFSETS:
		for second: int in DOUBLE_AT:
			var result := await attempt(edge, far_edge, floor_y, layer, offset, second)
			farthest = maxf(farthest, result.farthest)
			coyote_attempts += int(result.coyote)
			double_jumps += int(result.double)
		var single := await attempt(edge, far_edge, floor_y, layer, offset, -1)
		farthest = maxf(farthest, single.farthest)
	check(coyote_attempts > 0 and double_jumps == TAKEOFF_OFFSETS.size() * DOUBLE_AT.size(), "%s layer %d exercises coyote and all second jumps" % [id, layer])
	print("REACHABILITY %s layer %d: %d double combinations + %d single jumps; coyote %d; actual double jumps %d; farthest x %.2f (%.2f after edge), far ledge %.2f" % [id, layer, TAKEOFF_OFFSETS.size() * DOUBLE_AT.size(), TAKEOFF_OFFSETS.size(), coyote_attempts, double_jumps, farthest, farthest - edge, far_edge])


func r4_route() -> void:
	await load_room(&"r4")
	await reset_player(0)
	var p := world.player
	Input.action_press("move_right")
	var limit := ATTEMPT_LIMIT
	while p.position.x < R4.FAULT.x - 12 and limit > 0:
		await frames(1)
		limit -= 1
	Input.action_press("jump")
	# Switch after clearing the partition, while rising: derive the trigger
	# from room geometry instead of assuming a jump/animation duration.
	while p.position.x < R4.FAULT.x + p.body_size.x and limit > 0:
		await frames(1)
		limit -= 1
	check(limit > 0 and not p.is_on_floor(), "R4 route jumps from Present and reaches the air switch")
	check(world.try_switch_layer() and world.current_layer == 1, "R4 mid-air switch to Memory succeeds")
	while not p.is_on_floor() and limit > 0:
		await frames(1)
		limit -= 1
	check(limit > 0 and p.position.x > R4.FAULT.x and p.position.x < R4.GATE_X, "R4 lands on Memory floor over the fault")
	Input.action_release("jump")
	while p.position.x < R4.GATE_X - p.body_size.x * 2.0 and limit > 0:
		await frames(1)
		limit -= 1
	world.cooldown_remaining = 0.0
	check(world.try_switch_layer() and world.current_layer == 0, "R4 returns to Present before the gate")
	Input.action_release("move_right")
	await frames(20)
	check(p.is_on_floor() and p.position.x >= R4.FAULT.y and p.position.x < R4.GATE_X, "R4 far Present ledge holds him")
	print("REACHABILITY R4 positive route ends at %s, layer %d" % [p.position, world.current_layer])
	world.queue_free()
	await process_frame


func run() -> void:
	var started_msec := Time.get_ticks_msec()
	print("REACHABILITY CLOCK: physics %d Hz, time_scale %.2f; --fixed-fps 60 removes real-time waiting" % [Engine.physics_ticks_per_second, Engine.time_scale])
	print("REACHABILITY SCAN: %d cases/room-layer (%d double timings x %d takeoffs + singles), %d total attempts; farthest landable x follows each scan" % [TAKEOFF_OFFSETS.size() * (DOUBLE_AT.size() + 1), DOUBLE_AT.size(), TAKEOFF_OFFSETS.size(), 3 * TAKEOFF_OFFSETS.size() * (DOUBLE_AT.size() + 1)])
	for column: float in R4.COLUMNS:
		check((column < R4.CRACK.x or column > R4.CRACK.y) and (column < R4.FAULT.x or column > R4.FAULT.y), "R4 landmark column %.0f stands outside CRACK and FAULT" % column)
	await scan(&"r7", 0)
	await scan(&"r7", 1)
	await scan(&"r4", 0)
	await r4_route()
	print("REACHABILITY elapsed %.3f s" % ((Time.get_ticks_msec() - started_msec) / 1000.0))
	print("REACHABILITY CHECKS PASSED (%d; %d attempts)" % [checks, attempts] if failures.is_empty() else "REACHABILITY CHECKS FAILED %d/%d (%d attempts)" % [failures.size(), checks, attempts])
	quit(0 if failures.is_empty() else 1)
