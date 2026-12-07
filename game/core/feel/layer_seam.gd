class_name LayerSeam
extends CanvasLayer
## Layer-switch reveal over the world (below the HUD). [method begin] must run
## before the new layer is drawn: it snapshots the frame on screen (still the
## old layer). The snapshot then dissolves in pixel cells spreading from Elias
## (canvas_fx_layer_seam.gdshader) while light motes lift off the dissolving
## front. A fresh noise field per switch bends the front into irregular
## lobes; the motes are placed on that same front, so no ring forms.
## Gameplay switches instantly; only the picture takes [member duration].
## Lead 2026-10-27: "Show particles during the switch and let the scene appear gradually".

@export var duration := 0.65
@export var reduced_flash := false
## Motes released per second along the front at full speed.
@export var mote_rate := 600.0
@export var mote_life := Vector2(0.35, 0.8)
## Share of the front's timing taken by the noise field and by cell grain
## (must match the shader's field_weight / noise_weight).
@export var field_weight := 0.3
@export var grain_weight := 0.08
## Canvas px per field texel (low frequency: lobes a few hundred px wide).
@export var field_cell := 16.0
## Width of the glowing front in normalised turn (shader glow_band).
const GLOW_BAND := 0.03
var _rect: ColorRect
var _material: ShaderMaterial
var _motes: Motes
var _time := -1.0
var _centre := Vector2.ZERO
var _max_radius := 1500.0
var _held := false
var _rng := RandomNumberGenerator.new()
var _size := Vector2(1280, 720)
var _field: Image
var _noise := FastNoiseLite.new()


func _ready() -> void:
	layer = 50
	_rng.seed = 2601
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = preload("res://core/feel/canvas_fx_layer_seam.gdshader")
	_rect.material = _material
	_rect.visible = false
	add_child(_rect)
	_motes = Motes.new()
	add_child(_motes)
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise.fractal_octaves = 3
	_noise.frequency = 0.09


## Starts a reveal from [param screen_centre] (canvas px).
func begin(screen_centre: Vector2) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var viewport := get_viewport()
	var image := viewport.get_texture().get_image()
	if image == null or image.is_empty():
		return
	prepare(Vector2(viewport.get_visible_rect().size), screen_centre, _rng.randi())
	_material.set_shader_parameter("previous", ImageTexture.create_from_image(image))
	_material.set_shader_parameter("canvas_size", _size)
	_material.set_shader_parameter("reduced", 1.0 if reduced_flash else 0.0)
	_material.set_shader_parameter("field", ImageTexture.create_from_image(_field))
	_material.set_shader_parameter("field_weight", field_weight)
	_material.set_shader_parameter("noise_weight", grain_weight)
	_material.set_shader_parameter("glow_band", GLOW_BAND)
	_material.set_shader_parameter("max_radius", _max_radius)
	_rect.size = _size
	_time = 0.0
	_held = false
	_rect.visible = true
	# A few motes lift off Elias as the Anchor fires.
	if not reduced_flash:
		for i in 16:
			_spawn(_centre + Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-40, 0)), _rng.randf_range(10.0, 30.0))
	_apply(0.0)


## Sets the frame size, start point and a fresh noise field (seed
## [param field_seed]) without touching the screen; testable headless.
func prepare(size: Vector2, screen_centre: Vector2, field_seed: int) -> void:
	_size = size
	_centre = screen_centre
	_max_radius = 0.0
	for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]:
		_max_radius = maxf(_max_radius, corner.distance_to(screen_centre))
	_noise.seed = field_seed
	var w := int(ceilf(size.x / field_cell))
	var h := int(ceilf(size.y / field_cell))
	var values := PackedFloat32Array()
	var low := INF
	var high := -INF
	for y in h:
		for x in w:
			var v := _noise.get_noise_2d(x, y)
			values.append(v)
			low = minf(low, v)
			high = maxf(high, v)
	# Stretched to the full 0..1 range so every switch bends the front alike.
	_field = Image.create(w, h, false, Image.FORMAT_RF)
	for i in values.size():
		_field.set_pixel(i % w, i / w, Color((values[i] - low) / maxf(high - low, 0.0001), 0, 0))


## Normalised turn of the canvas point [param p]: the shader's, with its
## per-cell grain replaced by the grain's mean.
func turn_at(p: Vector2) -> float:
	var d := clampf(p.distance_to(_centre) / _max_radius, 0.0, 1.0)
	return d * (1.0 - field_weight - grain_weight) + _field_at(p) * field_weight + 0.5 * grain_weight


