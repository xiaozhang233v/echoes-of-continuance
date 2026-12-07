class_name BulwarkHound
extends CharacterBody2D
## Bulwark (design/gdd/enemies.md C2; level doc C3), animated from its
## manifest (clips locked 2026-10-27). Rules: every hit or push from the
## front does nothing (block clip, the vent flashes as a hint); only the rear
## heat-vent box takes damage; it turns slowly (the turn clip, brace then
## swing, flips at its end); the shield bash has a readable amber tell and
## knocks Elias down. It blocks the corridor bodily in the Present only, so
## a layer switch past it is solution A; a floor hatch trap is solution B.
## Distances are authored for [member reference_art_height] (the 120 px set).
## Bodies and the hunt (quick spec 2026-10-28): solid like every enemy
## (EnemyBody) and it no longer shoves Elias; while he is in Memory it walks
## its stretch toward where he vanished and stands there, shield first.

signal died_at(at: Vector2)
## A damaging strike reached the rear vent.
signal rear_hit
## The body actually dropped through the floor hatch.
signal trapped

enum State { GUARD, ADVANCE, TURN, TELL, BASH, RECOVER, STAGGER, DEAD, FALLING, GONE, SEARCH }

@export_file("*.json") var manifest_path := "res://assets/characters/bulwark/manifest.json"
## Rear-vent hits to overload. Not designed yet (GDD Formulas); provisional.
@export var max_health := 3
@export var reference_art_height := 89.0
@export var layer_id := 0
@export var encounter: StringName = &""
## R6 wakes this defender on corridor arrival, even if earlier enemies live.
@export var dormant := false
@export var detect_range := 900.0
@export var walk_speed := 55.0
## Optional home radius. Zero follows targets throughout the authored room span.
@export var leash := 360.0
## Seconds of the turn clip's brace: Elias stepping back in front during it
## cancels the turn. The rest of the clip is the slow swing.
@export var turn_delay := 0.35
@export var bash_range := 170.0
@export var bash_speed := 560.0
@export var bash_damage := 1
@export var stagger_duration := 0.3
@export var stagger_speed := 200.0
@export var fall_seconds := 1.2
@export var explosion_radius := 90.0
@export var explosion_damage := 1
@export var gravity := 2400.0
@export var body_ratio := Vector2(1.35, 0.92)
@export_group("Hit reactions")
## Quick spec hound-interaction-pass-2026-10-28: hit-stop of a bash that
## knocks Elias down and the spark of one his protection stops (G4); the
## shield's sparks and light when it is struck from the front while busy
## (G7); the vent's sparks, steam and light on every rear hit (G8).
@export var bash_hit_stop_ticks := 8
@export var blocked_spark := 0.35
@export var shield_spark := 0.8
@export var shield_flare_energy := 1.4
@export var shield_flare_seconds := 0.15
@export var vent_spark := 1.0
@export var vent_flare_seconds := 0.3
@export_group("Body and hunt")
## Room x range it never leaves; zero takes the world's room around home.
@export var chase_span := Vector2.ZERO
## Closer than this to the last known position counts as there (canvas px).
@export var search_arrive := 8.0
## Sideways speed off a head it landed on (canvas px/s).
@export var head_slide_speed := 360.0

var world: Node
var visual: ClipPlayer
var manifest: SpriteManifest
var state: State = State.GUARD
var health := 3
var facing := -1
var home := Vector2.ZERO
var body_size := Vector2(100, 80)
var size_scale := 1.0
var state_time := 0.0
var vent_flash := 0.0
var shield_flash := 0.0
var holding_slot := false
var _bash_hit := false
var _turn_from := -1
var _shield_light: PointLight2D
var _vent_light: PointLight2D
## Where Elias was last seen in its room (x); a search goes there.
var last_known_x := 0.0
## Room x range (unshrunk), resolved on the first physics step.
var room_span := Vector2.ZERO


