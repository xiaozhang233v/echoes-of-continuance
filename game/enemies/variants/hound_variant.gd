class_name HoundVariant
extends CharacterBody2D
## Hound variants (design/gdd/enemies.md C2): Scout, Arc and Gun, animated
## from their own manifests (clips locked 2026-10-27; tells, attacks and
## recoveries last exactly their clips). The Arc's exported discharge ring
## is not drawn: its discharge is jagged bolts (ArcBolt), and its death
## field crawls along the floor (lead 2026-10-27: no AI-looking rings).
## - Scout: fastest; short amber tell, a quick bite (no pin), then hops back;
##   any hit or push shatters it; now and then throws a smoke canister that
##   bursts where it lands (smoke blocks sight; amber tells read through it).
## - Arc: coil-charge tell, then a discharge that hurts and paralyses within
##   the manifest's hit radius; no weak point, low health; its death clip
##   leaves a 5 s arc field that hurts and paralyses Elias and other enemies.
## - Gun: ranged only, never touches; keeps its distance and walks back;
##   plants (the tell), fires a volley of shells on the clip's fire events
##   (walls stop them, the slide's protection passes, every other shell of
##   the volley hits Elias: shot reaction spec 2026-10-28); the reload's
##   weak_point window takes hits without hurt or knockback; volleys are at
##   least gun_volley_gap apart. No melee slot.
## Distances are authored for [member reference_art_height] (65 px set).
## Bodies and the hunt (quick spec 2026-10-28): solid like every enemy
## (EnemyBody); once it has seen Elias it hunts him through its room; while
## he is in Memory or out of the room it searches where he was last (the
## Gun holds its ground facing there).

enum Kind { SCOUT, ARC, GUN }
enum State { GUARD, CHASE, TELL, ATTACK, RECOVER, RETREAT, HURT, STAGGER, DEAD, GONE, THROW, SEARCH, DORMANT }

const MANIFESTS := ["res://assets/characters/scout/manifest.json", "res://assets/characters/arc/manifest.json", "res://assets/characters/gun/manifest.json"]
const TELL_CLIP: Array[StringName] = [&"bite_tell", &"charge", &"plant"]
const ATTACK_CLIP: Array[StringName] = [&"bite", &"discharge", &"volley"]
const RECOVER_CLIP: Array[StringName] = [&"retreat", &"recover", &"reload"]

@export var kind := Kind.SCOUT
## Empty: the kind's manifest from MANIFESTS.
@export_file("*.json") var manifest_path := ""
@export var layer_id := 0
@export var encounter: StringName = &""
@export var reference_art_height := 65.0
@export_group("Tuning")
## Health per kind (GDD: small integers; Formulas not written: provisional).
@export var health_by_kind := PackedInt32Array([1, 2, 3])
@export var run_speed_by_kind := PackedFloat32Array([300.0, 210.0, 150.0])
@export var detect_range := 640.0
@export var detect_height := 160.0
## Close enough that the lunge meets Elias inside the bite's hit ticks.
@export var scout_bite_range := 100.0
@export var scout_lunge_speed := 520.0
@export var scout_smoke_interval := 6.0
## Seconds the canister flies before it bursts.
@export var canister_flight := 0.5
@export var smoke_seconds := 3.0
@export var smoke_radius := 90.0
## Distance at which the Arc stops to charge: inside its discharge reach
## (the manifest's radius plus Elias's half width).
@export var arc_range := 80.0
## Discharge reach when the manifest gives no radius_art_px.
@export var arc_radius := 76.0
@export var paralyse_seconds := 0.6
@export var field_seconds := 5.0
@export var field_radius := 110.0
@export var gun_min_distance := 360.0
@export var gun_max_distance := 640.0
@export var slug_speed := 520.0
## Shot reaction (design/quick-specs/elias-shot-reaction-2026-10-28.md):
## seconds from a volley's last shell to the next volley's first; after the
## reload the Gun aims in place until its plant can end on time.
@export var gun_volley_gap := 2.5
## Hit-stop ticks when a shell hits Elias: the volley's first hit, then each
## later one (the volley keeps hitting through his post-hit protection).
@export var shell_hit_stop_ticks := 6
@export var shell_follow_hit_stop_ticks := 3
@export var shell_trauma := 0.45
## Spark of a shell stopped by protection from something else (knockdown,
## respawn, another enemy's hit): it bursts on him without damage.
@export var shell_blocked_spark := 0.35
## Quick spec hound-interaction-pass-2026-10-28: hit-stop of a Scout bite
## (G4), hit-stop and shake of an Arc discharge that paralyses Elias (G1),
## the spark of a bite stopped by his protection from another hit (G4), and
## the flash of a push that meets the reload window and does not move it (G10).
@export var bite_hit_stop_ticks := 3
@export var paralyse_hit_stop_ticks := 4
@export var paralyse_trauma := 0.3
@export var blocked_spark := 0.35
@export var brace_flash := 0.4
@export var damage := 1
@export var gravity := 2400.0
@export var hurt_knockback := 160.0
@export var stagger_seconds := 0.3
@export var stagger_speed := 240.0
@export_group("Body and hunt")
## Room x range it never leaves; zero takes the world's room around home.
@export var chase_span := Vector2.ZERO
## Searching: prowl this far either side of where it stops (canvas px). The
## variants have no prowl clip, so they wait in place by default.
@export var prowl_radius := 0.0
## Closer than this to the last known position counts as there (canvas px).
@export var search_arrive := 8.0
## Stops this short of another enemy's body instead of running into it.
@export var queue_gap := 10.0
## Sideways speed off a head it landed on (canvas px/s).
@export var head_slide_speed := 360.0

