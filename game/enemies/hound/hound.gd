class_name PatrolHound
extends CharacterBody2D
## Patrol Hound (design/gdd/enemies.md C2). Clip timing is LOCKED and read from
## the hound manifest: windup 28 ticks with an amber flare, pounce hitting from
## leave_ground until landing (a hit pins Elias; push breaks it), whiff with a
## 36-tick flank-battery weak point, recover, hurt, and death with a 3 s
## overload before the explode event spawns the blast and despawns the body.
##
## Distances and speeds below are authored for [member reference_art_height]
## and scale with the exported art (47 px today, ~65 px after the re-export).
## The world passed to [method setup] provides: player, current_layer,
## has_clear_line(from, to, layer), claim_melee_slot(hound),
## release_melee_slot(hound), hound_exploded(hound, at, radius, damage) and the
## feel hooks impact(at, direction, strength) / shake(amount).

signal state_changed(state: StringName)
signal died_at(at: Vector2)

enum State { GUARD, CHASE, WAIT, TELL, ATTACK, PIN, WHIFF, RECOVER, HURT, STAGGER, DEAD, GONE, DORMANT, SHOCKED }

@export_file("*.json") var manifest_path := "res://assets/characters/hound/manifest.json"
@export var max_health := 4
## Art height the distances below were tuned for.
@export var reference_art_height := 47.0
@export var detect_range := 420.0
@export var detect_height := 140.0
@export var lose_range := 620.0
@export var run_speed := 230.0
@export var pounce_range := 190.0
@export var wait_distance := 260.0
@export var pounce_rise_speed := 330.0
@export var pounce_min_speed := 160.0
@export var pounce_max_speed := 430.0
@export var gravity := 1500.0
@export var pounce_damage := 1
@export var hurt_knockback := 150.0
@export var stagger_duration := 0.3
@export var stagger_speed := 240.0
@export var thrown_speed := Vector2(260.0, -200.0)
## Blast radius and damage are not designed yet (manifest: damage_radius_art_px
## null). Provisional values, flagged in the hand-over.
@export var explosion_radius := 64.0
@export var explosion_damage := 1
@export var body_ratio := Vector2(1.05, 0.78)
@export var layer_id := 0
## Encounter this hound belongs to; Elias's death restarts only that encounter.
@export var encounter: StringName = &""
## Starts asleep (visor dark) until wake() is called (C2 lights-on).
@export var dormant := false
## Stun from an electrified puddle (level doc C2): seconds, weak point open.
@export var shock_duration := 1.5

var world: Node
var visual: ClipPlayer
var manifest: SpriteManifest
var state: State = State.GUARD
var health := 4
var facing := -1
var home := Vector2.ZERO
var body_size := Vector2(48, 36)
var size_scale := 1.0
var target_x := 0.0
var airborne_attack := false
var state_time := 0.0
var holding_slot := false
var tell_light: PointLight2D


func _ready() -> void:
	manifest = SpriteManifest.load_from(manifest_path)
	if manifest == null:
		return
	size_scale = manifest.art_height / reference_art_height if manifest.art_height > 0 else 1.0
	body_size = (Vector2(manifest.art_height, manifest.art_height) * body_ratio).round()
	visual = ClipPlayer.new()
	visual.name = "Visual"
	# Hound emissive: amber only (enemy readme: one glowing colour family).
	visual.emissive_hue = Vector2(0.05, 0.15)
	visual.emissive_min_saturation = 0.45
	visual.emissive_min_value = 0.8
	visual.position = Vector2(0, body_size.y / 2.0)
	add_child(visual)
	visual.setup(manifest, &"idle")
	if dormant:
		_sleep()
	visual.facing = facing
	visual.event_fired.connect(_on_event)
	visual.clip_finished.connect(_on_clip_finished)
	var shape := CollisionShape2D.new()
	shape.name = "BodyShape"
	var box := RectangleShape2D.new()
	box.size = body_size
	shape.shape = box
	add_child(shape)
	collision_layer = 1 << 4
	collision_mask = 1 << layer_id
	floor_snap_length = 6.0
	tell_light = PointLight2D.new()
	tell_light.texture = preload("res://core/feel/light_radial.tres")
	tell_light.color = Color("e8a23a")
	tell_light.energy = 0.0
	tell_light.texture_scale = 0.35 * size_scale
	tell_light.position = Vector2(-body_size.x * 0.35, -body_size.y * 0.15)
	add_child(tell_light)
	health = max_health
	home = position


## Binds the hound to its world. Call before or after adding to the tree.
func setup(owner_world: Node) -> void:
	world = owner_world


func scaled(value: float) -> float:
	return value * size_scale