func _ready() -> void:
	manifest = SpriteManifest.load_from(manifest_path)
	if manifest == null:
		return
	size_scale = manifest.art_height / reference_art_height if manifest.art_height > 0 else 1.0
	body_size = (Vector2(manifest.art_height, manifest.art_height) * body_ratio).round()
	visual = ClipPlayer.new()
	visual.name = "Visual"
	# Enemy emissive: amber only.
	visual.emissive_hue = Vector2(0.05, 0.15)
	visual.emissive_min_saturation = 0.45
	visual.emissive_min_value = 0.8
	visual.position = Vector2(0, body_size.y / 2.0)
	add_child(visual)
	visual.setup(manifest, &"idle")
	visual.event_fired.connect(_on_event)
	visual.clip_finished.connect(_on_clip_finished)
	var shape := CollisionShape2D.new()
	shape.name = "BodyShape"
	var box := RectangleShape2D.new()
	box.size = body_size
	shape.shape = box
	add_child(shape)
	# Solid to Elias in its own layer: it blocks the corridor.
	EnemyBody.make_solid(self, layer_id)
	_shield_light = _light(Color("e8a23a"), Vector2(-body_size.x * 0.45, -body_size.y * 0.1), 0.45)
	_vent_light = _light(Color("e8a23a"), Vector2(body_size.x * 0.45, -body_size.y * 0.15), 0.3)
	health = max_health
	home = position
	_apply_facing()


func _light(color: Color, at: Vector2, size: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = preload("res://core/feel/light_radial.tres")
	light.color = color
	light.energy = 0.0
	light.texture_scale = size
	light.position = at
	add_child(light)
	return light


func setup(owner_world: Node) -> void:
	world = owner_world


func scaled(value: float) -> float:
	return value * size_scale


func _physics_process(delta: float) -> void:
	if manifest == null or world == null or state == State.GONE or dormant:
		return
	state_time += delta
	vent_flash = maxf(0.0, vent_flash - delta)
	shield_flash = maxf(0.0, shield_flash - delta)
	refresh_visibility()
	var player: EchoPlayer = world.player
	if room_span == Vector2.ZERO:
		room_span = EnemyBody.room(world, home, chase_span)
	EnemyBody.sync_mask(self, layer_id, world.current_layer == layer_id)
	var crowd_speed:=EnemyBody.separation_speed(self,delta)
	if not is_nan(crowd_speed) and state in [State.TELL,State.BASH]: _set_state(State.ADVANCE)
	# Elias in its layer and room; otherwise it seeks where he was last.
	var target_ok: bool = is_instance_valid(player) and player.health > 0 and world.current_layer == layer_id and player.global_position.x >= room_span.x and player.global_position.x <= room_span.y
	if target_ok:
		last_known_x = player.global_position.x
	var hunting := target_ok or state != State.GUARD
	var offset_x: float = last_known_x - global_position.x if hunting else 0.0
	var behind: bool = hunting and signf(offset_x) == -facing and absf(offset_x) > 4.0
	match state:
		State.GUARD:
			velocity.x = 0
			if target_ok and absf(offset_x) < scaled(detect_range):
				_set_state(State.ADVANCE)
		State.ADVANCE:
			velocity.x = facing * scaled(walk_speed)
			if leash>0 and absf(global_position.x + facing * 4.0 - home.x) > scaled(leash):
				velocity.x = 0
			if not target_ok:
				_set_state(State.SEARCH)
			elif behind:
				_start_turn()
			elif absf(offset_x) <= scaled(bash_range) and not EnemyBody.enemy_between(self,player) and world.claim_melee_slot(self):
				holding_slot = true
				_set_state(State.TELL)
		State.SEARCH:
			# Walks its stretch to where Elias vanished and stands there.
			velocity.x = facing * scaled(walk_speed) if absf(offset_x) > search_arrive else 0.0
			if leash>0 and absf(global_position.x + facing * 4.0 - home.x) > scaled(leash):
				velocity.x = 0
			if target_ok:
				_set_state(State.ADVANCE)
			elif behind:
				_start_turn()
		State.TURN:
			velocity.x = 0
			# Elias back in front during the brace: the turn is called off.
			if state_time < turn_delay and not behind:
				_set_state(State.ADVANCE if target_ok else State.SEARCH)
		State.TELL:
			velocity.x = 0
			if not target_ok:
				_set_state(State.SEARCH)
		State.BASH:
			velocity.x = facing * scaled(bash_speed) if leash<=0 or absf(global_position.x - home.x) < scaled(leash) else 0.0
			# Once the shield connects it digs in instead of ploughing through
			# the knocked-down Elias.
			if _bash_hit:
				velocity.x = 0.0
			if not _bash_hit and visual.event_active(&"hit") and target_ok and hurtbox().grow(4).intersects(player.hurt_rect()):
				_bash_hit = true
				if not player.dodge_guarded():
					var before := player.health
					player.knockdown(bash_damage, global_position)
					if player.health < before:
						world.impact(player.global_position, Vector2(facing, -0.3), 0.7)
						world.fx.hit_stop(bash_hit_stop_ticks)
					else:
						# Stopped by protection from another hit: a small spark
						# on him, no shake (G4).
						world.fx.sparks(_contact_on(player), Vector2(-facing, -0.6), blocked_spark)
			# Pressed against Elias's body is not a wall: it holds there until
			# the hit window (B7).
			if is_on_wall() and not EnemyBody.touched(self, player):
				_set_state(State.RECOVER)
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0, 2400 * delta)
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0, 600 * delta)
			if state_time >= stagger_duration:
				_set_state(State.ADVANCE)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0, 900 * delta)
		State.FALLING:
			velocity.x = 0
			if state_time >= fall_seconds:
				_explode()
	var off := EnemyBody.head_side(self)
	if not is_nan(crowd_speed):
		velocity.x=crowd_speed
	elif off != 0:
		velocity.x = off * head_slide_speed
	elif is_on_floor() and state in [State.ADVANCE,State.SEARCH]:
		velocity.x=EnemyBody.follow_speed(self,velocity.x,delta)
	velocity.y += gravity * delta
	move_and_slide()
	EnemyBody.after_move(self, player, hurtbox())
	EnemyBody.keep_in(self, Vector2(room_span.x + body_size.x / 2.0, room_span.y - body_size.x / 2.0))
	if state not in [State.FALLING, State.DEAD, State.GONE] and not is_on_floor() and position.y > home.y + body_size.y * 1.5:
		# Dropped through the open hatch: the overload goes off in the pit.
		_set_state(State.FALLING)
		collision_layer = 0
		trapped.emit()
	if state in [State.ADVANCE, State.SEARCH]:
		visual.play(&"walk" if absf(get_real_velocity().x) > 1.0 else &"idle")
	_update_lights()
	visual.facing = facing
	visual.step()


