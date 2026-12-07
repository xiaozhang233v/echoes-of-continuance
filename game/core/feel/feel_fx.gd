class_name FeelFx
extends Node2D
## Impact feedback for the world: hit-stop, sparks, debris and dust bursts,
## and short-lived light flashes. Colours follow the art bible: amber/white-hot
## sparks (broken machines), Dust Sand dust, Charcoal/Rust debris. No red.

## Gameplay freeze on hits. Off in tests (they count physics frames).
@export var hit_stop_enabled := true
@export var spark_colors: Gradient
@export var reduced_flash := false

## The world freezes gameplay callbacks; feedback and the physics clock keep running.
signal hit_stop_changed(frozen: bool)

const SPARK_HOT := Color("fff3d0")
const SPARK_AMBER := Color("e8a23a")
const DUST := Color("a8977b")
## Kicked-up dust of the movement stand-ins: pale cold grey so it still
## reads after the cold Present grade (lead 2026-10-27: Present is cold).
const PLUME := Color("c9ccce")
## Vent steam: grey-white, lit by the scene.
const STEAM := Color("dfe3e4")
const DEBRIS_DARK := Color("36373d")
const DEBRIS_RUST := Color("8a5638")
const RADIAL := preload("res://core/feel/light_radial.tres")

var _stop_until_usec := 0
var _stopped := false
var _slow_until_usec := 0
var _slow_scale := 1.0
var _unshaded: CanvasItemMaterial
var _spark_ramp: Gradient
var _dust_ramp: Gradient
var _plume_ramp: Gradient
var _steam_ramp: Gradient
## Optional world ownership. Old standalone callers remain unlayered.
var layer_provider := Callable()
var visible_layer := 0
var _emission_layer := -1
var _attached_effects: Array[WeakRef] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	child_entered_tree.connect(_effect_added)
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
	_steam_ramp = Gradient.new()
	_steam_ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	_steam_ramp.colors = PackedColorArray([Color(STEAM, 0.0), Color(STEAM, 0.7), Color(STEAM, 0.0)])


func in_layer(layer: int, action: Callable) -> void:
	var previous := _emission_layer
	_emission_layer = layer
	action.call()
	_emission_layer = previous


func _effect_added(node: Node) -> void:
	if not node is CanvasItem:
		return
	var layer := _emission_layer
	if layer < 0 and layer_provider.is_valid():
		layer = int(layer_provider.call())
	node.set_meta("effect_layer",layer)
	node.visible = layer < 0 or layer == visible_layer
	if node is CPUParticles2D and node.one_shot:
		# Hidden particles must expire too, rather than reappear after a long
		# visit to the other world when the renderer resumes their simulation.
		var reference: WeakRef = weakref(node)
		get_tree().create_timer(node.lifetime + 0.25).timeout.connect(func() -> void:
			var effect = reference.get_ref()
			if is_instance_valid(effect): effect.queue_free())


func show_layer(layer: int) -> void:
	if visible_layer != layer:
		_stop_until_usec = 0
		_slow_until_usec = 0
		_apply_time_scale()
	visible_layer = layer
	for node in get_children():
		if node is CanvasItem:
			var source := int(node.get_meta("effect_layer",-1))
			node.visible = source < 0 or source == layer
	for reference in _attached_effects.duplicate():
		var effect = reference.get_ref()
		if not is_instance_valid(effect):
			_attached_effects.erase(reference)
		else:
			var source := int(effect.get_meta("effect_layer",-1))
			effect.visible = source < 0 or source == layer


## Freezes gameplay for [param ticks] frames of real time (60 Hz).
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
	var stopped := _stop_until_usec > now
	if stopped != _stopped:
		_stopped = stopped
		hit_stop_changed.emit(stopped)
	if stopped:
		# A zero physics timestep corrupts AnimatableBody2D platform velocity.
		Engine.time_scale = 1.0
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
	if _stopped:
		_stopped = false
		hit_stop_changed.emit(false)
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


## Where a Gun shell hits Elias (design/quick-specs/elias-shot-reaction-2026-10-28.md
## section 8): the manifest strips [param effects] shot_impact_smoke (lit) and
## shot_impact (unshaded) at the contact, sprayed toward [param back] (the way
## the shell came from; flipped, never rotated), sparks thrown back and up, a
## few casing chips and an amber flash.
func shot_burst(at: Vector2, back: Vector2, effects: Dictionary, strength: float = 1.0) -> void:
	var side := -1.0 if back.x < 0.0 else 1.0
	for key: String in ["shot_impact_smoke", "shot_impact"]:
		if effects.has(key):
			var strip := StripFx.new()
			strip.setup(effects[key], key == "shot_impact", side < 0.0)
			strip.global_position = at
			add_child(strip)
	sparks(at, Vector2(side, -0.5), strength)
	debris(at, Vector2(side, -0.3), 0.5 * strength)
	flash_light(at, SPARK_HOT, 0.5 * strength, 0.1)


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


