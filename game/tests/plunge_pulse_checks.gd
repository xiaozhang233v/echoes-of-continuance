extends SceneTree
## Elias's plunge and pulse against every dog (quick spec
## design/quick-specs/plunge-and-pulse-moves-2026-10-28.md). One check per
## acceptance criterion, labelled P1 (plunge), P2 (pulse) or P3 (a dog's
## reaction). Headless, in the sandbox room.
##   godot --headless --path game -s res://tests/plunge_pulse_checks.gd
const HOUND := "res://enemies/hound/hound.tscn"
const SCOUT := "res://enemies/variants/scout.tscn"
const ARC := "res://enemies/variants/arc.tscn"
const GUN := "res://enemies/variants/gun.tscn"
const BULWARK := "res://enemies/bulwark/bulwark.tscn"
const FLOOR_Y := 600.0
## Manifest values the spec quotes (canvas px/s, ticks).
const FALL_SPEED := 1022.7
const HANG_TICKS := 8
const LAND_LOCK_TICKS := 14
const PULSE_FIRE_TICK := 9
const PULSE_LOCK_TICKS := 14

var failures: Array[String] = []
var checks := 0
var world: SliceWorld
var fx: RecordingFx


## FeelFx that records what was asked of it (hit-stop is off in tests).
class RecordingFx extends FeelFx:
	var calls: Array[String] = []

	func hit_stop(ticks: int) -> void:
		calls.append("hit_stop %d" % ticks)

	func sparks(at: Vector2, direction: Vector2, strength: float = 1.0) -> void:
		calls.append("sparks %.2f" % strength)
		super(at, direction, strength)

	func debris(at: Vector2, direction: Vector2, strength: float = 1.0) -> void:
		calls.append("debris %.2f" % strength)
		super(at, direction, strength)

	func steam(at: Vector2, direction: Vector2, strength: float = 1.0) -> void:
		calls.append("steam")
		super(at, direction, strength)


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: " + label)


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func until(condition: Callable, limit: int = 900) -> int:
	for i in limit:
		if condition.call():
			return i
		await physics_frame
	return -1


func called(entry: String) -> bool:
	return fx.calls.has(entry)


