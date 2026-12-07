class_name GameCamera
extends Camera2D
## Side-scroller camera for the texel-1 canvas: critically damped follow,
## look-ahead in the facing/run direction, a vertical dead zone so jumps do
## not drag the frame, and trauma-based shake (amplitude = trauma^2).
## Process it after the target (physics callback) so it never lags a tick.

@export var follow_stiffness := 9.0
@export var look_ahead := 110.0
@export var look_ahead_stiffness := 2.6
## Look-ahead from running speed rather than facing alone (px per px/s).
@export var look_ahead_speed_gain := 0.0
@export var vertical_dead_zone := 52.0
@export var vertical_stiffness := 5.0
## Screen offset of the target from centre (negative y = target below centre).
@export var frame_offset := Vector2(0, 70)
@export var max_shake := Vector2(9, 6)
@export var trauma_decay := 1.8

var target: Node2D
## Room framing: the view centre is kept inside this rect (eased, never
## snapped). Zero size = no framing. Rooms set it from their triggers.
var bounds := Rect2()
var trauma := 0.0
var _focus := Vector2.ZERO
var _ahead := 0.0
var _anchor_y := 0.0
var _noise_t := 0.0


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	position_smoothing_enabled = false
	if target:
		snap_to_target()


## Jumps the camera onto the target with no easing (spawn, checkpoint).
func snap_to_target() -> void:
	if not is_instance_valid(target):
		return
	_ahead = _ahead_goal()
	_anchor_y = target.global_position.y
	var centre := Vector2(target.global_position.x + _ahead, _anchor_y) - frame_offset
	_focus = _framed(centre)
	_apply_focus(_focus.x == centre.x)
	reset_smoothing()


func _ahead_goal() -> float:
	var facing: int = target.get("facing") if target.get("facing") != null else 1
	var goal := facing * look_ahead
	var velocity: Variant = target.get("velocity")
	if look_ahead_speed_gain > 0 and velocity is Vector2:
		goal = clampf(velocity.x * look_ahead_speed_gain, -look_ahead, look_ahead)
	return goal


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	_ahead = lerpf(_ahead, _ahead_goal(), 1.0 - exp(-look_ahead_stiffness * delta))
	var y := target.global_position.y
	var on_floor: bool = target.has_method("is_on_floor") and target.is_on_floor()
	# Re-anchor vertically on landing, or when the target leaves the dead zone.
	if on_floor or absf(y - _anchor_y) > vertical_dead_zone:
		_anchor_y = lerpf(_anchor_y, y, 1.0 - exp(-vertical_stiffness * delta))
	var centre := Vector2(target.global_position.x + _ahead, _anchor_y) - frame_offset
	var goal := _framed(centre)
	_focus = _focus.lerp(goal, 1.0 - exp(-follow_stiffness * delta))
	trauma = maxf(0.0, trauma - trauma_decay * delta)
	_noise_t += delta * 60.0
	var shake := Vector2.ZERO
	if trauma > 0.0:
		var amount := trauma * trauma
		shake = Vector2(sin(_noise_t * 1.7) + sin(_noise_t * 3.1) * 0.5, cos(_noise_t * 2.3) + sin(_noise_t * 4.7) * 0.5) / 1.5
		shake *= max_shake * amount
	_apply_focus(goal.x == centre.x, shake.round())


## Match the target's fractional x so pixel rounding keeps its screen offset stable.
func _apply_focus(lock_x: bool, shake := Vector2.ZERO) -> void:
	var camera_position := _focus
	if lock_x:
		var target_x := target.global_position.x
		camera_position.x = target_x + roundf(_focus.x - target_x)
	global_position = camera_position
	offset = _framed(camera_position + shake) - camera_position


## Clamps a view centre so the 1280x720 view stays inside [member bounds].
func _framed(centre: Vector2) -> Vector2:
	if bounds.size == Vector2.ZERO:
		return centre
	var half := get_viewport_rect().size / 2.0
	var lo := bounds.position + half
	var hi := bounds.end - half
	return Vector2(clampf(centre.x, lo.x, maxf(lo.x, hi.x)), clampf(centre.y, lo.y, maxf(lo.y, hi.y)))


## Adds screen shake. 0.3 light hit, 0.6 heavy, 1.0 explosion.
func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)