## Grey-white steam puffed out of a vent along [param direction]: lit by the
## scene (not emissive), it swells and thins out (quick spec
## hound-interaction-pass-2026-10-28 G8).
func steam(at: Vector2, direction: Vector2, strength: float = 1.0) -> void:
	_burst(at, int(10 * strength) + 4, 0.45, func(p: CPUParticles2D) -> void:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(2, 4)
		p.direction = direction.normalized() if direction != Vector2.ZERO else Vector2.UP
		p.spread = 25.0
		p.initial_velocity_min = 40.0 * strength
		p.initial_velocity_max = 110.0 * strength
		p.gravity = Vector2(0, -60)
		p.damping_min = 60.0
		p.damping_max = 120.0
		p.scale_amount_min = 2.0
		p.scale_amount_max = 3.0
		var swell := Curve.new()
		swell.add_point(Vector2(0.0, 0.6))
		swell.add_point(Vector2(1.0, 1.6))
		p.scale_amount_curve = swell
		p.color_ramp = _steam_ramp)


## Amber arcs crawling over a body for [param seconds] (Elias paralysed by an
## Arc hound; quick spec hound-interaction-pass-2026-10-28 G1). The arcs ride
## on [param target]; [param size] is its body box around its origin. A new
## crackle on the same body replaces the old one.
func crackle(target: Node2D, size: Vector2, seconds: float) -> void:
	var old := target.get_node_or_null("Crackle")
	if old:
		old.free()
	var arcs := Crackle.new()
	arcs.name = "Crackle"
	arcs.size = size
	arcs.seconds = seconds
	target.add_child(arcs)
	_effect_added(arcs)
	_attached_effects.append(weakref(arcs))


## Two or three short jagged arcs between points on a body box, redrawn
## every third physics tick (ArcBolt: white-hot core, amber glow).
class Crackle extends Node2D:
	var size := Vector2(32, 108)
	var seconds := 0.6
	var age := 0.0
	var arcs: Array[PackedVector2Array] = []
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		z_index = 2
		_rng.seed = int(absf(global_position.x)) + 3
		var unshaded := CanvasItemMaterial.new()
		unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = unshaded
		_strike()

	func _physics_process(delta: float) -> void:
		age += delta
		if age >= seconds:
			queue_free()
			return
		if Engine.get_physics_frames() % 3 == 0:
			_strike()
		queue_redraw()

	func _strike() -> void:
		arcs.clear()
		var half := size / 2.0
		for i in _rng.randi_range(2, 3):
			var from := Vector2(_rng.randf_range(-half.x, half.x), _rng.randf_range(-half.y, half.y * 0.6))
			var to := from + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf_range(10.0, 22.0)
			arcs.append_array(ArcBolt.strike(from, to, _rng, 0.3))

	func _draw() -> void:
		ArcBolt.draw(self, arcs, _rng.randf_range(0.7, 1.0))


## A manifest effect strip (frames left to right, SpriteManifest.effects
## entry) played once on physics ticks, so a hit-stop holds it. It starts on
## its second frame: the first is a 1-tick spark that the hit-stop would
## otherwise hold in place of the full star.
class StripFx extends Sprite2D:
	var frame_ticks := PackedInt32Array()
	var frame_size := Vector2.ZERO
	var _tick := 0

	func setup(effect: Dictionary, unshaded: bool, flipped: bool, skip_first_frame: bool = true) -> void:
		texture = load(effect.texture)
		frame_ticks = effect.frame_ticks
		frame_size = effect.frame_size
		centered = false
		region_enabled = true
		offset = -effect.pivot
		if flipped:
			scale.x = -1.0
		if unshaded:
			var unlit := CanvasItemMaterial.new()
			unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			material = unlit
		var first := 1 if skip_first_frame and frame_ticks.size() > 1 else 0
		_tick = frame_ticks[0] if first == 1 else 0
		_show(first)

	func _physics_process(_delta: float) -> void:
		_tick += 1
		var elapsed := 0
		for i in frame_ticks.size():
			if _tick < elapsed + frame_ticks[i]:
				_show(i)
				return
			elapsed += frame_ticks[i]
		queue_free()

	func _show(index: int) -> void:
		region_rect = Rect2(Vector2(index * frame_size.x, 0), frame_size)

	## Frame index on screen (tests).
	func frame_index() -> int:
		return int(region_rect.position.x / maxf(frame_size.x, 1.0))
