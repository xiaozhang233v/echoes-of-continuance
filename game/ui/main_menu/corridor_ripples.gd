extends TextureRect

# The mask's red, green and blue areas are separate puddles.
const PUDDLE_AREAS := [
	Rect2(0.455, 0.817, 0.200, 0.126),
	Rect2(0.717, 0.709, 0.124, 0.055),
	Rect2(0.907, 0.729, 0.060, 0.014),
]
const PUDDLE_RADII := [
	Vector2(0.062, 0.012), Vector2(0.048, 0.010), Vector2(0.034, 0.006),
]
const MAX_DROPS := 5 # Matches the shader's uniform arrays.

@onready var _weather := material as ShaderMaterial

var _mask: Image
var _rng := RandomNumberGenerator.new()
var _shapes := PackedVector4Array()
# Each slot stores its start time, lifetime, puddle channel and strength.
var _drops := PackedVector4Array()
var _clock := 0.0
var _next_drop := 0.0


func _ready() -> void:
	if ProjectSettings.get_setting("game/accessibility/reduced_motion", false):
		material = null
		set_process(false)
		return
	if ProjectSettings.get_setting("game/accessibility/reduced_flash", false):
		_weather.set_shader_parameter("animate_lights", false)
	var mask_texture := _weather.get_shader_parameter("puddle_mask") as Texture2D
	_mask = mask_texture.get_image()
	_shapes.resize(MAX_DROPS)
	_drops.resize(MAX_DROPS)
	_rng.randomize()
	_next_drop = _rng.randf_range(0.1, 0.35)


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= _next_drop:
		var choice := _rng.randf()
		var puddle := 0 if choice < 0.67 else (1 if choice < 0.91 else 2)
		_drop_into(puddle)
		if _rng.randf() < 0.23:
			_drop_into((puddle + _rng.randi_range(1, 2)) % PUDDLE_AREAS.size())
		_weather.set_shader_parameter("drop_shapes", _shapes)
		_weather.set_shader_parameter("drop_times", _drops)
		_next_drop = _clock + _rng.randf_range(0.40, 1.28)
	_weather.set_shader_parameter("ripple_clock", _clock)


func _drop_into(puddle: int) -> void:
	for index in MAX_DROPS:
		var current := _drops[index]
		if _clock - current.x < current.y:
			continue
		var area: Rect2 = PUDDLE_AREAS[puddle]
		for _attempt in 16:
			var point := Vector2(
				_rng.randf_range(area.position.x, area.end.x),
				_rng.randf_range(area.position.y, area.end.y)
			)
			var texel := Vector2i(point * Vector2(_mask.get_size()))
			if _mask.get_pixelv(texel)[puddle] < 0.9:
				continue
			var radius: Vector2 = PUDDLE_RADII[puddle] * _rng.randf_range(0.70, 1.06)
			_shapes[index] = Vector4(point.x, point.y, radius.x, radius.y)
			_drops[index] = Vector4(_clock, _rng.randf_range(1.65, 2.45), float(puddle), _rng.randf_range(0.76, 1.0))
			return
		return