## The field, bilinearly sampled like the shader's filter_linear.
func _field_at(p: Vector2) -> float:
	var w := _field.get_width()
	var h := _field.get_height()
	var u := clampf(p.x / _size.x * w - 0.5, 0.0, w - 1.0)
	var v := clampf(p.y / _size.y * h - 0.5, 0.0, h - 1.0)
	var x0 := int(u)
	var y0 := int(v)
	var x1 := mini(x0 + 1, w - 1)
	var y1 := mini(y0 + 1, h - 1)
	var top := lerpf(_field.get_pixel(x0, y0).r, _field.get_pixel(x1, y0).r, u - x0)
	var bottom := lerpf(_field.get_pixel(x0, y1).r, _field.get_pixel(x1, y1).r, u - x0)
	return lerpf(top, bottom, v - y0)


## A random canvas point on the glowing front at sweep progress [param t]
## (0..1), or Vector2.INF when all [param tries] samples missed it.
func front_point(t: float, tries := 8) -> Vector2:
	if _field == null:
		return Vector2.INF
	var sweep := _eased(t) * (1.0 + GLOW_BAND * 2.0)
	for i in tries:
		var p := Vector2(_rng.randf() * _size.x, _rng.randf() * _size.y)
		var left := turn_at(p) - sweep
		if left >= -0.01 and left <= GLOW_BAND + 0.01:
			return p
	return Vector2.INF


func is_playing() -> bool:
	return _time >= 0.0


## Freezes the reveal at progress [param t] (0..1) for captures and tests;
## [method resume] lets it finish on its own clock.
func hold_at(t: float) -> void:
	_held = true
	_time = t * duration
	_rect.visible = true
	_apply(clampf(t, 0.0, 1.0))
	# Fill the front with motes as if it had been running.
	if not reduced_flash and _field != null:
		for i in 260:
			var at := front_point(clampf(t - _rng.randf_range(0.0, 0.15), 0.0, 1.0), 24)
			if at.is_finite():
				_spawn(at, _rng.randf_range(10.0, 40.0), _rng.randf_range(0.0, 0.5))


func resume() -> void:
	_held = false


func _process(delta: float) -> void:
	if _time < 0.0 or _held:
		return
	_time += delta
	var t := clampf(_time / duration, 0.0, 1.0)
	_apply(t)
	if not reduced_flash and t < 1.0:
		var count := int(mote_rate * delta * (1.0 - t * 0.6))
		for i in count:
			var at := front_point(t)
			if at.is_finite():
				_spawn(at, _rng.randf_range(10.0, 40.0))
	if t >= 1.0:
		_time = -1.0
		_rect.visible = false


func _eased(t: float) -> float:
	# Quick leave from Elias, settling toward the frame edges.
	return 1.0 - pow(1.0 - t, 1.8)


func _apply(t: float) -> void:
	_material.set_shader_parameter("centre", _centre)
	_material.set_shader_parameter("progress", _eased(t))
	_material.set_shader_parameter("glow_strength", 1.0 - smoothstep(0.8, 1.0, t))


func _spawn(at: Vector2, speed: float, age := 0.0) -> void:
	# Mostly lifting, like dust in a light beam; only a slight drift outward.
	var out := (at - _centre).normalized() if at != _centre else Vector2.ZERO
	var velocity := (out * 0.35 + Vector2(_rng.randf_range(-0.5, 0.5), -1.0)).normalized() * speed
	var life := _rng.randf_range(mote_life.x, mote_life.y)
	var color := Color("d8fbff") if _rng.randf() < 0.55 else Color("3fe0f5")
	_motes.add(at, velocity, life, age, color, 1.0 if _rng.randf() < 0.75 else 2.0)


## Screen-space light motes: 1-2 px squares, additive, fading out.
class Motes extends Node2D:
	var items: Array[Dictionary] = []

	func _ready() -> void:
		var additive := CanvasItemMaterial.new()
		additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = additive

	func add(at: Vector2, velocity: Vector2, life: float, age: float, color: Color, size: float) -> void:
		items.append({"p": at, "v": velocity, "life": life, "age": age, "c": color, "s": size})

	func _process(delta: float) -> void:
		var kept: Array[Dictionary] = []
		for mote in items:
			mote.age += delta
			if mote.age < mote.life:
				mote.p += mote.v * delta
				mote.v *= 0.96
				kept.append(mote)
		items = kept
		queue_redraw()

	func _draw() -> void:
		for mote in items:
			var fade: float = 1.0 - mote.age / mote.life
			draw_rect(Rect2(mote.p.round(), Vector2(mote.s, mote.s)), Color(mote.c, fade))