var world: Node
var visual: ClipPlayer
var manifest: SpriteManifest
var state: State = State.GUARD
var health := 1
var facing := -1
var home := Vector2.ZERO
var body_size := Vector2(60, 50)
var size_scale := 1.0
var state_time := 0.0
var holding_slot := false
var _light: PointLight2D
var _smoke_timer := 0.0
var _hit_done := false
## Arc discharge reach 0..1 over the attack, and its live bolts (local px).
var _reach := 0.0
var _bolts: Array[PackedVector2Array] = []
var _rng := RandomNumberGenerator.new()
## Gun: seconds since its last shell left, and the current volley's shared
## hit count (its first hit stops longer than the rest).
var _since_volley := INF
var _volley := {}
## Where Elias was last seen in its room (x); a search goes there.
var last_known_x := 0.0
## Room x range (unshrunk), resolved on the first physics step.
var room_span := Vector2.ZERO
var _search_arrived := false
var _prowl_center := 0.0
var _prowl_dir := 1


func _ready() -> void:
	manifest = SpriteManifest.load_from(manifest_path if not manifest_path.is_empty() else MANIFESTS[kind])
	if manifest == null:
		return
	size_scale = manifest.art_height / reference_art_height if manifest.art_height > 0 else 1.0
	body_size = (Vector2(manifest.art_height, manifest.art_height) * Vector2(1.05, 0.78)).round()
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
	EnemyBody.make_solid(self, layer_id)
	_light = PointLight2D.new()
	_light.texture = preload("res://core/feel/light_radial.tres")
	_light.color = Color("e8a23a")
	_light.texture_scale = 0.35 * size_scale
	_light.position = Vector2(-body_size.x * 0.35, -body_size.y * 0.15)
	add_child(_light)
	health = health_by_kind[kind]
	home = position
	_rng.seed = int(absf(position.x)) + kind


func setup(owner_world: Node) -> void:
	world = owner_world


func scaled(value: float) -> float:
	return value * size_scale


## The Arc's discharge reach: the manifest hit radius, else [member arc_radius].
func discharge_radius() -> float:
	var hit := manifest.first_event(&"discharge", &"hit")
	return float(hit.get("radius_art_px", arc_radius)) * visual.art_scale


