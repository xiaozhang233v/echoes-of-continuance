class_name KitLamp
extends Node2D
## A hanging work lamp from the environment kit. Present: the lamp fails on
## the rhythm in its manifest entry; the "_emit" layer, the additive light
## pool and a weak pale PointLight2D all follow it (lead 2026-10-27: cold,
## weak, flickering). [method set_lit] powers it off/on, optionally after a
## delay, for the lights-out and lights-on sequences.
## Memory: the intact fixture, unlit (Memory light is an even top light).

const PIECE := "prop_lamp_hanging_a.png"
const POOL := "light_lamp_pool_small_a.png"

@export var memory := false
@export var lit := true
@export var energy := 0.75
@export var light_scale := 1.1
@export var light_color := Color("d9dcd4")
var flicker: FlickerSprite
var light: PointLight2D


func _ready() -> void:
	if not memory:
		add_to_group(&"slice_lamps")
	if memory:
		var art := Sprite2D.new()
		art.texture = KitCatalog.texture(KitCatalog.twin(KitCatalog.file(PIECE, &"present")))
		art.position = Vector2(0, -40)
		add_child(art)
		return
	flicker = FlickerSprite.new()
	flicker.setup(KitCatalog.file(PIECE, &"present"))
	flicker.position = (-flicker.size() / 2.0 + Vector2(0, -40)).round()
	flicker.phase = int(absf(global_position.x)) % 600
	add_child(flicker)
	var pool := Sprite2D.new()
	pool.texture = KitCatalog.texture(KitCatalog.file(POOL, &"present"))
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	pool.material = additive
	pool.position = Vector2(0, -6)
	# Keep the wall readable under the pool: light, not a haze over the art.
	pool.modulate.a = 0.45
	add_child(pool)
	light = PointLight2D.new()
	light.texture = preload("res://core/feel/light_radial.tres")
	light.texture_scale = light_scale
	light.color = light_color
	light.shadow_enabled = true
	light.shadow_color = Color(0.04, 0.05, 0.06, 0.85)
	add_child(light)
	flicker.pools.append(pool)
	flicker.pool_alpha = 0.45
	flicker.light = light
	flicker.light_energy = energy
	flicker.powered = lit
	flicker._apply()


## Turns the lamp on or off after [param delay] seconds.
func set_lit(on: bool, delay := 0.0) -> void:
	lit = on
	if flicker:
		flicker.set_powered(on, delay)


## Current light level 0..1 (0 in Memory).
func level() -> float:
	return flicker.level if flicker else 0.0