func _physics_process(delta: float) -> void:
	if manifest == null or world == null or state == State.GONE:
		return
	state_time += delta
	visible = world.current_layer == layer_id
	var player: EchoPlayer = world.player
	if state != State.DEAD and position.y > world.kill_y:
		_set_state(State.GONE)
		hide()
		return
	match state:
		State.GUARD:
			velocity.x = move_toward(velocity.x, 0, 900 * delta)
			if _can_see(player, scaled(detect_range)):
				_set_state(State.CHASE)
		State.CHASE:
			if not _can_see(player, scaled(lose_range)):
				_set_state(State.GUARD)
			else:
				_face(player.global_position.x)
				var gap := absf(player.global_position.x - global_position.x)
				if gap <= scaled(pounce_range) and is_on_floor():
					if world.claim_melee_slot(self):
						holding_slot = true
						_start_tell(player)
					else:
						_set_state(State.WAIT)
				else:
					velocity.x = facing * scaled(run_speed) if _floor_ahead() else 0.0
		State.WAIT:
			if not _can_see(player, scaled(lose_range)):
				_set_state(State.GUARD)
			else:
				_face(player.global_position.x)
				var gap := absf(player.global_position.x - global_position.x)
				var away := 0.0
				if gap < scaled(wait_distance) - 12: away = -facing
				elif gap > scaled(wait_distance) + 40: away = facing
				velocity.x = away * scaled(run_speed) * 0.5 if away != 0 and _floor_ahead(int(away)) else 0.0
				if gap <= scaled(pounce_range) and world.claim_melee_slot(self):
					holding_slot = true
					_start_tell(player)
		State.TELL:
			velocity.x = 0
			# Switching layers voids the tell (GDD C1 rule 4).
			if not _target_valid(player):
				_set_state(State.GUARD)
		State.ATTACK:
			if airborne_attack:
				_try_pin(player)
				if state == State.ATTACK and is_on_floor() and velocity.y >= 0 and state_time > 0.05:
					_land_whiff()
			else:
				velocity.x = 0
		State.PIN:
			velocity = Vector2.ZERO
			if player.pinned_by != self:
				_set_state(State.CHASE if player.health > 0 else State.GUARD)
			else:
				# The pin clip is drawn standing over the downed Elias: its pivot
				# sits elias_offset_art_px from his, on the side it came from.
				var feet := player.global_position + Vector2(0, player.body_size.y / 2.0)
				var offset := _pin_offset()
				global_position = feet + Vector2(-facing * offset.x, offset.y - body_size.y / 2.0)
		State.WHIFF, State.RECOVER:
			velocity.x = move_toward(velocity.x, 0, 1400 * delta)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0, 700 * delta)
		State.DORMANT:
			velocity.x = 0
		State.SHOCKED:
			velocity.x = move_toward(velocity.x, 0, 1400 * delta)
			if state_time >= shock_duration:
				_set_state(State.RECOVER)
				visual.emissive_gain = 1.0
				visual.play(&"recover", true)
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0, 500 * delta)
			if state_time >= stagger_duration and is_on_floor():
				_set_state(State.CHASE)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0, 900 * delta)
	if state != State.PIN:
		velocity.y += gravity * size_scale * delta
		move_and_slide()
	_update_tell_light()
	visual.facing = facing
	visual.step()


func _can_see(player: EchoPlayer, reach: float) -> bool:
	if not _target_valid(player):
		return false
	var offset := player.global_position - global_position
	return absf(offset.x) <= reach and absf(offset.y) <= scaled(detect_height) and world.has_clear_line(global_position, player.global_position, layer_id)


func _target_valid(player: EchoPlayer) -> bool:
	return is_instance_valid(player) and player.health > 0 and world.current_layer == layer_id


func _face(x: float) -> void:
	if absf(x - global_position.x) > 2:
		facing = 1 if x > global_position.x else -1


func _floor_ahead(direction: int = 0) -> bool:
	var dir := direction if direction != 0 else facing
	var origin := global_position + Vector2(dir * body_size.x * 0.6, body_size.y * 0.3)
	var ray := PhysicsRayQueryParameters2D.create(origin, origin + Vector2(0, body_size.y), 1 << layer_id)
	ray.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _start_tell(player: EchoPlayer) -> void:
	_face(player.global_position.x)
	# The pounce commits to where Elias stood when the tell began.
	target_x = player.global_position.x
	velocity.x = 0
	_set_state(State.TELL)
	visual.play(&"windup", true)


