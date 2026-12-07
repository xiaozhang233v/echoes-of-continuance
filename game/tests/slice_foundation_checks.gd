extends SceneTree
## Engine foundation for the vertical slice: sprite manifests, clip playback,
## Elias's manifest-derived motion, and the Patrol Hound's locked timing.
##   godot --headless --path game -s res://tests/slice_foundation_checks.gd
var failures: Array[String] = []
var checks := 0
var world: SliceWorld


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


func run() -> void:
	SliceWorld.new().configure_input()
	test_manifest_normalises_fixture()
	test_clip_player_events_and_next()
	test_enemy_weak_window_manifests()
	await test_player_motion_modes()
	await test_hound_tell_whiff_and_weak_point()
	await test_hound_death_overload_and_blast()
	await test_hound_pin_and_push_break()
	await test_one_hound_tells_at_a_time()
	await test_layer_switch_voids_tell()
	if failures.is_empty():
		print("SLICE FOUNDATION CHECKS PASSED (%d)" % checks)
		quit(0)
	else:
		print("SLICE FOUNDATION CHECKS FAILED %d/%d" % [failures.size(), checks])
		quit(1)


## A small manifest: two frames whose dx says vx is in "art px/s x 4".
func fixture() -> Dictionary:
	return {
		"tick_rate": 60, "art_height_px": 100, "display_scale": 1, "facing": "left (mirror for right)",
		"frame_size": [10, 10], "pivot": [5, 9],
		"clips": {
			"walk": {"strip": "walk.png", "loop": true, "events": [{"type": "hit", "tick": 1, "ticks": 2}],
				"frames": [{"ticks": 2, "vx": [120, 120], "dx": 1.0}, {"ticks": 3, "vx": [0, 60], "dx": 0.375}]},
			"burst": {"strip": "burst.png", "next": "walk", "events": [{"type": "explode", "tick": 4}],
				"frames": [{"ticks": 4}]},
			"fall": {"strip": "fall.png", "hold_last": true, "frames": [{"ticks": 2}, {"ticks": 2}]},
		},
	}


func test_manifest_normalises_fixture() -> void:
	var m := SpriteManifest.from_dictionary(fixture(), "res://missing")
	check(m.art_facing == -1, "left-facing strips are flagged for mirroring")
	check(m.velocity_divisor == 4.0, "velocity unit is measured from frame dx, not display_scale: %s" % m.velocity_divisor)
	check(m.clip(&"walk").ticks == 5, "clip length is the sum of frame ticks")
	check(m.frame_at(&"walk", 0) == 0 and m.frame_at(&"walk", 2) == 1, "tick maps to the frame that covers it")
	check(m.event_active(&"walk", &"hit", 1) and m.event_active(&"walk", &"hit", 2) and not m.event_active(&"walk", &"hit", 3), "duration events cover [tick, tick + ticks)")
	check(is_equal_approx(m.root_speed(&"walk", 0), 30.0), "root motion converts vx to art px/s: %s" % m.root_speed(&"walk", 0))
	check(m.clip(&"burst").next == &"walk" and m.clip(&"fall").hold_last, "next and hold_last are kept")


func test_clip_player_events_and_next() -> void:
	var player := ClipPlayer.new()
	root.add_child(player)
	player.setup(SpriteManifest.from_dictionary(fixture(), "res://missing"), &"burst")
	var fired: Array[StringName] = []
	player.event_fired.connect(func(event: Dictionary) -> void: fired.append(event.type))
	# The first step shows tick 0; four more reach the 4-tick clip's end.
	player.step()
	check(player.tick == 0, "a newly played clip shows tick 0 on its first step")
	for i in 4: player.step()
	check(fired.has(&"explode"), "an event on the closing tick fires when the clip ends")
	check(player.clip_name == &"walk" and player.tick == 0, "a finished clip hands over to next")
	player.step()
	check(fired.has(&"hit"), "events fire when their tick is reached")
	player.play(&"fall", true)
	for i in 8: player.step()
	check(player.clip_name == &"fall" and player.finished and player.tick == 3, "hold_last stays on the last frame")
	player.play(&"fall")
	check(player.finished, "re-requesting a held clip does not restart it")
	player.queue_free()


