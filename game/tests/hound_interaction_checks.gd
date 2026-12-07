extends SceneTree
## Hound interactions in both directions (quick spec
## design/quick-specs/hound-interaction-pass-2026-10-28.md; matrix
## production/qa/hound-interaction-matrix-2026-10-28.md). One check per
## matrix cell the pass touched, labelled with the cell and its gap.
## Headless, in the sandbox room.
##   godot --headless --path game -s res://tests/hound_interaction_checks.gd
const SCOUT := "res://enemies/variants/scout.tscn"
const ARC := "res://enemies/variants/arc.tscn"
const GUN := "res://enemies/variants/gun.tscn"
const BULWARK := "res://enemies/bulwark/bulwark.tscn"
const FLOOR_Y := 600.0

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

	func dust(at: Vector2, strength: float = 1.0) -> void:
		calls.append("dust %.2f" % strength)
		super(at, strength)

	func debris(at: Vector2, direction: Vector2, strength: float = 1.0) -> void:
		calls.append("debris %.2f" % strength)
		super(at, direction, strength)

	func steam(at: Vector2, direction: Vector2, strength: float = 1.0) -> void:
		calls.append("steam")
		super(at, direction, strength)

	func crackle(target: Node2D, size: Vector2, seconds: float) -> void:
		calls.append("crackle")
		super(target, size, seconds)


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
## standing at [param x].
func load_world(x: float) -> void:
	if is_instance_valid(world):
		world.queue_free()
		await frames(2)
	for action in ["move_left", "move_right", "jump", "attack", "dodge", "push", "switch_layer", "interact"]:
		if InputMap.has_action(action): Input.action_release(action)
	world = load("res://slice/sandbox.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(2)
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


## The first sandbox hound, awake, standing at [param x].
func hound_at(x: float) -> PatrolHound:
	var hound: PatrolHound = world.hounds[0]
	hound.set_physics_process(true)
	hound.position = Vector2(x, FLOOR_Y - hound.body_size.y / 2.0)
	hound.home = hound.position
	hound.room_span = Vector2.ZERO
	hound.velocity = Vector2.ZERO
	return hound


## An enemy scene standing on the floor at [param x].
func spawn(scene_path: String, x: float) -> Node:
	var enemy: Node = load(scene_path).instantiate()
	enemy.position = Vector2(x, 540)
	world.add_child(enemy)
	world.register(enemy)
	enemy.position.y = FLOOR_Y - enemy.body_size.y / 2.0
	return enemy


## Presses attack [param count] times as the combo allows.
func combo(count: int) -> void:
	var p := world.player
	p.request_attack(float(p.facing))
	for step in range(1, count):
		await until(func() -> bool: return p.attack_time >= p.strike_buffer_from[step - 1], 60)
		p.request_attack(float(p.facing))
		await until(func() -> bool: return p.combo_step == step + 1, 60)


func run() -> void:
	SliceWorld.new().configure_input()
	await test_pin()
	await test_explosion()
	await test_scout_bite()
	await test_arc_paralysis()
	await test_bash()
	await test_air_strike()
	await test_weak_window_push()
	await test_scout_push()
	await test_stagger_hold()
	await test_bulwark_front()
	await test_deflect_contract()
	await test_bulwark_rear()
	await test_sleeping_hound()
	await test_whiff_full_combo()
	await test_reload_full_combo()
	await test_unchanged()
	if failures.is_empty():
		print("HOUND INTERACTION CHECKS PASSED (%d)" % checks)
		quit(0)
	else:
		print("HOUND INTERACTION CHECKS FAILED %d/%d" % [failures.size(), checks])
		quit(1)


## A1-A3 (G3): the pounce that pins, each bite of the pin, and K.
func test_pin() -> void:
	await load_world(600)
	var p := world.player
	var hound := hound_at(840)
	check(await until(func() -> bool: return hound.action_state() == &"pin", 400) >= 0, "a hound pins Elias")
	check(called("hit_stop 5"), "A1 G3: the pounce that pins him stops time 5 ticks")
	fx.calls.clear()
	var health := p.health
	await until(func() -> bool: return p.health < health, 120)
	check(called("sparks 0.50") and called("hit_stop 2") and world.camera.trauma >= 0.12, "A2 G3: each bite sparks, stops time 2 ticks and shakes (%s)" % [fx.calls])
	fx.calls.clear()
	p.request_push()
	await frames(1)
	check(called("hit_stop 4") and hound.visual.flash > 0.0, "A3 G3: throwing it off stops time 4 ticks and flashes the hound")
	var restarted := false
	var rising := hound.velocity.y
	var last := hound.visual.tick
	for i in 14:
		await physics_frame
		if hound.visual.clip_name == &"stagger" and hound.visual.tick < last:
			restarted = true
		last = hound.visual.tick
	check(not restarted and not called("hit_stop 2") and rising < -150.0, "A3 G3: the push that broke the pin does not hit the thrown hound again (vy %.0f)" % rising)


## A5 (G6): an overload blast knocks Elias down.
func test_explosion() -> void:
	await load_world(600)
	var p := world.player
	var hound := hound_at(660)
	hound.take_hit(hound.health, Vector2(500, 560))
	await until(func() -> bool: return hound.action_state() == &"gone", 260)
	await frames(1)
	check(p.health == p.MAX_HEALTH - 1 and p.action_state() == &"knockdown" and p.visual.clip_name == &"knockdown", "A5 G6: a hound's blast knocks Elias down (%s)" % p.action_state())


## A6, A7 (G4) and A19 (G5).
func test_scout_bite() -> void:
	await load_world(600)
	var p := world.player
	var scout: HoundVariant = spawn(SCOUT, 760)
	check(await until(func() -> bool: return p.health < p.MAX_HEALTH, 300) >= 0, "a Scout bites Elias")
	check(called("hit_stop 3"), "A6 G4: the bite stops time 3 ticks")
	var shown: Array[StringName] = []
	for i in 40:
		if not shown.has(p.visual.clip_name): shown.append(p.visual.clip_name)
		await physics_frame
	check(not shown.has(&"run") and not shown.has(&"run_start") and not shown.has(&"run_stop"), "A19 G5: knocked back with no input he never plays a run (%s)" % [shown])
	p.invulnerability = 9.0
	await until(func() -> bool: return scout.action_state() == &"tell", 300)
	fx.calls.clear()
	var health := p.health
	await until(func() -> bool: return scout.action_state() == &"attack" and scout._hit_done, 60)
	var trauma := world.camera.trauma
	await frames(1)
	check(called("sparks 0.35") and not called("hit_stop 3") and p.health == health and world.camera.trauma <= trauma, "A7 G4: a bite stopped by his protection only sparks small, no shake")


## A10, A11 (G1): the Arc's discharge and its death field paralyse Elias.
func test_arc_paralysis() -> void:
	await load_world(600)
	var p := world.player
	var arc: HoundVariant = spawn(ARC, 720)
	check(await until(func() -> bool: return p.health < p.MAX_HEALTH, 400) >= 0, "the Arc's discharge reaches Elias")
	check(called("hit_stop 4") and world.camera.trauma >= 0.25 and p.get_node_or_null("Crackle") != null, "A10 G1: the discharge stops time 4 ticks, shakes and crackles on him")
	var shown: Array[StringName] = []
	var locked := 0
	while not p.can_act() and locked < 120:
		if not shown.has(p.visual.clip_name): shown.append(p.visual.clip_name)
		locked += 1
		await physics_frame
	check(shown == [&"shocked"] and locked >= 34 and locked <= 37, "A10 G1: paralysed he plays shocked every locked tick (%d ticks, %s)" % [locked, shown])
	arc.queue_free()
	await load_world(600)
	p = world.player
	var hound := hound_at(840)
	await until(func() -> bool: return hound.action_state() == &"pin", 400)
	arc = spawn(ARC, 660)
	arc.set_physics_process(false)
	p.invulnerability = 0.0
	var health := p.health
	arc._discharge(arc.global_position, arc.discharge_radius(), true)
	check(p.health == health - 1 and p.action_state() == &"pinned" and called("crackle"), "A10 G1: discharged while pinned he takes the damage and stays pinned")
	await load_world(600)
	p = world.player
	var field := world.add_arc_field(p.global_position + Vector2(0, p.body_size.y / 2.0), 110.0, 5.0, 1, 0.6, 0)
	await until(func() -> bool: return p.health < p.MAX_HEALTH, 30)
	await frames(1)
	check(called("hit_stop 3") and called("crackle") and p.visual.clip_name == &"shocked", "A11 G1: the arc field stops time 3 ticks, crackles and shocks him (%s)" % p.visual.clip_name)
	field.queue_free()


## A15, A16 (G4): the bash's hit-stop, and a bash stopped by protection.
func test_bash() -> void:
	await load_world(600)
	var p := world.player
	var bulwark: BulwarkHound = spawn(BULWARK, 800)
	check(await until(func() -> bool: return p.health < p.MAX_HEALTH, 300) >= 0, "the Bulwark bashes Elias")
	check(called("hit_stop 8") and p.action_state() == &"knockdown", "A15 G4: the bash knocks him down with an 8-tick hit-stop")
	await until(func() -> bool: return p.action_state() != &"knockdown", 90)
	p.invulnerability = 20.0
	var health := p.health
	await until(func() -> bool: return bulwark.action_state() == &"tell", 300)
	fx.calls.clear()
	await until(func() -> bool: return bulwark.action_state() == &"bash" and bulwark._bash_hit, 80)
	var trauma := world.camera.trauma
	await frames(1)
	check(called("sparks 0.35") and not called("hit_stop 8") and p.health == health and world.camera.trauma <= trauma, "A16 G4: a bash stopped by his protection only sparks small")


## G2: an air strike uses air_slash's own window and point.
func test_air_strike() -> void:
	await load_world(600)
	var p := world.player
	p.air_moves_enabled = true
	var dogs: Array[Node] = [hound_at(660), spawn(SCOUT, 660), spawn(ARC, 660), spawn(GUN, 660)]
	for dog in dogs:
		dog.set_physics_process(false)
		dog.position = Vector2(9000, 0)
	for dog in dogs:
		dog.position = Vector2(660, FLOOR_Y - dog.body_size.y / 2.0)
		var reach: Array[bool] = []
		for lift in [40.0, 60.0]:
			p.position.y = FLOOR_Y - p.body_size.y / 2.0 - lift
			p.combo_step = 1
			p.air_strike = true
			p.attack_time = p.air_active_from
			reach.append(world.strike_box().intersects(dog.hurtbox()))
			p.cancel_attack()
		check(reach == [true, false], "G2: an air slash 40 px up reaches the %s, 60 px up does not (%s)" % [dog.name, reach])
		dog.position = Vector2(9000, 0)
	var hound: PatrolHound = dogs[0]
	hound.position = Vector2(660, FLOOR_Y - hound.body_size.y / 2.0)
	place(600)
	await frames(2)
	p.position.y -= 20.0
	p.velocity.y = -p.gravity * 0.1
	await frames(1)
	p.request_attack(1.0)
	check(p.air_strike, "G2: a strike off the floor is an air slash")
	var active: Array[int] = []
	for tick in range(1, 16):
		await physics_frame
		if tick == 2: p.request_attack(1.0)
		if p.attack_active(): active.append(tick)
	check(active.size() == 7 and active[0] == 4, "G2: its hit window is air_slash's ticks 4-10 (%s)" % [active])
	check(hound.health == hound.max_health - p.air_strike_damage and hound.action_state() == &"hurt", "G2: the air slash hurts a hound on the floor")
	check(p.combo_step == 0, "G2: an air slash never chains into the ground combo")


## B2, B8 (G10): a push into a weak-point window moves nothing.
func test_weak_window_push() -> void:
	await load_world(600)
	var p := world.player
	p.invulnerability = 9.0
	var hound := hound_at(670)
	hound._land_whiff()
	await frames(5)
	var x0 := hound.global_position.x
	p.request_push(1.0)
	await until(func() -> bool: return called("dust 0.40"), 14)
	var flash := hound.visual.flash
	await frames(6)
	check(absf(hound.global_position.x - x0) < 1.0 and hound.action_state() == &"whiff", "B2 G10: a push into the whiff's weak point does not move the hound")
	check(flash > 0.0 and not called("hit_stop 2"), "B2 G10: it flashes the hound and gives no hit-stop (%s)" % [fx.calls])
	await load_world(600)
	p = world.player
	p.invulnerability = 9.0
	var gun: HoundVariant = spawn(GUN, 680)
	gun._set_state(HoundVariant.State.RECOVER)
	await frames(1)
	x0 = gun.global_position.x
	p.request_push(1.0)
	await until(func() -> bool: return called("dust 0.40"), 14)
	await frames(4)
	check(absf(gun.global_position.x - x0) < 1.0 and gun.action_state() == &"recover" and not called("hit_stop 2"), "B8 G10: a push into the Gun's reload does not move it, no hit-stop")


## B5 (G11): a push that breaks a Scout gets the kill feel.
func test_scout_push() -> void:
	await load_world(600)
	var p := world.player
	var scout: HoundVariant = spawn(SCOUT, 680)
	scout.set_physics_process(false)
	p.request_push(1.0)
	await frames(12)
	check(scout.action_state() == &"dead" and called("hit_stop 8") and called("debris 1.20"), "B5 G11: a push that breaks a Scout stops time 8 ticks with debris (%s)" % [fx.calls])


## B6, B7 (G9): an Arc or Gun pushed holds its hurt's last frame.
func test_stagger_hold() -> void:
	for scene in [ARC, GUN]:
		await load_world(600)
		var p := world.player
		p.invulnerability = 9.0
		var dog: HoundVariant = spawn(scene, 690)
		await frames(2)
		p.request_push(1.0)
		await until(func() -> bool: return dog.action_state() == &"stagger", 20)
		var shown: Array[StringName] = []
		var ticks := 0
		while dog.action_state() == &"stagger" and ticks < 40:
			if not shown.has(dog.visual.clip_name): shown.append(dog.visual.clip_name)
			ticks += 1
			await physics_frame
		check(shown == [&"hurt"] and ticks >= 16, "B6/B7 G9: the pushed %s stays in its hurt for the whole stagger (%d ticks, %s)" % [dog.name, ticks, shown])


## B9, B10 (G7): the shield from the front.
func test_bulwark_front() -> void:
	await load_world(500)
	var p := world.player
	p.invulnerability = 20.0
	var bulwark: BulwarkHound = spawn(BULWARK, 760)
	await until(func() -> bool: return bulwark.action_state() == &"tell", 300)
	place(bulwark.global_position.x - 120.0)
	p.request_attack(1.0)
	await until(func() -> bool: return p.action_state() == &"deflect", 20)
	check(bulwark.visual.clip_name == &"tell" and bulwark.shield_flash > 0.0 and called("sparks 0.80"), "B10 G7: struck from the front mid-tell, it keeps its tell and the shield flares")
	await load_world(500)
	p = world.player
	p.invulnerability = 20.0
	bulwark = spawn(BULWARK, 640)
	bulwark.set_physics_process(false)
	await frames(1)
	p.request_push(1.0)
	await until(func() -> bool: return p.action_state() == &"deflect", 14)
	check(p.action_state() == &"deflect" and p.push_remaining == 0.0 and called("sparks 0.60") and not called("dust 0.60"), "B9 G7: a push off the shield bounces Elias back like a strike")
	check(bulwark.visual.clip_name == &"block", "B9 G7: and the calm Bulwark blocks")


## Deflect's authored holds, mirrored recoil and unchanged defensive rules.
func test_deflect_contract() -> void:
	await load_world(600)
	var p := world.player
	var manifest: SpriteManifest = p.visual.manifest
	var clip: Dictionary = manifest.clip(&"deflect")
	var dt := manifest.seconds(1)
	var holds: Array[int] = []
	var drawings: Array[String] = []
	var root_distance := 0.0
	var planted := true
	for i in clip.frames.size():
		var frame: Dictionary = clip.frames[i]
		holds.append(frame.ticks)
		drawings.append(frame.drawing)
		root_distance += frame.dx
		if frame.drawing in ["deflect_d4", "deflect_d5"]:
			planted = planted and frame.vx0 == 0.0 and frame.vx1 == 0.0 and frame.dx == 0.0
	check(clip.ticks == 26 and clip.stated_ticks == 26 and holds == [2, 2, 2, 3, 3, 2, 2, 3, 7] and drawings == ["deflect_d1", "deflect_dm1", "deflect_dm1b", "deflect_d2", "deflect_d3", "deflect_dm2", "deflect_dm2b", "deflect_d4", "deflect_d5"], "deflect has fix17's nine authored poses/holds and 26 ticks")
	var authored_dx: Array[float] = [-2.0, -2.0, -2.0, -2.6, -1.8, -0.6, 0.0, 0.0, 0.0]
	for i in clip.frames.size():
		var frame: Dictionary = clip.frames[i]
		var distance := 0.0
		for tick in range(frame.start, frame.start + frame.ticks):
			distance += manifest.root_speed(&"deflect", tick) * dt
		check(absf(distance - authored_dx[i]) < 0.001, "deflect frame %d moves fix17's %.3f art px (%.3f)" % [i, authored_dx[i], distance])
	check(clip.cancel_from == 16 and clip.next == &"idle_armed", "deflect cancels at tick 16 and returns to armed idle")
	check(planted and absf(root_distance + 11.0) < 0.1, "deflect retreats 11 art px through d1-d3 and plants d4/d5")
	var previous_speed := manifest.root_speed(&"deflect", 0)
	var easing := previous_speed < 0.0
	for tick in range(1, clip.frames[6].start):
		var speed := manifest.root_speed(&"deflect", tick)
		easing = easing and speed < 0.0 and speed >= previous_speed
		previous_speed = speed
	check(easing, "deflect recoils from its first tick and slows through d1-d3")
	for direction in [1, -1]:
		await load_world(600)
		p = world.player
		p.set_physics_process(false)
		p.facing = direction
		p.recoil_from_block()
		var start := p.position.x
		var frame_start := start
		var frame_index := 0
		var frame_distances: Array[float] = []
		var held := true
		for elapsed in range(1, clip.ticks + 1):
			await physics_frame
			p._physics_process(dt)
			if elapsed == 1:
				check((p.position.x - start) * direction < 0.0, "facing %d deflect moves back on its first physics tick" % direction)
			if elapsed < clip.ticks:
				held = held and p.action_state() == &"deflect"
			if elapsed == clip.frames[frame_index].start + clip.frames[frame_index].ticks:
				var distance: float = (p.position.x - frame_start) * direction / p.visual.art_scale
				frame_distances.append(distance)
				check(absf(distance - authored_dx[frame_index]) < 0.01, "facing %d deflect frame %d physically moves %.3f art px (%.3f)" % [direction, frame_index, authored_dx[frame_index], distance])
				frame_start = p.position.x
				frame_index += 1
		check(held and p.reaction_remaining == 0.0, "facing %d deflect lasts exactly its manifest duration" % direction)
		check(p.visual.clip_name == &"idle_armed", "facing %d deflect returns to armed idle" % direction)
		var retreat: float = (p.position.x - start) * direction / p.visual.art_scale
		print("DEFLECT facing=%d frames=%s total=%.6f" % [direction, frame_distances, retreat])
		check(absf(retreat + 11.0) < 0.1, "facing %d deflect physically retreats 11 art px (%.3f)" % [direction, retreat])

		await load_world(600)
		p = world.player
		p.set_physics_process(false)
		p.facing = direction
		p.recoil_from_block()
		var locked := true
		for elapsed in clip.cancel_from:
			p.request_dodge(float(direction))
			locked = locked and p.dodge_remaining == 0.0 and p.action_state() == &"deflect"
			await physics_frame
			p._physics_process(dt)
		check(locked, "facing %d cannot dodge before deflect's manifest cancel tick" % direction)
		p.request_dodge(float(direction))
		check(p.dodge_remaining > 0.0 and p.reaction_remaining == 0.0 and p.action_state() == &"dodge", "facing %d dodge cancels deflect at its manifest cancel tick" % direction)
		await physics_frame
		p._physics_process(dt)
		check(p.visual.clip_name == &"slide", "facing %d cancelled deflect displays the dodge" % direction)

	for from_tick in [0, clip.cancel_from, clip.ticks - 1]:
		await load_world(600)
		p = world.player
		p.react(&"deflect", from_tick)
		var health := p.health
		check(p.action_state() == &"deflect" and not p.dodge_guarded() and p.invulnerability == 0.0, "deflect tick %d grants no damage protection" % from_tick)
		p.take_damage(1)
		check(p.health == health - 1, "deflect tick %d remains vulnerable to damage" % from_tick)


## B11, B12 (G8): the vent from behind.
func test_bulwark_rear() -> void:
	await load_world(500)
	var p := world.player
	p.invulnerability = 20.0
	var bulwark: BulwarkHound = spawn(BULWARK, 640)
	bulwark.set_physics_process(false)
	await frames(1)
	place(bulwark.global_position.x + 110.0)
	p.facing = -1
	p.request_attack(-1.0)
	await until(func() -> bool: return bulwark.health < bulwark.max_health, 20)
	check(called("steam") and bulwark.vent_flash > 0.0 and bulwark.visual.clip_name == &"vent_hurt", "B11 G8: a rear hit on the calm Bulwark bursts the vent and flinches it")
	# Elias starts behind it, so it turns instead of bashing.
	await load_world(750)
	p = world.player
	p.invulnerability = 20.0
	p.facing = -1
	bulwark = spawn(BULWARK, 640)
	check(await until(func() -> bool: return bulwark.action_state() == &"turn", 60) >= 0, "the Bulwark turns toward Elias behind it")
	p.request_attack(-1.0)
	await until(func() -> bool: return bulwark.health < bulwark.max_health, 20)
	check(called("steam") and bulwark.action_state() == &"turn" and bulwark.visual.clip_name == &"turn", "B12 G8: a rear hit mid-turn bursts the vent and the turn goes on")
	await load_world(750)
	p = world.player
	p.invulnerability = 20.0
	p.facing = -1
	bulwark = spawn(BULWARK, 640)
	await frames(1)
	p.request_push(-1.0)
	await until(func() -> bool: return bulwark.action_state() == &"stagger", 20)
	var shown: Array[StringName] = []
	var ticks := 0
	while bulwark.action_state() == &"stagger" and ticks < 40:
		if not shown.has(bulwark.visual.clip_name): shown.append(bulwark.visual.clip_name)
		ticks += 1
		await physics_frame
	check(shown == [&"vent_hurt"], "B11 G8: pushed from behind it holds vent_hurt for the whole stagger (%s)" % [shown])


## B3 (G12): a sleeping hound bounces strikes and pushes off.
func test_sleeping_hound() -> void:
	await load_world(600)
	var p := world.player
	var hound := hound_at(670)
	hound._sleep()
	p.request_attack(1.0)
	await until(func() -> bool: return p.action_state() == &"deflect", 20)
	check(p.action_state() == &"deflect" and hound.health == hound.max_health and hound.action_state() == &"dormant" and called("sparks 0.60"), "B3 G12: a strike bounces off a sleeping hound; no damage, still asleep")
	await until(func() -> bool: return p.can_act(), 60)
	await frames(30)
	fx.calls.clear()
	p.request_push(1.0)
	await until(func() -> bool: return p.action_state() == &"deflect", 14)
	check(p.action_state() == &"deflect" and hound.action_state() == &"dormant" and absf(hound.velocity.x) < 1.0, "B3 G12: a push bounces off it too; it stays asleep")


## The real AI must tell, pounce and miss before Elias starts the combo.
## The first two strikes use the weak window without hurt or knockback;
## the third strike kills after the window has ended.
func test_whiff_full_combo() -> void:
	await load_world(600)
	var p := world.player
	var hound := hound_at(840)
	check(await until(func() -> bool: return hound.action_state() == &"tell", 400) >= 0, "combo setup: the real hound AI tells")
	check(await until(func() -> bool: return hound.airborne_attack, 100) >= 0, "combo setup: the real hound AI pounces")
	# Match the foundation test: protection prevents the pin, then the live
	# hound lands and selects whiff through its ordinary attack state.
	p.invulnerability = 2.0
	check(await until(func() -> bool: return hound.action_state() == &"whiff", 120) >= 0, "combo setup: its actual pounce misses into whiff")
	check(await until(func() -> bool: return hound.weak_point_open(), 10) >= 0, "combo setup: the authored battery window opens")
	p.invulnerability = 0.0
	var whiff: Dictionary = hound.manifest.clip(&"whiff")
	var texture: Texture2D = load(whiff.texture)
	check(whiff.frames.size() == 7 and texture.get_width() == int(whiff.frame_size.x) * whiff.frames.size(), "whiff has exactly its seven existing strip columns")
	check(whiff.frames.map(func(frame: Dictionary) -> int: return frame.ticks) == [4, 6, 6, 6, 11, 11, 12] and whiff.ticks == 56 and hound.manifest.first_event(&"whiff", &"weak_point").ticks == 52, "whiff extends the existing final three frames to 11/11/12, keeping a 52-tick window")
	await check_window_combo(hound, &"whiff")


## A live gun fires and reloads before Elias closes in to punish it.
func test_reload_full_combo() -> void:
	await load_world(600)
	var p := world.player
	p.invulnerability = 9.0
	var gun: HoundVariant = spawn(GUN, 850)
	check(await until(func() -> bool: return gun.action_state() == &"recover", 400) >= 0, "combo setup: the real gun volley reaches reload")
	check(await until(func() -> bool: return gun.weak_point_open(), 10) >= 0, "combo setup: the authored reload window opens")
	place(gun.global_position.x - 70.0)
	await check_window_combo(gun, &"recover")


## Observe the actual damage frames, including the nonlethal hit responses.
func check_window_combo(enemy: Node, window_state: StringName) -> void:
	var p := world.player
	p.facing = 1 if enemy.global_position.x > p.global_position.x else -1
	var hit_steps: Array[int] = []
	var hit_health: Array[int] = []
	var hit_window_ticks: Array[int] = []
	var weak_hits: Array[bool] = []
	var braced_hits: Array[bool] = []
	var initial_health: int = enemy.health
	var health_before := initial_health
	p.request_attack(float(p.facing))
	for elapsed in 130:
		if p.combo_step > 0 and p.combo_step < 3 and p._strike_reached(p.strike_buffer_from[p.combo_step - 1]):
			p.request_attack(float(p.facing))
		var weak_before: bool = enemy.weak_point_open()
		var window_tick: int = enemy.visual.tick if enemy.action_state() == window_state else -1
		var x_before: float = enemy.global_position.x
		await physics_frame
		if enemy.health < health_before:
			hit_steps.append(p.combo_step)
			hit_health.append(enemy.health)
			hit_window_ticks.append(window_tick)
			weak_hits.append(weak_before)
			if p.combo_step < 3:
				braced_hits.append(enemy.action_state() == window_state and absf(enemy.global_position.x - x_before) < 0.01 and absf(enemy.velocity.x) < 0.01)
			health_before = enemy.health
			if p.combo_step == 3:
				check(enemy.health == 0 and enemy.action_state() == &"dead", "%s third strike kills immediately" % window_state)
		if p.combo_step == 0:
			break
	print("WINDOW_COMBO %s steps=%s health=%s window_ticks=%s weak=%s braced=%s" % [window_state, hit_steps, hit_health, hit_window_ticks, weak_hits, braced_hits])
	check(hit_steps == [1, 2, 3] and hit_health == [initial_health - 1, initial_health - 2, 0], "%s takes the complete 1+1+2 combo (%s, %s)" % [window_state, hit_steps, hit_health])
	check(weak_hits.size() == 3 and weak_hits[0] and weak_hits[1] and braced_hits == [true, true], "%s first two strikes land in the weak window without hurt or knockback (%s at %s; braced %s)" % [window_state, weak_hits, hit_window_ticks, braced_hits])


## No regression: the whiff punish still takes the full combo, and an
## overloading body is still passed through (G13).
func test_unchanged() -> void:
	await load_world(600)
	var p := world.player
	p.invulnerability = 9.0
	var hound := hound_at(670)
	hound._land_whiff()
	await frames(4)
	await combo(3)
	await until(func() -> bool: return p.combo_step == 0, 60)
	check(hound.action_state() == &"dead", "the whiff punish still lands the full 1+1+2 combo (%s, %d)" % [hound.action_state(), hound.health])
	await frames(10)
	fx.calls.clear()
	p.request_attack(1.0)
	await frames(14)
	check(p.action_state() != &"deflect" and not called("sparks 0.60"), "B4 G13: a strike passes through an overloading hound, as before")
