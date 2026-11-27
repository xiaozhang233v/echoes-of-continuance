class_name FlickerSprite
extends Node2D
## A kit piece that carries failing lights (lamps, tube strips in wall bays):
## the "_off" art lit by the scene, plus the "_emit" layer drawn unshaded at
## the alpha of the piece's own flicker rhythm (KitCatalog). Additive light
## pools and a PointLight2D can follow the same rhythm. Unpowered pieces stay
## at "_off" (lights-out / lights-on sequences toggle [member powered]).

signal power_changed(on: bool)

var file := ""
var rhythm: Array = []
## Frames the rhythm is shifted by, so identical pieces do not blink together.
var phase := 0
var powered := true
## Level 0..1 this frame (for followers and tests).
var level := 1.0
var light: PointLight2D
var light_energy := 1.0
var pools: Array[CanvasItem] = []
var pool_alpha := 0.55
var _base: Sprite2D
var _emit: Sprite2D
var _frame := 0
var _switch_delay := -1.0
var _switch_to := true


## Builds the sprites for [param full_file]; size and offsets match a plain
## Sprite2D with centered = false.
func setup(full_file: String, flip := false) -> void:
	file = full_file
	var piece := KitCatalog.info(full_file)
	rhythm = piece.get("flicker", [])
	var states: Dictionary = piece.get("states", {})
	_base = Sprite2D.new()
	_base.centered = false
	_base.flip_h = flip
	_base.texture = KitCatalog.texture(states.get("off", full_file))
	_base.material = EnvironmentSurface.material_for(full_file)
	add_child(_base)
	_emit = Sprite2D.new()
	_emit.centered = false
	_emit.flip_h = flip
	_emit.texture = KitCatalog.texture(states.get("emit", full_file))
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_emit.material = unshaded
	add_child(_emit)
	_apply()


func size() -> Vector2:
	return _base.texture.get_size() if _base and _base.texture else Vector2(16, 16)


## Shows only the first [param width] px (a bay cut at the end of a run).
func crop(width: float) -> void:
	for sprite in [_base, _emit]:
		if sprite.texture and width < sprite.texture.get_width():
			sprite.region_enabled = true
			sprite.region_rect = Rect2(0, 0, width, sprite.texture.get_height())


## Power on or off, optionally after [param delay] seconds.
func set_powered(on: bool, delay := 0.0) -> void:
	if delay <= 0.0:
		_switch_delay = -1.0
		if powered != on:
			powered = on
			power_changed.emit(on)
		_apply()
		return
	_switch_delay = delay
	_switch_to = on


func _physics_process(delta: float) -> void:
	if _switch_delay > 0.0:
		_switch_delay -= delta
		if _switch_delay <= 0.0:
			set_powered(_switch_to)
	_frame += 1
	_apply()


func _apply() -> void:
	level = KitCatalog.level_at(rhythm, _frame + phase) if powered else 0.0
	if _emit:
		_emit.modulate.a = level
	for pool in pools:
		if is_instance_valid(pool):
			pool.modulate.a = pool_alpha * level
			pool.visible = level > 0.0
	if light:
		light.energy = light_energy * level
		light.enabled = level > 0.0
