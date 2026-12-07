class_name SmokeCloud
extends Node2D
## A Scout's smoke canister (GDD C2): a temporary wall for sight. Bodies in
## it are hard to see, but amber tell lights still read through it. Drawn by
## canvas_fx_smoke.gdshader as billowing pixel smoke (lead 2026-10-27: no
## round discs); lit by the scene (grey, not emissive); thins out over its
## last second.

var radius := 90.0
var seconds := 3.0
var age := 0.0
var layer_id := 0
var _material: ShaderMaterial


func _ready() -> void:
	z_index = 8
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = Vector2(radius * 2.4, radius * 1.8).round()
	# The envelope's centre sits 62% down the rect (CENTRE_Y in the shader).
	rect.position = Vector2(-rect.size.x / 2.0, -rect.size.y * 0.62).round()
	_material = ShaderMaterial.new()
	_material.shader = preload("res://core/feel/canvas_fx_smoke.gdshader")
	_material.set_shader_parameter("size_px", rect.size)
	_material.set_shader_parameter("life", seconds)
	_material.set_shader_parameter("seed", float(int(absf(global_position.x)) % 97))
	rect.material = _material
	add_child(rect)


func blocks(from: Vector2, to: Vector2) -> bool:
	if age >= seconds:
		return false
	var closest := Geometry2D.get_closest_point_to_segment(global_position, from, to)
	return closest.distance_to(global_position) < radius * 0.8


func _physics_process(delta: float) -> void:
	age += delta
	if age >= seconds:
		queue_free()
		return
	_material.set_shader_parameter("age", age)
