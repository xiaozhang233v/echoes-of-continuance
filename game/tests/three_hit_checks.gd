extends "res://tests/hound_interaction_checks.gd"
## The authorised ground combo contract, independent of the legacy opening.
const DT := 1.0 / 60.0


func run() -> void:
	var input_setup := SliceWorld.new()
	input_setup.configure_input()
	input_setup.free()
	await load_world(600)
	var manifest: SpriteManifest = world.player.visual.manifest
	var durations := [45, 38, 41]
	var chain := [34, 27, -1]
	var cancel := [16, 12, 30]
	var hit_tick := [9, 5, 18]
	var hit_length := [4, 4, 6]
	var drawings := [
		["a1", "a2", "m1", "m2", "a3", "a4", "m3", "a5", "a6", "h1a", "r1", "c6"],
		["b2", "bm1", "b3", "b4", "b5", "bm2", "b6", "h2a", "r1", "c6"],
		["t2", "t3", "t4", "c2", "c3", "cm1", "c4", "c5", "c6"]]
	var ticks := [[2, 2, 2, 1, 2, 2, 2, 3, 4, 14, 3, 8], [2, 1, 2, 2, 2, 2, 3, 13, 3, 8], [3, 3, 6, 4, 1, 1, 6, 8, 9]]
	for i in 3:
		var name := StringName("attack_%d" % (i + 1))
		var clip := manifest.clip(name)
		var hit := manifest.first_event(name, &"hit")
		check(clip.ticks == durations[i] and clip.chain_from == chain[i] and clip.cancel_from == cancel[i], "%s authored duration, chain and cancel" % name)
		check(clip.chain_input_from == 6, "%s preserves input buffer tick 6" % name)
		check(hit.tick == hit_tick[i] and hit.ticks == hit_length[i], "%s authored hit window" % name)
		var source: Array = manifest.raw.clips[str(name)].frames
		check(source.size() == drawings[i].size(), "%s drawing count" % name)
		for j in mini(source.size(), drawings[i].size()):
			check(source[j].drawing == "combo_" + drawings[i][j] and source[j].ticks == ticks[i][j], "%s drawing %d and hold" % [name, j])
	check(Array(world.player.strike_damage) == [1, 1, 2], "ground strike damage remains 1, 1, 2")
	for direction in [1, -1]:
		await check_chain(direction)
		await check_first_strike_input_window(direction)
		for count in [1, 2]:
			await check_return(direction, count)
	await check_strike_sparks()
	await check_double_jump_cloud()
	world.queue_free()
	await frames(2)
	print("THREE HIT CHECKS PASSED (%d)" % checks if failures.is_empty() else "THREE HIT CHECKS FAILED %d/%d" % [failures.size(), checks])
	quit(0 if failures.is_empty() else 1)


func tick_player() -> void:
	await physics_frame
	world.player._physics_process(DT)


func check_chain(direction: int) -> void:
	await load_world(600)
	var p := world.player
	p.set_physics_process(false)
	p.facing = direction
	p.request_attack(float(direction))
	var starts: Array[int] = [0]
	var previous := 1
	var elapsed := 0
	var active: Dictionary = {1: 0, 2: 0, 3: 0}
	while p.combo_step > 0 and elapsed < 120:
		if p.combo_step < 3 and p.attack_time >= p.strike_buffer_from[p.combo_step - 1]:
			p.request_attack(float(direction))
		await tick_player()
		elapsed += 1
		if p.combo_step > 0 and p.combo_step != previous:
			starts.append(elapsed)
			previous = p.combo_step
		if p.attack_active(): active[p.combo_step] += 1
	check(starts == [0, 34, 61], "facing %d buffered combo starts at 0/34/61, preserving holds (%s)" % [direction, starts])
	check(elapsed == 102 and p.combo_step == 0, "facing %d full combo completes at tick 102 (%d)" % [direction, elapsed])
	check(active == {1: 4, 2: 4, 3: 6}, "facing %d all active hit windows retain their durations (%s)" % [direction, active])
	check(p.facing == direction, "facing %d remains locked throughout the combo" % direction)


func check_first_strike_input_window(direction: int) -> void:
	await load_world(600)
	world.set_physics_process(false)
	var p := world.player
	p.set_physics_process(false)
	var origin := p.position
	# Every accepted input tick, including the final tick before the 45-tick
	# clip ends; ticks 0..5 retain the existing no-buffer contract.
	for input_tick in 45:
		p.cancel_attack()
		p.position = origin
		p.facing = direction
		p.request_attack(float(direction))
		for i in input_tick: await tick_player()
		check(p.combo_step == 1 and floori(p.attack_time / DT + 0.001) == input_tick, "facing %d first strike is still active at input tick %d" % [direction, input_tick])
		p.request_attack(float(direction))
		var expected_chain_tick := maxi(34, input_tick + 1)
		for i in range(input_tick, expected_chain_tick): await tick_player()
		if input_tick >= 6:
			check(p.combo_step == 2 and is_zero_approx(p.attack_time), "facing %d first-strike input tick %d chains to second at tick %d" % [direction, input_tick, expected_chain_tick])
		else:
			check(p.combo_step == 1 and not p.attack_queued, "facing %d first-strike input before buffer tick 6 remains ignored (%d)" % [direction, input_tick])
	p.cancel_attack()


