class_name EliasVisual
extends ClipPlayer
## Elias's sprite. Reads EchoPlayer's gameplay state once per physics tick and
## picks the manifest clip; gameplay never waits on animation.
##
## Mapping (player state -> clip):
## idle -> idle / idle_armed (after a strike, stow after armed_idle_max_ticks)
## running -> run_start -> run, turn on reversal, run_stop when stopping
## rising/falling -> jump_takeoff -> jump_rise -> jump_apex -> jump_fall
##   (jump_fall_long past fall_long_after_body_heights), air_slash for air strikes
## landing -> jump_land, or heavy_land past heavy_land_drop_body_heights
## attack_N -> attack_N, dodge -> slide, push -> push, hurt -> hurt,
## pinned -> pinned (hurt held on its impact frame without that clip),
## pin_break / deflect / knockdown / shot_hit / shot_hit_air / shocked -> the
## same clip, restarted by each new reaction (the next shell of a volley) and
## started at the player's reaction_from_tick (an air shell hit landing in
## shot_hit), dead -> death. A knockback slide with no input after a hurt is
## not a run: the hurt plays out, then idle (hound-interaction-pass G5).
## plunge_start / plunge_fall / plunge_land / pulse -> the same clip; a plunge
## that bounces off a head goes to jump_rise (plunge-and-pulse P1, P2).

## Manifest of the sprite set to show.
@export_file("*.json") var manifest_path := "res://assets/characters/elias/manifest.json"
## Idle height in canvas px. 0 shows the art at 1 canvas px per art px
## (texel-1 world); a positive value scales the art to that height (the
## v0.28 opening's 48 px body).
@export var visual_height := 0.0
## Texel-1 transition timings; the opening retains its original visual cadence.
@export var run_stop_from_tick := 0
@export var turn_from_tick := 3
@export var moving_land_from_tick := 2
@export var light_land_ticks := 3
@export var heavy_land_run_from_tick := 7
@export var apex_enter_vy := -100.0
@export var fall_enter_vy := 100.0

const LOCOMOTION: Array[StringName] = [&"idle", &"idle_armed", &"run", &"run_start", &"run_stop", &"stow", &"jump_land", &"heavy_land"]
const AIRBORNE: Array[StringName] = [&"jump_takeoff", &"jump_rise", &"jump_apex", &"jump_fall", &"jump_fall_long", &"double_jump", &"double_jump_rise", &"double_jump_apex", &"air_slash"]

var player: EchoPlayer
var _state: StringName = &""
var _step := 0
var _armed_ticks := -1
var _opening_turn_to := 0
var _light_land_left := 0
var _was_floor := true
var _reaction_count := 0
var _double_jump_cloud_pending := false
## Memory's polished floor shows a faint reflection (kit readme).
var _reflection: Sprite2D


func _ready() -> void:
	var loaded := SpriteManifest.load_from(manifest_path)
	if loaded == null:
		return
	if visual_height > 0.0 and loaded.art_height > 0.0:
		art_scale = visual_height / loaded.art_height
	# Elias's three emissive strips (art bible section 4, cyan collision rule).
	emissive_hue = Vector2(0.47, 0.56)
	emissive_min_saturation = 0.45
	emissive_min_value = 0.85
	setup(loaded, &"idle")
	clip_finished.connect(_on_clip_finished)
	_reflection = Sprite2D.new()
	_reflection.name = "Reflection"
	_reflection.centered = false
	_reflection.region_enabled = true
	_reflection.scale = Vector2(1, -1)
	_reflection.z_index = -1
	var mirror := ShaderMaterial.new()
	mirror.shader = preload("res://core/shaders/canvas_char_floor_reflection.gdshader")
	_reflection.material = mirror
	_reflection.visible = false
	add_child(_reflection)
	if visual_height <= 0.0:
		var glow := PointLight2D.new()
		glow.name = "StripGlow"
		glow.texture = preload("res://core/feel/light_radial.tres")
		glow.color = Color("3fe0f5")
		glow.energy = 0.3
		glow.texture_scale = 0.32
		glow.position = Vector2(0, -loaded.art_height * 0.62)
		add_child(glow)


