class_name EchoPlayer
extends CharacterBody2D
## Elias. Controls and combat rules are unchanged from v0.28; every timing and
## size is an exported value. Scenes on the texel-1 world canvas set
## [member motion_from_manifest] so speeds, jump, attack windows, dodge
## invulnerability and the collision box come from Elias's sprite manifest
## (and follow a re-export automatically). The opening keeps its v0.28 values.
signal health_changed(value: int)
signal died
## A strike started (combo step 1..3); for camera/feel hooks.
signal strike_started(step: int)
## Landed after a fall of [param drop] px (apex to floor).
signal landed(drop: float)
## Forwarded manifest animation event (footstep, camera_shake, land_impact...).
signal animation_event(event: Dictionary)
## The plunge struck at [param feet] (the floor or an enemy's head): the world
## resolves its hit box on this tick (quick spec plunge-and-pulse P1).
signal plunge_struck(feet: Vector2)
## The pulse fires its bolt from [param muzzle] (world space, P2).
signal pulse_fired(muzzle: Vector2)
## The pulse was pressed with no charge left (the HUD blinks, P2).
signal pulse_refused
@export var speed := 250.0
## Ground braking on release or reversal; the opening keeps its old acceleration.
@export var run_decel := 1900.0
@export var jump_speed := 470.0
@export var gravity := 1350.0
## Gravity near the jump apex (1 disables the hang).
@export var apex_gravity_scale := 1.0
@export var apex_hang_speed := 100.0
@export var apex_compensation_scale := 1.0
@export var coyote_time := 0.10
@export var jump_buffer_time := 0.12
@export var jump_release_factor := 0.45
@export var hurt_duration := 0.18
@export var dodge_speed := 520.0
## Only the slide's authored root motion is scaled; timing and guards stay intact.
@export var dodge_distance_scale := 1.0
@export var dodge_duration := 0.22
@export var dodge_protection := 0.12
## Seconds after a dodge starts before its protection begins.
@export var dodge_protection_delay := 0.0
@export var dodge_cooldown := 0.8
@export var push_duration := 0.32
@export var push_cooldown := 0.9
@export var push_active_from := 0.10
@export var push_active_to := 0.18
## Per strike (index 0..2): when the strike ends if nothing is buffered.
@export var strike_durations := PackedFloat32Array([0.4, 0.4, 0.4])
## Per strike: when a buffered next strike starts.
@export var strike_chain_at := PackedFloat32Array([0.4, 0.4, 0.4])
## Per strike: hit window [from, to).
@export var strike_active_from := PackedFloat32Array([0.09, 0.09, 0.09])
@export var strike_active_to := PackedFloat32Array([0.20, 0.20, 0.20])
## Per strike: earliest time a press is buffered for the next strike.
@export var strike_buffer_from := PackedFloat32Array([0.10, 0.10, 0.10])
## Per strike: earliest time a dodge may cancel it.
@export var strike_dodge_cancel_from := PackedFloat32Array([0.20, 0.20, 0.20])
@export var strike_damage := PackedInt32Array([1, 1, 2])
## Ground speed multiplier while striking (when root motion is off).
@export var attack_move_scale := 0.65
@export var body_size := Vector2(24, 48)
## Derive speeds, timings and body size from the visual's manifest.
@export var motion_from_manifest := false
## Body box as a fraction of the manifest art height (manifest mode).
@export var body_ratio := Vector2(0.27, 0.9)
## Attacks, push and dodge move by the clip's authored root motion.
@export var root_motion := false
## Seconds between damage ticks while pinned.
@export var pin_damage_interval := 1.0
## One extra jump in the air (vertical slice; the opening has none).
@export var double_jump_enabled := false
## Upward speed of the air jump. Manifest mode derives it from
## double_jump_extra_art_px.
@export var double_jump_speed := 0.0
## Body height while sliding, as a fraction of the standing body (0 = keep
## the full body). Lets the slide pass under low hazards like cable bundles.
@export var slide_body_ratio := 0.0
## Speed while a slide is held low under an obstruction it cannot stand up in.
@export var slide_crawl_speed := 140.0
## Turn toward the source of a hit before the knockback (slice feel).
@export var face_attacker_on_hurt := false
## Push-back when a strike bounces off armour (canvas px/s).
@export var blocked_recoil := 150.0
## Contact reactions from the manifest (slice): pin_break, deflect, knockdown.
@export var reactions_enabled := false
## Sideways speed off an enemy's head: nobody stands on one (enemy bodies,
## 2026-10-28).
@export var head_slide_speed := 360.0
## Shot reaction (design/quick-specs/elias-shot-reaction-2026-10-28.md):
## knockback away from a shell in the air (and on the ground when root motion
## is off), canvas px/s, and the upward pop of an air hit.
@export var shot_knockback := 260.0
@export var shot_air_lift := 160.0
## Tick of the ground clip an air shell hit lands into (its stagger frame).
@export var shot_land_tick := 6
## Allow air strikes and plunges (disabled by the slice scene).
@export var air_moves_enabled := true
## Air strike (design/quick-specs/hound-interaction-pass-2026-10-28.md G2):
## a strike started off the floor is one air_slash with that clip's own hit
## window and point (manifest mode); it never chains into the ground combo.
@export var air_strike_damage := 1
## Plunge (design/quick-specs/plunge-and-pulse-moves-2026-10-28.md P1):
## damage of its landing, the landing box (half width, height above the
## feet; canvas px) and the upward speed off a head as a share of the jump.
@export var plunge_damage := 2
@export var plunge_reach := Vector2(72, 48)
@export var plunge_bounce := 0.7
## Pulse (P2): damage per bolt, charges, seconds per charge back, and the
## auto-aim cone below and above the horizontal (degrees).
@export var pulse_damage := 1
@export var pulse_charges := 3
@export var pulse_recharge := 2.5
@export var pulse_aim_down := 45.0
@export var pulse_aim_up := 20.0
var dodge_remaining := 0.0
var dodge_guard_remaining := 0.0
var dodge_guard_delay_remaining := 0.0
var dodge_cooldown_remaining := 0.0
var push_remaining := 0.0
var push_cooldown_remaining := 0.0
var coyote_remaining := 0.0
var jump_buffer_remaining := 0.0
var hurt_remaining := 0.0
var health := 5
var facing := 1
var controls_enabled := true
var invulnerability := 0.0
var animation_time := 0.0
var combo_step := 0
var attack_time := 0.0
var attack_queued := false
var hit_targets: Array[int] = []
var current_layer := 0
var previous_jump := false
var discard_platform_motion := false
var hurt_flash := 0.0
## The enemy holding Elias down, or null. Push (K) breaks the hold.
var pinned_by: Node = null
var pin_damage_timer := 0.0
## Highest point (smallest y) of the current airborne stretch.
var air_apex_y := 0.0
var was_on_floor := true
## Art-space hit point of each strike (from the manifest), +x forward.
var strike_points: Array[Vector2] = [Vector2(48, -6), Vector2(48, -6), Vector2(62, -6)]
var push_point := Vector2(54, -6)
var visual: Node2D
## Scales walking speed (a room can make the first steps weak and slow).
var move_speed_scale := 1.0
var air_jumps_left := 1
## True on the physics tick an air jump started (for the visual).
var just_double_jumped := false
var body_low := false
## Seconds of armour bounce left: no lunge, the push-back decays.
var recoil_remaining := 0.0
## Contact reaction playing (&"pin_break", &"deflect", &"knockdown"): it
## lasts its clip; controls return at the clip's cancel_from.
var reaction: StringName = &""
var reaction_remaining := 0.0
var reaction_lock := 0.0
var reaction_length := 0.0
## Bumped by every react(): the visual restarts the clip on it (the next
## shell of a volley plays shot_hit again).
var reaction_count := 0
## Clip tick the current reaction started at (an air hit landing joins the
## ground clip at its stagger).
var reaction_from_tick := 0
## The part of [member invulnerability] a shell hit gave: it keeps other
## enemies off, not the rest of the volley.
var shot_iframes := 0.0
var body_shape: CollisionShape2D
## Side (-1/1) Elias slides to while he lies on an enemy's head; 0 when not
## on one. On a head he is not grounded: no jump, no air-jump refresh, no slide.
var head_slide := 0
## True when the manifest has an air_slash clip: strikes off the floor are
## air strikes (G2). The current strike is one while [member air_strike].
var air_strikes := false
var air_strike := false
var air_strike_duration := 0.18
var air_active_from := 0.07
var air_active_to := 0.18
var air_point := Vector2(50, -49)
## Movement input of the last physics tick (-1..1): the visual tells a
## knockback slide from running with it.
var move_input := 0.0
## True when the manifest has the plunge clips / the pulse clip (P1, P2).
var plunges := false
var pulses := false
var plunge := Plunge.NONE
## Seconds into the current plunge phase.
var plunge_time := 0.0
## One plunge per airtime: set by a plunge, cleared on the floor.
var plunge_used := false
## True on the tick a plunge bounced off a head (for the visual).
var just_bounced := false
var plunge_start_duration := 8.0 / 60.0
var plunge_fall_speed := 1022.7
var plunge_land_lock := 14.0 / 60.0
## Seconds of the pulse's lock left; the bolt leaves at pulse_fire_at.
var pulse_remaining := 0.0
var pulse_time := 0.0
var pulse_shot := false
var pulse_duration := 14.0 / 60.0
var pulse_fire_at := 9.0 / 60.0
## Art-space muzzle of the bracer (+x forward), bolt speed and lifetime.
var pulse_point := Vector2(66.1, -96)
var pulse_speed := 818.0
var pulse_life := 0.5
## Charges left, and seconds toward the next one coming back.
var pulse_left := 3
var pulse_recharge_time := 0.0
const MAX_HEALTH := 5
## What a Gun shell does on reaching the body (shot_hit).
enum Shot { PASS, BLOCK, HIT }
## Plunge phases (P1): the hang, the straight fall, the landing's lock.
enum Plunge { NONE, START, FALL, LAND }
const SHOT_REACTIONS: Array[StringName] = [&"shot_hit", &"shot_hit_air"]
## v0.28 body; the default for [member body_size].
const BODY_SIZE := Vector2(24, 48)

