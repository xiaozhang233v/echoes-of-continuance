class_name SpriteManifest
extends RefCounted
## Reads a character export manifest (Elias "final" schema or the enemy
## "echoes-enemy-sprites/2" schema) into one normalised clip table.
##
## Every number the game uses about a character's animation comes from here:
## frame sizes, pivots, per-frame ticks, events, cancel/chain ticks and root
## motion. A re-export (for example Elias 88 px -> 120 px) only replaces the
## files; nothing in code names a pixel size.

## Base folder of the export, e.g. "res://assets/characters/elias".
var base_path := ""
var tick_rate := 60
## Height of the character in art pixels (idle pose).
var art_height := 0.0
## Scale the export was authored for (informational; see velocity_divisor).
var display_scale := 1.0
## Manifest vx / physics speeds divided by this give art px/s. Measured from
## the frames themselves (vx * ticks / tick_rate / dx), because the unit is
## not tied to display_scale: the 120 px export keeps "art px/s x 2" with
## display_scale 1. Falls back to display_scale when no frame moves.
var velocity_divisor := 1.0
## +1 when the strips are drawn facing right, -1 when facing left.
var art_facing := 1
## Clip name -> normalised clip Dictionary (see _normalise_clip).
var clips: Dictionary = {}
## Extra VFX that are not tied to a clip (enemy explosions), name -> Dictionary.
var effects: Dictionary = {}
## Projectiles (Elias pulse bolt), name -> Dictionary.
var projectiles: Dictionary = {}
## The manifest's physics_reference block, unchanged. Units as in the file.
var physics_reference: Dictionary = {}
var raw: Dictionary = {}


## Parses the manifest at [param path] (res:// path of manifest.json).
## Returns null and pushes an error when the file is missing or malformed.
static func load_from(path: String) -> SpriteManifest:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("SpriteManifest: cannot read %s" % path)
		return null
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("SpriteManifest: %s is not a JSON object" % path)
		return null
	return from_dictionary(data, path.get_base_dir())


## Builds a manifest from already-parsed JSON. [param base] resolves the
## relative strip paths. Separate from load_from so tests need no file I/O.
static func from_dictionary(data: Dictionary, base: String) -> SpriteManifest:
	var manifest := SpriteManifest.new()
	manifest.raw = data
	manifest.base_path = base
	manifest.tick_rate = int(data.get("tick_rate", 60))
	manifest.art_height = float(data.get("art_height_px", 0))
	manifest.display_scale = maxf(float(data.get("display_scale", 1)), 0.001)
	manifest.art_facing = -1 if str(data.get("facing", "right")).begins_with("left") else 1
	manifest.physics_reference = data.get("physics_reference", {})
	var default_size := _vector(data.get("frame_size", data.get("character_canvas", {}).get("size", [0, 0])))
	var default_pivot := _vector(data.get("pivot", data.get("character_canvas", {}).get("pivot", [0, 0])))
	for clip_name: String in data.get("clips", {}):
		manifest.clips[clip_name] = _normalise_clip(clip_name, data.clips[clip_name], default_size, default_pivot, base)
	manifest.velocity_divisor = manifest._measure_velocity_divisor()
	var effect_table: Dictionary = data.get("vfx", {})
	for effect_name: String in effect_table:
		var effect: Dictionary = effect_table[effect_name]
		manifest.effects[effect_name] = {
			"texture": base.path_join(effect.get("strip", "")),
			"frame_size": _vector(effect.get("frame_size", [0, 0])),
			"pivot": _vector(effect.get("pivot", [0, 0])),
			"frame_ticks": PackedInt32Array(effect.get("frame_ticks", [])),
			"loop": bool(effect.get("loop", false)),
		}
	var projectile_table: Dictionary = data.get("projectiles", {})
	for projectile_name: String in projectile_table:
		var projectile: Dictionary = projectile_table[projectile_name]
		manifest.projectiles[projectile_name] = {
			"texture": base.path_join(projectile.get("sheet", "")),
			"frame_size": _vector(projectile.get("frame_size", [0, 0])),
			"pivot": _vector(projectile.get("pivot", [0, 0])),
			"speed": manifest.velocity(float(projectile.get("speed", 0))),
			"lifetime_ticks": int(projectile.get("lifetime_ticks", 0)),
		}
	return manifest


static func _vector(value: Variant) -> Vector2:
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2.ZERO


