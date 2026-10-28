class_name FeelFx
extends Node2D
## Impact feedback for the world: hit-stop, sparks, debris and dust bursts,
## and short-lived light flashes. Colours follow the art bible: amber/white-hot
## sparks (broken machines), Dust Sand dust, Charcoal/Rust debris. No red.

## Global freeze on hits. Off in tests (they count physics frames).
@export var hit_stop_enabled := true
@export var spark_colors: Gradient
@export var reduced_flash := false

const SPARK_HOT := Color("fff3d0")
const SPARK_AMBER := Color("e8a23a")
const DUST := Color("a8977b")
## Kicked-up dust of the movement stand-ins: pale cold grey so it still
## reads after the cold Present grade (lead 2026-10-27: Present is cold).
const PLUME := Color("c9ccce")
const DEBRIS_DARK := Color("36373d")
const DEBRIS_RUST := Color("8a5638")
const RADIAL := preload("res://core/feel/light_radial.tres")

var _stop_until_usec := 0
var _slow_until_usec := 0
var _slow_scale := 1.0
var _unshaded: CanvasItemMaterial
var _spark_ramp: Gradient
var _dust_ramp: Gradient
var _plume_ramp: Gradient


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_unshaded = CanvasItemMaterial.new()
	_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_unshaded.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_spark_ramp = Gradient.new()
	_spark_ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	_spark_ramp.colors = PackedColorArray([SPARK_HOT, SPARK_AMBER, Color(SPARK_AMBER, 0.0)])
	_dust_ramp = Gradient.new()
	_dust_ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	_dust_ramp.colors = PackedColorArray([Color(DUST, 0.0), Color(DUST, 0.55), Color(DUST, 0.0)])
	_plume_ramp = Gradient.new()
	_plume_ramp.offsets = PackedFloat32Array([0.0, 0.12, 0.6, 1.0])
	_plume_ramp.colors = PackedColorArray([Color(PLUME, 0.0), Color(PLUME, 0.8), Color(PLUME, 0.45), Color(PLUME, 0.0)])


## Freezes the whole game for [param ticks] frames of real time (60 Hz).
func hit_stop(ticks: int) -> void:
	if not hit_stop_enabled or ticks <= 0:
		return
	_stop_until_usec = maxi(_stop_until_usec, Time.get_ticks_usec() + int(ticks * 1000000.0 / 60.0))
	_apply_time_scale()


## Slow motion for [param seconds] of real time at [param time_scale]; starts
## after any hit-stop in progress (the first whiff punish: "this is the spot").
func slow_motion(seconds: float, time_scale: float = 0.3) -> void:
	if not hit_stop_enabled or seconds <= 0.0:
		return
	var start := maxi(Time.get_ticks_usec(), _stop_until_usec)
	_slow_until_usec = maxi(_slow_until_usec, start + int(seconds * 1000000.0))
	_slow_scale = time_scale
	_apply_time_scale()


func _apply_time_scale() -> void:
	var now := Time.get_ticks_usec()
	if _stop_until_usec > now:
		Engine.time_scale = 0.0
	elif _slow_until_usec > now:
		Engine.time_scale = _slow_scale
	else:
		_stop_until_usec = 0
		_slow_until_usec = 0
		Engine.time_scale = 1.0


func _process(_delta: float) -> void:
	if _stop_until_usec > 0 or _slow_until_usec > 0:
		_apply_time_scale()


func _exit_tree() -> void:
	if _stop_until_usec > 0 or _slow_until_usec > 0:
		Engine.time_scale = 1.0


func _burst(at: Vector2, count: int, lifetime: float, setup: Callable) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.global_position = at
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = maxi(1, count)
	particles.lifetime = lifetime
	particles.local_coords = false
	setup.call(particles)
	add_child(particles)
	particles.emitting = true
	particles.finished.connect(particles.queue_free)
	return particles


## White-hot to amber sparks thrown along [param direction].
func sparks(at: Vector2, direction: Vector2, strength: float = 1.0) -> void:
	_burst(at, int(10 * strength) + 4, 0.38, func(p: CPUParticles2D) -> void:
		p.material = _unshaded
		p.direction = direction.normalized() if direction != Vector2.ZERO else Vector2.UP
		p.spread = 55.0
		p.initial_velocity_min = 120.0 * strength
		p.initial_velocity_max = 320.0 * strength
		p.gravity = Vector2(0, 720)
		p.damping_min = 40.0
		p.damping_max = 120.0
		p.scale_amount_min = 1.0
		p.scale_amount_max = 2.0
		p.color_ramp = _spark_ramp)
	flash_light(at, SPARK_AMBER, 0.9 * strength, 0.08)


