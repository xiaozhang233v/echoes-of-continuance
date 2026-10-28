class_name AmberLamp
extends Node2D
## A failing caged work lamp (Present) or a steady ceiling light (Memory).
## The housing is lit by the scene; the bulb is emissive. Present lamps
## flicker irregularly with rare drop-outs (art bible section 2, item 1);
## Memory lamps are steady and cool (item 3).

@export var color := Color("e8a23a")
@export var energy := 1.35
@export var light_scale := 1.25
@export var flicker := true
@export var cast_shadows := true
@export var flicker_seed := 1
@export var bulb_color := Color("ffd27a")
@export var cable_length := 20

var light: PointLight2D
var _rng := RandomNumberGenerator.new()
var _level := 1.0
var _target := 1.0
var _hold := 0.0
var _bulb: Node2D


func _ready() -> void:
	_rng.seed = flicker_seed
	light = PointLight2D.new()
	light.texture = preload("res://core/feel/light_radial.tres")
	light.texture_scale = light_scale
	light.color = color
	light.energy = energy
	light.position = Vector2(0, 6)
	light.shadow_enabled = cast_shadows
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	light.shadow_filter_smooth = 1.5
	light.shadow_color = Color(0.07, 0.05, 0.04, 0.85)
	add_child(light)
	_bulb = Node2D.new()
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_bulb.material = unshaded
	_bulb.draw.connect(_draw_bulb)
	add_child(_bulb)
	queue_redraw()


func _draw() -> void:
	# Cable, cap and cage in Charcoal; pixel-aligned rectangles.
	var ink := Color("1b1b20")
	var metal := Color("4a4038")
	draw_rect(Rect2(-1, -6 - cable_length, 2, cable_length), ink)
	draw_rect(Rect2(-5, -8, 10, 3), metal)
	draw_rect(Rect2(-6, -6, 12, 1), ink)
	for x in [-5, -2, 1, 4]:
		draw_rect(Rect2(x, -5, 1, 10), metal.darkened(0.3))
	draw_rect(Rect2(-6, 5, 12, 2), metal)
	draw_rect(Rect2(-6, 7, 12, 1), ink)


func _draw_bulb() -> void:
	var glow := Color(bulb_color, clampf(_level, 0.25, 1.0))
	_bulb.draw_rect(Rect2(-3, -4, 6, 8), Color(bulb_color.darkened(0.35), 0.5 + 0.5 * _level))
	_bulb.draw_rect(Rect2(-2, -3, 4, 6), glow)
	_bulb.draw_rect(Rect2(-1, -2, 2, 3), Color(1, 0.97, 0.88, _level))


func _physics_process(delta: float) -> void:
	if not flicker:
		return
	_hold -= delta
	if _hold <= 0.0:
		var roll := _rng.randf()
		if roll < 0.06:
			_target = _rng.randf_range(0.05, 0.25)
			_hold = _rng.randf_range(0.04, 0.12)
		elif roll < 0.25:
			_target = _rng.randf_range(0.6, 0.85)
			_hold = _rng.randf_range(0.05, 0.2)
		else:
			_target = _rng.randf_range(0.92, 1.05)
			_hold = _rng.randf_range(0.2, 1.1)
	_level = lerpf(_level, _target, 1.0 - exp(-38.0 * delta))
	light.energy = energy * _level
	_bulb.queue_redraw()