## Only these recovery clips expand; the initial four closed ticks stay put.
func test_enemy_weak_window_manifests() -> void:
	for entry in [["hound", &"whiff", [4, 6, 6, 6, 11, 11, 12]], ["gun", &"reload", [12, 22, 22]]]:
		var manifest := SpriteManifest.load_from("res://assets/characters/%s/manifest.json" % entry[0])
		var clip := manifest.clip(entry[1])
		var holds: Array[int] = []
		for frame in clip.frames:
			holds.append(frame.ticks)
		var weak := manifest.first_event(entry[1], &"weak_point")
		check(clip.ticks == 56 and clip.stated_ticks == 56 and holds == entry[2], "%s recovery preserves its exact authored 56-tick holds (%s)" % [entry[0], holds])
		check(weak.tick == 4 and weak.ticks == 52, "%s battery opens exactly on [4, 56)" % entry[0])
		check(not manifest.event_active(entry[1], &"weak_point", 3) and manifest.event_active(entry[1], &"weak_point", 4) and manifest.event_active(entry[1], &"weak_point", 55) and not manifest.event_active(entry[1], &"weak_point", 56), "%s weak window keeps both exact boundaries" % entry[0])


func test_player_motion_modes() -> void:
	var legacy: EchoPlayer = load("res://player/player.tscn").instantiate()
	var slice: EchoPlayer = load("res://player/player_texel1.tscn").instantiate()
	root.add_child(legacy)
	root.add_child(slice)
	await frames(1)
	check(legacy.body_size == Vector2(24, 48) and is_equal_approx(legacy.strike_durations[0], 0.4) and is_equal_approx(legacy.strike_active_from[0], 0.09), "the opening keeps v0.28 body and strike timing")
	var m: SpriteManifest = slice.visual.manifest
	var hit := m.first_event(&"attack_1", &"hit")
	check(is_equal_approx(slice.strike_active_from[0], hit.tick / 60.0) and is_equal_approx(slice.strike_active_to[0], (hit.tick + hit.ticks) / 60.0), "strike 1 hit window comes from the manifest hit event")
	check(is_equal_approx(slice.strike_chain_at[0], m.clip(&"attack_1").chain_from / 60.0), "strike 1 chains at the manifest chain_from tick")
	check(is_equal_approx(slice.speed, m.velocity(m.physics_reference.run_speed)), "run speed is the manifest run speed in canvas px/s")
	check(slice.body_size.y > m.art_height * 0.8 and slice.body_size.y <= m.art_height, "collision height follows the art height")
	check(slice.visual.art_scale == 1.0, "texel-1 Elias is drawn at 1 canvas px per art px")
	legacy.queue_free()
	slice.queue_free()
	await frames(1)