func check_return(direction: int, count: int) -> void:
	await load_world(600)
	var p := world.player
	p.set_physics_process(false)
	p.facing = direction
	p.request_attack(float(direction))
	var tail: Array[int] = []
	for elapsed in 80:
		if count == 2 and p.combo_step == 1 and p.attack_time >= p.strike_buffer_from[0]:
			p.request_attack(float(direction))
		await tick_player()
		if p.combo_step == count:
			var raw: Dictionary = p.visual.manifest.raw.clips[str(p.visual.clip_name)]
			var frame: int = p.visual.manifest.frame_at(p.visual.clip_name, p.visual.tick)
			if raw.frames[frame].drawing == "combo_c6": tail.append(p.visual.tick)
		if p.combo_step == 0: break
	check(tail.size() == 8, "facing %d strike %d unchained c6 return lasts 8 ticks (%s)" % [direction, count, tail])
	check(p.visual.clip_name == &"idle_armed", "facing %d strike %d returns to armed idle" % [direction, count])


func check_strike_sparks() -> void:
	await load_world(600)
	world.set_physics_process(false)
	var p := world.player
	p.set_physics_process(false)
	var hound := hound_at(650)
	hound.set_physics_process(false)
	for step in 3:
		for weak in [false, true]:
			p.combo_step = step + 1
			p.attack_time = p.strike_active_from[step] + DT * 0.5
			p.hit_targets.clear()
			hound.state = PatrolHound.State.SHOCKED if weak else PatrolHound.State.GUARD
			hound.health = 100
			hound.position = world.strike_box().get_center()
			fx.calls.clear()
			world.resolve_player_attack()
			var strength: float = [1.6, 1.6, 2.4][step] + (0.6 if weak else 0.0)
			check(hound.health == 100 - p.strike_damage_now() and called("sparks %.2f" % strength), "strike %d weak=%s deals damage and requests spark strength %.2f" % [step + 1, weak, strength])
			check(fx.get_children().any(func(child: Node) -> bool: return child is CPUParticles2D), "landed strike creates real spark particles")
			p.hit_targets.clear()
			hound.position.x += 1000
			fx.calls.clear()
			world.resolve_player_attack()
			check(fx.calls.is_empty(), "strike %d weak=%s misses without sparks" % [step + 1, weak])
	# Armour retains its existing dull white spark strength.
	p.combo_step = 1
	p.attack_time = p.strike_active_from[0] + DT * 0.5
	p.hit_targets.clear()
	hound.position = world.strike_box().get_center()
	hound._sleep()
	var armour_health := hound.health
	fx.calls.clear()
	world.resolve_player_attack()
	check(hound.health == armour_health and called("sparks 0.60"), "armour blocks damage and retains strength 0.6")


func clouds() -> Array[Node]:
	return fx.get_children().filter(func(child: Node) -> bool: return child is FeelFx.StripFx and "double_jump_air" in child.texture.resource_path)


func check_double_jump_cloud() -> void:
	for direction in [1, -1]:
		await load_world(600)
		world.set_physics_process(false)
		var p := world.player
		p.set_physics_process(false)
		p.position.y -= 300
		p.velocity.y = -50
		await tick_player()
		p.facing = direction
		p.just_double_jumped = true
		p.visual.sync_from(p)
		p.just_double_jumped = false
		check(p.visual.clip_name == &"double_jump" and p.visual.tick == 0 and clouds().is_empty(), "double jump tick 0 has no early cloud")
		p.visual.sync_from(p)
		check(p.visual.tick == 1 and clouds().is_empty(), "double jump tick 1 has no early cloud")
		p.position += Vector2(direction * 7, -8)
		p.visual.sync_from(p)
		var spawned := clouds()
		check(p.visual.tick == 2 and spawned.size() == 1, "double-jump tick 2 creates exactly one world cloud")
		if spawned.is_empty(): continue
		var cloud: FeelFx.StripFx = spawned[0]
		cloud.set_physics_process(false)
		var origin := cloud.global_position
		check(origin.is_equal_approx(p.visual.global_position + Vector2(0, -1)), "cloud starts at authored double-jump tick 2 feet world position")
		check(cloud.frame_index() == 0 and cloud.modulate.a == 1.0 and cloud.material == null, "cloud begins on first alpha-preserving lit frame")
		check(signf(cloud.scale.x) == float(direction), "cloud mirrors with double jump facing")
		for elapsed in 15:
			check(cloud.frame_index() == floori(elapsed / 3.0), "cloud displays all five frames for three ticks each (%d)" % elapsed)
			p.position += Vector2(direction * 7, -8)
			p.visual.sync_from(p)
			check(cloud.global_position == origin and clouds().size() == 1, "cloud stays at launch world position without duplicates (%d)" % elapsed)
			cloud._physics_process(DT)
		check(cloud.is_queued_for_deletion(), "cloud ends after 15 ticks")
