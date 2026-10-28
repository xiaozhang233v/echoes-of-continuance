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
@export var speed := 250.0
@export var jump_speed := 470.0
@export var gravity := 1350.0
@export var coyote_time := 0.10
@export var jump_buffer_time := 0.12
@export var jump_release_factor := 0.45
@export var hurt_duration := 0.18
@export var dodge_speed := 520.0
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
var body_shape: CollisionShape2D
const MAX_HEALTH := 5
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
	if apex > 0:
		jump_speed = sqrt(2.0 * gravity * apex)
	var extra := float(physics.get("double_jump_extra_art_px", 0.0)) * art_scale
	if extra > 0:
		double_jump_speed = sqrt(2.0 * gravity * extra)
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
	if dodge_remaining > 0:
		dodge_remaining = maxf(0,dodge_remaining - delta)
		# A slide that ends under a low obstruction keeps creeping until Elias can stand.
		if dodge_remaining == 0 and body_low and not can_stand(): dodge_remaining = delta
		elif dodge_remaining == 0: cancel_dodge()
	if body_low and dodge_remaining == 0 and can_stand(): set_low_body(false)
	invulnerability = maxf(0, invulnerability - delta)
	recoil_remaining = maxf(0, recoil_remaining - delta)
	reaction_remaining = maxf(0, reaction_remaining - delta)
	reaction_lock = maxf(0, reaction_lock - delta)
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
	if is_on_floor() and velocity.y >= 0:
		coyote_remaining = coyote_time
	else:
		coyote_remaining = maxf(0,coyote_remaining - delta)
	var axis := Input.get_axis("move_left", "move_right") if can_act() else 0.0
	if pinned_by != null:
		velocity.x = 0
	elif dodge_remaining > 0:
		velocity.x = facing * (root_speed(&"slide",dodge_duration - dodge_remaining) if root_motion else dodge_speed)
		if body_low: velocity.x = facing * maxf(absf(velocity.x),slide_crawl_speed)
		coyote_remaining = 0
	elif reaction_remaining > 0:
		if root_motion and is_on_floor():
			velocity.x = facing * root_speed(reaction,reaction_length - reaction_remaining)
		else:
			velocity.x = move_toward(velocity.x,0,delta * 900)
	elif hurt_remaining > 0:
		velocity.x = move_toward(velocity.x,0,delta * 450)
	elif recoil_remaining > 0:
		velocity.x = move_toward(velocity.x,0,delta * 900)
	elif root_motion and push_remaining > 0 and is_on_floor():
		velocity.x = facing * root_speed(&"push",push_duration - push_remaining)
	elif root_motion and combo_step > 0 and is_on_floor():
		velocity.x = facing * root_speed(StringName("attack_%d" % combo_step),attack_time)
	else:
		var attack_scale := attack_move_scale if combo_step > 0 and is_on_floor() else 1.0
		velocity.x = move_toward(velocity.x,axis * speed * attack_scale * move_speed_scale,delta * 1900)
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
	if is_on_floor(): air_jumps_left = 1
	if previous_jump and not jumping and velocity.y < -jump_speed * jump_release_factor:
		velocity.y = -jump_speed * jump_release_factor
	previous_jump = jumping
	if not is_on_floor():
		velocity.y += gravity * delta
	# A checkpoint teleports to fixed ground; discard only the previous platform's cached motion.
	# Ordinary jumps and Q transitions keep their normal platform inertia.
	var previous_platform_layers := platform_floor_layers
	if discard_platform_motion: platform_floor_layers = 0
	move_and_slide()
	platform_floor_layers = previous_platform_layers
	discard_platform_motion = false
	if dodge_remaining > 0 and is_on_wall() and not body_low: cancel_dodge()
	advance_attack(delta)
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
	return controls_enabled and health > 0 and hurt_remaining <= 0 and dodge_remaining <= 0 and push_remaining <= 0 and pinned_by == null and reaction_lock <= 0 and not get_tree().paused