func _set_state(next: State) -> void:
	if next in [State.GUARD, State.RECOVER, State.WHIFF, State.PIN, State.HURT, State.STAGGER, State.DEAD, State.GONE, State.SHOCKED, State.DORMANT] and holding_slot:
		holding_slot = false
		world.release_melee_slot(self)
	state = next
	state_time = 0.0
	airborne_attack = false if next != State.ATTACK else airborne_attack
	match next:
		State.GUARD: visual.play(&"idle")
		State.WAIT: visual.play(&"prowl" if manifest.has_clip(&"prowl") else &"idle")
		State.PIN:
			if manifest.has_clip(&"pin"):
				# Start on the bite: the pounce bit now, and each later bite
				# falls on Elias's pin damage tick (both every 60 ticks).
				visual.play_at(&"pin", int(manifest.first_event(&"pin", &"pin_bite").get("tick", 0)))
			else:
				visual.play_at(&"pounce", visual.manifest.clip(&"pounce").ticks - 1)
				visual.finished = true
		State.CHASE: visual.play(&"run")
	state_changed.emit(action_state())


func _on_event(event: Dictionary) -> void:
	match event.type:
		&"leave_ground":
			if state == State.ATTACK:
				var gap := target_x - global_position.x
				var flight := 2.0 * scaled(pounce_rise_speed) / (gravity * size_scale)
				var speed := clampf(absf(gap) / flight, scaled(pounce_min_speed), scaled(pounce_max_speed))
				velocity = Vector2(facing * speed, -scaled(pounce_rise_speed))
				airborne_attack = true
		&"flash_white":
			visual.flash_white(1.0)
		&"knockback":
			pass
		&"land_impact":
			if world.has_method("dust"):
				world.dust(global_position + Vector2(0, body_size.y / 2.0), 1.0)
		&"footstep":
			if world.has_method("dust") and visible:
				world.dust(global_position + Vector2(facing * body_size.x * (0.35 if event.get("feet", "") == "front" else -0.35), body_size.y / 2.0), 0.35)
		&"explode":
			_explode()
		&"despawn":
			_set_state(State.GONE)
			hide()
			collision_mask = 0
			set_physics_process(false)


func _on_clip_finished(clip: StringName) -> void:
	match clip:
		&"windup":
			if state == State.TELL:
				_set_state(State.ATTACK)
				visual.play(&"pounce", true)
		&"whiff":
			if state == State.WHIFF:
				_set_state(State.RECOVER)
				visual.play(&"recover", true)
		&"recover":
			if state == State.RECOVER:
				_set_state(State.CHASE)
		&"hurt":
			if state == State.HURT:
				_set_state(State.CHASE)
		&"wake":
			if state == State.RECOVER:
				_set_state(State.CHASE)


## Hound pivot offset from Elias's during the pin (manifest, art px).
func _pin_offset() -> Vector2:
	var raw: Array = manifest.raw.get("clips", {}).get("pin", {}).get("elias_offset_art_px", [0, 0])
	return Vector2(raw[0], raw[1]) * visual.art_scale


func _try_pin(player: EchoPlayer) -> void:
	if not _target_valid(player) or player.pinned_by != null:
		return
	if not hurtbox().intersects(player.hurt_rect()):
		return
	if player.invulnerability > 0 or player.dodge_guarded():
		return
	player.take_damage(pounce_damage, global_position)
	if player.health <= 0:
		_land_whiff()
		return
	player.apply_pin(self)
	velocity = Vector2.ZERO
	_set_state(State.PIN)
	if world.has_method("impact"):
		world.impact(player.global_position, Vector2(facing, 0), 0.8)


func _land_whiff() -> void:
	airborne_attack = false
	_set_state(State.WHIFF)
	visual.play(&"whiff", true)


## Elias pressed push while pinned: thrown off, then a short stagger.
func break_pin(from: Vector2) -> void:
	if state != State.PIN:
		return
	var away := signf(global_position.x - from.x)
	if away == 0: away = facing
	_set_state(State.STAGGER)
	visual.play(_stagger_clip(), true)
	velocity = Vector2(away * scaled(thrown_speed.x), scaled(thrown_speed.y))


func _stagger_clip() -> StringName:
	return &"stagger" if manifest.has_clip(&"stagger") else &"hurt"


## Player body rectangle in world space.
func player_box(player: EchoPlayer) -> Rect2:
	return Rect2(player.global_position - player.body_size / 2.0, player.body_size)


## Hurtbox (and pounce hitbox) in world space.
func hurtbox() -> Rect2:
	return Rect2(global_position - body_size / 2.0, body_size)


func is_hittable() -> bool:
	return state not in [State.DEAD, State.GONE, State.DORMANT] and visible


## True while the whiff's flank battery is exposed (weak_point event).
func weak_point_open() -> bool:
	return (state == State.WHIFF and visual.event_active(&"weak_point")) or state == State.SHOCKED


## Lying low with the visor dark until [method wake] (C2 lights-on).
func _sleep() -> void:
	state = State.DORMANT
	visual.emissive_gain = 0.0
	if manifest.has_clip(&"dormant"):
		visual.play(&"dormant", true)
	else:
		visual.play_at(&"recover", 0)
		visual.finished = true


