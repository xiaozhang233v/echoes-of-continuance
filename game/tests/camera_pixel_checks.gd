extends SceneTree
## Verifies horizontal camera pixel lock while following and snapping.
##   godot --headless --path game -s res://tests/camera_pixel_checks.gd

const TICK := 1.0 / 60.0
const RUN_STEP := 6.137
const RUN_TICKS := 180
const PIXEL_TOLERANCE := 0.0001

var failures: Array[String] = []
var checks := 0


class Target extends Node2D:
	var facing := 1
	var velocity := Vector2.ZERO


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_running_offset(1)
	_test_running_offset(-1)
	_test_clamped_edge()
	_test_snap_offset()
	if failures.is_empty():
		print("CAMERA PIXEL CHECKS PASSED (%d)" % checks)
		quit(0)
	else:
		print("CAMERA PIXEL CHECKS FAILED %d/%d" % [failures.size(), checks])
		quit(1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
	print(("PASS: " if ok else "FAIL: ") + label)


func _create_camera(facing: int, start_x: float) -> GameCamera:
	var target := Target.new()
	target.facing = facing
	target.velocity.x = facing * RUN_STEP / TICK
	target.position = Vector2(start_x, 420.0)
	root.add_child(target)
	var camera := GameCamera.new()
	camera.target = target
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	root.add_child(camera)
	camera.set_physics_process(false)
	return camera


func _pixel_error(camera: GameCamera) -> float:
	var relative_x := camera.global_position.x - camera.target.global_position.x
	return absf(relative_x - roundf(relative_x))


func _test_running_offset(facing: int) -> void:
	var camera := _create_camera(facing, 0.375)
	var max_error := 0.0
	for tick in RUN_TICKS:
		camera.target.global_position.x += facing * RUN_STEP
		camera._physics_process(TICK)
		max_error = maxf(max_error, _pixel_error(camera))
	var direction := "right" if facing > 0 else "left"
	_check(max_error < PIXEL_TOLERANCE,
			"running %s keeps an integer x offset for %d ticks (max error %.6f)"
			% [direction, RUN_TICKS, max_error])
	camera.target.free()
	camera.free()


func _test_clamped_edge() -> void:
	var camera := _create_camera(1, 0.375)
	camera.bounds = Rect2(Vector2.ZERO, camera.get_viewport_rect().size + Vector2(500, 500))
	var edge_x := camera.bounds.end.x - camera.get_viewport_rect().size.x / 2.0
	var stop_x := camera.bounds.end.x - 0.375
	var target := camera.target as Target
	target.global_position.x = stop_x - RUN_TICKS * RUN_STEP
	camera.snap_to_target()
	for tick in RUN_TICKS:
		target.global_position.x = minf(target.global_position.x + RUN_STEP, stop_x)
		camera._physics_process(TICK)
	target.global_position.x = stop_x
	target.velocity = Vector2.ZERO
	for tick in RUN_TICKS:
		camera._physics_process(TICK)
	var settled_x := camera.global_position.x
	var stable := true
	for tick in 8:
		camera._physics_process(TICK)
		stable = stable and camera.global_position.x == settled_x
	_check(stable and absf(settled_x - edge_x) < 0.01 and _pixel_error(camera) > PIXEL_TOLERANCE,
			"the right edge holds its world x without locking to the stopped target (edge %.3f, camera %.6f)"
			% [edge_x, settled_x])
	target.free()
	camera.free()


func _test_snap_offset() -> void:
	var camera := _create_camera(1, 341.625)
	camera.frame_offset.x = 0.375
	camera.snap_to_target()
	var error := _pixel_error(camera)
	_check(error < PIXEL_TOLERANCE,
			"snap_to_target keeps an integer x offset without x clamping (error %.6f)" % error)
	camera.target.free()
	camera.free()