func _physics_process(delta: float) -> void:
	if manifest == null or world == null or state == State.GONE:
		return
	state_time += delta
	_since_volley += delta
	refresh_visibility()
	var player: EchoPlayer = world.player
	if room_span == Vector2.ZERO:
		room_span = EnemyBody.room(world, home, chase_span)
	EnemyBody.sync_mask(self, layer_id, world.current_layer == layer_id)
	var crowd_speed:=EnemyBody.separation_speed(self,delta)
	if not is_nan(crowd_speed) and state in [State.TELL,State.ATTACK,State.THROW]: _set_state(State.CHASE)
	var valid := _target_valid(player)
	# Hunting: Elias in the Present and in its room; it always knows where.
	var reach := _in_reach(player)
	if reach:
		last_known_x = player.global_position.x
	var dx: float = player.global_position.x - global_position.x if valid else 0.0
	var speed := scaled(run_speed_by_kind[kind])
	match state:
		State.DORMANT:
			velocity.x = 0.0
		State.GUARD:
			velocity.x = move_toward(velocity.x, 0, 900 * delta)
			if reach and (_can_see(player, scaled(detect_range)) or EnemyBody.pack_alerted(self)):
				_set_state(State.CHASE)
		State.CHASE:
			if not reach:
				_search()
			elif not is_nan(crowd_speed):
				velocity.x=0
			else:
				_face(player.global_position.x)
				_chase(player, dx, speed, delta)
		State.SEARCH:
			if reach:
				_set_state(State.CHASE)
			else:
				_prowl(speed)
		State.TELL, State.THROW:
			velocity.x = 0
			if not valid:
				_search()
		State.ATTACK:
			_attack(player)
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0, 1600 * delta)
		State.RETREAT:
			velocity.x = -facing * speed if _floor_ahead(-facing) else 0.0
		State.HURT:
			velocity.x = move_toward(velocity.x, 0, 700 * delta)
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0, 500 * delta)
			if state_time >= stagger_seconds:
				_set_state(State.CHASE)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0, 900 * delta)
	if position.y > world.kill_y:
		mark_cleared()
		return
	var off := EnemyBody.head_side(self)
	if not is_nan(crowd_speed):
		velocity.x=crowd_speed
	elif off != 0:
		velocity.x = off * head_slide_speed
	elif is_on_floor() and state in [State.CHASE,State.SEARCH,State.RETREAT]:
		velocity.x=EnemyBody.follow_speed(self,velocity.x,delta,queue_gap)
	velocity.y += gravity * delta
	move_and_slide()
	EnemyBody.after_move(self, player, hurtbox())
	EnemyBody.keep_in(self, _span())
	if state in [State.CHASE, State.SEARCH]:
		_play_locomotion()
	_update_light()
	visual.facing = facing
	visual.step()
	queue_redraw()


func _target_valid(player: EchoPlayer) -> bool:
	return is_instance_valid(player) and player.health > 0 and world.current_layer == layer_id


## Elias can be hunted: alive, in its layer and inside its room.
func _in_reach(player: EchoPlayer) -> bool:
	return _target_valid(player) and player.global_position.x >= room_span.x and player.global_position.x <= room_span.y


## Where its centre may go: the room shrunk by half its width.
func _span() -> Vector2:
	return Vector2(room_span.x + body_size.x / 2.0, room_span.y - body_size.x / 2.0)


## Free to take a step in [param direction]: floor, no enemy body right
## there, still inside the room.
func _can_step(direction: int) -> bool:
	var next := global_position.x + direction * 4.0
	return _floor_ahead(direction) and not EnemyBody.enemy_ahead(self, direction, queue_gap) and next >= _span().x and next <= _span().y


## Elias left its reach: the attack in progress is void, it goes searching
## where he was last (spec C2).
func _search() -> void:
	_search_arrived = false
	_set_state(State.SEARCH)


## Runs to the last known position (inside the room) and waits or prowls
## there; the Gun holds its ground facing it (its keep-range rule stands).
func _prowl(speed: float) -> void:
	var span := _span()
	var goal := clampf(last_known_x, span.x, span.y)
	if kind == Kind.GUN:
		_face(goal)
		velocity.x = 0.0
		return
	if not _search_arrived:
		var dir := 1 if goal > global_position.x else -1
		if absf(goal - global_position.x) <= search_arrive or not _can_step(dir):
			_search_arrived = true
			_prowl_center = global_position.x
			_prowl_dir = dir
		else:
			facing = dir
			velocity.x = dir * speed
			return
	var step := EnemyBody.prowl_direction(global_position.x, _prowl_center, prowl_radius, _prowl_dir, _can_step)
	if step != 0:
		_prowl_dir = step
		facing = step
	velocity.x = step * speed * 0.5


