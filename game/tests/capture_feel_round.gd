extends SceneTree
## ONE windowed launch for the 2026-10-27 feedback round: the particle layer
## reveal, character/background light and shadow, attack/hit interactions,
## the three hound variants, constant character scale and same-spot layer
## pairs. Quits by itself.
## Headless, it runs the same staging and prints the shot list only.
##   godot --path game --windowed -s res://tests/capture_feel_round.gd -- --window=1920x1080
## Output: production/qa/evidence/slice-feel-round/NN-name.png

var out_dir := ""
var world: VerticalSlice
var display: Node
var shots: Array[String] = []
var headless := false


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
	if out_dir.is_empty():
		out_dir = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/slice-feel-round")
	if not headless:
		DirAccess.make_dir_recursive_absolute(out_dir)
		root.get_window().size = window
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	await shoot_reveal()
	await shoot_light()
	await shoot_interactions()
	await shoot_variants()
	await shoot_scale()
	await shoot_pairs()
	print("CAPTURE_FEEL_ROUND %d shots %s -> %s" % [shots.size(), "planned (headless)" if headless else "saved", out_dir])
	quit()


func load_slice(room: StringName) -> void:
	if is_instance_valid(world):
		world.queue_free()
		await process_frame
	Engine.time_scale = 1.0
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
	print("CAPTURE_FEEL_ROUND timeout")
	return false


func save(shot: String) -> void:
	shots.append(shot)
	if headless:
		print("shot ", shots.size(), " ", shot, "  @ ", world.player.global_position, " layer ", world.current_layer)
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("%02d-%s.png" % [shots.size(), shot]))


func place(x: float, ground: float, facing := 1, layer := 0) -> void:
	var p := world.player
	world.current_layer = layer
	p.current_layer = layer
	p.collision_mask = 1 << layer
	world.apply_layer()
	world.backdrop.memory = layer == 1
	p.position = Vector2(x, ground - p.body_size.y / 2.0)
	p.velocity = Vector2.ZERO
	p.facing = facing
	p.reset_physics_interpolation()
	world.camera.snap_to_target()
	world.cooldown_remaining = 0.0


func park_enemies() -> void:
	for enemy in world.enemies:
		enemy.set_physics_process(false)


## 1. Layer switch: pixel-cell dissolve with motes, Present -> Memory.
func shoot_reveal() -> void:
	await load_slice(&"r2")
	park_enemies()
	place(2420, 600)
	await physics(40)
	world.try_switch_layer()
	for t in [0.12, 0.3, 0.5, 0.75]:
		world.seam.hold_at(t)
		await process_frame
		await save("reveal-%02d" % int(t * 100))
	world.seam.resume()
	await physics(50)
	await save("reveal-done-memory")


## 2. Light and shadow between Elias, enemies and the room.
func shoot_light() -> void:
	await load_slice(&"r2")
	park_enemies()
	place(world.rooms[&"r2"].x0 + 330, 600)
	await physics(30)
	await save("light-under-lamp-shadow")
	place(world.rooms[&"r2"].BREACH_X + 250, 600)
	await physics(30)
	await save("light-in-daylight-shaft")
	await load_slice(&"r6")
	var r6 = world.rooms[&"r6"]
	r6.power_on()
	await physics(120)
	park_enemies()
	place(r6.hounds[0].global_position.x - 160, 600)
	await physics(20)
	await save("light-hound-visor-and-elias-strips")