## Loads the sandbox with only [param active] hounds awake and Elias at [param x].
func load_world(x: float, active: Array[int] = [0]) -> void:
	if is_instance_valid(world):
		world.queue_free()
		await frames(1)
	for action in ["move_left", "move_right", "jump", "attack", "dodge", "push", "switch_layer"]:
		if InputMap.has_action(action): Input.action_release(action)
	world = load("res://slice/sandbox.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(2)
	for i in world.hounds.size():
		if not active.has(i):
			world.hounds[i].set_physics_process(false)
			world.hounds[i].position.x += 6000
	world.player.position = Vector2(x, 600 - world.player.body_size.y / 2.0)
	world.player.velocity = Vector2.ZERO
	world.player.facing = 1
	await frames(2)


func test_hound_tell_whiff_and_weak_point() -> void:
	await load_world(1180)
	var hound: PatrolHound = world.hounds[0]
	check(await until(func() -> bool: return hound.action_state() == &"tell") >= 0, "a hound that sees Elias closes in and tells")
	var tell_ticks := await until(func() -> bool: return hound.action_state() == &"attack")
	check(tell_ticks >= 27 and tell_ticks <= 29, "windup tell lasts the locked 28 ticks: %d" % tell_ticks)
	await until(func() -> bool: return hound.airborne_attack)
	world.player.invulnerability = 2.0
	check(await until(func() -> bool: return hound.action_state() == &"whiff") >= 0, "a pounce that finds nothing lands in whiff")
	var closed_ticks := 0
	var open_ticks := 0
	while hound.action_state() == &"whiff":
		if hound.weak_point_open(): open_ticks += 1
		elif open_ticks == 0: closed_ticks += 1
		await physics_frame
	check(closed_ticks == 4, "flank battery opens after the 4 touchdown ticks: %d" % closed_ticks)
	check(open_ticks == 52, "weak point stays open for the locked 52 ticks: %d" % open_ticks)
	check(hound.action_state() == &"recover", "whiff hands over to recover")
	await load_world(1180)
	hound = world.hounds[0]
	await until(func() -> bool: return hound.airborne_attack)
	world.player.invulnerability = 2.0
	await until(func() -> bool: return hound.weak_point_open())
	var slide_before := hound.velocity.x
	hound.take_hit(1, world.player.global_position)
	check(hound.action_state() == &"whiff" and hound.velocity.x == slide_before and hound.health == hound.max_health - 1, "a weak-point hit deals damage without hurt or knockback (%s, %.1f -> %.1f, %d)" % [hound.action_state(), slide_before, hound.velocity.x, hound.health])
	await until(func() -> bool: return hound.action_state() == &"chase", 200)
	hound.take_hit(1, world.player.global_position)
	check(hound.action_state() == &"hurt", "a hit outside the window interrupts into hurt")


func test_hound_death_overload_and_blast() -> void:
	await load_world(1180)
	var hound: PatrolHound = world.hounds[0]
	await until(func() -> bool: return hound.action_state() == &"tell")
	hound.take_hit(hound.health, world.player.global_position)
	check(hound.action_state() == &"dead" and not hound.is_hittable(), "lethal damage enters death and closes the hurtbox")
	var health_before := world.player.health
	world.player.position.x = hound.global_position.x + 20
	world.player.invulnerability = 0.0
	var death_ticks := await until(func() -> bool: return hound.action_state() == &"gone", 400)
	check(death_ticks >= 190 and death_ticks <= 193, "explode and despawn fire at the locked tick 192: %d" % death_ticks)
	check(world.player.health < health_before, "Elias inside the blast radius is hurt")


func test_hound_pin_and_push_break() -> void:
	await load_world(1180)
	var hound: PatrolHound = world.hounds[0]
	check(await until(func() -> bool: return hound.action_state() == &"pin") >= 0, "a pounce that reaches Elias pins him")
	var p := world.player
	check(p.pinned_by == hound and not p.can_act() and p.action_state() == &"pinned", "a pinned Elias cannot act")
	var health_pinned := p.health
	await frames(int(p.pin_damage_interval * 60) + 4)
	check(p.health < health_pinned, "the pin keeps dealing damage at its interval")
	p.push_cooldown_remaining = 0.5
	p.request_push()
	check(p.pinned_by == null and hound.action_state() == &"stagger", "one push breaks the pin even on cooldown")


func test_one_hound_tells_at_a_time() -> void:
	await load_world(160, [0, 1])
	world.hounds[0].position = Vector2(560, 560)
	world.hounds[1].position = Vector2(700, 560)
	var both := false
	var tells := 0
	for i in 600:
		var telling := 0
		for hound in world.hounds:
			if hound.action_state() in [&"tell", &"attack"]: telling += 1
		both = both or telling > 1
		tells = maxi(tells, telling)
		world.player.health = 5
		world.player.invulnerability = 1.0
		await physics_frame
	check(tells == 1 and not both, "two hounds never tell or pounce at the same time")


func test_layer_switch_voids_tell() -> void:
	await load_world(1180)
	var hound: PatrolHound = world.hounds[0]
	await until(func() -> bool: return hound.action_state() == &"tell")
	check(world.try_switch_layer(), "Elias can switch during a tell")
	await frames(2)
	# Quick spec 2026-10-28: a voided tell turns into a search, not a guard.
	check(hound.action_state() == &"search" and not hound.visible, "switching voids the tell and hides the Present hound")
	check(world.melee_slot == null, "the voided tell releases the melee slot")