func _ready() -> void:
	floor_snap_length = 8.0
	floor_constant_speed = true
	collision_layer = 4
	collision_mask = 1
	visual = get_node_or_null("Visual")
	if motion_from_manifest and visual and visual.manifest:
		apply_manifest(visual.manifest)
	pulse_left = pulse_charges
	var shape := CollisionShape2D.new()
	shape.name = "BodyShape"
	var rectangle := RectangleShape2D.new()
	rectangle.size = body_size
	shape.shape = rectangle
	add_child(shape)
	body_shape = shape
	if visual:
		visual.attach(self)
	air_apex_y = position.y

## Reads Elias's manifest: art px -> canvas px at the visual's scale, ticks ->
## seconds. Gameplay rules stay in this script; only their numbers change.
func apply_manifest(manifest: SpriteManifest) -> void:
	var art_scale: float = visual.art_scale
	var tick := 1.0 / manifest.tick_rate
	var physics := manifest.physics_reference
	body_size = (Vector2(manifest.art_height, manifest.art_height) * body_ratio * art_scale).round()
	if physics.has("run_speed"):
		speed = manifest.velocity(float(physics.run_speed)) * art_scale
	if physics.has("fall_gravity_screen_px_s2"):
		gravity = manifest.velocity(float(physics.fall_gravity_screen_px_s2)) * art_scale
	var apex := float(physics.get("jump_apex_art_px", 0.0)) * art_scale
	# The texel-1 half-gravity apex adds height; remove that energy at takeoff.
	var apex_compensation := apex_hang_speed * apex_hang_speed * apex_compensation_scale if apex_gravity_scale < 1.0 else 0.0
	if apex > 0:
		jump_speed = sqrt(2.0 * gravity * apex - apex_compensation)
	var extra := float(physics.get("double_jump_extra_art_px", 0.0)) * art_scale
	if extra > 0:
		double_jump_speed = sqrt(2.0 * gravity * extra - apex_compensation)
	for step in 3:
		var clip_name := StringName("attack_%d" % (step + 1))
		if not manifest.has_clip(clip_name):
			continue
		var clip := manifest.clip(clip_name)
		var hit := manifest.first_event(clip_name, &"hit")
		strike_durations[step] = clip.ticks * tick
		strike_chain_at[step] = (clip.chain_from if clip.chain_from >= 0 else clip.ticks) * tick
		strike_buffer_from[step] = maxi(clip.chain_input_from, 0) * tick
		strike_dodge_cancel_from[step] = (clip.cancel_from if clip.cancel_from >= 0 else clip.ticks) * tick
		if not hit.is_empty():
			strike_active_from[step] = hit.tick * tick
			strike_active_to[step] = (hit.tick + int(hit.get("ticks", 1))) * tick
			var point: Array = hit.get("point", [0, 0])
			strike_points[step] = Vector2(point[0], point[1])
	if manifest.has_clip(&"air_slash"):
		var air := manifest.clip(&"air_slash")
		var air_hit := manifest.first_event(&"air_slash", &"hit")
		air_strikes = true
		air_strike_duration = (air.cancel_from if air.cancel_from >= 0 else air.ticks) * tick
		if not air_hit.is_empty():
			air_active_from = air_hit.tick * tick
			air_active_to = (air_hit.tick + int(air_hit.get("ticks", 1))) * tick
			var point: Array = air_hit.get("point", [0, 0])
			air_point = Vector2(point[0], point[1])
	if manifest.has_clip(&"plunge_start") and manifest.has_clip(&"plunge_fall") and manifest.has_clip(&"plunge_land"):
		var land := manifest.clip(&"plunge_land")
		plunges = true
		plunge_start_duration = manifest.clip(&"plunge_start").ticks * tick
		plunge_land_lock = (land.cancel_from if land.cancel_from >= 0 else land.ticks) * tick
		if physics.has("plunge_fall_speed"):
			plunge_fall_speed = manifest.velocity(float(physics.plunge_fall_speed)) * art_scale
	if manifest.has_clip(&"pulse"):
		var pulse := manifest.clip(&"pulse")
		var fire := manifest.first_event(&"pulse", &"fire")
		pulses = true
		pulse_duration = (pulse.cancel_from if pulse.cancel_from >= 0 else pulse.ticks) * tick
		if not fire.is_empty():
			pulse_fire_at = fire.tick * tick
			var point: Array = fire.get("point", [0, 0])
			pulse_point = Vector2(point[0], point[1])
			var bolt: Dictionary = manifest.projectiles.get(str(fire.get("projectile", "")), {})
			if float(bolt.get("speed", 0.0)) > 0.0:
				pulse_speed = float(bolt.speed) * art_scale
			if int(bolt.get("lifetime_ticks", 0)) > 0:
				pulse_life = int(bolt.lifetime_ticks) * tick
	if manifest.has_clip(&"push"):
		var push := manifest.clip(&"push")
		var hit := manifest.first_event(&"push", &"hit")
		push_duration = (push.cancel_from if push.cancel_from >= 0 else push.ticks) * tick
		if not hit.is_empty():
			push_active_from = hit.tick * tick
			push_active_to = (hit.tick + int(hit.get("ticks", 1))) * tick
			var point: Array = hit.get("point", [0, 0])
			push_point = Vector2(point[0], point[1])
	if manifest.has_clip(&"slide"):
		var slide := manifest.clip(&"slide")
		dodge_duration = (slide.cancel_from if slide.cancel_from >= 0 else slide.ticks) * tick
		var guards := manifest.events_of(&"slide", &"iframes")
		if not guards.is_empty():
			var first: int = guards[0].tick
			var last := 0
			for guard in guards:
				first = mini(first, guard.tick)
				last = maxi(last, guard.tick + int(guard.get("ticks", 1)))
			dodge_protection_delay = first * tick
			dodge_protection = (last - first) * tick
	if manifest.has_clip(&"hurt"):
		var hurt := manifest.clip(&"hurt")
		hurt_duration = (hurt.cancel_from if hurt.cancel_from >= 0 else hurt.ticks) * tick

