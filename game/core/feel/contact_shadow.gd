class_name ContactShadow
extends Node2D
## A pixel shadow on the floor under a character, so bodies sit in the room
## instead of floating over it (lead 2026-10-27: light and shadow between the
## characters and the background). It shrinks and fades with height above the
## floor; in the Present, a lit lamp nearby pushes it away from the lamp and
## stretches it, following the lamp's flicker. In Memory (an even top light)
## it stays centred and soft.

## Shadow width as a share of the body width.
@export var width_ratio := 1.5
@export var max_alpha := 0.42
## Floor search distance below the feet, px; no floor within it, no shadow.
@export var reach := 180.0
## Lamps further than this do not cast a directional stretch.
@export var lamp_range := 420.0
@export var max_shift := 12.0

var body: CollisionObject2D
## Half the body height: from the body origin to its feet.
var feet_offset := 54.0
var body_width := 32.0
var _alpha := 0.0
var _width := 0.0
var _shift := 0.0


func _ready() -> void:
	top_level = true
	z_index = -1
	z_as_relative = false
	var dark := CanvasItemMaterial.new()
	material = dark


func setup(owner_body: CollisionObject2D, width: float, half_height: float) -> void:
	body = owner_body
	body_width = width
	feet_offset = half_height


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(body) or not body.is_visible_in_tree():
		_alpha = 0.0
		queue_redraw()
		return
	var feet := body.global_position + Vector2(0, feet_offset)
	var ray := PhysicsRayQueryParameters2D.create(feet + Vector2(0, -2), feet + Vector2(0, reach), body.collision_mask)
	ray.exclude = [body.get_rid()]
	var hit := body.get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		_alpha = 0.0
		queue_redraw()
		return
	var height: float = hit.position.y - feet.y
	var lift := clampf(1.0 - height / reach, 0.0, 1.0)
	_alpha = max_alpha * lift
	_width = body_width * width_ratio * lerpf(0.55, 1.0, lift)
	_shift = 0.0
	var present: bool = body.get("current_layer") == 0 if body.get("current_layer") != null else int(body.get("layer_id") if body.get("layer_id") != null else 0) == 0
	if present:
		var best := lamp_range
		for lamp in get_tree().get_nodes_in_group(&"slice_lamps"):
			if not is_instance_valid(lamp) or not lamp.is_visible_in_tree():
				continue
			var level: float = lamp.level()
			var dx: float = feet.x - lamp.global_position.x
			if level > 0.05 and absf(dx) < best:
				best = absf(dx)
				# Away from the lamp, longer the closer and brighter it is.
				_shift = signf(dx) * max_shift * (1.0 - absf(dx) / lamp_range) * level
				_alpha = minf(_alpha * (1.0 + 0.4 * level), 0.6)
	global_position = Vector2(roundf(feet.x), roundf(hit.position.y))
	queue_redraw()


func _draw() -> void:
	if _alpha <= 0.01:
		return
	# A stepped pixel ellipse: three rows, darkest in the middle.
	var w := roundf(_width + absf(_shift) * 1.5)
	var cx := roundf(_shift * 0.6)
	var ink := Color(0.02, 0.025, 0.03)
	draw_rect(Rect2(cx - w / 2.0, -1, w, 2), Color(ink, _alpha))
	draw_rect(Rect2(cx - w * 0.38, -2, w * 0.76, 1), Color(ink, _alpha * 0.7))
	draw_rect(Rect2(cx - w * 0.38, 1, w * 0.76, 1), Color(ink, _alpha * 0.55))
