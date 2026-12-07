class_name PulseBolt
extends Node2D
## Elias's pulse bolt (design/quick-specs/plunge-and-pulse-moves-2026-10-28.md
## P2): flies straight along [member velocity] (the auto-aim's direction),
## stops on the first enemy body it reaches, awake or asleep
## (SliceWorld.pulse_hit answers with armour, weak points and sleep), bursts
## on the first wall of its layer, and passes everything else: bodies that
## cannot be hit, the arc field, smoke, shells. Gone when Elias leaves its
## layer or its lifetime ends.

var velocity := Vector2.ZERO
var world: SliceWorld
var layer_id := 0
## Seconds left (the manifest's lifetime_ticks).
var life := 0.5
## Side (-1/1) it was shot from: where the hit comes "from" (a Bulwark's
## front or back).
var side := 1
## The manifest's pulse_bolt entry (texture, pivot); the art points +x.
var art: Dictionary = {}


func _ready() -> void:
	z_index = 12
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded
	rotation = velocity.angle()
	# Kept upright when it flies left.
	if velocity.x < 0.0:
		scale.y = -1.0
	var path := str(art.get("texture", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var sprite := Sprite2D.new()
	sprite.texture = load(path)
	sprite.centered = false
	sprite.offset = -art.get("pivot", Vector2.ZERO)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.use_parent_material = true
	add_child(sprite)


func _physics_process(delta: float) -> void:
	if world.current_layer != layer_id:
		queue_free()
		return
	life -= delta
	var from := global_position
	var step := velocity * delta
	var ray := PhysicsRayQueryParameters2D.create(from, from + step, 1 << layer_id)
	var wall := get_world_2d().direct_space_state.intersect_ray(ray)
	var reach := 1.0 if wall.is_empty() else from.distance_to(wall.position) / maxf(step.length(), 0.001)
	# Where it is, halfway and the end of this tick's step: the first body
	# before the wall takes it.
	for t: float in [0.0, 0.5, 1.0]:
		if t > reach:
			break
		var at := from + step * t
		var enemy := world.pulse_target_at(at, layer_id)
		if enemy != null:
			world.pulse_hit(enemy, at, side)
			queue_free()
			return
	if not wall.is_empty():
		world.pulse_fizzle(wall.position)
		queue_free()
		return
	global_position += step
	if life <= 0.0:
		world.pulse_fizzle(global_position)
		queue_free()