func _physics_process(delta: float) -> void:
	animation_time += delta
	dodge_cooldown_remaining = maxf(0,dodge_cooldown_remaining - delta)
	push_cooldown_remaining = maxf(0,push_cooldown_remaining - delta)
	push_remaining = maxf(0,push_remaining - delta)
	if dodge_guard_delay_remaining > 0:
		dodge_guard_delay_remaining = maxf(0,dodge_guard_delay_remaining - delta)
	else:
		dodge_guard_remaining = maxf(0,dodge_guard_remaining - delta)
	just_double_jumped = false
	just_bounced = false
	recharge_pulse(delta)
	if dodge_remaining > 0:
		dodge_remaining = maxf(0,dodge_remaining - delta)
		# A slide that ends under a low obstruction keeps creeping until Elias can stand.
		if dodge_remaining == 0 and body_low and not can_stand(): dodge_remaining = delta
		elif dodge_remaining == 0: cancel_dodge()
	if body_low and dodge_remaining == 0 and can_stand(): set_low_body(false)
	invulnerability = maxf(0, invulnerability - delta)
	shot_iframes = maxf(0, shot_iframes - delta)
	recoil_remaining = maxf(0, recoil_remaining - delta)
	reaction_remaining = maxf(0, reaction_remaining - delta)
	reaction_lock = maxf(0, reaction_lock - delta)
	# Exact manifest tick boundaries must not retain a floating-point remainder.
	if is_zero_approx(reaction_remaining): reaction_remaining = 0.0
	if is_zero_approx(reaction_lock): reaction_lock = 0.0
	if reaction_remaining == 0: reaction = &""
	hurt_flash = maxf(0, hurt_flash - delta)
	hurt_remaining = maxf(0, hurt_remaining - delta)
	jump_buffer_remaining = maxf(0, jump_buffer_remaining - delta)
	var jumping := Input.is_action_pressed("jump")
	if health <= 0:
		previous_jump = jumping
		_sync_visual()
		return
	if pinned_by != null:
		advance_pin(delta)
	advance_plunge(delta)
	advance_pulse(delta)
	if is_on_floor() and velocity.y >= 0 and head_slide == 0:
		coyote_remaining = coyote_time
	else:
		coyote_remaining = maxf(0,coyote_remaining - delta)
	var axis := Input.get_axis("move_left", "move_right") if can_act() else 0.0
	move_input = axis
	if pinned_by != null:
		velocity.x = 0
	elif plunge == Plunge.START:
		velocity = Vector2.ZERO
	elif plunge == Plunge.FALL:
		velocity = Vector2(0, plunge_fall_speed)
	elif dodge_remaining > 0:
		velocity.x = facing * (root_speed(&"slide",dodge_duration - dodge_remaining) * dodge_distance_scale if root_motion else dodge_speed)
		if body_low: velocity.x = facing * maxf(absf(velocity.x),slide_crawl_speed)
		coyote_remaining = 0
	elif plunge == Plunge.LAND or pulse_remaining > 0:
		velocity.x = move_toward(velocity.x,0,delta * 900)
	elif reaction_remaining > 0:
		if root_motion and is_on_floor():
			# The timer was advanced above; deflect displacement starts at tick 0.
			var elapsed := reaction_length - reaction_remaining
			if reaction == &"deflect": elapsed = maxf(0.0, elapsed - delta)
			velocity.x = facing * root_speed(reaction, elapsed)
		else:
			velocity.x = move_toward(velocity.x,0,delta * 900)
	elif hurt_remaining > 0:
		velocity.x = move_toward(velocity.x,0,delta * 450)
	elif recoil_remaining > 0:
		velocity.x = move_toward(velocity.x,0,delta * 900)
	elif root_motion and push_remaining > 0 and is_on_floor():
		velocity.x = facing * root_speed(&"push",push_duration - push_remaining)
	elif root_motion and combo_step > 0 and is_on_floor():
		velocity.x = facing * root_speed(&"air_slash" if air_strike else StringName("attack_%d" % combo_step),attack_time)
	else:
		var attack_scale := attack_move_scale if combo_step > 0 and is_on_floor() else 1.0
		var acceleration := run_decel if is_on_floor() and (axis == 0.0 or axis * velocity.x < 0.0) else 1900.0
		velocity.x = move_toward(velocity.x,axis * speed * attack_scale * move_speed_scale,delta * acceleration)
	if axis != 0 and combo_step == 0:
		facing = 1 if axis > 0 else -1
	if can_act() and jumping and not previous_jump:
		jump_buffer_remaining = jump_buffer_time
	if can_act() and jump_buffer_remaining > 0 and coyote_remaining > 0:
		velocity.y = -jump_speed * (1.0 if jumping else jump_release_factor)
		jump_buffer_remaining = 0
		coyote_remaining = 0
	elif double_jump_enabled and can_act() and jumping and not previous_jump and air_jumps_left > 0 and coyote_remaining <= 0 and not is_on_floor():
		velocity.y = -double_jump_speed
		air_jumps_left -= 1
		jump_buffer_remaining = 0
		just_double_jumped = true
	if is_on_floor() and head_slide == 0:
		air_jumps_left = 1
		plunge_used = false
	if previous_jump and not jumping and velocity.y < -jump_speed * jump_release_factor:
		velocity.y = -jump_speed * jump_release_factor
	previous_jump = jumping
	# Past its cancel_from a shot reaction gives way to the player's input;
	# the ground one also ends when he leaves the floor.
	if reaction in SHOT_REACTIONS:
		var acting := axis != 0 or combo_step > 0 or dodge_remaining > 0 or push_remaining > 0 or just_double_jumped
		if (reaction_lock <= 0 and acting) or (reaction == &"shot_hit" and not is_on_floor()):
			end_reaction()
	if not is_on_floor() and plunge != Plunge.START and plunge != Plunge.FALL:
		velocity.y += gravity * delta * (apex_gravity_scale if reaction_remaining <= 0 and absf(velocity.y) < apex_hang_speed else 1.0)
	# A checkpoint teleports to fixed ground; discard only the previous platform's cached motion.
	# Ordinary jumps and Q transitions keep their normal platform inertia.
	var previous_platform_layers := platform_floor_layers
	if discard_platform_motion: platform_floor_layers = 0
	if head_slide != 0: velocity.x = head_slide * head_slide_speed
	move_and_slide()
	platform_floor_layers = previous_platform_layers
	discard_platform_motion = false
	head_slide = EnemyBody.head_side(self)
	# An enemy stops the slide like a wall, but its protection runs on.
	if dodge_remaining > 0 and EnemyBody.ran_into_enemy(self): end_slide_at_body()
	elif dodge_remaining > 0 and is_on_wall() and not body_low: cancel_dodge()
	# The fall ends on the floor or on a head (which counts as a floor here).
	if plunge == Plunge.FALL and is_on_floor(): strike_plunge(head_slide != 0)
	advance_attack(delta)
	if reaction == &"shot_hit_air" and is_on_floor(): land_from_shot()
	track_air()
	_sync_visual()