func action_state() -> StringName:
	if health <= 0: return &"dead"
	if pinned_by != null: return &"pinned"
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
	if hit_from.is_finite() and pinned_by == null:
		var away := signf(global_position.x - hit_from.x)
		if face_attacker_on_hurt and away != 0: facing = -int(away)
		velocity.x = (away if away != 0 else -facing) * 180.0
		velocity.y = minf(velocity.y,-100.0)
	if visual: visual.flash_white(1.0)
	health_changed.emit(health)
	if health == 0:
		release_pin()
		died.emit()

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
	if not can_act(): return
	if combo_step == 0:
		var axis := input_direction if input_direction != 0 else Input.get_axis("move_left","move_right")
		if axis != 0: facing = 1 if axis > 0 else -1
		combo_step = 1
		attack_time = 0
		hit_targets.clear()
		strike_started.emit(combo_step)
	elif attack_time >= strike_buffer_from[combo_step - 1] and combo_step < 3:
		attack_queued = true

func advance_attack(delta: float) -> void:
	if combo_step == 0: return
	attack_time += delta
	var index := combo_step - 1
	if attack_queued and combo_step < 3 and attack_time >= strike_chain_at[index]:
		combo_step += 1
		var axis := Input.get_axis("move_left","move_right")
		if axis != 0: facing = 1 if axis > 0 else -1
		attack_time = 0
		attack_queued = false
		hit_targets.clear()
		strike_started.emit(combo_step)
	elif attack_time >= strike_durations[index]:
		cancel_attack()

func attack_active() -> bool:
	return combo_step > 0 and attack_time >= strike_active_from[combo_step - 1] and attack_time < strike_active_to[combo_step - 1]

## A strike hit armour and bounced: a short push back, the combo ends.
func recoil_from_block() -> void:
	velocity.x = -facing * blocked_recoil
	recoil_remaining = 0.12
	attack_queued = false
	if reactions_enabled:
		cancel_attack()
		react(&"deflect")


## Starts the contact reaction [param clip] for its clip's length. False
## when reactions are off or the manifest has no such clip.
func react(clip: StringName) -> bool:
	if not reactions_enabled or not visual or not visual.manifest or not visual.manifest.has_clip(clip):
		return false
	var data: Dictionary = visual.manifest.clip(clip)
	var tick: float = 1.0 / visual.manifest.tick_rate
	reaction = clip
	reaction_length = data.ticks * tick
	reaction_remaining = reaction_length
	reaction_lock = (data.cancel_from if data.cancel_from >= 0 else data.ticks) * tick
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


## Damage of the current strike.
func strike_damage_now() -> int:
	return strike_damage[combo_step - 1] if combo_step > 0 else 0

## Art-space impact point of the active strike or push (+x forward).
func active_hit_point() -> Vector2:
	return push_point if push_remaining > 0 else strike_points[maxi(combo_step - 1,0)]

func cancel_attack() -> void:
	combo_step = 0
	attack_time = 0
	attack_queued = false
	hit_targets.clear()

func request_dodge(input_direction: float = 0.0) -> void:
	if not can_act() or not is_on_floor() or dodge_cooldown_remaining > 0: return
	if combo_step > 0 and attack_time < strike_dodge_cancel_from[combo_step - 1]: return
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
	if breaking:
		var source := release_pin()
		hurt_remaining = 0
		if is_instance_valid(source) and source.has_method("break_pin"):
			facing = 1 if source.global_position.x >= global_position.x else -1
			source.break_pin(global_position)
		react(&"pin_break")
	push_remaining = push_duration
	push_cooldown_remaining = push_cooldown
	jump_buffer_remaining = 0
	hit_targets.clear()

func push_active() -> bool:
	var elapsed := push_duration - push_remaining
	return push_remaining > 0 and elapsed >= push_active_from and elapsed < push_active_to

func cancel_push() -> void:
	push_remaining = 0
	hit_targets.clear()
