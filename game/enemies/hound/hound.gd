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
## release_melee_slot(hound), melee_slot_free(), chase_span(at),
## hound_exploded(hound, at, radius, damage) and the feel hooks
## impact(at, direction, strength) / shake(amount).
##
## Bodies and the hunt (quick spec enemy-solid-bodies-and-room-chase,
## 2026-10-28): the body is solid to Elias and other enemies (EnemyBody);
## once it has seen Elias it hunts him through its room and never gives up;
## while he is in Memory or out of the room it searches where he was last.

signal state_changed(state: StringName)
signal died_at(at: Vector2)

enum State { GUARD, CHASE, WAIT, TELL, ATTACK, PIN, WHIFF, RECOVER, HURT, STAGGER, DEAD, GONE, DORMANT, SHOCKED, SEARCH }

@export_file("*.json") var manifest_path := "res://assets/characters/hound/manifest.json"
@export var max_health := 4
## Art height the distances below were tuned for.
@export var reference_art_height := 47.0
@export var detect_range := 420.0
@export var detect_height := 140.0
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
@export var body_ratio := Vector2(1.66, 0.78)
@export var layer_id := 0
## Encounter this hound belongs to; Elias's death restarts only that encounter.
@export var encounter: StringName = &""
## Starts asleep (visor dark) until wake() is called (C2 lights-on).
@export var dormant := false
## Stun from an electrified puddle (level doc C2): seconds, weak point open.
@export var shock_duration := 1.5
@export_group("Body and hunt")
## Room x range it never leaves; zero takes the world's room around home.
@export var chase_span := Vector2.ZERO
## Searching: prowl this far either side of where it stops (canvas px, not
## scaled; 0 waits in place).
@export var prowl_radius := 60.0
## Closer than this to the last known position counts as there (canvas px).
@export var search_arrive := 8.0
## Stops this short of another enemy's body instead of running into it.
@export var queue_gap := 10.0
## Sideways speed off a head it landed on (canvas px/s).
@export var head_slide_speed := 360.0
## Touching Elias's body counts as the pounce reaching him (canvas px).
@export var contact_pad := 3.0
@export_group("Hit reactions")
## Quick spec hound-interaction-pass-2026-10-28 G3: hit-stop when the
## pounce pins Elias, and the feel of each bite of the pin (pin_bite).
@export var pin_hit_stop_ticks := 5
@export var bite_hit_stop_ticks := 2
@export var bite_spark := 0.5
@export var bite_trauma := 0.15
## Flash when thrown off by K (G3), when a push meets the weak-point window
## and does not move it (G10), and when a strike or push meets it asleep (G12).
@export var thrown_flash := 0.5
@export var brace_flash := 0.4
@export var asleep_flash := 0.3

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
## Where Elias was last seen in its room (x); a search goes there.
var last_known_x := 0.0
## Room x range (unshrunk), resolved on the first physics step.
var room_span := Vector2.ZERO
var _search_arrived := false
var _step_hop_left := 0.0
var _pack_vault_target: CharacterBody2D
var _prowl_center := 0.0
var _prowl_dir := 1
## Rising from dormant: it stands guard after, it does not hunt yet.
var _waking := false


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
	EnemyBody.make_solid(self, layer_id)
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
	_step_hop_left=maxf(0,_step_hop_left-delta)
	if _step_hop_left<=0 or (is_on_floor() and velocity.y>=0):
		_step_hop_left=0
		_pack_vault_target=null
	visible = world.current_layer == layer_id
	var player: EchoPlayer = world.player
	if room_span == Vector2.ZERO:
		room_span = EnemyBody.room(world, home, chase_span)
	EnemyBody.sync_mask(self, layer_id, world.current_layer == layer_id)
	var crowd_speed:=EnemyBody.separation_speed(self,delta) if state!=State.PIN else NAN
	if not is_nan(crowd_speed):
		_step_hop_left=0
		_pack_vault_target=null
		if state in [State.TELL,State.ATTACK]: _set_state(State.CHASE)
	if state != State.DEAD and position.y > world.kill_y:
		_set_state(State.GONE)
		hide()
		return
	# Hunting: Elias in the Present and in its room. It always knows where
	# he is then; sight only matters for the first detection.
	var reach := _in_reach(player)
	if reach:
		last_known_x = player.global_position.x
	match state:
		State.GUARD:
			velocity.x = move_toward(velocity.x, 0, 900 * delta)
			if reach and (_can_see(player, scaled(detect_range)) or EnemyBody.pack_alerted(self)):
				_set_state(State.CHASE)
		State.CHASE:
			if not reach:
				_search()
			else:
				_face(player.global_position.x)
				var gap := absf(player.global_position.x - global_position.x)
				if _step_hop_left>0:
					velocity.x=facing*scaled(run_speed)
				elif _begin_pack_vault():
					pass
				elif _begin_step_hop():
					pass
				elif gap <= scaled(pounce_range) and is_on_floor() and EnemyBody.head_side(self)==0 and not EnemyBody.enemy_between(self,player):
					if world.claim_melee_slot(self):
						holding_slot = true
						_start_tell(player)
					else:
						_set_state(State.WAIT)
				else:
					# Queued behind another body: stand, don't run in place.
					velocity.x = facing * scaled(run_speed) if _floor_ahead() and not _queued(facing) else 0.0
					visual.play(&"run" if velocity.x != 0.0 else &"idle")
		State.WAIT:
			if not reach:
				_search()
			else:
				_face(player.global_position.x)
				var gap := absf(player.global_position.x - global_position.x)
				var away := 0
				if gap < scaled(wait_distance) - 12: away = -facing
				elif gap > scaled(wait_distance) + 40: away = facing
				var free_way := away != 0 and _floor_ahead(away) and not _queued(away)
				velocity.x = away * scaled(run_speed) * 0.5 if free_way else 0.0
				if gap <= scaled(pounce_range) and EnemyBody.head_side(self)==0 and not EnemyBody.enemy_between(self,player) and world.claim_melee_slot(self):
					holding_slot = true
					_start_tell(player)
				elif world.melee_slot_free():
					# The slot came free: close in to take it (B8).
					_set_state(State.CHASE)
		State.TELL:
			velocity.x = 0
			# Switching layers voids the tell (GDD C1 rule 4).
			if not _target_valid(player):
				_search()
		State.SEARCH:
			if reach:
				_set_state(State.CHASE)
			else:
				_prowl()
		State.ATTACK:
			if airborne_attack and state_time>1.8:
				_land_whiff()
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
		var off := EnemyBody.head_side(self)
		if not is_nan(crowd_speed):
			velocity.x=crowd_speed
		elif off != 0:
			velocity.x = off * head_slide_speed
		elif is_on_floor() and _step_hop_left<=0 and state in [State.CHASE,State.SEARCH,State.WAIT]:
			velocity.x=EnemyBody.follow_speed(self,velocity.x,delta,queue_gap)
		velocity.y += gravity * size_scale * delta
		move_and_slide()
		EnemyBody.after_move(self, player, hurtbox())
		EnemyBody.keep_in(self, _span())
		if state in [State.CHASE,State.SEARCH,State.WAIT]:
			visual.play(&"run" if absf(get_real_velocity().x)>5 else &"idle")
	_update_tell_light()
	visual.facing = int(signf(crowd_speed)) if not is_nan(crowd_speed) and not is_zero_approx(crowd_speed) else facing
	visual.step()