## Authored forward speed (canvas px/s) of [param clip] at [param elapsed]
## seconds, from the manifest's per-frame vx. Gameplay clock, not the visual's.
func root_speed(clip: StringName, elapsed: float) -> float:
	if not visual or not visual.manifest: return 0.0
	var manifest: SpriteManifest = visual.manifest
	return manifest.root_speed(clip,floori(elapsed * manifest.tick_rate + 0.001)) * visual.art_scale

func _sync_visual() -> void:
	if visual:
		visual.sync_from(self)

## Records the airborne apex and reports landings with their drop height.
func track_air() -> void:
	var on_floor := is_on_floor()
	if not on_floor:
		if was_on_floor: air_apex_y = position.y
		air_apex_y = minf(air_apex_y,position.y)
	elif not was_on_floor:
		landed.emit(position.y - air_apex_y)
	was_on_floor = on_floor

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump") and can_act():
		jump_buffer_remaining = jump_buffer_time
		get_viewport().set_input_as_handled()

func can_act() -> bool:
	return controls_enabled and health > 0 and hurt_remaining <= 0 and dodge_remaining <= 0 and push_remaining <= 0 and pinned_by == null and reaction_lock <= 0 and plunge == Plunge.NONE and pulse_remaining <= 0 and not get_tree().paused