func _can_see(player: EchoPlayer, reach: float) -> bool:
	if not _target_valid(player):
		return false
	var offset := player.global_position - global_position
	return absf(offset.x) <= reach and absf(offset.y) <= scaled(detect_height) and world.has_clear_line(global_position, player.global_position, layer_id)


func _face(x: float) -> void:
	if absf(x - global_position.x) > 2:
		facing = 1 if x > global_position.x else -1


func _floor_ahead(direction: int) -> bool:
	var origin := global_position + Vector2(direction * body_size.x * 0.6, body_size.y * 0.3)
	var drop := 140.0 if state==State.CHASE and _target_valid(world.player) and world.player.hurt_rect().end.y>global_position.y+body_size.y/2+16 else 0.0
	var ray := PhysicsRayQueryParameters2D.create(origin, origin + Vector2(0, body_size.y+drop), 1 << layer_id)
	ray.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _chase(player: EchoPlayer, dx: float, speed: float, delta: float) -> void:
	var gap := absf(dx)
	match kind:
		Kind.SCOUT:
			_smoke_timer += delta
			if _smoke_timer >= scout_smoke_interval and gap < scaled(detect_range) * 0.8 and is_on_floor():
				_smoke_timer = 0.0
				_set_state(State.THROW)
			elif gap <= scaled(scout_bite_range) and is_on_floor():
				_take_slot_or_hold()
			else:
				velocity.x = facing * speed if _can_step(facing) else 0.0
		Kind.ARC:
			if gap <= scaled(arc_range) and is_on_floor():
				_take_slot_or_hold()
			else:
				velocity.x = facing * speed if _can_step(facing) else 0.0
		Kind.GUN:
			# Ranged: keep between min and max distance; no melee slot (rule 10).
			if gap < scaled(gun_min_distance):
				velocity.x = -facing * speed if _can_step(-facing) else 0.0
			elif gap > scaled(gun_max_distance):
				velocity.x = facing * speed if _can_step(facing) else 0.0
			else:
				velocity.x = 0.0
				if is_on_floor() and volley_ready() and world.has_clear_line(global_position, player.global_position, layer_id):
					_set_state(State.TELL)


## In range: tell if the melee slot is free, else hold here (bodies are
## solid: it waits its turn instead of pressing into Elias, B8).
func _take_slot_or_hold() -> void:
	if world.claim_melee_slot(self):
		holding_slot = true
		_set_state(State.TELL)
	else:
		velocity.x = 0.0


## Run, walk or walk back with the body's motion; idle when standing.
func _play_locomotion() -> void:
	if absf(get_real_velocity().x) < 5.0:
		visual.play(&"idle")
	elif kind == Kind.GUN:
		visual.play(&"walk" if signf(velocity.x) == facing else &"walk_back")
	else:
		visual.play(&"run")


func _attack(player: EchoPlayer) -> void:
	match kind:
		Kind.SCOUT:
			if not _hit_done and visual.event_active(&"hit") and _target_valid(player) and hurtbox().grow(6).intersects(player.hurt_rect()):
				_hit_done = true
				if not player.dodge_guarded():
					var before := player.health
					player.take_damage(damage, global_position)
					if player.health < before:
						world.impact(player.global_position, Vector2(facing, -0.2), 0.4)
						world.fx.hit_stop(bite_hit_stop_ticks)
					else:
						# Stopped by protection from another hit: a small spark
						# on him, no shake (G4).
						world.fx.sparks(_contact_on(player), Vector2(-facing, -0.6), blocked_spark)
		Kind.ARC:
			velocity.x = 0
			var hit := manifest.first_event(&"discharge", &"hit")
			var reach_end := int(hit.get("tick", 0)) + int(hit.get("ticks", 1))
			_reach = clampf(float(visual.tick) / maxf(reach_end, 1), 0.0, 1.0)
			if visual.tick % 3 == 0:
				_strike_bolts(player)
			if not _hit_done and visual.event_active(&"hit"):
				_hit_done = true
				_discharge(global_position, discharge_radius(), true)
		Kind.GUN:
			velocity.x = 0


