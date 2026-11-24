class_name ClipPlayer
extends Node2D
## Plays one character's manifest clips on fixed 60 Hz ticks.
##
## The node origin is the character pivot (body centre line on the ground).
## Owners call [method step] once per physics tick, after deciding which clip
## should play, so animation stays in lockstep with gameplay timers.
## Children: back VFX, body, emissive copy of the body, front VFX.

## Fired when a manifest event's tick is reached. [param event] is the
## manifest entry (type, tick, ticks, point, ...).
signal event_fired(event: Dictionary)
## Fired when a non-looping clip reaches its end (before "next" starts).
signal clip_finished(clip_name: StringName)

const FLASH_SHADER := preload("res://core/shaders/canvas_char_flash.gdshader")
const EMISSIVE_SHADER := preload("res://core/shaders/canvas_char_emissive_key.gdshader")

var manifest: SpriteManifest
## Facing in world space: +1 right, -1 left.
var facing := 1:
	set(value):
		facing = 1 if value >= 0 else -1
		_apply_flip()
## Canvas pixels per art pixel. 1.0 on the texel-1 world canvas.
var art_scale := 1.0:
	set(value):
		art_scale = value
		_apply_flip()
var clip_name: StringName = &""
## Ticks elapsed in the current clip (0 on the first displayed tick).
var tick := 0
var finished := false
## White flash amount 0..1, decays by flash_decay per tick.
var flash := 0.0
var flash_decay := 0.25
## Emissive colour key: Elias keys his cyan strips, enemies key amber.
var emissive_hue := Vector2(0.47, 0.56)
var emissive_min_saturation := 0.45
var emissive_min_value := 0.55
var emissive_gain := 1.0

var _body: Sprite2D
var _glow: Sprite2D
var _back: Sprite2D
var _front: Sprite2D
var _textures: Dictionary = {}
# VFX overlays run on their own clock: a slash trail keeps fading after the
# clip that spawned it hands over to the next one (manifest "tail_frames").
var _vfx: Dictionary = {}
var _vfx_tick := 0
var _vfx_loop := false
var _play_serial := 0
# A clip started outside step() shows its tick 0 on the next step instead of
# skipping it (one-tick in-betweens at the start of a clip must be seen).
var _fresh := false
var _in_step := false
var _rate_acc := 0.0
## Clips whose manifest VFX strip is not drawn; starting one fires a
## {"type": "vfx_replaced", "clip": name} event so the world can stand in a
## physical effect (lead 2026-10-27: the ring/wave strips read as AI).
@export var replaced_vfx: PackedStringArray = []
## Ticks of animation per physics tick (1 = authored speed). Visual only.
var rate := 1.0


func _init() -> void:
	_back = _make_sprite("Back")
	_body = _make_sprite("Body")
	_glow = _make_sprite("Emissive")
	_front = _make_sprite("Front")
	var flash_material := ShaderMaterial.new()
	flash_material.shader = FLASH_SHADER
	_body.material = flash_material
	var glow_material := ShaderMaterial.new()
	glow_material.shader = EMISSIVE_SHADER
	_glow.material = glow_material


