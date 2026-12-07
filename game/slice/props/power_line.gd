class_name PowerLine
extends Line2D
## Layer-owned cable with a travelling contact pulse and no collision.

signal pulse_finished

const DARK := Color("34454d")
const LIT := Color("3fe0f5")

var _pulse: Tween
var _pulse_at := Vector2.ZERO
var _pulsing := false
var _length := 0.0
var _clamps: Array[Dictionary] = []


func _init() -> void:
	width = 3.0
	antialiased = false
	default_color = DARK
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded
	joint_mode = Line2D.LINE_JOINT_ROUND
	begin_cap_mode = Line2D.LINE_CAP_ROUND
	end_cap_mode = Line2D.LINE_CAP_ROUND


func _ready() -> void:
	# Round only the route's corners, preserving every device endpoint.
	var rounded := PackedVector2Array()
	if not points.is_empty():
		rounded.append(points[0])
	for i in range(1, points.size() - 1):
		var before := points[i - 1]
		var corner := points[i]
		var after := points[i + 1]
		var radius := minf(10.0, minf(before.distance_to(corner), after.distance_to(corner)) * 0.25)
		var a := corner + (before - corner).normalized() * radius
		var b := corner + (after - corner).normalized() * radius
		for sample in 5:
			var t := sample / 4.0
			rounded.append((a * (1 - t) * (1 - t) + corner * 2 * (1 - t) * t + b * t * t).round())
	if points.size() > 1:
		rounded.append(points[-1])
	points = rounded
	for spec in [[15.0, Color(0.01, 0.02, 0.025, 0.65), Vector2(2, 3)], [11.0, Color("151e23"), Vector2.ZERO], [8.0, Color("66757b"), Vector2(0, -1)], [6.0, Color("2d3c43"), Vector2.ZERO]]:
		var jacket := Line2D.new()
		jacket.points = points
		jacket.width = spec[0]
		jacket.default_color = spec[1]
		jacket.position = spec[2]
		jacket.joint_mode = Line2D.LINE_JOINT_ROUND
		jacket.begin_cap_mode = Line2D.LINE_CAP_ROUND
		jacket.end_cap_mode = Line2D.LINE_CAP_ROUND
		jacket.show_behind_parent = true
		jacket.material = material
		add_child(jacket)
	var distance := 0.0
	var next_clamp := 34.0
	for i in range(1, points.size()):
		var span := points[i - 1].distance_to(points[i])
		while next_clamp < distance + span:
			_clamps.append({"at": points[i - 1].lerp(points[i], (next_clamp - distance) / maxf(span, 0.001)).round(), "horizontal": absf(points[i].x - points[i - 1].x) >= absf(points[i].y - points[i - 1].y)})
			next_clamp += 88.0
		distance += span
	queue_redraw()


## Sets the cable's steady state without interrupting a running pulse.
func set_lit(on: bool) -> void:
	default_color = LIT if on else DARK
	queue_redraw()


## Runs one bright point along the entire polyline, then emits completion.
func run_pulse(seconds: float) -> void:
	cancel_pulse()
	_length = 0.0
	for i in range(1, points.size()):
		_length += points[i - 1].distance_to(points[i])
	_pulsing = not points.is_empty()
	_place_pulse(0.0)
	_pulse = create_tween()
	_pulse.tween_method(_place_pulse, 0.0, _length, maxf(seconds, 0.001))
	_pulse.tween_callback(func() -> void:
		_pulsing = false
		queue_redraw()
		pulse_finished.emit())


## Cancels feedback without emitting completion (power off, replay, respawn).
func cancel_pulse() -> void:
	if _pulse and _pulse.is_valid():
		_pulse.kill()
	_pulsing = false
	queue_redraw()


func _place_pulse(distance: float) -> void:
	if points.is_empty():
		return
	_pulse_at = points[0]
	for i in range(1, points.size()):
		var span := points[i - 1].distance_to(points[i])
		if distance <= span and span > 0.0:
			_pulse_at = points[i - 1].lerp(points[i], distance / span)
			break
		distance -= span
		_pulse_at = points[i]
	queue_redraw()


func _draw() -> void:
	for clamp in _clamps:
		var size := Vector2(5, 15) if clamp.horizontal else Vector2(15, 5)
		var rect := Rect2(clamp.at - size / 2, size)
		draw_rect(rect, Color("111a20"))
		draw_rect(Rect2(rect.position + Vector2.ONE, size - Vector2(2, 2)), Color("8a969b"))
		draw_rect(Rect2(rect.position + Vector2.ONE, Vector2(2, 2)), Color("d0d4cc"))
	for i in points.size():
		if i != 0 and i != points.size() - 1:
			continue
		var p := points[i].round()
		draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), Color("101a20"))
		draw_rect(Rect2(p - Vector2(6, 6), Vector2(12, 12)), Color("677980"))
		draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), default_color)
	if _pulsing:
		draw_rect(Rect2(_pulse_at.round() - Vector2(5, 5), Vector2(11, 11)), Color(0.25, 0.9, 1, 0.25))
		draw_rect(Rect2(_pulse_at.round() - Vector2(2, 2), Vector2(5, 5)), Color("eaffff"))