func action_state() -> StringName:
	if health <= 0: return &"dead"
	if pinned_by != null: return &"pinned"
	if plunge != Plunge.NONE: return [&"", &"plunge_start", &"plunge_fall", &"plunge_land"][plunge]
	if pulse_remaining > 0: return &"pulse"
	# Bouncing off a head he is still touching it this tick.
	if just_bounced: return &"rising"
	if reaction_remaining > 0: return reaction
	if hurt_remaining > 0: return &"hurt"
	if dodge_remaining > 0: return &"dodge"
	if push_remaining > 0: return &"push"
	if combo_step > 0: return StringName("attack_%d" % combo_step)
	if not is_on_floor(): return &"rising" if velocity.y < 0 else &"falling"
	return &"running" if absf(velocity.x) > 10 else &"idle"

func synchronize_input() -> void:
	var jumping := Input.is_action_pressed("jump")
	# Reconcile a release during pause without replaying a buffered press.
	if previous_jump and not jumping and velocity.y < -jump_speed * jump_release_factor:
		velocity.y = -jump_speed * jump_release_factor
	previous_jump = jumping
	jump_buffer_remaining = 0
	attack_queued = false

func take_damage(amount: int, hit_from: Vector2 = Vector2.INF) -> void:
	if amount <= 0 or health <= 0 or invulnerability > 0 or dodge_guarded():
		return
	health = maxi(0, health - amount)
	invulnerability = 0.8
	hurt_flash = 0.2
	hurt_remaining = hurt_duration
	jump_buffer_remaining = 0
	cancel_dodge()
	cancel_push()
	cancel_attack()
	cancel_plunge()
	cancel_pulse()
	if hit_from.is_finite() and pinned_by == null:
		var away := signf(global_position.x - hit_from.x)
		if face_attacker_on_hurt and away != 0: facing = -int(away)
		velocity.x = (away if away != 0 else -facing) * 180.0
		velocity.y = minf(velocity.y,-100.0)
	if visual: visual.flash_white(1.0)
	shot_iframes = 0.0
	health_changed.emit(health)
	if health == 0:
		release_pin()
		died.emit()

