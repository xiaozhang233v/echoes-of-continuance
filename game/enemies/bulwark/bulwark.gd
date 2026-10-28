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

signal died_at(at: Vector2)

enum State { GUARD, ADVANCE, TURN, TELL, BASH, RECOVER, STAGGER, DEAD, FALLING, GONE }

@export_file("*.json") var manifest_path := "res://assets/characters/bulwark/manifest.json"
## Rear-vent hits to overload. Not designed yet (GDD Formulas); provisional.
@export var max_health := 3
@export var reference_art_height := 89.0
@export var layer_id := 0
@export var encounter: StringName = &""
@export var detect_range := 900.0
@export var walk_speed := 55.0
## It holds its stretch of corridor: never walks further than this from home.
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
@export var body_ratio := Vector2(1.15, 0.92)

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
var holding_slot := false
var _bash_hit := false
var _turn_from := -1
var _shield_light: PointLight2D
var _vent_light: PointLight2D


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
	collision_layer = 1 << layer_id
	collision_mask = 1 << layer_id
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
	if manifest == null or world == null or state == State.GONE:
		return
	state_time += delta
	vent_flash = maxf(0.0, vent_flash - delta)
	refresh_visibility()
	var player: EchoPlayer = world.player
	var target_ok: bool = is_instance_valid(player) and player.health > 0 and world.current_layer == layer_id
	var offset_x: float = player.global_position.x - global_position.x if target_ok else 0.0
	var behind: bool = target_ok and signf(offset_x) == -facing and absf(offset_x) > 4.0
	match state:
		State.GUARD:
			velocity.x = 0
			if target_ok and absf(offset_x) < scaled(detect_range):
				_set_state(State.ADVANCE)
		State.ADVANCE:
			velocity.x = facing * scaled(walk_speed)
			if absf(global_position.x + facing * 4.0 - home.x) > scaled(leash):
				velocity.x = 0
			if not target_ok:
				_set_state(State.GUARD)
			elif behind:
				_start_turn()
			elif absf(offset_x) <= scaled(bash_range) and world.claim_melee_slot(self):
				holding_slot = true
				_set_state(State.TELL)
		State.TURN:
			velocity.x = 0
			# Elias back in front during the brace: the turn is called off.
			if state_time < turn_delay and not behind:
				_set_state(State.ADVANCE)
		State.TELL:
			velocity.x = 0
			if not target_ok:
				_set_state(State.GUARD)
		State.BASH:
			velocity.x = facing * scaled(bash_speed) if absf(global_position.x - home.x) < scaled(leash) else 0.0
			# Once the shield connects it digs in instead of ploughing through
			# the knocked-down Elias.
			if _bash_hit:
				velocity.x = 0.0
			if not _bash_hit and visual.event_active(&"hit") and target_ok and hurtbox().grow(4).intersects(player.hurt_rect()):
				_bash_hit = true
				if not player.dodge_guarded():
					player.knockdown(bash_damage, global_position)
					world.impact(player.global_position, Vector2(facing, -0.3), 0.7)
			if is_on_wall():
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
	velocity.y += gravity * delta
	move_and_slide()
	if state not in [State.FALLING, State.DEAD, State.GONE] and not is_on_floor() and position.y > home.y + body_size.y * 1.5:
		# Dropped through the open hatch: the overload goes off in the pit.
		_set_state(State.FALLING)
		collision_layer = 0
	if state == State.ADVANCE:
		visual.play(&"walk" if absf(velocity.x) > 1.0 else &"idle")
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


func _apply_facing() -> void:
	visual.facing = facing
	_shield_light.position.x = facing * body_size.x * 0.45
	_vent_light.position.x = -facing * body_size.x * 0.45


## Shield flares on the tell's flash; the vent glows while exposed (turn),
## on a front hit (hint) and flickers faster through the overload.
func _update_lights() -> void:
	var tell := state == State.TELL
	_shield_light.energy = (1.8 if visual.event_active(&"flash_amber") else 0.6) if tell else 0.0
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
	return state not in [State.DEAD, State.FALLING, State.GONE] and visible


func hurtbox() -> Rect2:
	return Rect2(global_position - body_size / 2.0, body_size)


## True when Elias is behind it: the vent is the only weak point.
func weak_point_open() -> bool:
	return _from_behind(world.player.global_position)


func _from_behind(at: Vector2) -> bool:
	return signf(at.x - global_position.x) == -facing


## Front: no damage, the shield blocks (vent hint). Rear: damage.
func take_hit(amount: int, from: Vector2) -> bool:
	if not is_hittable() or amount <= 0:
		return false
	if not _from_behind(from):
		vent_flash = 0.5
		_block()
		return false
	health = maxi(0, health - amount)
	visual.flash_white(1.0)
	if health == 0:
		_die()
	elif state in [State.GUARD, State.ADVANCE, State.RECOVER]:
		visual.play(&"vent_hurt", true)
	return true


## The block clip, unless it is busy with a tell, bash or turn.
func _block() -> void:
	if state in [State.GUARD, State.ADVANCE, State.RECOVER]:
		visual.play(&"block", true)


## Push: nothing from the front; from behind a stagger that can shove it.
func stagger(from: Vector2) -> void:
	if not is_hittable():
		return
	if not _from_behind(from):
		vent_flash = 0.5
		_block()
		return
	_set_state(State.STAGGER)
	velocity.x = signf(global_position.x - from.x) * scaled(stagger_speed)


func _die() -> void:
	_set_state(State.DEAD)
	died_at.emit(global_position)


func _explode() -> void:
	if state == State.GONE:
		return
	_set_state(State.GONE)
	hide()
	collision_layer = 0
	collision_mask = 0
	if world.has_method("hound_exploded"):
		world.hound_exploded(self, global_position + Vector2(0, body_size.y / 2.0), scaled(explosion_radius), explosion_damage)


func action_state() -> StringName:
	return [&"guard", &"advance", &"turn", &"tell", &"bash", &"recover", &"stagger", &"dead", &"falling", &"gone"][state]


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
	collision_layer = 1 << layer_id
	collision_mask = 1 << layer_id
	show()
	visual.play(&"idle", true)
	_apply_facing()
	reset_physics_interpolation()