## The sandbox with its patrol hounds parked and a recording FeelFx, Elias
## standing at [param x], facing right.
func load_world(x: float) -> void:
	if is_instance_valid(world):
		world.queue_free()
		await frames(2)
	for action in ["move_left", "move_right", "move_down", "jump", "attack", "dodge", "push", "pulse", "switch_layer", "interact"]:
		if InputMap.has_action(action): Input.action_release(action)
	world = load("res://slice/sandbox.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(2)
	world.player.air_moves_enabled = true
	fx = RecordingFx.new()
	fx.name = "RecordingFx"
	fx.hit_stop_enabled = false
	fx.z_index = 20
	world.fx.queue_free()
	world.add_child(fx)
	world.fx = fx
	for hound in world.hounds:
		hound.set_physics_process(false)
		hound.position.x += 9000
	place(x)
	await frames(2)
	fx.calls.clear()


## Elias standing on the sandbox floor at [param x], facing right.
func place(x: float) -> void:
	var p := world.player
	p.position = Vector2(x, FLOOR_Y - p.body_size.y / 2.0)
	p.velocity = Vector2.ZERO
	p.facing = 1
	p.reset_physics_interpolation()


## Elias in the air, his feet [param height] px above the floor.
func lift(height: float) -> void:
	var p := world.player
	p.position.y = FLOOR_Y - p.body_size.y / 2.0 - height
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()


## An enemy standing on the floor at [param x]; [param frozen] stops its brain.
func spawn(scene_path: String, x: float, frozen: bool = true) -> Node:
	var enemy: Node = load(scene_path).instantiate()
	enemy.position = Vector2(x, 540)
	world.add_child(enemy)
	world.register(enemy)
	enemy.position.y = FLOOR_Y - enemy.body_size.y / 2.0
	if frozen:
		enemy.set_physics_process(false)
	return enemy


func bolts() -> Array[PulseBolt]:
	var found: Array[PulseBolt] = []
	for child in world.get_children():
		if child is PulseBolt and not child.is_queued_for_deletion():
			found.append(child)
	return found


## A plunge from [param height] px up at Elias's x, until it lands or bounces.
func plunge_from(height: float) -> void:
	var p := world.player
	lift(height)
	await frames(1)
	p.request_plunge()
	await until(func() -> bool: return p.plunge == EchoPlayer.Plunge.LAND or p.just_bounced, 120)


## One pulse; waits until Elias can act again.
func pulse(direction: float = 1.0) -> void:
	var p := world.player
	p.request_pulse(direction)
	await until(func() -> bool: return p.can_act(), 40)


func run() -> void:
	SliceWorld.new().configure_input()
	await test_plunge_input()
	await test_plunge_fall()
	await test_plunge_landing()
	await test_plunge_head()
	await test_plunge_bulwark()
	await test_plunge_reactions()
	await test_pulse_fire()
	await test_pulse_aim()
	await test_pulse_range()
	await test_pulse_reactions()
	await test_pulse_bulwark()
	await test_pulse_arc()
	await test_pulse_charges()
	if failures.is_empty():
		print("PLUNGE PULSE CHECKS PASSED (%d)" % checks)
		quit(0)
	else:
		print("PLUNGE PULSE CHECKS FAILED %d/%d" % [failures.size(), checks])
		quit(1)


## P1 input: down + J in the air is the plunge; J alone is the air slash;
## down + J on the floor is the first strike. Bound keys: S, Down, L.
func test_plunge_input() -> void:
	var keys: Array[int] = []
	for action in ["move_down", "pulse"]:
		for event in InputMap.action_get_events(action):
			keys.append((event as InputEventKey).physical_keycode)
	check(keys == [KEY_S, KEY_DOWN, KEY_L], "P1/P2: move_down is S and Down, pulse is L (%s)" % [keys])
	await load_world(600)
	var p := world.player
	lift(150)
	await frames(1)
	Input.action_press("move_down")
	world.pending_actions[&"attack"] = 1.0
	await frames(1)
	Input.action_release("move_down")
	check(p.action_state() == &"plunge_start" and p.visual.clip_name == &"plunge_start", "P1: down + attack in the air starts the plunge (%s)" % p.action_state())
	await load_world(600)
	p = world.player
	lift(150)
	await frames(1)
	world.pending_actions[&"attack"] = 1.0
	await frames(1)
	check(p.air_strike and p.plunge == EchoPlayer.Plunge.NONE, "P1: attack alone in the air is still the air slash")
	await load_world(600)
	p = world.player
	Input.action_press("move_down")
	world.pending_actions[&"attack"] = 1.0
	await frames(1)
	Input.action_release("move_down")
	check(p.combo_step == 1 and not p.air_strike and p.plunge == EchoPlayer.Plunge.NONE, "P1: down + attack on the floor is the first strike")
	await until(func() -> bool: return p.can_act() and p.combo_step == 0, 60)
	lift(150)
	await frames(1)
	p.head_slide = 1
	var on_head := p.request_plunge()
	p.head_slide = 0
	check(not on_head and p.request_plunge(), "P1: no plunge while sliding off a head, one once off it")


## P1: the hang holds his height 8 ticks, then a straight fall at the
## manifest's speed; a layer switch does not stop it.
func test_plunge_fall() -> void:
	await load_world(600)
	var p := world.player
	check(absf(p.plunge_fall_speed - FALL_SPEED) < 1.0, "P1: the fall speed comes from the manifest (%.1f)" % p.plunge_fall_speed)
	lift(260)
	await frames(1)
	var y0 := p.position.y
	p.request_plunge()
	var held := true
	for i in HANG_TICKS:
		await physics_frame
		held = held and absf(p.position.y - y0) < 0.01 and p.action_state() == &"plunge_start"
	check(held, "P1: plunge_start holds his height for 8 ticks")
	await frames(1)
	check(absf(p.velocity.y - FALL_SPEED) < 1.0 and p.velocity.x == 0.0 and p.action_state() == &"plunge_fall", "P1: then he falls straight at 1022.7 px/s (%s, %s)" % [p.velocity, p.action_state()])
	check(world.try_switch_layer() and p.action_state() == &"plunge_fall", "P1: a layer switch mid-fall keeps the plunge")
	await until(func() -> bool: return p.plunge == EchoPlayer.Plunge.LAND, 60)
	check(p.visual.clip_name == &"plunge_land", "P1: the fall ends in plunge_land")


## P1: the landing box (±72 x 48 px) takes 2 from a hound in it, nothing from
## one 80 px off; the landing locks 14 ticks; the hit stops time 7 ticks.
func test_plunge_landing() -> void:
	await load_world(600)
	var p := world.player
	p.invulnerability = 20.0
	var near: PatrolHound = spawn(HOUND, p.global_position.x)
	# Leave a body gap so the plunge hits the floor instead of the hound's head.
	near.global_position.x = p.global_position.x + p.body_size.x / 2.0 + near.body_size.x / 2.0 + 2.0
	var far: PatrolHound = spawn(HOUND, 600 - 80 - near.body_size.x / 2.0)
	await plunge_from(150)
	check(near.health == near.max_health - p.plunge_damage and near.action_state() == &"hurt", "P1/P3: a hound in the landing box takes 2 and flinches (%d)" % near.health)
	check(far.health == far.max_health, "P1: a hound 80 px off is not hit")
	check(called("hit_stop 7") and called("sparks 1.40"), "P1: a plunge hit stops time 7 ticks (%s)" % [fx.calls])
	var locked := 0
	while not p.can_act() and locked < 60:
		locked += 1
		await physics_frame
	check(locked == LAND_LOCK_TICKS, "P1: the landing locks him %d ticks (%d)" % [LAND_LOCK_TICKS, locked])
	await frames(30)
	fx.calls.clear()
	var health := near.health
	lift(200)
	near.position.x = 9000
	await frames(1)
	p.request_plunge()
	await until(func() -> bool: return p.plunge == EchoPlayer.Plunge.LAND, 60)
	check(not called("hit_stop 7") and far.health == far.max_health and health == near.health, "P1: a plunge that hits nothing has no hit feel")


## P1: onto a hound's head: it takes 2, Elias bounces at 0.7 of the jump,
## plays jump_rise and never plunge_land, and cannot plunge again this airtime.
func test_plunge_head() -> void:
	await load_world(600)
	var p := world.player
	p.invulnerability = 20.0
	var hound: PatrolHound = spawn(HOUND, 600)
	await plunge_from(160)
	check(p.just_bounced and hound.health == hound.max_health - p.plunge_damage, "P1: a plunge onto a head hits it for 2 (%d)" % hound.health)
	check(absf(p.velocity.y + p.jump_speed * p.plunge_bounce) < 1.0, "P1: he bounces up at 0.7 of the jump speed (%.0f)" % p.velocity.y)
	check(p.visual.clip_name == &"jump_rise", "P1: the bounce plays jump_rise (%s)" % p.visual.clip_name)
	await frames(3)
	check(not p.is_on_floor() and p.plunge_used and not p.request_plunge(), "P1: no second plunge in the same airtime")
	var shown: Array[StringName] = []
	for i in 40:
		if not shown.has(p.visual.clip_name): shown.append(p.visual.clip_name)
		await physics_frame
	check(not shown.has(&"plunge_land"), "P1: a bounce never plays plunge_land (%s)" % [shown])


## P1, P3: on a Bulwark the side of its centre he lands on decides: the vent
## half takes 2 with the vent burst, the shield half blocks.
func test_plunge_bulwark() -> void:
	for back in [true, false]:
		await load_world(400)
		var p := world.player
		p.invulnerability = 20.0
		var bulwark: BulwarkHound = spawn(BULWARK, 640)
		await frames(1)
		var behind := -bulwark.facing
		place(640.0 + (behind if back else -behind) * 24.0)
		await plunge_from(200)
		if back:
			check(bulwark.health == bulwark.max_health - p.plunge_damage and called("steam") and bulwark.vent_flash > 0.0, "P1/P3: landing on the Bulwark's vent half hits the vent (%d)" % bulwark.health)
		else:
			check(bulwark.health == bulwark.max_health and called("sparks 0.60") and bulwark.visual.clip_name == &"block", "P1/P3: landing on its shield half is blocked (%s)" % bulwark.visual.clip_name)
		check(p.just_bounced, "P1: either way he bounces off its top")


## P3 for the plunge: a sleeping hound bounces it off; a Scout breaks; the
## whiff and the Gun's reload take damage without a flinch; an Arc flinches.
func test_plunge_reactions() -> void:
	await load_world(600)
	var p := world.player
	p.invulnerability = 20.0
	var sleeper: PatrolHound = spawn(HOUND, p.global_position.x)
	sleeper.global_position.x = p.global_position.x + p.body_size.x / 2.0 + sleeper.body_size.x / 2.0 + 2.0
	sleeper._sleep()
	await plunge_from(150)
	check(sleeper.health == sleeper.max_health and sleeper.action_state() == &"dormant" and called("sparks 0.60"), "P3: a plunge bounces off a sleeping hound; no damage, still asleep")
	check(p.action_state() == &"plunge_land", "P3: Elias lands as usual, no deflect")
	await load_world(600)
	p = world.player
	var scout: HoundVariant = spawn(SCOUT, 660)
	scout.global_position.x = p.global_position.x + p.body_size.x / 2.0 + scout.body_size.x / 2.0 + 2.0
	await plunge_from(150)
	check(scout.action_state() == &"dead" and called("hit_stop 8"), "P3: a plunge breaks a Scout with the kill feel")
	await load_world(600)
	p = world.player
	p.invulnerability = 20.0
	var hound: PatrolHound = spawn(HOUND, p.global_position.x, false)
	hound.global_position.x = p.global_position.x + p.body_size.x / 2.0 + hound.body_size.x / 2.0 + 2.0
	lift(100)
	await frames(1)
	hound._land_whiff()
	p.request_plunge()
	await until(func() -> bool: return p.plunge == EchoPlayer.Plunge.LAND, 60)
	check(hound.health == hound.max_health - p.plunge_damage and hound.action_state() == &"whiff" and called("hit_stop 9"), "P3: a plunge into the whiff's weak point hurts without a flinch, +2 hit-stop (%s, %s)" % [hound.action_state(), fx.calls])
	await load_world(600)
	p = world.player
	p.invulnerability = 20.0
	var gun: HoundVariant = spawn(GUN, 660, false)
	gun.global_position.x = p.global_position.x + p.body_size.x / 2.0 + gun.body_size.x / 2.0 + 2.0
	lift(100)
	await frames(1)
	gun._set_state(HoundVariant.State.RECOVER)
	p.request_plunge()
	await until(func() -> bool: return p.plunge == EchoPlayer.Plunge.LAND, 60)
	check(gun.health == gun.health_by_kind[HoundVariant.Kind.GUN] - p.plunge_damage and gun.action_state() == &"recover", "P3: a plunge into the Gun's reload hurts without a flinch (%s)" % gun.action_state())
	await load_world(600)
	p = world.player
	p.invulnerability = 20.0
	var arc: HoundVariant = spawn(ARC, 660)
	arc.global_position.x = p.global_position.x + p.body_size.x / 2.0 + arc.body_size.x / 2.0 + 2.0
	arc.health = 3
	await plunge_from(150)
	check(arc.health == 1 and arc.action_state() == &"hurt", "P3: a plunge hurts an Arc and interrupts it (%s)" % arc.action_state())


## P2: L on the floor plays pulse; the bolt leaves on its fire tick and
## spends a charge; the lock is 14 ticks; cut before it fires, nothing is
## spent; in the air L does nothing.
func test_pulse_fire() -> void:
	await load_world(600)
	var p := world.player
	world.pending_actions[&"pulse"] = 1.0
	await frames(1)
	check(p.action_state() == &"pulse" and p.visual.clip_name == &"pulse", "P2: L on the floor plays the pulse (%s)" % p.action_state())
	await until(func() -> bool: return p.pulse_left < p.pulse_charges, 30)
	check(p.visual.tick == PULSE_FIRE_TICK and bolts().size() == 1 and p.pulse_left == p.pulse_charges - 1, "P2: the bolt leaves on the clip's fire tick and spends one charge (tick %d)" % p.visual.tick)
	await load_world(600)
	p = world.player
	p.request_pulse(1.0)
	var locked := 0
	while not p.can_act() and locked < 60:
		locked += 1
		await physics_frame
	check(locked == PULSE_LOCK_TICKS, "P2: the pulse locks him %d ticks (%d)" % [PULSE_LOCK_TICKS, locked])
	await load_world(600)
	p = world.player
	p.request_pulse(1.0)
	await frames(4)
	p.take_damage(1, p.global_position + Vector2(40, 0))
	await frames(20)
	check(p.pulse_left == p.pulse_charges and bolts().is_empty(), "P2: a pulse cut before its fire tick fires nothing and spends nothing")
	await load_world(600)
	p = world.player
	lift(150)
	await frames(1)
	check(not p.request_pulse(1.0) and p.action_state() != &"pulse", "P2: L in the air does nothing")


## P2 auto-aim: down at a hound 200 px ahead (and hits it); straight ahead
## with the hound behind, behind a wall, or only a sleeping one; a hound
## under the bracer is hit at once.
func test_pulse_aim() -> void:
	await load_world(600)
	var p := world.player
	p.invulnerability = 20.0
	var hound: PatrolHound = spawn(HOUND, 800)
	var muzzle := p.pulse_muzzle()
	p.request_pulse(1.0)
	await until(func() -> bool: return not bolts().is_empty(), 20)
	var bolt := bolts()[0]
	var aim := (hound.hurtbox().get_center() - muzzle).normalized()
	check(bolt.velocity.y > 0.0 and bolt.velocity.normalized().dot(aim) > 0.999, "P2: the bolt aims down at the hound 200 px ahead (%s)" % bolt.velocity)
	await until(func() -> bool: return hound.health < hound.max_health, 40)
	check(hound.health == hound.max_health - p.pulse_damage and hound.action_state() == &"hurt" and called("hit_stop 2"), "P2/P3: it hits the hound for 1, a flinch and a 2-tick hit-stop (%s)" % [fx.calls])
	await load_world(600)
	p = world.player
	spawn(HOUND, 400)
	check(world.pulse_direction(p.pulse_muzzle()) == Vector2(1, 0), "P2: a hound behind him is not aimed at")
	await load_world(600)
	p = world.player
	hound = spawn(HOUND, 800)
	world.add_solid(Rect2(720, FLOOR_Y - 300, 20, 300), 3)
	await frames(2)
	check(world.pulse_direction(p.pulse_muzzle()) == Vector2(1, 0), "P2: a hound behind a wall is not aimed at")
	p.request_pulse(1.0)
	await until(func() -> bool: return not bolts().is_empty(), 20)
	await until(func() -> bool: return bolts().is_empty(), 30)
	check(hound.health == hound.max_health, "P2: the level bolt bursts on the wall")
	await load_world(600)
	p = world.player
	var sleeper: PatrolHound = spawn(HOUND, 800)
	sleeper._sleep()
	check(world.pulse_direction(p.pulse_muzzle()) == Vector2(1, 0), "P2: a sleeping hound is not aimed at")
	await load_world(600)
	p = world.player
	p.invulnerability = 20.0
	hound = spawn(HOUND, 600 + p.body_size.x / 2.0 + 36.0)
	p.request_pulse(1.0)
	await until(func() -> bool: return p.pulse_left < p.pulse_charges, 20)
	await frames(1)
	check(hound.health == hound.max_health - p.pulse_damage and bolts().is_empty(), "P2: a hound under the bracer is hit at once")


## P2: with nothing in the way the bolt lives 30 ticks and flies ~409 px.
func test_pulse_range() -> void:
	await load_world(600)
	var p := world.player
	check(absf(p.pulse_speed * p.pulse_life - 409.0) < 2.0, "P2: speed and lifetime come from the manifest (%.0f px/s, %.2f s)" % [p.pulse_speed, p.pulse_life])
	p.request_pulse(1.0)
	await until(func() -> bool: return not bolts().is_empty(), 20)
	var bolt := bolts()[0]
	var start := bolt.global_position
	var last := start
	var ticks := 0
	while is_instance_valid(bolt) and not bolt.is_queued_for_deletion() and ticks < 60:
		last = bolt.global_position
		ticks += 1
		await physics_frame
	check(ticks >= 29 and ticks <= 31 and absf(last.x - start.x) > 390.0 and absf(last.x - start.x) < 412.0, "P2: the bolt lives ~30 ticks and flies ~409 px (%d ticks, %.0f px)" % [ticks, last.x - start.x])


## P3 for the pulse: a sleeping hound bursts the bolt; a Scout breaks; the
## Gun's reload takes damage without a flinch.
func test_pulse_reactions() -> void:
	await load_world(600)
	var p := world.player
	var sleeper: PatrolHound = spawn(HOUND, 800)
	sleeper._sleep()
	var bolt := PulseBolt.new()
	bolt.world = world
	bolt.position = p.pulse_muzzle()
	bolt.velocity = (sleeper.hurtbox().get_center() - bolt.position).normalized() * p.pulse_speed
	bolt.life = p.pulse_life
	world.add_child(bolt)
	await until(func() -> bool: return bolts().is_empty(), 40)
	check(sleeper.health == sleeper.max_health and sleeper.action_state() == &"dormant" and called("sparks 0.60"), "P3: a bolt bursts on a sleeping hound; no damage, still asleep")
	await load_world(600)
	p = world.player
	var scout: HoundVariant = spawn(SCOUT, 820)
	await pulse()
	await until(func() -> bool: return scout.action_state() == &"dead", 40)
	check(scout.action_state() == &"dead" and called("hit_stop 8") and called("debris 1.20"), "P3: a bolt breaks a Scout with the kill feel")
	await load_world(600)
	p = world.player
	p.invulnerability = 20.0
	var gun: HoundVariant = spawn(GUN, 800, false)
	gun._set_state(HoundVariant.State.RECOVER)
	await frames(1)
	await pulse()
	await until(func() -> bool: return gun.health < gun.health_by_kind[HoundVariant.Kind.GUN], 40)
	check(gun.health == gun.health_by_kind[HoundVariant.Kind.GUN] - 1 and gun.action_state() == &"recover" and called("hit_stop 4"), "P3: a bolt into the Gun's reload hurts without a flinch, +2 hit-stop (%s)" % gun.action_state())


## P3: a Bulwark shrugs off a bolt from the front and takes 1 from behind.
func test_pulse_bulwark() -> void:
	for back in [false, true]:
		await load_world(400)
		var p := world.player
		p.invulnerability = 20.0
		var bulwark: BulwarkHound = spawn(BULWARK, 640)
		await frames(1)
		var side := -bulwark.facing if back else bulwark.facing
		place(640.0 + side * 250.0)
		p.facing = -side
		await pulse(float(-side))
		await until(func() -> bool: return bolts().is_empty(), 40)
		if back:
			check(bulwark.health == bulwark.max_health - 1 and called("steam"), "P3: a bolt from behind hits the Bulwark's vent (%d)" % bulwark.health)
		else:
			check(bulwark.health == bulwark.max_health and called("sparks 0.60") and bulwark.visual.clip_name == &"block", "P3: a bolt from the front bursts on the shield (%s)" % bulwark.visual.clip_name)


## P3, GDD C2: two bolts from 300 px finish an Arc, and its field never
## reaches Elias.
func test_pulse_arc() -> void:
	await load_world(600)
	var p := world.player
	var arc: HoundVariant = spawn(ARC, 900)
	await pulse()
	await pulse()
	await until(func() -> bool: return arc.action_state() == &"dead", 60)
	check(arc.action_state() == &"dead", "P3: two bolts finish the Arc from 300 px (%s)" % arc.action_state())
	arc.set_physics_process(true)
	var field: ArcField = null
	for i in 200:
		for child in world.get_children():
			if child is ArcField: field = child
		if field != null: break
		await physics_frame
	await frames(60)
	check(field != null and p.health == p.MAX_HEALTH, "P3: its death field appears and never reaches him (%d)" % p.health)


## P2 charges: three, then L does nothing and the HUD blinks; one comes back
## 2.5 s after the first shot; a respawn refills them.
func test_pulse_charges() -> void:
	await load_world(600)
	var p := world.player
	check(world.hud.pulse_shown and world.hud.pulse_charges == 3, "P2: the HUD shows three charges")
	p.request_pulse(1.0)
	await until(func() -> bool: return p.pulse_left == 2, 20)
	var first_shot := Engine.get_physics_frames()
	for i in 120:
		if p.pulse_left == 0: break
		if p.can_act(): p.request_pulse(1.0)
		await physics_frame
	await until(func() -> bool: return p.can_act(), 20)
	await frames(1)
	check(p.pulse_left == 0 and world.hud.pulse_charges == 0, "P2: three pulses spend all three charges")
	check(not p.request_pulse(1.0) and p.action_state() != &"pulse" and world.hud.pulse_empty_time > 0.0, "P2: with none left L does nothing and the charges blink")
	await until(func() -> bool: return p.pulse_left > 0, 400)
	var since := Engine.get_physics_frames() - first_shot
	check(p.pulse_left == 1 and absi(since - 150) <= 2, "P2: one charge comes back 2.5 s after the first shot (%d ticks)" % since)
	world.respawn()
	check(p.pulse_left == p.pulse_charges, "P2: a respawn refills the charges")