## A Gun shell moving along [param travel] reached the body
## (design/quick-specs/elias-shot-reaction-2026-10-28.md). PASS: the slide's
## protection, it flies on. BLOCK: protection from something else (knockdown,
## respawn, another enemy's hit), it stops without damage. HIT: damage, then
## the shot reaction facing the shooter, knocked back along the shell; its
## protection keeps other enemies off but not the rest of the volley.
func shot_hit(amount: int, travel: Vector2) -> Shot:
	if health <= 0 or dodge_guarded():
		return Shot.PASS
	if invulnerability > shot_iframes + 0.0001:
		return Shot.BLOCK
	var away := signf(travel.x)
	if away == 0.0: away = -float(facing)
	var airborne := not is_on_floor()
	invulnerability = 0.0
	if pinned_by == null: facing = -int(away)
	take_damage(amount)
	shot_iframes = invulnerability
	# Pinned: the hold goes on, no clip and no knockback.
	if health <= 0 or pinned_by != null:
		return Shot.HIT
	if react(&"shot_hit_air" if airborne else &"shot_hit"):
		hurt_remaining = 0
		if airborne:
			velocity.x = away * shot_knockback
			velocity.y = minf(velocity.y, -shot_air_lift)
		elif not root_motion:
			velocity.x = away * shot_knockback
	else:
		velocity.x = away * 180.0
		velocity.y = minf(velocity.y, -100.0)
	# Show the impact frame now: a hit-stop holds whatever is on screen.
	_sync_visual()
	return Shot.HIT

## An air shot reaction reaching the floor: inside its lock he lands in the
## ground clip's stagger; after it the ordinary landing takes over.
func land_from_shot() -> void:
	if reaction_lock > 0 and react(&"shot_hit", shot_land_tick):
		return
	end_reaction()

func end_reaction() -> void:
	reaction = &""
	reaction_remaining = 0
	reaction_lock = 0
	reaction_from_tick = 0

## True while the dodge's protection window covers the current moment.
func dodge_guarded() -> bool:
	return dodge_guard_remaining > 0 and dodge_guard_delay_remaining <= 0

## Starts a pin hold by [param source] (an enemy that implements break_pin).
## The hit that caused it is dealt by the enemy; further damage ticks here.
func apply_pin(source: Node) -> void:
	if health <= 0 or pinned_by != null: return
	pinned_by = source
	reaction_remaining = 0
	reaction_lock = 0
	pin_damage_timer = pin_damage_interval
	cancel_attack()
	cancel_dodge()
	cancel_push()
	cancel_plunge()
	cancel_pulse()
	jump_buffer_remaining = 0
	velocity = Vector2(0,maxf(velocity.y,0))

func advance_pin(delta: float) -> void:
	if not is_instance_valid(pinned_by):
		pinned_by = null
		return
	pin_damage_timer -= delta
	if pin_damage_timer <= 0:
		pin_damage_timer = pin_damage_interval
		invulnerability = 0
		take_damage(1,pinned_by.global_position)

## Ends the hold without a push (enemy died, layer switch, checkpoint).
func release_pin() -> Node:
	var source := pinned_by
	pinned_by = null
	return source

func request_attack(input_direction: float = 0.0) -> void:
	if not can_act() or (not air_moves_enabled and (not is_on_floor() or head_slide != 0)): return
	if combo_step == 0:
		var axis := input_direction if input_direction != 0 else Input.get_axis("move_left","move_right")
		if axis != 0: facing = 1 if axis > 0 else -1
		combo_step = 1
		air_strike = air_strikes and not is_on_floor()
		attack_time = 0
		hit_targets.clear()
		strike_started.emit(combo_step)
	elif not air_strike and _strike_reached(strike_buffer_from[combo_step - 1]) and combo_step < 3:
		attack_queued = true

## Manifest attack boundaries are whole ticks. Float32 timing arrays must not
## postpone 26/60 by one tick when compared with the double gameplay clock.
func _strike_reached(at_time: float) -> bool:
	if motion_from_manifest and visual and visual.manifest and not air_strike:
		var hz: int = visual.manifest.tick_rate
		return floori(attack_time * hz + 0.001) >= roundi(at_time * hz)
	return attack_time >= at_time

func advance_attack(delta: float) -> void:
	if combo_step == 0: return
	attack_time += delta
	# An air slash is one strike: it ends at its cancel_from, landing or not.
	if air_strike:
		if attack_time >= air_strike_duration: cancel_attack()
		return
	var index := combo_step - 1
	if attack_queued and combo_step < 3 and _strike_reached(strike_chain_at[index]):
		combo_step += 1
		var axis := Input.get_axis("move_left","move_right")
		if axis != 0: facing = 1 if axis > 0 else -1
		attack_time = 0
		attack_queued = false
		hit_targets.clear()
		strike_started.emit(combo_step)
	elif _strike_reached(strike_durations[index]):
		cancel_attack()

func attack_active() -> bool:
	if air_strike:
		return combo_step > 0 and attack_time >= air_active_from and attack_time < air_active_to
	return combo_step > 0 and _strike_reached(strike_active_from[combo_step - 1]) and not _strike_reached(strike_active_to[combo_step - 1])