## Point on Elias's body edge that faces this hound, at mid height.
func _contact_on(player: EchoPlayer) -> Vector2:
	var body := player.hurt_rect()
	return Vector2(body.position.x if global_position.x < body.get_center().x else body.end.x, body.get_center().y)


## Hurts and paralyses Elias within [param radius] (and, for the death
## field, other enemies). Paralysed he plays shocked with arcs on his body
## (quick spec hound-interaction-pass G1).
func _discharge(at: Vector2, radius: float, only_player: bool) -> void:
	var player: EchoPlayer = world.player
	if _target_valid(player) and player.hurt_rect().grow(radius).has_point(at):
		if not player.dodge_guarded() and player.invulnerability <= 0.0:
			if player.paralyse(damage, at, paralyse_seconds):
				world.fx.hit_stop(paralyse_hit_stop_ticks)
				world.shake(paralyse_trauma)
				world.fx.crackle(player, player.body_size, player.paralysis_left(paralyse_seconds))
	if not only_player:
		for enemy in world.enemies:
			if enemy != self and is_instance_valid(enemy) and enemy.is_hittable() and enemy.hurtbox().grow(radius).has_point(at):
				enemy.take_hit(damage, at)
	world.fx.sparks(at + Vector2(0, -10), Vector2.UP, 0.9)


## A shell from the fire event's point toward Elias.
func _fire(event: Dictionary) -> void:
	var player: EchoPlayer = world.player
	if not _target_valid(player):
		return
	var point: Array = event.get("point", [-51, -54])
	var muzzle := visual.global_position + Vector2(point[0] * facing * manifest.art_facing, point[1]) * visual.art_scale
	var slug := Slug.new()
	slug.position = muzzle
	slug.velocity = (player.global_position + Vector2(0, -10) - muzzle).normalized() * scaled(slug_speed)
	slug.world = world
	slug.layer_id = layer_id
	slug.damage = damage
	slug.art = manifest.raw.get("projectiles", {}).get("shell", {})
	slug.base_dir = manifest.base_path
	slug.volley = _volley
	slug.hit_stop_ticks = shell_hit_stop_ticks
	slug.follow_hit_stop_ticks = shell_follow_hit_stop_ticks
	slug.trauma = shell_trauma
	slug.blocked_spark = shell_blocked_spark
	world.add_child(slug)
	world.fx.flash_light(muzzle, Color("e8a23a"), 0.8, 0.06, 0.3)
	_since_volley = 0.0


## True once a new plant would fire its first shell at least
## [member gun_volley_gap] after the last volley's last shell.
func volley_ready() -> bool:
	var plant := manifest.clip(TELL_CLIP[Kind.GUN]) if manifest.has_clip(TELL_CLIP[Kind.GUN]) else {}
	var plant_seconds := float(plant.get("ticks", 0)) / manifest.tick_rate
	return _since_volley + plant_seconds >= gun_volley_gap


## The smoke canister, lobbed toward Elias; it bursts where it lands.
func _throw_canister() -> void:
	var player: EchoPlayer = world.player
	if not _target_valid(player):
		return
	var from := global_position + Vector2(0, -body_size.y * 0.3)
	var to := Vector2(lerpf(global_position.x, player.global_position.x, 0.7), global_position.y + body_size.y / 2.0)
	var can := Canister.new()
	can.position = from
	can.velocity = Vector2((to.x - from.x) / canister_flight, (to.y - from.y) / canister_flight - 0.5 * gravity * canister_flight)
	can.gravity = gravity
	can.world = world
	can.layer_id = layer_id
	can.smoke_radius = scaled(smoke_radius)
	can.smoke_seconds = smoke_seconds
	can.art = manifest.raw.get("projectiles", {}).get("canister", {})
	can.base_dir = manifest.base_path
	world.add_child(can)


