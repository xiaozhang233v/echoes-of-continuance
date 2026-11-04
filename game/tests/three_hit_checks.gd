extends "res://tests/hound_interaction_checks.gd"
## The authorised ground combo contract, independent of the legacy opening.
const DT := 1.0 / 60.0


func run() -> void:
	SliceWorld.new().configure_input()
	await load_world(600)
	var manifest: SpriteManifest = world.player.visual.manifest
	var durations := [31, 24, 41]
	var chain := [26, 19, -1]
	var cancel := [16, 12, 30]
	var hit_tick := [9, 5, 18]
	var hit_length := [4, 4, 6]
	var drawings := [
		["a1", "a2", "a3", "a4", "a5", "a6", "h1a", "c6"],
		["b2", "b3", "b4", "b5", "b6", "h2a", "c6"],
		["t2", "t3", "t4", "c2", "c3", "c4", "c5", "c6"]]
	var ticks := [[4, 2, 3, 4, 3, 3, 7, 5], [3, 2, 2, 2, 3, 7, 5], [3, 3, 6, 4, 2, 6, 8, 9]]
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
		for count in [1, 2]:
			await check_return(direction, count)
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
	while p.combo_step > 0 and elapsed < 100:
		if p.combo_step < 3 and p.attack_time >= p.strike_buffer_from[p.combo_step - 1]:
			p.request_attack(float(direction))
		await tick_player()
		elapsed += 1
		if p.combo_step > 0 and p.combo_step != previous:
			starts.append(elapsed)
			previous = p.combo_step
		if p.attack_active(): active[p.combo_step] += 1
	check(starts == [0, 26, 45], "facing %d buffered combo starts at 0/26/45, preserving holds (%s)" % [direction, starts])
	check(elapsed == 86 and p.combo_step == 0, "facing %d full combo completes at tick 86 (%d)" % [direction, elapsed])
	check(active == {1: 4, 2: 4, 3: 6}, "facing %d all active hit windows retain their durations (%s)" % [direction, active])
	check(p.facing == direction, "facing %d remains locked throughout the combo" % direction)


func check_return(direction: int, count: int) -> void:
	await load_world(600)
	var p := world.player
	p.set_physics_process(false)
	p.facing = direction
	p.request_attack(float(direction))
	var tail: Array[int] = []
	for elapsed in 70:
		if count == 2 and p.combo_step == 1 and p.attack_time >= p.strike_buffer_from[0]:
			p.request_attack(float(direction))
		await tick_player()
		if p.combo_step == count:
			var raw: Dictionary = p.visual.manifest.raw.clips[str(p.visual.clip_name)]
			var frame: int = p.visual.manifest.frame_at(p.visual.clip_name, p.visual.tick)
			if raw.frames[frame].drawing == "combo_c6": tail.append(p.visual.tick)
		if p.combo_step == 0: break
	check(tail.size() == 5, "facing %d strike %d unchained c6 return lasts 5 ticks (%s)" % [direction, count, tail])
	check(p.visual.clip_name == &"idle_armed", "facing %d strike %d returns to armed idle" % [direction, count])