## A strike hit armour and bounced: a short push back, the combo ends.
func recoil_from_block() -> void:
	velocity.x = -facing * blocked_recoil
	recoil_remaining = 0.12
	attack_queued = false
	if reactions_enabled:
		cancel_attack()
		react(&"deflect")
		# Show tick zero during impact freeze; root motion and drawing then advance together.
		_sync_visual()


## Starts the contact reaction [param clip] for its clip's length, from its
## tick [param from_tick] (the rest of the clip and of its lock). False
## when reactions are off or the manifest has no such clip.
func react(clip: StringName, from_tick: int = 0) -> bool:
	if not reactions_enabled or not visual or not visual.manifest or not visual.manifest.has_clip(clip):
		return false
	var data: Dictionary = visual.manifest.clip(clip)
	var tick: float = 1.0 / visual.manifest.tick_rate
	reaction = clip
	reaction_length = data.ticks * tick
	reaction_remaining = reaction_length - from_tick * tick
	reaction_lock = maxf(0.0, (data.cancel_from if data.cancel_from >= 0 else data.ticks) * tick - from_tick * tick)
	reaction_from_tick = from_tick
	reaction_count += 1
	return true


## A heavy blow (the Bulwark's bash): damage, then the knockdown clip with
## i-frames for its whole length. Without reactions it is a plain hit.
func knockdown(amount: int, hit_from: Vector2) -> void:
	var before := health
	take_damage(amount, hit_from)
	if health == before or health <= 0:
		return
	if react(&"knockdown"):
		hurt_remaining = 0
		invulnerability = maxf(invulnerability, reaction_length)


## An electric hit (Arc discharge or its field; quick spec hound-interaction-
## pass G1): damage, then the shocked clip, locked until its cancel_from.
## Without the clip he is held in hurt for [param seconds]. Pinned, only the
## damage lands. True when the damage landed.
func paralyse(amount: int, hit_from: Vector2, seconds: float) -> bool:
	var before := health
	take_damage(amount, hit_from)
	if health == before:
		return false
	if health <= 0 or pinned_by != null:
		return true
	if react(&"shocked"):
		hurt_remaining = 0
	else:
		hurt_remaining = maxf(hurt_remaining, seconds)
	# Show the jolt now: the hit-stop holds whatever is on screen.
	_sync_visual()
	return true


## Seconds Elias stays locked by the current paralysis (for its effects).
func paralysis_left(fallback: float) -> float:
	return reaction_lock if reaction == &"shocked" else fallback


## Damage of the current strike.
func strike_damage_now() -> int:
	if air_strike:
		return air_strike_damage if combo_step > 0 else 0
	return strike_damage[combo_step - 1] if combo_step > 0 else 0

## Art-space impact point of the active strike or push (+x forward).
func active_hit_point() -> Vector2:
	if push_remaining > 0:
		return push_point
	return air_point if air_strike else strike_points[maxi(combo_step - 1,0)]

## Down + attack in the air (quick spec plunge-and-pulse P1): a hang of
## plunge_start, then a straight fall to the floor or onto a head. Once per
## airtime, never from a head. False when no plunge started.
func request_plunge() -> bool:
	if not air_moves_enabled or not plunges or not can_act() or is_on_floor() or head_slide != 0 or plunge_used or combo_step > 0:
		return false
	end_reaction()
	plunge = Plunge.START
	plunge_time = 0.0
	plunge_used = true
	velocity = Vector2.ZERO
	jump_buffer_remaining = 0
	return true

## Hang, then fall; the landing locks until plunge_land's cancel_from.
func advance_plunge(delta: float) -> void:
	if plunge == Plunge.NONE: return
	plunge_time += delta
	if plunge == Plunge.START and plunge_time > plunge_start_duration + 0.001:
		plunge = Plunge.FALL
	elif plunge == Plunge.LAND and plunge_time >= plunge_land_lock - 0.001:
		plunge = Plunge.NONE

## The fall reached the floor (the landing) or a head (a bounce): the world
## resolves the hit box, then he lands or bounces up off it.
func strike_plunge(on_head: bool) -> void:
	plunge_struck.emit(global_position + Vector2(0, body_size.y / 2.0))
	plunge_time = 0.0
	if on_head:
		plunge = Plunge.NONE
		velocity.y = -jump_speed * plunge_bounce
		just_bounced = true
	else:
		plunge = Plunge.LAND
		velocity.x = 0.0

func cancel_plunge() -> void:
	plunge = Plunge.NONE
	plunge_time = 0.0

## L on the floor (P2): the pulse clip, its bolt at the fire tick, which is
## when the charge is spent. With no charge left nothing starts and the HUD
## is told. False when no pulse started.
func request_pulse(input_direction: float = 0.0) -> bool:
	if not pulses or not can_act() or not is_on_floor() or head_slide != 0 or combo_step > 0:
		return false
	if pulse_left <= 0:
		pulse_refused.emit()
		return false
	var axis := input_direction if input_direction != 0 else Input.get_axis("move_left","move_right")
	if axis != 0: facing = 1 if axis > 0 else -1
	end_reaction()
	pulse_remaining = pulse_duration
	pulse_time = 0.0
	pulse_shot = false
	jump_buffer_remaining = 0
	return true