static func _normalise_clip(clip_name: String, clip: Dictionary, default_size: Vector2, default_pivot: Vector2, base: String) -> Dictionary:
	var frames: Array[Dictionary] = []
	var start := 0
	for source: Dictionary in clip.get("frames", []):
		var ticks := maxi(1, int(source.get("ticks", 1)))
		var vx: Variant = source.get("vx", [0.0, 0.0])
		if not vx is Array: vx = [vx, vx]
		frames.append({
			"start": start,
			"ticks": ticks,
			"phase": StringName(source.get("phase", "")),
			"vx0": float(vx[0]),
			"vx1": float(vx[1]) if vx.size() > 1 else float(vx[0]),
			"dx": float(source.get("dx", 0.0)),
			"drawing": str(source.get("drawing", "")),
		})
		start += ticks
	var events: Array[Dictionary] = []
	for event: Dictionary in clip.get("events", []):
		var copy := event.duplicate()
		copy.type = StringName(event.get("type", ""))
		copy.tick = int(event.get("tick", 0))
		events.append(copy)
	var vfx := {}
	if clip.has("vfx"):
		var source_vfx: Dictionary = clip.vfx
		vfx = {
			"frame_size": _vector(source_vfx.get("frame_size", [0, 0])),
			"pivot": _vector(source_vfx.get("pivot", [0, 0])),
			"frame_ticks": PackedInt32Array(source_vfx.get("frame_ticks", [])),
			"back": base.path_join(source_vfx.back) if source_vfx.has("back") else "",
			"front": base.path_join(source_vfx.front) if source_vfx.has("front") else "",
		}
	return {
		"name": StringName(clip_name),
		"texture": base.path_join(clip.get("sheet", clip.get("strip", ""))),
		"frame_size": _vector(clip.frame_size) if clip.has("frame_size") else default_size,
		"pivot": _vector(clip.pivot) if clip.has("pivot") else default_pivot,
		"frames": frames,
		# The frame list is the truth; the stated total is only a cross-check.
		"ticks": maxi(start, 1),
		"stated_ticks": int(clip.get("ticks", start)),
		"loop": bool(clip.get("loop", false)),
		"next": StringName(clip.get("next", "")) if clip.get("next") != null else &"",
		"hold_last": bool(clip.get("hold_last", false)),
		"events": events,
		"vfx": vfx,
		"cancel_from": int(clip.cancel_from) if clip.get("cancel_from") != null else -1,
		"chain_from": int(clip.chain_from) if clip.get("chain_from") != null else -1,
		"chain_input_from": int(clip.chain_input_from) if clip.get("chain_input_from") != null else -1,
	}


func _measure_velocity_divisor() -> float:
	var estimates: Array[float] = []
	for clip_name: StringName in clips:
		for frame: Dictionary in clips[clip_name].frames:
			var vx: float = (frame.vx0 + frame.vx1) / 2.0
			if absf(frame.dx) > 0.5 and absf(vx) > 1.0:
				estimates.append(vx * frame.ticks / tick_rate / frame.dx)
	if estimates.is_empty():
		return display_scale
	estimates.sort()
	return maxf(snappedf(estimates[int(estimates.size() / 2.0)], 0.25), 0.25)


## Converts a manifest speed or acceleration (vx unit) to art px per second.
func velocity(value: float) -> float:
	return value / velocity_divisor


func has_clip(clip_name: StringName) -> bool:
	return clips.has(clip_name)


func clip(clip_name: StringName) -> Dictionary:
	return clips.get(clip_name, {})


## Index into clip.frames for [param tick] (0-based, clamped to the clip).
func frame_at(clip_name: StringName, tick: int) -> int:
	var frames: Array = clip(clip_name).get("frames", [])
	for i in range(frames.size() - 1, -1, -1):
		if tick >= frames[i].start:
			return i
	return 0


## Root-motion speed at [param tick] in art px/s, signed along the art's facing
## (positive = forward). Interpolates the frame's start/end vx.
func root_speed(clip_name: StringName, tick: int) -> float:
	var frames: Array = clip(clip_name).get("frames", [])
	if frames.is_empty():
		return 0.0
	var frame: Dictionary = frames[frame_at(clip_name, tick)]
	# Sample the middle of the tick: a 1-tick frame averages its start/end vx.
	var t := clampf((float(tick - frame.start) + 0.5) / frame.ticks, 0.0, 1.0)
	return velocity(lerpf(frame.vx0, frame.vx1, t))


## All events of [param type] in a clip, in file order.
func events_of(clip_name: StringName, type: StringName) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for event: Dictionary in clip(clip_name).get("events", []):
		if event.type == type:
			found.append(event)
	return found


## First event of [param type] or an empty Dictionary.
func first_event(clip_name: StringName, type: StringName) -> Dictionary:
	var found := events_of(clip_name, type)
	return found[0] if not found.is_empty() else {}


## True while an event with a duration ("ticks") covers [param tick].
## An event without a duration covers only its own tick.
func event_active(clip_name: StringName, type: StringName, tick: int) -> bool:
	for event in events_of(clip_name, type):
		var length := int(event.get("ticks", 1))
		if tick >= event.tick and tick < event.tick + length:
			return true
	return false


## Seconds for [param ticks] at the manifest's clock.
func seconds(ticks: int) -> float:
	return float(ticks) / float(tick_rate)


## Clip names whose frame totals disagree with their stated "ticks".
## An observation for tests; the frame list is what plays.
func tick_mismatches() -> Array[StringName]:
	var found: Array[StringName] = []
	for clip_name: StringName in clips:
		if clips[clip_name].ticks != clips[clip_name].stated_ticks:
			found.append(clip_name)
	return found