## Dark chips of casing with gravity; lit by the scene (not emissive).
func debris(at: Vector2, direction: Vector2, strength: float = 1.0) -> void:
	_burst(at, int(6 * strength) + 2, 0.7, func(p: CPUParticles2D) -> void:
		p.direction = (direction.normalized() + Vector2.UP * 0.8).normalized()
		p.spread = 40.0
		p.initial_velocity_min = 90.0 * strength
		p.initial_velocity_max = 220.0 * strength
		p.gravity = Vector2(0, 900)
		p.angular_velocity_min = -720.0
		p.angular_velocity_max = 720.0
		p.scale_amount_min = 2.0
		p.scale_amount_max = 3.0
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
		ramp.colors = PackedColorArray([DEBRIS_RUST, DEBRIS_DARK, Color(DEBRIS_DARK, 0.0)])
		p.color_ramp = ramp)


## Ground dust puff at a foot or landing point.
func dust(at: Vector2, strength: float = 1.0) -> void:
	_burst(at, int(8 * strength) + 2, 0.55, func(p: CPUParticles2D) -> void:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(10 * strength + 2, 1)
		p.direction = Vector2.UP
		p.spread = 80.0
		p.initial_velocity_min = 15.0
		p.initial_velocity_max = 60.0 * strength
		p.gravity = Vector2(0, -12)
		p.damping_min = 30.0
		p.damping_max = 60.0
		p.scale_amount_min = 2.0
		p.scale_amount_max = 4.0
		p.color_ramp = _dust_ramp)


## Downward puff of displaced air and dust under a mid-air jump (stands in
## for the stylised ring strip; lead 2026-10-27: no rings).
func air_kick(at: Vector2) -> void:
	_burst(at, 16, 0.5, func(p: CPUParticles2D) -> void:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(6, 1)
		p.direction = Vector2.DOWN
		p.spread = 55.0
		p.initial_velocity_min = 40.0
		p.initial_velocity_max = 120.0
		p.gravity = Vector2(0, -20)
		p.damping_min = 120.0
		p.damping_max = 200.0
		p.scale_amount_min = 2.0
		p.scale_amount_max = 3.0
		p.color_ramp = _plume_ramp)


## Dust driven out sideways along the floor by a heavy landing, low and
## fast at first, then hanging (stands in for the ellipse ring strip).
func ground_plume(at: Vector2, strength: float = 1.0) -> void:
	for side: float in [-1.0, 1.0]:
		_burst(at + Vector2(side * 4.0, 0), int(18 * strength) + 6, 0.9, func(p: CPUParticles2D) -> void:
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = Vector2(4.0 * strength, 1)
			p.direction = Vector2(side, -0.25).normalized()
			p.spread = 18.0
			p.initial_velocity_min = 60.0
			p.initial_velocity_max = 240.0 * strength
			p.gravity = Vector2(0, -18)
			p.damping_min = 140.0
			p.damping_max = 260.0
			p.scale_amount_min = 2.0
			p.scale_amount_max = 5.0
			p.color_ramp = _plume_ramp)


## Air shoved ahead of a push: floor dust swept forward and a few motes at
## chest height (stands in for the arc-wave strip).
func gust(feet: Vector2, chest: Vector2, direction: Vector2) -> void:
	for spot: Array in [[feet, Vector2(6, 1), 20], [chest, Vector2(2, 14), 10]]:
		_burst(spot[0], spot[2], 0.35, func(p: CPUParticles2D) -> void:
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = spot[1]
			p.direction = direction
			p.spread = 12.0
			p.initial_velocity_min = 160.0
			p.initial_velocity_max = 340.0
			p.gravity = Vector2.ZERO
			p.damping_min = 300.0
			p.damping_max = 500.0
			p.scale_amount_min = 2.0
			p.scale_amount_max = 3.0
			p.color_ramp = _plume_ramp)


## Brief point light (spark flash, explosion) that fades out.
func flash_light(at: Vector2, color: Color, energy: float, seconds: float, size: float = 0.6) -> void:
	if reduced_flash:
		energy *= 0.4
	var light := PointLight2D.new()
	light.texture = RADIAL
	light.texture_scale = size
	light.color = color
	light.energy = energy
	light.global_position = at
	add_child(light)
	var tween := create_tween()
	tween.tween_property(light, "energy", 0.0, seconds)
	tween.tween_callback(light.queue_free)