func _make_sprite(sprite_name: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = sprite_name
	sprite.centered = false
	sprite.region_enabled = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	return sprite


## Binds the manifest and starts [param first_clip].
func setup(source: SpriteManifest, first_clip: StringName) -> void:
	manifest = source
	_apply_flip()
	play(first_clip, true)


## Switches to [param next_clip]. Re-requesting the current clip (playing or
## held on its last frame) does nothing unless [param restart] is set.
func play(next_clip: StringName, restart: bool = false) -> void:
	if manifest == null or not manifest.has_clip(next_clip):
		return
	if next_clip == clip_name and not restart:
		return
	clip_name = next_clip
	tick = 0
	finished = false
	_play_serial += 1
	_fresh = not _in_step
	_start_vfx(current(), 0)
	_fire_events_at(0)
	_render()


## Starts [param next_clip] at a given tick without replaying earlier events.
func play_at(next_clip: StringName, at_tick: int) -> void:
	if manifest == null or not manifest.has_clip(next_clip):
		return
	clip_name = next_clip
	finished = false
	_play_serial += 1
	_fresh = not _in_step
	tick = clampi(at_tick, 0, current().ticks - 1)
	_start_vfx(current(), tick)
	_render()


func _start_vfx(data: Dictionary, at_tick: int) -> void:
	if data.vfx.is_empty():
		return
	if replaced_vfx.has(str(clip_name)):
		if at_tick == 0:
			event_fired.emit({"type": &"vfx_replaced", "clip": clip_name})
		return
	_vfx = data.vfx
	_vfx_tick = at_tick
	_vfx_loop = data.loop


func current() -> Dictionary:
	return manifest.clip(clip_name) if manifest else {}


func is_playing(names: Array) -> bool:
	return names.has(clip_name)


## Advances one tick. Non-looping clips continue into "next" or hold.
func step() -> void:
	if manifest == null or clip_name == &"":
		return
	flash = maxf(0.0, flash - flash_decay)
	if _fresh:
		_fresh = false
		_render()
		return
	_in_step = true
	# Playback rate below 1 holds frames longer (a slow walk on the run cycle).
	_rate_acc += rate
	var ticks := floori(_rate_acc)
	_rate_acc -= ticks
	for i in ticks:
		_advance()
	if ticks == 0:
		_render()
	_in_step = false


func _advance() -> void:
	_vfx_tick += 1
	var data := current()
	if finished:
		_render()
		return
	tick += 1
	if tick >= data.ticks:
		# Events placed on the closing tick (explode/despawn) fire at the end.
		_fire_events_at(tick)
		if data.loop:
			tick = 0
			_fire_events_at(0)
		else:
			var serial := _play_serial
			clip_finished.emit(clip_name)
			# A listener may have started another clip.
			if serial != _play_serial:
				return
			if data.next != &"" and manifest.has_clip(data.next):
				play(data.next, true)
				return
			tick = data.ticks - 1
			finished = true
	else:
		_fire_events_at(tick)
	if _vfx_loop and data.vfx == _vfx:
		_vfx_tick = tick
	_render()


func _fire_events_at(at_tick: int) -> void:
	for event: Dictionary in current().get("events", []):
		if event.tick == at_tick:
			event_fired.emit(event)


## True while a duration event of [param type] covers the current tick.
func event_active(type: StringName) -> bool:
	return manifest != null and manifest.event_active(clip_name, type, tick)


## Current root-motion speed in canvas px/s along [member facing].
func root_velocity() -> float:
	if manifest == null:
		return 0.0
	return manifest.root_speed(clip_name, tick) * art_scale * facing


## Ticks still to play in a non-looping clip.
func remaining_ticks() -> int:
	return maxi(0, current().get("ticks", 0) - 1 - tick)


## Converts an art-space point (from the pivot, +x forward, +y down) to the
## owner's local space, applying facing and scale.
func art_point(point: Vector2) -> Vector2:
	return position + Vector2(point.x * facing, point.y) * art_scale


func flash_white(amount: float = 1.0) -> void:
	flash = maxf(flash, amount)


func _apply_flip() -> void:
	var art_facing := manifest.art_facing if manifest else 1
	scale = Vector2(art_scale * facing * art_facing, art_scale)


func _texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	return _textures[path]


func _render() -> void:
	var data := current()
	if data.is_empty():
		return
	var frame_index := manifest.frame_at(clip_name, tick)
	var size: Vector2 = data.frame_size
	var pivot: Vector2 = data.pivot
	for sprite in [_body, _glow]:
		sprite.texture = _texture(data.texture)
		sprite.region_rect = Rect2(Vector2(frame_index * size.x, 0), size)
		sprite.offset = -pivot
	(_body.material as ShaderMaterial).set_shader_parameter("flash", flash)
	var glow := _glow.material as ShaderMaterial
	glow.set_shader_parameter("hue_range", emissive_hue)
	glow.set_shader_parameter("min_saturation", emissive_min_saturation)
	glow.set_shader_parameter("min_value", emissive_min_value)
	glow.set_shader_parameter("gain", emissive_gain * (1.0 - flash))
	_render_vfx(data)


func _render_vfx(_data: Dictionary) -> void:
	var vfx_frame := -1
	if not _vfx.is_empty():
		var elapsed := 0
		var ticks: PackedInt32Array = _vfx.frame_ticks
		for i in ticks.size():
			if _vfx_tick < elapsed + ticks[i]:
				vfx_frame = i
				break
			elapsed += ticks[i]
		if vfx_frame < 0:
			_vfx = {}
	for pair in [[_back, "back"], [_front, "front"]]:
		var sprite: Sprite2D = pair[0]
		var path: String = _vfx.get(pair[1], "")
		sprite.visible = vfx_frame >= 0 and not path.is_empty()
		if sprite.visible:
			var size: Vector2 = _vfx.frame_size
			sprite.texture = _texture(path)
			sprite.region_rect = Rect2(Vector2(vfx_frame * size.x, 0), size)
			sprite.offset = -_vfx.pivot