func _start_turn() -> void:
	_turn_from = facing
	_set_state(State.TURN)


func _set_state(next: State) -> void:
	if holding_slot and next != State.TELL and next != State.BASH:
		holding_slot = false
		world.release_melee_slot(self)
	state = next
	state_time = 0.0
	match next:
		State.GUARD: visual.play(&"idle")
		State.TURN: visual.play(&"turn", true)
		State.TELL: visual.play(&"tell", true)
		State.BASH:
			_bash_hit = false
			visual.play(&"bash", true)
		State.RECOVER: visual.play(&"recover", true)
		State.STAGGER: visual.play(&"vent_hurt", true)
		State.DEAD: visual.play(&"death", true)
		State.FALLING: visual.play(&"fall", true)


func _on_event(event: Dictionary) -> void:
	match event.type:
		&"flash_white":
			visual.flash_white(1.0)
		&"footstep":
			if world.has_method("dust") and visible:
				world.dust(global_position + Vector2(0, body_size.y / 2.0), 0.5)
		&"explode":
			_explode()


func _on_clip_finished(clip: StringName) -> void:
	match clip:
		&"turn":
			if state == State.TURN:
				facing = -_turn_from
				_apply_facing()
				_set_state(State.ADVANCE)
		&"tell":
			if state == State.TELL:
				_set_state(State.BASH)
		&"bash":
			if state == State.BASH:
				_set_state(State.RECOVER)
		&"recover":
			if state == State.RECOVER:
				_set_state(State.ADVANCE)
		&"block", &"vent_hurt":
			# Back to the clip of whatever it was doing.
			if state in [State.GUARD, State.ADVANCE]:
				visual.play(&"idle")
			elif state == State.RECOVER:
				visual.play_at(&"recover", manifest.clip(&"recover").ticks - 1)
			elif state == State.STAGGER and clip == &"vent_hurt":
				# Pushed from behind: hold the flinch until the stagger ends
				# instead of running into the turn clip (G8).
				visual.play_at(&"vent_hurt", manifest.clip(&"vent_hurt").ticks - 1)
				visual.finished = true


func _apply_facing() -> void:
	visual.facing = facing
	_shield_light.position.x = facing * body_size.x * 0.45
	_vent_light.position.x = -facing * body_size.x * 0.45


## Shield flares on the tell's flash; the vent glows while exposed (turn),
## on a front hit (hint) and flickers faster through the overload.
func _update_lights() -> void:
	var tell := state == State.TELL
	_shield_light.energy = (1.8 if visual.event_active(&"flash_amber") else 0.6) if tell else 0.0
	if shield_flash > 0.0:
		_shield_light.energy = maxf(_shield_light.energy, shield_flare_energy)
	var vent := vent_flash > 0.0 or (state == State.TURN and visual.event_active(&"weak_point"))
	if state == State.DEAD:
		var t := clampf(state_time / manifest.seconds(manifest.clip(&"death").ticks), 0.0, 1.0)
		var period := lerpf(0.5, 0.08, t)
		vent = visual.event_active(&"overload") and fmod(state_time, period) < period * 0.5
	_vent_light.energy = 1.4 if vent else 0.0