func _can_see(player: EchoPlayer, reach: float) -> bool:
	if not _target_valid(player):
		return false
	var offset := player.global_position - global_position
	return absf(offset.x) <= reach and absf(offset.y) <= scaled(detect_height) and world.has_clear_line(global_position, player.global_position, layer_id)


func _target_valid(player: EchoPlayer) -> bool:
	return is_instance_valid(player) and player.health > 0 and world.current_layer == layer_id


## Elias can be hunted: alive, in its layer and inside its room.
func _in_reach(player: EchoPlayer) -> bool:
	return _target_valid(player) and player.global_position.x >= room_span.x and player.global_position.x <= room_span.y


## Where its centre may go: the room shrunk by half its width.
func _span() -> Vector2:
	return Vector2(room_span.x + body_size.x / 2.0, room_span.y - body_size.x / 2.0)


func _queued(direction: int) -> bool:
	return EnemyBody.enemy_ahead(self, direction, queue_gap)


func _begin_step_hop() -> bool:
	if get_meta("pack_recovering",false) or not is_on_floor() or EnemyBody.head_side(self)!=0 or not EnemyBody.wall_ahead(self,facing) or _queued(facing): return false
	var rise := EnemyBody.step_height(self,facing)
	if rise<=0: return false
	velocity=Vector2(facing*scaled(run_speed),-sqrt(2*gravity*size_scale*(rise+22)))
	_step_hop_left=0.7
	return true


func _begin_pack_vault() -> bool:
	if not is_on_floor() or EnemyBody.head_side(self)!=0: return false
	var gunner := EnemyBody.stationary_gunner_ahead(self,facing)
	if gunner==null: return false
	if not EnemyBody.vault_landing_clear(self,gunner,facing): return false
	var rise: float=maxf(120,gunner.body_size.y+55)
	if test_move(global_transform,Vector2(0,-rise)): return false
	velocity=Vector2(facing*scaled(run_speed),-sqrt(2*gravity*size_scale*rise))
	_step_hop_left=0.9
	_pack_vault_target=gunner
	return true


