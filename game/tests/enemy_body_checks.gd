extends SceneTree
## Enemy bodies and the room hunt (design/quick-specs/enemy-solid-bodies-
## and-room-chase-2026-10-28.md): enemies are solid to Elias and to each
## other, nobody stands on a head, the slide stops at a body but keeps its
## protection, the pin is the one overlap, and a hunt never gives up inside
## the room; in Memory the enemy searches where Elias vanished. Headless, in
## the sandbox room.
##   godot --headless --path game -s res://tests/enemy_body_checks.gd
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


## The sandbox with only [param active] hounds awake, Elias at [param x].
func load_world(x: float, active: Array[int] = []) -> void:
	if is_instance_valid(world):
		world.queue_free()
		await frames(2)
	for action in ["move_left", "move_right", "jump", "attack", "dodge", "push", "switch_layer", "interact"]:
		if InputMap.has_action(action): Input.action_release(action)
	world = load("res://slice/sandbox.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(2)
	for i in world.hounds.size():
		if not active.has(i):
			world.hounds[i].set_physics_process(false)
			world.hounds[i].position.x += 9000
	place(x)
	await frames(2)


## Elias standing on the sandbox floor at [param x].
func place(x: float) -> void:
	var p := world.player
	p.position = Vector2(x, 600 - p.body_size.y / 2.0)
	p.velocity = Vector2.ZERO
	p.facing = 1
	p.reset_physics_interpolation()


## Puts a sandbox hound on the floor at [param x], asleep (solid, still).
func sleeping_hound(index: int, x: float) -> PatrolHound:
	var hound: PatrolHound = world.hounds[index]
	hound.set_physics_process(true)
	hound.position = Vector2(x, 600 - hound.body_size.y / 2.0)
	hound.velocity = Vector2.ZERO
	hound._sleep()
	return hound


func spawn(scene_path: String, at: Vector2) -> Node:
	var enemy: Node = load(scene_path).instantiate()
	enemy.position = at
	world.add_child(enemy)
	world.register(enemy)
	return enemy


## Bodies overlap by more than a pixel (touching is not overlapping).
func overlap(a: Rect2, b: Rect2) -> bool:
	return a.grow(-1.0).intersects(b.grow(-1.0))


func overlaps_elias(enemy: Node) -> bool:
	return overlap(enemy.hurtbox(), world.player.hurt_rect())


func run() -> void:
	SliceWorld.new().configure_input()
	await test_front_art_overlap_at_body_contact()
	await test_walking_into_a_hound_stops_elias()
	await test_pursuit_never_overlaps()
	await test_jump_over_but_never_stand_on_a_head()
	await test_slide_stops_at_the_body_keeping_protection()
	await test_pin_overlaps_then_separates()
	await test_enemies_line_up_and_slide_off_each_other()
	await test_bulwark_never_shoves_elias()
	await test_hunt_persists_and_searches_during_memory()
	await test_enemies_never_leave_their_room()
	await test_dormant_hound_needs_waking()
	await test_switch_back_into_an_enemy_is_refused()
	if failures.is_empty():
		print("ENEMY BODY CHECKS PASSED (%d)" % checks)
		quit(0)
	else:
		print("ENEMY BODY CHECKS FAILED %d/%d" % [failures.size(), checks])
		quit(1)


## Per-frame opaque row edges in world space; transparent canvas padding
## must not count as art. Use the manifest pivot, art scale and facing.
func opaque_rows(visual: ClipPlayer, clip_name: StringName) -> Array:
	var clip := visual.manifest.clip(clip_name)
	var image := (load(clip.texture) as Texture2D).get_image()
	var result: Array = []
	for frame in clip.frames.size():
		var rows := {}
		for y in int(clip.frame_size.y):
			var left := INF
			var right := -INF
			for x in int(clip.frame_size.x):
				if image.get_pixel(frame * int(clip.frame_size.x) + x, y).a < 0.5:
					continue
				var a := visual.to_global(Vector2(x, y) - clip.pivot)
				var b := visual.to_global(Vector2(x + 1, y + 1) - clip.pivot)
				left = minf(left, minf(a.x, b.x))
				right = maxf(right, maxf(a.x, b.x))
			if left < right:
				var row := roundi(visual.to_global(Vector2(0, y) - clip.pivot).y)
				rows[row] = Vector2(left, right)
		result.append(rows)
	return result


## Worst shared-row penetration across both idle cycles, in canvas pixels.
func front_art_overlap(player_frames: Array, enemy_frames: Array, closer := 0.0) -> float:
	var worst := 0.0
	for player_rows: Dictionary in player_frames:
		for enemy_rows: Dictionary in enemy_frames:
			for y: int in player_rows:
				if not enemy_rows.has(y):
					continue
				var a: Vector2 = player_rows[y]
				var b: Vector2 = enemy_rows[y] + Vector2(closer, closer)
				worst = maxf(worst, minf(a.y, b.y) - maxf(a.x, b.x))
	return worst


func test_front_art_overlap_at_body_contact() -> void:
	for scene_path in ["res://enemies/hound/hound.tscn", "res://enemies/bulwark/bulwark.tscn"]:
		for side in [-1, 1]:
			await load_world(1100 + side * 200)
			var enemy := spawn(scene_path, Vector2(1100, 550))
			enemy.set_physics_process(false)
			enemy.position.y = 600 - enemy.body_size.y / 2.0
			enemy.facing = side
			enemy.visual.facing = side
			var action := &"move_right" if side < 0 else &"move_left"
			Input.action_press(action)
			await frames(90)
			Input.action_release(action)
			await frames(60)
			var p := world.player
			var gap: float = absf(p.global_position.x - enemy.global_position.x) - (p.body_size.x + enemy.body_size.x) / 2.0
			check(gap >= -0.1 and gap < 0.2, "%s front contact is physically touching (gap %.3f)" % [enemy.name, gap])
			var player_frames := opaque_rows(p.visual, &"idle")
			var enemy_frames := opaque_rows(enemy.visual, &"idle")
			var pixels := front_art_overlap(player_frames, enemy_frames)
			var narrower := front_art_overlap(player_frames, enemy_frames, side * 0.5)
			print("FRONT_ART %s facing=%d ratio=%.2f body=%.0fx%.0f overlap=%.2f px; 1px narrower=%.2f px" % [enemy.name, side, enemy.body_ratio.x, enemy.body_size.x, enemy.body_size.y, pixels, narrower])
			check(pixels <= 3.0, "%s facing %d idle opaque art overlaps Elias by at most 3 px (%.2f)" % [enemy.name, side, pixels])
			# Report other contact silhouettes separately: the neutral-idle
			# threshold does not bound these, and idle_armed includes the sword.
			var contact_clips := [&"dormant", &"windup", &"run", &"whiff"] if enemy is PatrolHound else [&"walk", &"tell", &"turn"]
			for clip: StringName in contact_clips:
				print("FRONT_ART_POSE %s facing=%d Elias idle / %s=%.2f px" % [enemy.name, side, clip, front_art_overlap(player_frames, opaque_rows(enemy.visual, clip))])
			print("FRONT_ART_POSE %s facing=%d Elias idle_armed (includes sword) / idle=%.2f px" % [enemy.name, side, front_art_overlap(opaque_rows(p.visual, &"idle_armed"), enemy_frames)])


func test_walking_into_a_hound_stops_elias() -> void:
	await load_world(900)
	var hound := sleeping_hound(0, 1100)
	await frames(4)
	var p := world.player
	var crossed := false
	Input.action_press(&"move_right")
	for i in 90:
		crossed = crossed or overlaps_elias(hound)
		await physics_frame
	Input.action_release(&"move_right")
	check(not crossed and p.hurt_rect().end.x <= hound.hurtbox().position.x + 1.0, "walking into a hound stops Elias at its body (%.1f vs %.1f)" % [p.hurt_rect().end.x, hound.hurtbox().position.x])
	check(absf(hound.global_position.x - 1100) < 1.0, "and he does not push it (%.1f)" % hound.global_position.x)


func test_pursuit_never_overlaps() -> void:
	await load_world(1000, [0])
	var hound: PatrolHound = world.hounds[0]
	var scout: HoundVariant = spawn("res://enemies/variants/scout.tscn", Vector2(500, 560))
	var p := world.player
	var crossed := ""
	var told := false
	for i in 720:
		p.invulnerability = 5.0
		# Elias walks back and forth through the fight.
		var right := (i / 120) % 2 == 0
		Input.action_press(&"move_right" if right else &"move_left")
		Input.action_release(&"move_left" if right else &"move_right")
		told = told or hound.action_state() == &"tell"
		for enemy: Node in [hound, scout]:
			if enemy.is_hittable() and enemy.action_state() != &"pin" and overlaps_elias(enemy):
				crossed = "%s %s at tick %d" % [enemy.name, enemy.action_state(), i]
		if not crossed.is_empty():
			break
		await physics_frame
	Input.action_release(&"move_right")
	Input.action_release(&"move_left")
	check(told, "the hound closes in and tells during the pursuit")
	check(crossed.is_empty(), "no enemy body ever overlaps Elias's during a pursuit (%s)" % crossed)


func test_jump_over_but_never_stand_on_a_head() -> void:
	await load_world(860)
	var hound := sleeping_hound(0, 1100)
	await frames(4)
	var p := world.player
	var crossed := false
	Input.action_press(&"move_right")
	await until(func() -> bool: return p.global_position.x >= hound.global_position.x - 150.0, 90)
	Input.action_press(&"jump")
	await frames(18)
	Input.action_release(&"jump")
	for i in 120:
		crossed = crossed or overlaps_elias(hound)
		if p.is_on_floor() and p.global_position.x > hound.global_position.x:
			break
		await physics_frame
	Input.action_release(&"move_right")
	await frames(2)
	check(not crossed and p.hurt_rect().position.x >= hound.hurtbox().end.x - 1.0, "Elias jumps over a hound (%.1f past %.1f)" % [p.hurt_rect().position.x, hound.hurtbox().end.x])
	for body: Node in [hound, null]:
		var target: Node = body
		if target == null:
			target = spawn("res://enemies/bulwark/bulwark.tscn", Vector2(1500, 556))
			await frames(30)
			target.set_physics_process(false)
		var top: float = target.hurtbox().position.y
		p.position = Vector2(target.global_position.x + 6.0, top - p.body_size.y / 2.0 - 30.0)
		p.velocity = Vector2.ZERO
		p.reset_physics_interpolation()
		# is_on_floor() reports the last move: let him leave the floor first.
		await frames(1)
		var on_head := 0
		var landed_at := -1
		var down := -1
		var could_jump := false
		for i in 90:
			if p.head_slide != 0:
				on_head += 1
				if landed_at < 0: landed_at = i
				# A ground jump needs coyote time; on a head there is none.
				could_jump = could_jump or p.coyote_remaining > 0.0
			elif p.is_on_floor():
				down = i - landed_at
				break
			await physics_frame
		var name := "a hound" if target is PatrolHound else "the Bulwark"
		# Lead accepted the longer apex hang on 2026-11-15. Bulwark head-to-floor
		# time is 32 ticks vs 30 at apex_hang_speed=100: its post-head low-speed
		# fall takes 2 extra ticks. Allow the measured 32 plus 2 ticks.
		var slide_limit := 30 if target is PatrolHound else 34
		check(landed_at >= 0 and down >= 0 and down <= slide_limit and p.global_position.y > 540.0, "landing on %s's head slides Elias off to the floor within %d ticks (%d)" % [name, slide_limit, down])
		check(on_head > 0 and not could_jump, "while on %s's head he is not grounded (%d ticks on it)" % [name, on_head])
		check(not overlaps_elias(target), "and he ends beside %s, not inside it" % name)


func test_slide_stops_at_the_body_keeping_protection() -> void:
	await load_world(900)
	var hound := sleeping_hound(0, 1100)
	await frames(4)
	var p := world.player
	# Far enough that the slide meets the body inside its protection window.
	p.position.x = hound.hurtbox().position.x - p.body_size.x / 2.0 - 80.0
	p.reset_physics_interpolation()
	await frames(2)
	var expected := roundi(p.dodge_protection * 60.0)
	p.request_dodge(1.0)
	var guarded := 0
	var stopped_at := -1
	var guarded_after_stop := false
	var crossed := false
	for i in 60:
		await physics_frame
		crossed = crossed or overlaps_elias(hound)
		if p.dodge_guarded(): guarded += 1
		if stopped_at < 0 and p.dodge_remaining <= 0.0:
			stopped_at = i
			guarded_after_stop = p.dodge_guarded()
	check(not crossed and p.hurt_rect().end.x <= hound.hurtbox().position.x + 1.0, "the slide stops at the hound's body")
	check(stopped_at >= 0 and stopped_at < roundi(p.dodge_duration * 60.0) - 2, "it ends early, in front of the body (tick %d)" % stopped_at)
	check(guarded_after_stop and absi(guarded - expected) <= 1, "its protection runs the full window after the stop (%d of %d ticks)" % [guarded, expected])


func test_pin_overlaps_then_separates() -> void:
	await load_world(1180, [0])
	var hound: PatrolHound = world.hounds[0]
	var p := world.player
	check(await until(func() -> bool: return hound.action_state() == &"pin") >= 0, "the pounce reaches Elias's body and pins him")
	await frames(3)
	check(overlaps_elias(hound), "the pin keeps its visual overlap")
	p.request_push()
	await frames(2)
	check(hound.action_state() == &"stagger" and not overlaps_elias(hound), "after pin_break the two are apart within 2 ticks")
	await frames(20)
	check(not hound.get_collision_exceptions().has(p) and not p.get_collision_exceptions().has(hound), "and solid to each other again")


func test_enemies_line_up_and_slide_off_each_other() -> void:
	await load_world(400, [0, 1])
	var a: PatrolHound = world.hounds[0]
	var b: PatrolHound = world.hounds[1]
	# R6 C2 spawns at 13060/13180: start with that same 120 px spacing.
	a.position = Vector2(820, 570)
	b.position = Vector2(940, 570)
	var p := world.player
	var stacked := ""
	for i in 600:
		p.invulnerability = 5.0
		p.health = 5
		if overlap(a.hurtbox(), b.hurtbox()):
			stacked = "%s/%s at tick %d" % [a.action_state(), b.action_state(), i]
			break
		await physics_frame
	check(stacked.is_empty(), "two hounds chasing from one side never overlap (%s)" % stacked)
	await load_world(300)
	var low := sleeping_hound(1, 1300)
	var high: PatrolHound = world.hounds[0]
	high.set_physics_process(true)
	high.position = Vector2(1306, low.hurtbox().position.y - high.body_size.y / 2.0 - 40.0)
	high.velocity = Vector2.ZERO
	var down := await until(func() -> bool: return high.is_on_floor() and absf(high.global_position.y - low.global_position.y) < 1.0, 90)
	check(down >= 0 and not overlap(high.hurtbox(), low.hurtbox()), "a hound landing on another's head slides off beside it (%d ticks)" % down)


func test_bulwark_never_shoves_elias() -> void:
	await load_world(1000)
	var bulwark: BulwarkHound = spawn("res://enemies/bulwark/bulwark.tscn", Vector2(1260, 556))
	var p := world.player
	var start := p.global_position.x
	var moved := 0.0
	var crossed := false
	for i in 400:
		p.invulnerability = 5.0
		moved = maxf(moved, absf(p.global_position.x - start))
		crossed = crossed or overlaps_elias(bulwark)
		await physics_frame
	check(moved < 1.0 and not crossed, "an advancing, bashing Bulwark stops at Elias and never shoves him (%.1f px)" % moved)


func test_hunt_persists_and_searches_during_memory() -> void:
	await load_world(1000, [0])
	var hound: PatrolHound = world.hounds[0]
	var p := world.player
	check(await until(func() -> bool: return hound.action_state() == &"chase", 60) >= 0, "the hound sees Elias and hunts")
	# Far beyond the old 620 px give-up range (scaled ~857 px).
	place(200)
	var gave_up := false
	for i in 90:
		p.invulnerability = 5.0
		gave_up = gave_up or hound.action_state() in [&"guard", &"search"]
		await physics_frame
	check(not gave_up and hound.global_position.x < 1300.0, "far away in the Present it keeps hunting (%s at %.0f)" % [hound.action_state(), hound.global_position.x])
	await load_world(1000, [0])
	hound = world.hounds[0]
	p = world.player
	await until(func() -> bool: return hound.action_state() == &"chase", 60)
	await frames(10)
	var vanished := p.global_position.x
	check(world.try_switch_layer() and world.current_layer == 1, "Elias switches to Memory")
	await frames(2)
	check(hound.action_state() == &"search", "the hound turns to searching, not guarding")
	place(500)
	var arrive := await until(func() -> bool: return absf(hound.global_position.x - vanished) <= hound.search_arrive + 1.0, 240)
	check(arrive >= 0, "it goes to where Elias vanished (%.0f -> %.0f)" % [hound.global_position.x, vanished])
	var wander := 0.0
	var stayed := true
	for i in 180:
		wander = maxf(wander, absf(hound.global_position.x - vanished))
		stayed = stayed and hound.action_state() == &"search"
		await physics_frame
	check(stayed and wander <= hound.prowl_radius + hound.search_arrive + 4.0, "and prowls there while he is away (%.0f px)" % wander)
	world.cooldown_remaining = 0.0
	check(world.try_switch_layer(), "Elias switches back")
	await frames(2)
	check(hound.action_state() in [&"chase", &"wait", &"tell"], "the hunt resumes at once (%s)" % hound.action_state())


func test_enemies_never_leave_their_room() -> void:
	await load_world(1200, [0])
	var hound: PatrolHound = world.hounds[0]
	hound.room_span = Vector2(1000, 1800)
	var p := world.player
	await until(func() -> bool: return hound.action_state() == &"chase", 60)
	# Elias walks out of its room to the left.
	var lowest := INF
	Input.action_press(&"move_left")
	for i in 360:
		p.invulnerability = 5.0
		if p.global_position.x < 500.0: Input.action_release(&"move_left")
		lowest = minf(lowest, hound.hurtbox().position.x)
		await physics_frame
	Input.action_release(&"move_left")
	check(hound.action_state() == &"search", "Elias out of the room: it searches (%s)" % hound.action_state())
	check(lowest >= 999.0 and lowest < 1012.0, "at the room's edge, never past it (left edge %.1f)" % lowest)
	await load_world(1450)
	p = world.player
	var gun: HoundVariant = spawn("res://enemies/variants/gun.tscn", Vector2(1700, 560))
	gun.chase_span = Vector2(1300, 1900)
	await until(func() -> bool: return gun.action_state() != &"guard", 60)
	lowest = INF
	Input.action_press(&"move_left")
	for i in 360:
		p.invulnerability = 5.0
		if p.global_position.x < 300.0: Input.action_release(&"move_left")
		lowest = minf(lowest, gun.hurtbox().position.x)
		await physics_frame
	Input.action_release(&"move_left")
	check(gun.action_state() == &"search" and lowest >= 1299.0, "the Gun follows to its room's edge and holds there (left edge %.1f, %s)" % [lowest, gun.action_state()])


func test_dormant_hound_needs_waking() -> void:
	await load_world(900)
	var hound := sleeping_hound(0, 1100)
	await frames(120)
	check(hound.action_state() == &"dormant", "a dormant hound does not wake on seeing Elias")
	var seen: Array[StringName] = []
	hound.state_changed.connect(func(s: StringName) -> void: seen.append(s))
	hound.wake()
	await until(func() -> bool: return seen.size() >= 2, 200)
	check(seen.size() >= 2 and seen[1] == &"guard", "woken, it rises into guard, then detects as usual (%s)" % [seen])


func test_switch_back_into_an_enemy_is_refused() -> void:
	await load_world(1000)
	var p := world.player
	check(world.try_switch_layer() and world.current_layer == 1, "Elias goes to Memory")
	var hound := sleeping_hound(0, p.global_position.x + 10.0)
	await frames(3)
	world.cooldown_remaining = 0.0
	var reasons: Array[StringName] = []
	world.switch_rejected.connect(func(r: StringName) -> void: reasons.append(r))
	check(not world.try_switch_layer() and world.current_layer == 1, "switching back into a hound's body is refused")
	check(reasons == [&"DESTINATION_BLOCKED"] and world.refusal.rects.has(hound.hurtbox()), "with the hound's body outlined")
	place(700)
	await frames(2)
	world.cooldown_remaining = 0.0
	check(world.try_switch_layer() and world.current_layer == 0, "clear of it, the switch goes through")
	check(not overlaps_elias(hound), "and Elias stands beside it, not in it")