## Called by the player once its body exists: puts the art pivot on the floor
## line under the collision box and forwards animation events.
func attach(owner_player: EchoPlayer) -> void:
	player = owner_player
	position = Vector2(0, player.body_size.y / 2.0)
	if not event_fired.is_connected(_forward_event):
		event_fired.connect(_forward_event)


func _forward_event(event: Dictionary) -> void:
	if event.type == &"vfx_replaced" and event.clip == &"double_jump":
		_double_jump_cloud_pending = true
		return
	if player:
		player.animation_event.emit(event)


func body_height_px() -> float:
	return manifest.art_height * art_scale if manifest else 48.0


## One tick: choose the clip for the player's state, then advance it.
func sync_from(p: EchoPlayer) -> void:
	if manifest == null:
		return
	_light_land_left = maxi(0, _light_land_left - 1)
	var state := p.action_state()
	var entering := state != _state or (p.combo_step != _step and p.combo_step > 0)
	# The tick a plunge bounces off a head he still touches it: already airborne.
	var on_floor := p.is_on_floor() and not p.just_bounced
	match state:
		&"dead":
			play(&"death")
		&"pinned":
			if entering:
				if manifest.has_clip(&"pinned"):
					play(&"pinned", true)
				else:
					play_at(&"hurt", 3)
					finished = true
		&"pin_break", &"deflect", &"knockdown", &"shot_hit", &"shot_hit_air", &"shocked":
			if entering or p.reaction_count != _reaction_count:
				if p.reaction_from_tick > 0:
					play_at(state, p.reaction_from_tick)
				else:
					play(state, true)
		&"hurt":
			if entering: play(&"hurt", true)
		&"dodge":
			if entering: play(&"slide", true)
		&"push":
			if entering: play(&"push", true)
		&"plunge_start", &"plunge_fall", &"plunge_land", &"pulse":
			if entering: play(state, true)
		&"attack_1", &"attack_2", &"attack_3":
			if entering:
				if p.motion_from_manifest and not p.air_strike and on_floor:
					# The player advances before this sync. Start on that authored
					# tick so the first hit and the five-tick c6 tail stay aligned.
					play_at(state, floori(p.attack_time * manifest.tick_rate + 0.001))
				else:
					play(state if on_floor or not manifest.has_clip(&"air_slash") else &"air_slash", true)
				_armed_ticks = 0
		&"rising", &"falling":
			_airborne(p, state)
		_:
			_grounded(p, state)
	if p.motion_from_manifest or _opening_turn_to == 0:
		facing = p.facing
	_state = state
	_step = p.combo_step
	_reaction_count = p.reaction_count
	_was_floor = on_floor
	# Only the run loop follows speed in the slice; run_start has a fixed beat.
	var follow_speed := clip_name == &"run" or (not p.motion_from_manifest and clip_name == &"run_start")
	rate = clampf(absf(p.velocity.x) / maxf(p.speed, 1.0), 0.35, 1.0) if follow_speed else 1.0
	if clip_name == &"idle_armed" and _armed_ticks >= 0:
		_armed_ticks += 1
		if _armed_ticks >= int(manifest.physics_reference.get("armed_idle_max_ticks", 90)):
			_armed_ticks = -1
			play(&"stow", true)
	step()
	# D2 begins at tick 2. Sample its feet now, after movement, then let the
	# world own the cloud so it stays behind as Elias continues his jump.
	if _double_jump_cloud_pending:
		if clip_name != &"double_jump":
			_double_jump_cloud_pending = false
		elif tick == 2:
			_double_jump_cloud_pending = false
			if player:
				player.animation_event.emit({"type": &"vfx_replaced", "clip": &"double_jump"})
	_update_reflection(p)


func _update_reflection(p: EchoPlayer) -> void:
	if _reflection == null:
		return
	_reflection.visible = p.current_layer == 1 and p.is_on_floor() and p.health > 0
	if not _reflection.visible:
		return
	var data := current()
	_reflection.texture = _body.texture
	_reflection.region_rect = _body.region_rect
	_reflection.offset = _body.offset
	var mirror := _reflection.material as ShaderMaterial
	mirror.set_shader_parameter("frame_height", data.frame_size.y)
	mirror.set_shader_parameter("pivot_y", data.pivot.y)