func _set_state(next: State) -> void:
	if holding_slot and next not in [State.TELL, State.ATTACK]:
		holding_slot = false
		world.release_melee_slot(self)
	state = next
	state_time = 0.0
	match next:
		State.GUARD:
			visual.play(&"idle")
		State.CHASE, State.SEARCH:
			_play_locomotion()
		State.TELL:
			visual.play(TELL_CLIP[kind], true)
		State.ATTACK:
			_hit_done = false
			_volley = {"hits": 0}
			if kind == Kind.SCOUT:
				velocity.x = facing * scaled(scout_lunge_speed)
			visual.play(ATTACK_CLIP[kind], true)
		State.RECOVER, State.RETREAT:
			visual.play(RECOVER_CLIP[kind], true)
		State.THROW:
			visual.play(&"smoke_throw", true)
		State.HURT, State.STAGGER:
			if manifest.has_clip(&"hurt"):
				visual.play(&"hurt", true)
		State.DEAD:
			visual.play(&"shatter" if kind == Kind.SCOUT else &"death", true)


func _on_event(event: Dictionary) -> void:
	match event.type:
		&"flash_white":
			visual.flash_white(1.0)
		&"fire":
			if state == State.ATTACK and kind == Kind.GUN:
				_fire(event)
		&"spawn":
			if state == State.THROW:
				_throw_canister()
		&"vfx":
			# Arc death: the field appears as the coil bursts.
			if state == State.DEAD and kind == Kind.ARC and world.has_method("add_arc_field"):
				world.add_arc_field(global_position + Vector2(0, body_size.y / 2.0), scaled(field_radius), field_seconds, damage, paralyse_seconds, layer_id)
		&"footstep":
			if world.has_method("dust") and visible:
				world.dust(global_position + Vector2(0, body_size.y / 2.0), 0.3)
		&"despawn":
			mark_cleared()


func _on_clip_finished(clip: StringName) -> void:
	if clip == TELL_CLIP[kind] and state == State.TELL:
		_set_state(State.ATTACK)
	elif clip == ATTACK_CLIP[kind] and state == State.ATTACK:
		_reach = 0.0
		_bolts.clear()
		_set_state(State.RETREAT if kind == Kind.SCOUT else State.RECOVER)
	elif clip == RECOVER_CLIP[kind] and state in [State.RECOVER, State.RETREAT]:
		_set_state(State.CHASE)
	elif clip == &"smoke_throw" and state == State.THROW:
		_set_state(State.CHASE)
	elif clip == &"hurt" and state == State.HURT:
		_set_state(State.CHASE)
	elif clip == &"hurt" and state == State.STAGGER:
		# No stagger clip: hold the hurt's last frame until the stagger ends (G9).
		visual.play_at(&"hurt", manifest.clip(&"hurt").ticks - 1)
		visual.finished = true


func _update_light() -> void:
	var glow := 0.15
	match state:
		State.TELL:
			glow = 1.6 if visual.event_active(&"flash_amber") else 0.4
		State.ATTACK:
			glow = _rng.randf_range(0.9, 1.8) if kind == Kind.ARC else 1.0
		State.RECOVER:
			glow = 0.9 if weak_point_open() else 0.2
		State.DEAD, State.GONE, State.DORMANT:
			glow = 0.0
	_light.energy = glow


## New bolts every few ticks: from the coil on the back to floor points
## within the current reach, and one to Elias when he is inside it.
func _strike_bolts(player: EchoPlayer) -> void:
	_bolts.clear()
	var coil := Vector2(-facing * body_size.x * 0.1, -body_size.y * 0.4)
	var feet := body_size.y / 2.0
	var reach := discharge_radius() * maxf(_reach, 0.15)
	for i in _rng.randi_range(3, 5):
		var to := Vector2(_rng.randf_range(-reach, reach), feet)
		_bolts.append_array(ArcBolt.strike(coil, to, _rng, 0.45))
	if _target_valid(player):
		var local := player.global_position - global_position
		if local.length() <= reach:
			_bolts.append_array(ArcBolt.strike(coil, local, _rng, 0.0))
	if world.get("fx") and not _bolts.is_empty():
		var arc: PackedVector2Array = _bolts[_rng.randi_range(0, _bolts.size() - 1)]
		var contact := arc[arc.size() - 1]
		world.fx.sparks(global_position + contact, Vector2.UP, 0.25)