## Elias left its reach: the attack in progress is void, it goes searching
## where he was last (spec C2).
func _search() -> void:
	_search_arrived = false
	_set_state(State.SEARCH)


## Runs to the last known position (inside the room), then prowls around
## where it stopped until Elias is back.
func _prowl() -> void:
	var span := _span()
	var goal := clampf(last_known_x, span.x, span.y)
	var can_step := func(dir: int) -> bool: return _floor_ahead(dir) and not _queued(dir) and global_position.x + dir * 4.0 >= span.x and global_position.x + dir * 4.0 <= span.y
	if not _search_arrived:
		var dir := 1 if goal > global_position.x else -1
		if absf(goal - global_position.x) <= search_arrive or not can_step.call(dir):
			_search_arrived = true
			_prowl_center = global_position.x
			_prowl_dir = dir
		else:
			facing = dir
			velocity.x = dir * scaled(run_speed)
			visual.play(&"run")
			return
	var step := EnemyBody.prowl_direction(global_position.x, _prowl_center, prowl_radius, _prowl_dir, can_step)
	if step != 0:
		_prowl_dir = step
		facing = step
	velocity.x = step * scaled(run_speed) * 0.5
	visual.play((&"prowl" if manifest.has_clip(&"prowl") else &"run") if step != 0 else &"idle")


func _face(x: float) -> void:
	if absf(x - global_position.x) > 2:
		facing = 1 if x > global_position.x else -1


func _floor_ahead(direction: int = 0) -> bool:
	var dir := direction if direction != 0 else facing
	var origin := global_position + Vector2(dir * body_size.x * 0.6, body_size.y * 0.3)
	var drop := 140.0 if state in [State.CHASE,State.WAIT] and _target_valid(world.player) and world.player.hurt_rect().end.y>global_position.y+body_size.y/2+16 else 0.0
	var ray := PhysicsRayQueryParameters2D.create(origin, origin + Vector2(0, body_size.y+drop), 1 << layer_id)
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
	if next in [State.HURT,State.STAGGER,State.DEAD,State.GONE,State.SHOCKED]:
		_step_hop_left=0
		_pack_vault_target=null
	if next not in [State.TELL,State.ATTACK] and holding_slot:
		holding_slot = false
		world.release_melee_slot(self)
	var unpinning := state == State.PIN and next != State.PIN
	state = next
	if unpinning:
		_unpin_body()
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
		State.CHASE, State.SEARCH: visual.play(&"run")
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
		&"pin_bite":
			# The bite lands on Elias's pin damage tick (both every 60 ticks).
			if state == State.PIN and world.get("fx"):
				var mouth := global_position + Vector2(facing * body_size.x * 0.5, body_size.y * 0.15)
				world.fx.sparks(mouth, Vector2(facing, -0.4), bite_spark)
				world.fx.hit_stop(bite_hit_stop_ticks)
				world.shake(bite_trauma)
		&"despawn":
			mark_cleared()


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
		&"recover", &"wake":
			if state == State.RECOVER:
				# Woken from dormant it stands guard; otherwise back to the hunt.
				_set_state(State.GUARD if _waking else State.CHASE)
				_waking = false
		&"hurt":
			if state == State.HURT:
				_set_state(State.CHASE)


## Hound pivot offset from Elias's during the pin (manifest, art px).
func _pin_offset() -> Vector2:
	var raw: Array = manifest.raw.get("clips", {}).get("pin", {}).get("elias_offset_art_px", [0, 0])
	return Vector2(raw[0], raw[1]) * visual.art_scale


func _try_pin(player: EchoPlayer) -> void:
	if not _target_valid(player) or player.pinned_by != null:
		return
	# The bodies are solid: touching Elias is the pounce reaching him (B7).
	if not hurtbox().grow(contact_pad).intersects(player.hurt_rect()):
		return
	if player.invulnerability > 0 or player.dodge_guarded():
		return
	player.take_damage(pounce_damage, global_position)
	if player.health <= 0:
		_land_whiff()
		return
	# The pin is the one allowed overlap (B6).
	EnemyBody.ghost(self, player)
	player.apply_pin(self)
	velocity = Vector2.ZERO
	_set_state(State.PIN)
	if world.has_method("impact"):
		world.impact(player.global_position, Vector2(facing, 0), 0.8)
	if world.get("fx"):
		world.fx.hit_stop(pin_hit_stop_ticks)


func _land_whiff() -> void:
	airborne_attack = false
	_set_state(State.WHIFF)
	visual.play(&"whiff", true)