func _airborne(p: EchoPlayer, state: StringName) -> void:
	_opening_turn_to = 0
	if p.just_bounced:
		play(&"jump_rise", true)
		return
	if p.just_double_jumped and manifest.has_clip(&"double_jump"):
		play(&"double_jump", true)
		return
	if clip_name == &"air_slash" and not finished:
		return
	if clip_name == &"double_jump" and not finished:
		return
	if _was_floor or not AIRBORNE.has(clip_name):
		play(&"jump_takeoff" if state == &"rising" else &"jump_fall", true)
		return
	if p.velocity.y < fall_enter_vy:
		if p.velocity.y >= apex_enter_vy and clip_name in [&"jump_takeoff", &"jump_rise"]:
			play(&"jump_apex", true)
		elif p.velocity.y >= apex_enter_vy and clip_name == &"double_jump_rise":
			play(&"double_jump_apex", true)
		return
	var fall_long := float(manifest.physics_reference.get("fall_long_after_body_heights", 1.5)) * body_height_px()
	if p.position.y - p.air_apex_y > fall_long and manifest.has_clip(&"jump_fall_long"):
		play(&"jump_fall_long")
	elif clip_name not in [&"jump_fall", &"jump_fall_long"]:
		play(&"jump_fall", true)


func _grounded(p: EchoPlayer, state: StringName) -> void:
	var moving := state == &"running" and not _sliding_back(p)
	if p.motion_from_manifest:
		moving = p.move_input != 0.0 and not p.is_on_wall()
	if not _was_floor:
		var drop := p.position.y - p.air_apex_y
		var heavy := float(manifest.physics_reference.get("heavy_land_drop_body_heights", 3)) * body_height_px()
		if drop >= heavy:
			play(&"heavy_land", true)
		elif moving:
			if p.motion_from_manifest:
				play_at(&"jump_land", moving_land_from_tick)
				_light_land_left = light_land_ticks
			else:
				play(&"run", true)
		else:
			play(&"jump_land", true)
		return
	if moving:
		if p.motion_from_manifest:
			if clip_name in [&"run", &"run_start", &"turn"] and facing != p.facing and manifest.has_clip(&"turn"):
				play_at(&"turn", turn_from_tick)
				return
			if clip_name == &"turn" and not finished:
				return
			if clip_name == &"jump_land" and _light_land_left > 0:
				return
			# sync selects before step(): hand off instead of displaying tick 7.
			if clip_name == &"heavy_land" and tick + 1 < heavy_land_run_from_tick:
				return
		elif _opening_turn_to != 0:
			return
		if not p.motion_from_manifest and clip_name in [&"run", &"run_start"] and facing != p.facing and manifest.has_clip(&"turn"):
			_opening_turn_to = p.facing
			play(&"turn", true)
		elif not p.motion_from_manifest and clip_name == &"heavy_land" and not _cancellable():
			pass
		elif clip_name not in [&"run", &"run_start"]:
			play(&"run_start" if clip_name in [&"idle", &"idle_armed", &"stow", &"run_stop"] else &"run", true)
		return
	# Standing still: let a stop/landing/stow or an action's recovery finish.
	_opening_turn_to = 0
	if clip_name in [&"run", &"run_start", &"turn"]:
		if p.motion_from_manifest:
			play_at(&"run_stop", run_stop_from_tick)
		else:
			play(&"run_stop", true)
	elif clip_name in [&"attack_1", &"attack_2", &"attack_3", &"air_slash"] and finished:
		play(&"idle_armed", true)
	elif finished or AIRBORNE.has(clip_name):
		play(&"idle")


## Sliding backwards (knockback) with no movement input: reads as standing.
func _sliding_back(p: EchoPlayer) -> bool:
	return p.move_input == 0.0 and signf(p.velocity.x) == -p.facing


func _cancellable() -> bool:
	var cancel_from: int = current().get("cancel_from", -1)
	return cancel_from >= 0 and tick >= cancel_from


func _on_clip_finished(finished_clip: StringName) -> void:
	# Only the v0.28 opening keeps its authored end-of-turn flip.
	if finished_clip == &"turn" and _opening_turn_to != 0:
		facing = _opening_turn_to
		_opening_turn_to = 0
	elif finished_clip in [&"attack_1", &"attack_2", &"attack_3"]:
		_armed_ticks = 0
	elif finished_clip == &"stow":
		_armed_ticks = -1