func _draw() -> void:
	if kind == Kind.ARC and state == State.ATTACK:
		ArcBolt.draw(self, _bolts, _rng.randf_range(0.65, 1.0))


func refresh_visibility() -> void:
	visible = state != State.GONE and world.current_layer == layer_id


## Common enemy interface -------------------------------------------------

func is_hittable() -> bool:
	return state not in [State.DEAD, State.GONE, State.DORMANT] and visible


func hurtbox() -> Rect2:
	return Rect2(global_position - body_size / 2.0, body_size)


## Gun's reload gap (the reload clip's weak_point event) is a time-window
## weak point; the others have none.
func weak_point_open() -> bool:
	return kind == Kind.GUN and state == State.RECOVER and visual.event_active(&"weak_point")


func take_hit(amount: int, from: Vector2) -> bool:
	if not is_hittable() or amount <= 0:
		return false
	health = maxi(0, health - amount)
	visual.flash_white(1.0)
	if health == 0 or kind == Kind.SCOUT:
		_die()
		return true
	if weak_point_open():
		return true
	_face(from.x)
	var away := signf(global_position.x - from.x)
	_set_state(State.HURT)
	velocity.x = (away if away != 0 else -facing) * scaled(hurt_knockback)
	return true


## Push: a stagger; the Scout breaks (rule 7 exception). Returns what the
## push did: &"stagger" (a broken Scout too: its health is 0), &"brace" in
## the reload window, where it does not move and only flashes (G10), or
## &"" when it cannot be pushed.
func stagger(from: Vector2) -> StringName:
	if not is_hittable():
		return &""
	if kind == Kind.SCOUT:
		take_hit(1, from)
		return &"stagger"
	if weak_point_open():
		visual.flash_white(brace_flash)
		return &"brace"
	var away := signf(global_position.x - from.x)
	_set_state(State.STAGGER)
	velocity = Vector2((away if away != 0 else -facing) * scaled(stagger_speed), -scaled(65.0))
	return &"stagger"


func _die() -> void:
	_set_state(State.DEAD)
	collision_layer = 0
	world.fx.in_layer(layer_id,func() -> void:
		world.fx.debris(global_position, Vector2.UP, 1.0 if kind == Kind.SCOUT else 1.4)
		world.fx.sparks(global_position, Vector2.UP, 1.0))


func mark_cleared() -> void:
	_set_state(State.GONE)
	hide()
	collision_layer = 0
	collision_mask = 0


func action_state() -> StringName:
	return [&"guard", &"chase", &"tell", &"attack", &"recover", &"retreat", &"hurt", &"stagger", &"dead", &"gone", &"throw", &"search", &"dormant"][state]


## Visible but inactive and invulnerable until its room calls [method wake].
func sleep() -> void:
	_set_state(State.DORMANT)
	velocity = Vector2.ZERO
	visual.emissive_gain = 0.0
	visual.play_at(&"idle", 0)
	visual.finished = true
	_update_light()


## Restores the normal guard behavior without changing variant tuning.
func wake() -> void:
	if state == State.DORMANT:
		visual.emissive_gain = 1.0
		_set_state(State.GUARD)
		visual.play(&"idle", true)


func reset_enemy() -> void:
	if holding_slot:
		holding_slot = false
		world.release_melee_slot(self)
	state = State.GUARD
	state_time = 0.0
	health = health_by_kind[kind]
	facing = -1
	position = home
	velocity = Vector2.ZERO
	EnemyBody.make_solid(self, layer_id)
	if is_instance_valid(world.player):
		EnemyBody.unghost(self, world.player)
	_search_arrived = false
	_smoke_timer = 0.0
	_since_volley = INF
	_bolts.clear()
	show()
	visual.emissive_gain = 1.0
	visual.play(&"idle", true)
	reset_physics_interpolation()


## Frame [param index] of a manifest projectile strip as a Sprite2D.
static func projectile_sprite(art: Dictionary, base_dir: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	var path := base_dir.path_join(str(art.get("strip", "")))
	if art.is_empty() or not ResourceLoader.exists(path):
		return null
	var size := Vector2(art.frame_size[0], art.frame_size[1])
	sprite.texture = load(path)
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2.ZERO, size)
	sprite.offset = -Vector2(art.pivot[0], art.pivot[1])
	return sprite


