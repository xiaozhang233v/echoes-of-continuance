extends SceneTree
## ONE windowed launch for the enemy-body rules (quick spec
## enemy-solid-bodies-and-room-chase-2026-10-28): blocked by a body, jump
## over, slide off a head, slide stops at a body, the pin and its break,
## hounds lining up, the hunt resuming after Memory, the refusal outline,
## the Bulwark holding at Elias, and C2's hound stopping at C3. Quits by
## itself. Headless, it runs the same staging and prints the shot list only.
##   godot --path game --windowed -s res://tests/capture_enemy_bodies.gd -- --window=1920x1080
## Output: production/qa/evidence/enemy-body-blocking/NN-name.png

var out_dir := ""
var world: VerticalSlice
var display: Node
var shots: Array[String] = []
var headless := false
## Shot numbers to save (--only=7,11); empty saves every shot. The staging
## always runs in full so the numbers stay the same.
var only: Array[int] = []


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	headless = DisplayServer.get_name() == "headless"
	var window := Vector2i(1920, 1080)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--window="):
			var parts := arg.trim_prefix("--window=").split("x")
			window = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			for n in arg.trim_prefix("--only=").split(","):
				only.append(int(n))
	if out_dir.is_empty():
		out_dir = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/enemy-body-blocking")
	if not headless:
		DirAccess.make_dir_recursive_absolute(out_dir)
		root.get_window().size = window
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	await shoot_bodies()
	await shoot_pin_and_queue()
	await shoot_hunt()
	await shoot_bulwark_and_rooms()
	print("CAPTURE_ENEMY_BODIES %d shots %s -> %s" % [shots.size(), "planned (headless)" if headless else "saved", out_dir])
	quit()


func load_slice(room: StringName) -> void:
	if is_instance_valid(world):
		world.queue_free()
		await process_frame
	for action in ["move_left", "move_right", "jump", "attack", "dodge", "push", "switch_layer", "interact"]:
		Input.action_release(action)
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.skip_intro = true
	if display.container == null and not headless:
		root.add_child(world)
		current_scene = world
		display.adopt(world)
	elif not headless:
		display.viewport.add_child(world)
	else:
		root.add_child(world)
	await physics(3)
	world.begin_at(room)
	world.anchor_acquired = true
	await physics(3)


func physics(count: int) -> void:
	for i in count:
		await physics_frame


func until(condition: Callable, limit := 900) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
	print("CAPTURE_ENEMY_BODIES timeout")
	return false


func save(shot: String) -> void:
	shots.append(shot)
	if not only.is_empty() and not only.has(shots.size()):
		return
	if headless:
		print("shot ", shots.size(), " ", shot, "  @ ", world.player.global_position, " layer ", world.current_layer)
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("%02d-%s.png" % [shots.size(), shot]))


## Elias on the floor at [param x] in the Present.
func place(x: float, facing := 1) -> void:
	var p := world.player
	p.position = Vector2(x, 600 - p.body_size.y / 2.0)
	p.velocity = Vector2.ZERO
	p.facing = facing
	p.reset_physics_interpolation()
	world.camera.snap_to_target()
	world.cooldown_remaining = 0.0


## R6 with the power on and both C2 hounds awake, everything parked.
func r6_awake() -> Variant:
	await load_slice(&"r6")
	var r6 = world.rooms[&"r6"]
	r6.power_on()
	await until(func() -> bool: return r6.hounds.all(func(h: PatrolHound) -> bool: return h.state != PatrolHound.State.DORMANT and h.state != PatrolHound.State.RECOVER), 400)
	for enemy in world.enemies:
		enemy.set_physics_process(false)
	return r6


func stand(hound: PatrolHound, x: float) -> void:
	hound.position = Vector2(x, 600 - hound.body_size.y / 2.0)
	hound.velocity = Vector2.ZERO
	hound.facing = -1
	hound.visual.facing = -1
	hound.visual.play(&"idle", true)
	hound.reset_physics_interpolation()


## 1-4: blocked by a body, jump over it, slide off its head, the slide stops.
func shoot_bodies() -> void:
	var r6 = await r6_awake()
	var hound: PatrolHound = r6.hounds[0]
	r6.hounds[1].position.x += 3000
	r6.gun.position.x += 3000
	# West of the live puddle (12620-12840): it would shock Elias.
	stand(hound, 12460)
	place(12320)
	await physics(10)
	Input.action_press(&"move_right")
	await physics(40)
	Input.action_release(&"move_right")
	await physics(6)
	await save("blocked-by-hound-body")
	place(12160)
	world.player.invulnerability = 5.0
	await physics(4)
	Input.action_press(&"move_right")
	await until(func() -> bool: return world.player.global_position.x >= hound.global_position.x - 150.0, 90)
	Input.action_press(&"jump")
	await until(func() -> bool: return world.player.global_position.x >= hound.global_position.x - 4.0, 60)
	await save("jump-over-hound")
	Input.action_release(&"jump")
	await until(func() -> bool: return world.player.is_on_floor(), 90)
	Input.action_release(&"move_right")
	await physics(10)
	var p := world.player
	p.position = Vector2(hound.global_position.x + 6.0, hound.hurtbox().position.y - p.body_size.y / 2.0 - 20.0)
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	await until(func() -> bool: return p.head_slide != 0, 40)
	await physics(4)
	await save("slides-off-hound-head")
	await physics(30)
	place(hound.hurtbox().position.x - p.body_size.x / 2.0 - 90.0)
	await physics(6)
	p.request_dodge(1.0)
	await until(func() -> bool: return p.dodge_remaining <= 0.0, 60)
	await save("slide-stops-at-body-protected" if p.dodge_guarded() else "slide-stops-at-body")


