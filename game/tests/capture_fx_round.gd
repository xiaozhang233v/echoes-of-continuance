extends "res://tests/capture_feel_round.gd"
## ONE windowed launch for the 2026-10-27 effects pass (lead: effects must
## read real, no AI-looking rings): the lobed switch front, Arc bolts and
## floor arcs, pixel smoke, and the physical stand-ins for Elias's ring and
## wave strips. Quits by itself; headless it prints the shot list only.
##   godot --path game --windowed -s res://tests/capture_fx_round.gd -- --window=1920x1080
## Output: production/qa/evidence/slice-fx-round/NN-name.png


func run() -> void:
	headless = DisplayServer.get_name() == "headless"
	var window := Vector2i(1920, 1080)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--window="):
			var parts := arg.trim_prefix("--window=").split("x")
			window = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	if out_dir.is_empty():
		out_dir = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/slice-fx-round")
	if not headless:
		DirAccess.make_dir_recursive_absolute(out_dir)
		root.get_window().size = window
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	await shoot_front()
	await shoot_arc()
	await shoot_smoke()
	await shoot_elias_moves()
	print("CAPTURE_FX_ROUND %d shots %s -> %s" % [shots.size(), "planned (headless)" if headless else "saved", out_dir])
	quit()


## The switch front at three moments, Present -> Memory, then back.
func shoot_front() -> void:
	await load_slice(&"r2")
	park_enemies()
	place(2420, 600)
	await physics(40)
	world.try_switch_layer()
	for t in [0.15, 0.35, 0.6]:
		world.seam.hold_at(t)
		await process_frame
		await save("front-to-memory-%02d" % int(t * 100))
	world.seam.resume()
	await physics(60)
	world.cooldown_remaining = 0.0
	world.try_switch_layer()
	world.seam.hold_at(0.35)
	await process_frame
	await save("front-to-present-35")
	world.seam.resume()


## Arc hound: bolts from the coil at two moments, then the floor field.
func shoot_arc() -> void:
	await load_slice(&"r7")
	var r7 = world.rooms[&"r7"]
	for id in [&"valve_a", &"valve_b", &"pump", &"distributor"]:
		r7._operate(null, id)
	await until(func() -> bool: return is_equal_approx(r7.bridge.position.y, r7.F2), 200)
	place(r7.F2_EAST.x + 20, r7.F2)
	world.player.invulnerability = 60.0
	await until(func() -> bool: return r7.arc.action_state() == &"attack", 900)
	await physics(4)
	await save("arc-bolts-early")
	await physics(6)
	await save("arc-bolts-full")
	r7.arc.take_hit(r7.arc.health, world.player.global_position)
	await physics(40)
	await save("arc-floor-field")


## Scout smoke: the burst and the cloud a second later.
func shoot_smoke() -> void:
	await load_slice(&"r2")
	var r2 = world.rooms[&"r2"]
	park_enemies()
	place(r2.SCOUT_X - 380, 600)
	await physics(20)
	world.add_smoke(world.player.global_position + Vector2(160, -20), 90.0, 3.0)
	await physics(12)
	await save("smoke-burst")
	await physics(60)
	await save("smoke-one-second")


## Elias: double jump, heavy landing and push, each a few frames in.
func shoot_elias_moves() -> void:
	await load_slice(&"r1")
	park_enemies()
	place(900, 600)
	await physics(20)
	Input.action_press("jump")
	await physics(2)
	Input.action_release("jump")
	await until(func() -> bool: return world.player.velocity.y > -200.0, 120)
	Input.action_press("jump")
	await physics(2)
	Input.action_release("jump")
	await physics(5)
	await save("elias-double-jump-air-kick")
	await until(func() -> bool: return world.player.is_on_floor(), 200)
	await physics(30)
	# R1 is too low for a real heavy-landing drop: land from a short fall and
	# play the heavy landing clip (same events, same stand-in effect).
	place(1100, 600)
	world.player.position.y -= 120
	world.player.reset_physics_interpolation()
	await physics(3)
	await until(func() -> bool: return world.player.is_on_floor(), 200)
	world.player.visual.play(&"heavy_land", true)
	await physics(7)
	await save("elias-heavy-land-plume")
	await physics(60)
	world.player.request_push(1.0)
	await physics(6)
	await save("elias-push-gust")
