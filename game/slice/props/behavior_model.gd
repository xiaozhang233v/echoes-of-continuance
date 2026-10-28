class_name BehaviorModel
extends Node2D
## A Memory-layer behaviour model (design spec section 10): a staff member's
## pre-disaster routine replayed on an exact loop. It cannot see Elias and
## cannot be interrupted. GRAYBOX: no character art exists yet, so it is a
## plain cool-graded figure; its hand pose and a label show each action.
##
## [member routine] is a list of steps {"x", "y" (optional, local), "wait": seconds,
## "pose": "stand"|"reach"|"card"|"lever", "action": StringName}. The loop
## walks between step x positions at [member walk_speed] and holds each pose
## for its wait. [signal acted] fires when a step with an action starts.

signal acted(action: StringName)

@export var walk_speed := 90.0
@export var body_height := 112.0
@export var tint := Color(0.62, 0.7, 0.78)
@export var label := ""
var routine: Array[Dictionary] = []
var _index := 0
var _wait := 0.0
var _x := 0.0
var _y := 0.0
var _pose := "stand"
var _facing := 1
var _font: Font = ThemeDB.fallback_font


func _ready() -> void:
	add_to_group(&"memory_only")
	if not routine.is_empty():
		_x = routine[0].x
		_y = float(routine[0].get("y", 0.0))
		_begin_step()


## Restarts the loop from its first step (layer switch keeps the loop running;
## only a new game or test resets it).
func restart() -> void:
	_index = 0
	if not routine.is_empty():
		_x = routine[0].x
		_y = float(routine[0].get("y", 0.0))
		_begin_step()


func _begin_step() -> void:
	var step: Dictionary = routine[_index]
	_wait = float(step.get("wait", 1.0))
	_pose = str(step.get("pose", "stand"))
	var action: StringName = StringName(step.get("action", ""))
	if action != &"":
		acted.emit(action)


func _physics_process(delta: float) -> void:
	if routine.is_empty():
		return
	var step: Dictionary = routine[_index]
	var here := Vector2(_x, _y)
	var target := Vector2(step.x, float(step.get("y", _y)))
	if here.distance_to(target) > 0.5:
		if absf(target.x - _x) > 0.5: _facing = 1 if target.x > _x else -1
		here = here.move_toward(target, walk_speed * delta)
		_x = here.x
		_y = here.y
		_pose = "walk"
		if here.distance_to(target) <= 0.5:
			_begin_step()
	else:
		_wait -= delta
		if _wait <= 0.0:
			_index = (_index + 1) % routine.size()
			var next: Dictionary = routine[_index]
			if here.distance_to(Vector2(next.x, float(next.get("y", _y)))) <= 0.5:
				_begin_step()
	position = Vector2(roundf(_x), roundf(_y))
	queue_redraw()


## Current pose ("walk", "stand", "reach", "card", "lever") for tests.
func pose() -> String:
	return _pose


func _draw() -> void:
	# Feet at the origin. Behaviour models read slightly cool (art bible 4).
	var h := body_height
	var body := tint
	var dark := tint.darkened(0.35)
	var walk := sin(Time.get_ticks_msec() / 120.0) * 4.0 if _pose == "walk" else 0.0
	draw_rect(Rect2(-7 + walk, -h * 0.45, 6, h * 0.45), dark)
	draw_rect(Rect2(1 - walk, -h * 0.45, 6, h * 0.45), dark)
	draw_rect(Rect2(-11, -h * 0.82, 22, h * 0.4), body)
	draw_rect(Rect2(-7, -h, 14, h * 0.16), body.lightened(0.15))
	var hand := Vector2(_facing * 10, -h * 0.55)
	match _pose:
		"reach": hand = Vector2(_facing * 26, -h * 0.72)
		"card": hand = Vector2(_facing * 24, -h * 0.6)
		"lever": hand = Vector2(_facing * 24, -h * 0.85)
	draw_line(Vector2(_facing * 8, -h * 0.75), hand, body.lightened(0.1), 4.0)
	if _pose in ["reach", "card", "lever"]:
		draw_rect(Rect2(hand - Vector2(3, 3), Vector2(6, 6)), Color("eef6fa"))
	if not label.is_empty():
		draw_string(_font, Vector2(-30, -h - 8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.86, 0.9, 0.94, 0.8))