## 5-7: the pin overlaps, pin_break separates at once, two hounds queue.
func shoot_pin_and_queue() -> void:
	var r6 = await r6_awake()
	var hound: PatrolHound = r6.hounds[0]
	r6.hounds[1].position.x += 3000
	r6.gun.position.x += 3000
	stand(hound, 12520)
	place(12240)
	world.player.invulnerability = 0.0
	hound.set_physics_process(true)
	await until(func() -> bool: return hound.action_state() == &"pin", 400)
	await physics(8)
	await save("pin-keeps-overlap")
	world.player.request_push()
	await physics(3)
	await save("pin-break-apart")
	var r6b = await r6_awake()
	var a: PatrolHound = r6b.hounds[0]
	var b: PatrolHound = r6b.hounds[1]
	r6b.gun.position.x += 3000
	# Match the real R6 C2 spawn spacing (13060/13180).
	stand(a, 12480)
	stand(b, 12600)
	place(12160)
	for h in [a, b]:
		h.set_physics_process(true)
	# One tells; the other stands queued behind it on the floor (a queued
	# hound holds in chase or wait).
	var lined := func() -> bool:
		for pair in [[a, b], [b, a]]:
			if pair[0].action_state() == &"tell" and pair[1].action_state() in [&"chase", &"wait"] and pair[1].is_on_floor() and absf(pair[1].velocity.x) < 1.0:
				return true
		return false
	var found := false
	for i in 400:
		world.player.invulnerability = 5.0
		if lined.call():
			found = true
			break
		await physics_frame
	if not found:
		print("CAPTURE_ENEMY_BODIES timeout: no tell/queued pair (%s, %s)" % [a.action_state(), b.action_state()])
	await physics(8)
	await save("hounds-queue-one-tells")


## 8-9: the hunt resumes at the vanish spot; switching back into a hound.
func shoot_hunt() -> void:
	var r6 = await r6_awake()
	var hound: PatrolHound = r6.hounds[0]
	r6.hounds[1].position.x += 3000
	r6.gun.position.x += 3000
	stand(hound, 12560)
	place(12300)
	hound.set_physics_process(true)
	await until(func() -> bool: return hound.action_state() == &"chase", 60)
	world.try_switch_layer()
	world.player.invulnerability = 5.0
	place(12100)
	await until(func() -> bool: return absf(hound.global_position.x - 12300) <= 70.0 and hound.action_state() == &"search", 240)
	await physics(30)
	world.cooldown_remaining = 0.0
	world.try_switch_layer()
	await physics(4)
	await save("hunt-resumes-from-vanish-spot")
	place(12100)
	world.try_switch_layer()
	await physics(2)
	hound.set_physics_process(false)
	stand(hound, world.player.global_position.x + 10.0)
	await physics(3)
	world.cooldown_remaining = 0.0
	world.try_switch_layer()
	await physics(4)
	await save("switch-back-refused-hound-outlined")


## 10-11: the Bulwark holds at Elias (no shove); C2's hound stops at C3.
func shoot_bulwark_and_rooms() -> void:
	await load_slice(&"r6")
	var r6 = world.rooms[&"r6"]
	# C3 now stays dormant until C2 clears, as in the C3 gameplay checks.
	world.cleared_encounters[&"c2"] = true
	r6._physics_process(0.0)
	var bulwark: BulwarkHound = r6.bulwark
	place(bulwark.global_position.x - 260)
	world.player.facing = 1
	var start := world.player.global_position.x
	for i in 300:
		world.player.invulnerability = 5.0
		if bulwark.action_state() == &"bash" and EnemyBody.touched(bulwark, world.player):
			break
		await physics_frame
	await physics(6)
	await save("bulwark-holds-at-elias-shift-%dpx" % roundi(absf(world.player.global_position.x - start)))
	var r6b = await r6_awake()
	var hound: PatrolHound = r6b.hounds[0]
	r6b.hounds[1].position.x += 3000
	r6b.gun.position.x += 3000
	r6b.bulwark.position.x += 3000
	# Clear of the 1 EH platform (13300-13560), which would block its sight:
	# both between it and C3's entry.
	# Elias walks out of C2 past C3's entry; the hound chases to the line.
	stand(hound, 13600)
	place(hound.hurtbox().end.x + world.player.body_size.x / 2.0)
	world.player.invulnerability = 5.0
	hound.set_physics_process(true)
	await until(func() -> bool: return hound.action_state() != &"guard", 60)
	Input.action_press(&"move_right")
	for i in 150:
		world.player.invulnerability = 5.0
		if world.player.global_position.x >= 13900.0:
			Input.action_release(&"move_right")
		await physics_frame
	Input.action_release(&"move_right")
	world.player.facing = -1
	await physics(4)
	if headless:
		print("  hound %s at %.0f (right edge %.0f, C3 entry 13700)" % [hound.action_state(), hound.global_position.x, hound.hurtbox().end.x])
	await save("c2-hound-stops-at-c3-entry")