## Fires on the clip's fire tick (checked before the clock moves, so the bolt
## leaves on the tick the visual shows that frame).
func advance_pulse(delta: float) -> void:
	if pulse_remaining <= 0: return
	if not pulse_shot and pulse_time >= pulse_fire_at - 0.001:
		pulse_shot = true
		pulse_left -= 1
		pulse_fired.emit(pulse_muzzle())
	pulse_time += delta
	# Snapped so the lock is exactly the clip's cancel_from in ticks.
	pulse_remaining = pulse_remaining - delta if pulse_remaining - delta > 0.001 else 0.0

## World point of the bracer's muzzle (the pulse clip's fire point).
func pulse_muzzle() -> Vector2:
	var scale_px: float = visual.art_scale if visual else 1.0
	return global_position + Vector2(0, body_size.y / 2.0) + Vector2(pulse_point.x * facing, pulse_point.y) * scale_px

## One charge back every pulse_recharge seconds while not full; firing does
## not restart the count.
func recharge_pulse(delta: float) -> void:
	if pulse_left >= pulse_charges:
		pulse_recharge_time = 0.0
		return
	pulse_recharge_time += delta
	if pulse_recharge_time >= pulse_recharge - 0.0001:
		pulse_recharge_time -= pulse_recharge
		pulse_left += 1

## 0..1 toward the next charge (HUD).
func pulse_recharge_progress() -> float:
	return clampf(pulse_recharge_time / maxf(pulse_recharge, 0.001), 0.0, 1.0)

func refill_pulse() -> void:
	pulse_left = pulse_charges
	pulse_recharge_time = 0.0

func cancel_pulse() -> void:
	pulse_remaining = 0.0

func cancel_attack() -> void:
	combo_step = 0
	air_strike = false
	attack_time = 0
	attack_queued = false
	hit_targets.clear()

func request_dodge(input_direction: float = 0.0) -> void:
	if not can_act() or not is_on_floor() or head_slide != 0 or dodge_cooldown_remaining > 0: return
	if combo_step > 0 and not _strike_reached(air_strike_duration if air_strike else strike_dodge_cancel_from[combo_step - 1]): return
	if reaction == &"deflect": end_reaction()
	var axis := input_direction if input_direction != 0 else Input.get_axis("move_left","move_right")
	if axis != 0: facing = 1 if axis > 0 else -1
	cancel_attack()
	jump_buffer_remaining = 0
	dodge_remaining = dodge_duration
	dodge_guard_delay_remaining = dodge_protection_delay
	dodge_guard_remaining = minf(dodge_protection,dodge_duration - dodge_protection_delay)
	dodge_cooldown_remaining = dodge_cooldown
	velocity.x = facing * dodge_speed
	if slide_body_ratio > 0: set_low_body(true)

func cancel_dodge() -> void:
	dodge_remaining = 0
	dodge_guard_remaining = 0
	dodge_guard_delay_remaining = 0
	velocity.x = clampf(velocity.x,-speed,speed)
	if body_low and can_stand(): set_low_body(false)

## The slide ran into an enemy's body: it ends there, in front of it, but
## its protection window runs its full length (enemy bodies, 2026-10-28).
func end_slide_at_body() -> void:
	dodge_remaining = 0
	velocity.x = 0
	if body_low and can_stand(): set_low_body(false)

## Shrinks the body to the slide height (feet stay put) or restores it.
func set_low_body(low: bool) -> void:
	if body_shape == null or low == body_low: return
	body_low = low
	var height := body_size.y * (slide_body_ratio if low else 1.0)
	(body_shape.shape as RectangleShape2D).size = Vector2(body_size.x,height)
	body_shape.position.y = (body_size.y - height) / 2.0

## True when the full standing body fits where Elias is now.
func can_stand() -> bool:
	if not is_inside_tree(): return true
	var query := PhysicsShapeQueryParameters2D.new()
	var probe := RectangleShape2D.new()
	probe.size = body_size - Vector2(0.5,0.5)
	query.shape = probe
	query.transform = Transform2D(0,global_position)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()

## The body rectangle in world space, low while sliding.
func hurt_rect() -> Rect2:
	var height := body_size.y * (slide_body_ratio if body_low else 1.0)
	return Rect2(global_position + Vector2(-body_size.x / 2.0,body_size.y / 2.0 - height),Vector2(body_size.x,height))

func request_push(input_direction: float = 0.0) -> void:
	# One press breaks a pin, whatever the cooldown (enemy GDD rule 9).
	var breaking := pinned_by != null and controls_enabled and health > 0 and not get_tree().paused
	if not breaking and (not can_act() or combo_step > 0 or push_cooldown_remaining > 0): return
	var axis := input_direction if input_direction != 0 else Input.get_axis("move_left","move_right")
	if axis != 0 and not breaking: facing = 1 if axis > 0 else -1
	hit_targets.clear()
	if breaking:
		var source := release_pin()
		hurt_remaining = 0
		if is_instance_valid(source) and source.has_method("break_pin"):
			facing = 1 if source.global_position.x >= global_position.x else -1
			source.break_pin(global_position)
			# The hound just thrown off is not hit again by this push (G3).
			hit_targets.append(source.get_instance_id())
		react(&"pin_break")
	push_remaining = push_duration
	push_cooldown_remaining = push_cooldown
	jump_buffer_remaining = 0

func push_active() -> bool:
	var elapsed := push_duration - push_remaining
	return push_remaining > 0 and elapsed >= push_active_from and elapsed < push_active_to

func cancel_push() -> void:
	push_remaining = 0
	hit_targets.clear()