## The pin's overlap ends with it: the hound steps out beside Elias at once,
## on the side it stands on; against a wall they pass through each other
## until apart (B6).
func _unpin_body() -> void:
	var player: EchoPlayer = world.player
	if is_instance_valid(player):
		EnemyBody.unpin(self, player, hurtbox(), 1 if global_position.x >= player.global_position.x else -1)


## Elias pressed push while pinned: thrown off, then a short stagger.
func break_pin(from: Vector2) -> void:
	if state != State.PIN:
		return
	var away := signf(global_position.x - from.x)
	if away == 0: away = facing
	_set_state(State.STAGGER)
	visual.play(_stagger_clip(), true)
	visual.flash_white(thrown_flash)
	velocity = Vector2(away * scaled(thrown_speed.x), scaled(thrown_speed.y))
	if world.has_method("pin_broken"):
		world.pin_broken(global_position, Vector2(away, -0.5))


func _stagger_clip() -> StringName:
	return &"stagger" if manifest.has_clip(&"stagger") else &"hurt"


## Player body rectangle in world space.
func player_box(player: EchoPlayer) -> Rect2:
	return Rect2(player.global_position - player.body_size / 2.0, player.body_size)


## Hurtbox (and pounce hitbox) in world space.
func hurtbox() -> Rect2:
	return Rect2(global_position - body_size / 2.0, body_size)


## Asleep it can be struck, but nothing gets through (take_hit refuses).
func is_hittable() -> bool:
	return state not in [State.DEAD, State.GONE] and visible


## True while the whiff's flank battery is exposed (weak_point event).
func weak_point_open() -> bool:
	return (state == State.WHIFF and visual.event_active(&"weak_point")) or state == State.SHOCKED


## Lying low with the visor dark until [method wake] (C2 lights-on).
func _sleep() -> void:
	_set_state(State.DORMANT)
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
	_waking = true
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
## Returns true, except asleep: the strike bounces off like off a shield
## and it neither wakes nor takes damage (GDD C1 rule 3, quick spec G12).
func take_hit(amount: int, from: Vector2) -> bool:
	if not is_hittable() or amount <= 0:
		return false
	if state == State.DORMANT:
		visual.flash_white(asleep_flash)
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


## Push (K): stagger and displacement, no damage (rule 7). Returns what the
## push did: &"stagger"; &"brace" in the weak-point window, where it does
## not move (rule 8) and only flashes (G10); &"block" asleep, where the push
## bounces off (G12); &"" when it cannot be pushed.
func stagger(from: Vector2) -> StringName:
	if not is_hittable():
		return &""
	if state == State.DORMANT:
		visual.flash_white(asleep_flash)
		return &"block"
	if weak_point_open():
		visual.flash_white(brace_flash)
		return &"brace"
	if state == State.PIN:
		break_pin(from)
		return &"stagger"
	var away := signf(global_position.x - from.x)
	if away == 0: away = -facing
	_set_state(State.STAGGER)
	visual.play(_stagger_clip(), true)
	velocity = Vector2(away * scaled(stagger_speed), -scaled(65.0))
	return &"stagger"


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
	elif state == State.DEAD and visual.clip_name == &"death":
		# The manifest keeps death -> explosion fixed at 192 ticks. Warn from
		# the first death frame as well as throughout its authored overload.
		var frame: Dictionary = visual.current().frames[manifest.frame_at(&"death", visual.tick)]
		glow = 1.2 if frame.drawing == "death_overload" else 0.25
	elif weak_point_open():
		glow = 0.5 if state == State.WHIFF else 0.9 * (0.6 + 0.4 * sin(state_time * 40.0))
	tell_light.energy = glow
	tell_light.enabled = glow > 0.0 and visible


## Gameplay state name for tests and HUD hooks.
func action_state() -> StringName:
	return [&"guard", &"chase", &"wait", &"tell", &"attack", &"pin", &"whiff", &"recover", &"hurt", &"stagger", &"dead", &"gone", &"dormant", &"shocked", &"search"][state]


## Common enemy interface (SliceWorld): encounter restart.
func reset_enemy() -> void:
	reset_hound()


func mark_cleared() -> void:
	_set_state(State.GONE)
	hide()
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)


## Back to the spawn point in GUARD (encounter restart).
func reset_hound() -> void:
	_step_hop_left=0
	_pack_vault_target=null
	if holding_slot:
		holding_slot = false
		world.release_melee_slot(self)
	position = home
	velocity = Vector2.ZERO
	health = max_health
	facing = -1
	EnemyBody.make_solid(self, layer_id)
	if is_instance_valid(world.player):
		EnemyBody.unghost(self, world.player)
	_waking = false
	_search_arrived = false
	set_physics_process(true)
	show()
	state = State.GUARD
	visual.emissive_gain = 1.0
	visual.play(&"idle", true)
	reset_physics_interpolation()