## 3. Attack / hit interactions.
func shoot_interactions() -> void:
	await load_slice(&"r6")
	var r6 = world.rooms[&"r6"]
	var bulwark: BulwarkHound = r6.bulwark
	bulwark.set_physics_process(false)
	for h in r6.hounds: h.set_physics_process(false)
	r6.gun.set_physics_process(false)
	place(bulwark.global_position.x - 90, 600)
	world.player.invulnerability = 30.0
	world.player.request_attack(1.0)
	await until(func() -> bool: return world.player.attack_active(), 40)
	await physics(1)
	await save("hit-blocked-by-bulwark-front")
	await load_slice(&"r2")
	var r2 = world.rooms[&"r2"]
	r2.scout.set_physics_process(false)
	place(r2.AMBUSH_X + 20, 600)
	await until(func() -> bool: return is_instance_valid(r2.hound) and r2.hound.action_state() == &"pin", 900)
	await physics(20)
	await save("hit-pinned-by-hound")
	world.player.request_push()
	await physics(6)
	await save("hit-push-breaks-pin")
	await until(func() -> bool: return r2.hound.action_state() in [&"chase", &"tell"], 200)
	world.player.invulnerability = 30.0
	await until(func() -> bool: return r2.hound.action_state() == &"whiff", 600)
	world.player.facing = 1 if r2.hound.global_position.x > world.player.global_position.x else -1
	world.player.request_attack(float(world.player.facing))
	await until(func() -> bool: return world.player.attack_active(), 40)
	await physics(1)
	await save("hit-strike-sparks-at-blade")


## 4. The three variants (graybox: idle frames, amber light, pixel VFX).
func shoot_variants() -> void:
	await load_slice(&"r2")
	var r2 = world.rooms[&"r2"]
	if is_instance_valid(r2.hound):
		r2.hound.set_physics_process(false)
	place(r2.SCOUT_X - 380, 600)
	world.player.invulnerability = 60.0
	await until(func() -> bool: return r2.scout.action_state() == &"tell", 600)
	await physics(10)
	await save("variant-scout-tell")
	world.add_smoke(r2.scout.global_position + Vector2(-80, -20), 90.0, 3.0)
	await physics(20)
	await save("variant-scout-smoke")
	await load_slice(&"r7")
	var r7 = world.rooms[&"r7"]
	for id in [&"valve_a", &"valve_b", &"pump", &"distributor"]:
		r7._operate(null, id)
	await until(func() -> bool: return is_equal_approx(r7.bridge.position.y, r7.F2), 200)
	place(r7.F2_EAST.x + 20, r7.F2)
	world.player.invulnerability = 60.0
	await until(func() -> bool: return r7.arc.action_state() == &"tell", 600)
	await physics(30)
	await save("variant-arc-coil-tell")
	await until(func() -> bool: return r7.arc.action_state() == &"attack", 60)
	await physics(6)
	await save("variant-arc-discharge")
	r7.arc.take_hit(r7.arc.health, world.player.global_position)
	await physics(20)
	await save("variant-arc-death-field")
	await load_slice(&"r6")
	var r6 = world.rooms[&"r6"]
	r6.power_on()
	for h in r6.hounds: h.set_physics_process(false)
	await physics(60)
	place(r6.PLATFORM.position.x - 420, 600)
	world.player.invulnerability = 60.0
	await until(func() -> bool: return r6.gun.action_state() == &"attack", 900)
	await physics(16)
	await save("variant-gun-volley")
	await until(func() -> bool: return r6.gun.action_state() == &"recover", 200)
	await physics(10)
	await save("variant-gun-reload-weak")


## 5. One character size everywhere: Elias against R1, R4, R7, R8.
func shoot_scale() -> void:
	for spec in [[&"r1", 900.0, 600.0], [&"r4", 7900.0, 600.0], [&"r7", 15500.0, 600.0], [&"r8", 18700.0, 0.0]]:
		await load_slice(spec[0])
		park_enemies()
		place(spec[1], spec[2])
		await physics(30)
		await save("scale-%s" % spec[0])


## 6. Same spot in both layers: every Present piece has its Memory twin.
func shoot_pairs() -> void:
	for spec in [[&"r1", 1000.0], [&"r2", 2000.0], [&"r6", 12600.0]]:
		await load_slice(spec[0])
		park_enemies()
		for layer in 2:
			place(spec[1], 600, 1, layer)
			await physics(30)
			await save("pair-%s-%s" % [spec[0], "present" if layer == 0 else "memory"])