func refresh_visibility() -> void:
	visible = state != State.GONE and world.current_layer == layer_id


## Common enemy interface ------------------------------------------------

func is_hittable() -> bool:
	return not dormant and state not in [State.DEAD, State.FALLING, State.GONE] and visible


func hurtbox() -> Rect2:
	return Rect2(global_position - body_size / 2.0, body_size)


## True when Elias is behind it: the vent is the only weak point.
func weak_point_open() -> bool:
	return _from_behind(world.player.global_position)


func _from_behind(at: Vector2) -> bool:
	return signf(at.x - global_position.x) == -facing


## Front: no damage, the shield blocks (vent hint). Rear: damage, with the
## vent bursting (G8); calm it flinches in vent_hurt, busy it keeps going.
func take_hit(amount: int, from: Vector2) -> bool:
	if not is_hittable() or amount <= 0:
		return false
	if not _from_behind(from):
		vent_flash = 0.5
		_block()
		return false
	health = maxi(0, health - amount)
	rear_hit.emit()
	visual.flash_white(1.0)
	_vent_burst()
	if health == 0:
		_die()
	elif state in [State.GUARD, State.ADVANCE, State.RECOVER]:
		visual.play(&"vent_hurt", true)
	return true


## The block clip when calm; busy (tell, bash, turn, search, stagger) it
## keeps going and the shield flares with white sparks instead (G7).
func _block() -> void:
	if state in [State.GUARD, State.ADVANCE, State.RECOVER]:
		visual.play(&"block", true)
		return
	shield_flash = shield_flare_seconds
	world.fx.sparks(global_position + Vector2(facing * body_size.x * 0.5, -body_size.y * 0.1), Vector2(facing, -0.4), shield_spark)


## Sparks and a puff of steam out of the rear vent, and its light (G8).
func _vent_burst() -> void:
	vent_flash = maxf(vent_flash, vent_flare_seconds)
	var vent := global_position + Vector2(-facing * body_size.x * 0.5, -body_size.y * 0.15)
	world.fx.sparks(vent, Vector2(-facing, -0.5), vent_spark)
	world.fx.steam(vent, Vector2(-facing * 0.5, -1.0))


## Point on Elias's body edge that faces the Bulwark, at mid height.
func _contact_on(player: EchoPlayer) -> Vector2:
	var body := player.hurt_rect()
	return Vector2(body.position.x if global_position.x < body.get_center().x else body.end.x, body.get_center().y)


## Push: from the front it bounces off the shield (&"block": block clip or
## shield flare, G7); from behind a stagger that can shove it (&"stagger").
## &"" when it cannot be pushed.
func stagger(from: Vector2) -> StringName:
	if not is_hittable():
		return &""
	if not _from_behind(from):
		vent_flash = 0.5
		_block()
		return &"block"
	_set_state(State.STAGGER)
	velocity.x = signf(global_position.x - from.x) * scaled(stagger_speed)
	return &"stagger"


func _die() -> void:
	_set_state(State.DEAD)
	died_at.emit(global_position)


func _explode() -> void:
	if state == State.GONE:
		return
	mark_cleared()
	if world.has_method("hound_exploded"):
		world.hound_exploded(self, global_position + Vector2(0, body_size.y / 2.0), scaled(explosion_radius), explosion_damage)

func mark_cleared() -> void:
	_set_state(State.GONE)
	hide()
	collision_layer = 0
	collision_mask = 0



func action_state() -> StringName:
	return [&"guard", &"advance", &"turn", &"tell", &"bash", &"recover", &"stagger", &"dead", &"falling", &"gone", &"search"][state]


func reset_enemy() -> void:
	if holding_slot:
		holding_slot = false
		world.release_melee_slot(self)
	state = State.GUARD
	state_time = 0.0
	health = max_health
	facing = -1
	position = home
	velocity = Vector2.ZERO
	EnemyBody.make_solid(self, layer_id)
	if is_instance_valid(world.player):
		EnemyBody.unghost(self, world.player)
	show()
	visual.play(&"idle", true)
	_apply_facing()
	reset_physics_interpolation()
