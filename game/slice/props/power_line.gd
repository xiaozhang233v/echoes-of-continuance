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


func _init() -> void:
	width = 3.0
	antialiased = false
	default_color = DARK
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


## Sets the cable's steady state without interrupting a running pulse.
func set_lit(on: bool) -> void:
	default_color = LIT if on else DARK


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
	if _pulsing:
		draw_rect(Rect2(_pulse_at.round() - Vector2(3, 3), Vector2(7, 7)), Color("eaffff"))
