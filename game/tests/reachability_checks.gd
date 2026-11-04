extends SceneTree
## R7 Memory's bridge gap must remain blocked during a running double jump.
## godot --headless --path game -s res://tests/reachability_checks.gd

const R7 = preload("res://slice/rooms/r7_hydraulics.gd")
const TAKEOFF_X := [16704.0, 16708.0, 16712.0]
const JUMP_HOLD := [34, 38, 42]

class BridgeWorld extends SliceWorld:
	var room: SliceRoom

	func build_room() -> void:
		room = R7.new()
		add_child(room)
		room.setup(self, SliceBuilder.new(self), &"r7")

var world: BridgeWorld
var failures: Array[String] = []
var checks := 0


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


func attempt(takeoff: float, hold: int) -> void:
	world = BridgeWorld.new()
	world.testing = true
	world.spawn_point = Vector2(16480, R7.F2 - 60)
	world.bounds = Rect2(15000, -800, 3500, 1800)
	root.add_child(world)
	world.room.arc.queue_free()
	var p := world.player
	world.current_layer = 1
	p.current_layer = 1
	p.collision_mask = world.body_mask(1)
	world.apply_layer()
	p.position.y = R7.F2 - p.body_size.y / 2.0
	await frames(5)
	check(p.is_on_floor(), "R7 Memory run-up starts on F2")
	Input.action_press("move_right")
	var run_up := 120
	while p.position.x < takeoff and run_up > 0:
		await frames(1)
		run_up -= 1
	check(run_up > 0, "R7 run-up reaches takeoff %.0f" % takeoff)
	var actual_takeoff := p.position.x
	Input.action_press("jump")
	var airborne := false
	var double_jumped := false
	var ended := false
	for tick in 240:
		if tick == hold:
			Input.action_release("jump")
		elif tick == hold + 2:
			Input.action_press("jump")
		elif tick == hold + 16:
			Input.action_release("jump")
		await frames(1)
		airborne = airborne or not p.is_on_floor()
		double_jumped = double_jumped or p.just_double_jumped
		# Complete both presses even if the first jump touches the lower gate.
		if tick >= hold + 16 and ((airborne and p.is_on_floor()) or p.position.y >= 700):
			ended = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	var landed_east := p.is_on_floor() and p.position.x > R7.BRIDGE.y and p.position.y <= R7.F2 + 5
	var label := "R7 Memory takeoff %.0f (actual %.2f), hold %d: end %s, double jump %s" % [takeoff, actual_takeoff, hold, p.position, double_jumped]
	print(label)
	check(airborne and ended, label + " completes both jump presses and lands")
	check(not landed_east, label + " cannot land on F2 east without switching layers")
	world.queue_free()
	await process_frame


func run() -> void:
	for takeoff: float in TAKEOFF_X:
		for hold: int in JUMP_HOLD:
			await attempt(takeoff, hold)
	print("REACHABILITY CHECKS PASSED (%d; 9 R7 attempts)" % checks if failures.is_empty() else "REACHABILITY CHECKS FAILED %d/%d (9 R7 attempts)" % [failures.size(), checks])
	quit(0 if failures.is_empty() else 1)