## A shell from the Gun's launcher (manifest art, nose first): walls stop
## it, the slide's protection passes through it, anything else stops it on
## Elias (EchoPlayer.shot_hit: a hit bursts, other protection sparks).
class Slug extends Node2D:
	var velocity := Vector2.ZERO
	var world: Node
	var layer_id := 0
	var damage := 1
	var life := 2.0
	var art: Dictionary = {}
	var base_dir := ""
	## The volley's shared hit count ({"hits": n}); its first hit stops longer.
	var volley := {}
	var hit_stop_ticks := 6
	var follow_hit_stop_ticks := 3
	var trauma := 0.45
	var blocked_spark := 0.35

	func _ready() -> void:
		var unshaded := CanvasItemMaterial.new()
		unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = unshaded
		z_index = 12
		var sprite := HoundVariant.projectile_sprite(art, base_dir)
		if sprite:
			sprite.use_parent_material = true
			add_child(sprite)
			# The strip points left (enemy art convention).
			rotation = velocity.angle() + PI

	func _physics_process(delta: float) -> void:
		life -= delta
		var step := velocity * delta
		var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1 << layer_id)
		if life <= 0.0 or not get_world_2d().direct_space_state.intersect_ray(ray).is_empty() or world.current_layer != layer_id:
			world.fx.in_layer(layer_id,func() -> void: world.fx.sparks(global_position, -velocity.normalized(), 0.3))
			queue_free()
			return
		global_position += step
		var player: EchoPlayer = world.player
		var body := player.hurt_rect()
		if player.health <= 0 or not body.has_point(global_position):
			return
		# Shot reaction spec: only the slide passes; otherwise the shell
		# stops on him, on the body's edge it came through.
		var at := Vector2(body.end.x if velocity.x < 0.0 else body.position.x, global_position.y)
		match player.shot_hit(damage, velocity):
			EchoPlayer.Shot.HIT:
				var effects: Dictionary = player.visual.manifest.effects if player.visual and player.visual.manifest else {}
				world.fx.shot_burst(at, -velocity, effects)
				var first: bool = int(volley.get("hits", 0)) == 0
				volley["hits"] = int(volley.get("hits", 0)) + 1
				world.fx.hit_stop(hit_stop_ticks if first else follow_hit_stop_ticks)
				if world.has_method("shake"):
					world.shake(trauma)
				queue_free()
			EchoPlayer.Shot.BLOCK:
				world.fx.sparks(at, Vector2(-signf(velocity.x), -0.6), blocked_spark)
				queue_free()


## The Scout's smoke canister: flies in an arc, bursts into smoke on the
## floor (or after [member flight_limit]).
class Canister extends Node2D:
	var velocity := Vector2.ZERO
	var gravity := 2400.0
	var world: Node
	var layer_id := 0
	var smoke_radius := 90.0
	var smoke_seconds := 3.0
	var art: Dictionary = {}
	var base_dir := ""
	var flight_limit := 1.5
	var _age := 0.0
	var _sprite: Sprite2D

	func _ready() -> void:
		z_index = 9
		_sprite = HoundVariant.projectile_sprite(art, base_dir)
		if _sprite:
			add_child(_sprite)

	func _physics_process(delta: float) -> void:
		_age += delta
		velocity.y += gravity * delta
		var step := velocity * delta
		var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1 << layer_id)
		var hit := get_world_2d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() or _age >= flight_limit:
			var at: Vector2 = hit.position if not hit.is_empty() else global_position
			if world.current_layer == layer_id and world.has_method("add_smoke"):
				world.add_smoke(at + Vector2(0, -20), smoke_radius, smoke_seconds)
			world.fx.in_layer(layer_id,func() -> void: world.fx.dust(at, 0.6))
			queue_free()
			return
		global_position += step
		visible = world.current_layer == layer_id
		if _sprite:
			# Tumbling: the strip's two frames alternate.
			var size := _sprite.region_rect.size
			_sprite.region_rect.position.x = size.x * (int(_age * 20.0) % 2)