## The visor lights and the hound rises, then guards as usual.
func wake() -> void:
	if state != State.DORMANT:
		return
	visual.emissive_gain = 1.0
	_set_state(State.RECOVER)
	visual.play(&"wake" if manifest.has_clip(&"wake") else &"recover", true)


## Electrified water: a long stun with the flank battery exposed. Only a
## hound that was pushed or knocked into the puddle is shocked.
func shock() -> void:
	if state in [State.DEAD, State.GONE, State.DORMANT, State.SHOCKED]:
		return
	var player: EchoPlayer = world.player
	if state == State.PIN and player.pinned_by == self:
		player.release_pin()
	_set_state(State.SHOCKED)
	visual.flash_white(1.0)
	if manifest.has_clip(&"shocked"):
		visual.play(&"shocked", true)
	else:
		visual.play_at(&"whiff", 6)
		visual.finished = true


## A strike landed. In the weak-point window the hound neither flinches nor
## moves (rule 8); otherwise it is interrupted into hurt with knockback.
## Returns true: hounds have no armour (a Bulwark returns false when blocked).
func take_hit(amount: int, from: Vector2) -> bool:
	if not is_hittable() or amount <= 0:
		return false
	health = maxi(0, health - amount)
	visual.flash_white(1.0)
	if health == 0:
		_die(from)
		return true
	if weak_point_open():
		return true
	if state == State.PIN:
		var player: EchoPlayer = world.player
		if player.pinned_by == self: player.release_pin()
	var away := signf(global_position.x - from.x)
	if away == 0: away = -facing
	_face(from.x)
	_set_state(State.HURT)
	visual.play(&"hurt", true)
	velocity.x = away * scaled(hurt_knockback)
	return true


## Push (K): stagger and displacement, no damage (rule 7). Ignored in the
## weak-point window like any knockback.
func stagger(from: Vector2) -> void:
	if not is_hittable() or weak_point_open():
		return
	if state == State.PIN:
		break_pin(from)
		return
	var away := signf(global_position.x - from.x)
	if away == 0: away = -facing
	_set_state(State.STAGGER)
	visual.play(_stagger_clip(), true)
	velocity = Vector2(away * scaled(stagger_speed), -scaled(65.0))


func _die(from: Vector2) -> void:
	var player: EchoPlayer = world.player
	if player.pinned_by == self: player.release_pin()
	var away := signf(global_position.x - from.x)
	velocity.x = (away if away != 0 else -facing) * scaled(90)
	_set_state(State.DEAD)
	collision_layer = 0
	visual.play(&"death", true)
	died_at.emit(global_position)


func _explode() -> void:
	var at := global_position + Vector2(0, body_size.y / 2.0)
	if world.has_method("hound_exploded"):
		world.hound_exploded(self, at, scaled(explosion_radius), explosion_damage)


func _update_tell_light() -> void:
	# Awake hounds carry a faint amber visor glow; the tell brightens it.
	var glow := 0.18 if state not in [State.DORMANT, State.DEAD, State.GONE] else 0.0
	if state in [State.TELL, State.RECOVER] and visual.event_active(&"flash_amber"):
		glow = 1.6
	elif state == State.TELL:
		glow = 0.35
	elif state == State.DEAD and visual.clip_name == &"death" and visual.event_active(&"overload"):
		var frame: Dictionary = visual.current().frames[manifest.frame_at(&"death", visual.tick)]
		glow = 1.2 if frame.drawing == "death_overload" else 0.25
	elif weak_point_open():
		glow = 0.5 if state == State.WHIFF else 0.9 * (0.6 + 0.4 * sin(state_time * 40.0))
	tell_light.energy = glow
	tell_light.enabled = glow > 0.0 and visible


## Gameplay state name for tests and HUD hooks.
func action_state() -> StringName:
	return [&"guard", &"chase", &"wait", &"tell", &"attack", &"pin", &"whiff", &"recover", &"hurt", &"stagger", &"dead", &"gone", &"dormant", &"shocked"][state]


## Common enemy interface (SliceWorld): encounter restart.
func reset_enemy() -> void:
	reset_hound()


## Back to the spawn point in GUARD (encounter restart).
func reset_hound() -> void:
	if holding_slot:
		holding_slot = false
		world.release_melee_slot(self)
	position = home
	velocity = Vector2.ZERO
	health = max_health
	facing = -1
	collision_layer = 1 << 4
	collision_mask = 1 << layer_id
	set_physics_process(true)
	show()
	state = State.GUARD
	visual.emissive_gain = 1.0
	visual.play(&"idle", true)
	reset_physics_interpolation()
