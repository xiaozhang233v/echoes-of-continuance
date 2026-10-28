extends "res://tests/capture_feel_round.gd"
## ONE windowed launch for the batch 1 + 2 animations (locked 2026-10-27)
## in the slice: the patrol hound's pin, stagger, dormant, wake, prowl and
## shocked clips; Elias's pinned, pin_break, deflect and knockdown; the
## Bulwark's clips; Scout, Arc and Gun. Quits by itself; headless it prints
## the shot list only.
##   godot --path game --windowed -s res://tests/capture_anim_round.gd -- --window=1920x1080
## Output: production/qa/evidence/slice-anim-round/NN-name.png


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
		out_dir = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/slice-anim-round")
	if not headless:
		DirAccess.make_dir_recursive_absolute(out_dir)
		root.get_window().size = window
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	await shoot_pin()
	await shoot_c2_hounds()
	await shoot_bulwark()
	await shoot_scout()
	await shoot_arc()
	await shoot_gun()
	print("CAPTURE_ANIM_ROUND %d shots %s -> %s" % [shots.size(), "planned (headless)" if headless else "saved", out_dir])
	quit()


## R2 ambush: the pin, Elias's push off it, the hound thrown into stagger.
func shoot_pin() -> void:
	await load_slice(&"r2")
	var r2 = world.rooms[&"r2"]
	r2.scout.set_physics_process(false)
	place(r2.AMBUSH_X + 20, 600)
	await until(func() -> bool: return is_instance_valid(r2.hound) and r2.hound.action_state() == &"pin", 900)
	await physics(30)
	await save("hound-pin-elias-pinned")
	world.player.request_push()
	await physics(4)
	await save("elias-pin-break")
	await physics(6)
	await save("hound-stagger")


## R6 C2: dormant hounds, their wake on lights-on, one prowling while the
## other holds the melee slot, and a hound shocked in the live puddle.
func shoot_c2_hounds() -> void:
	await load_slice(&"r6")
	var r6 = world.rooms[&"r6"]
	r6.gun.set_physics_process(false)
	r6.bulwark.set_physics_process(false)
	place(r6.hounds[0].global_position.x - 260, 600)
	await physics(20)
	await save("hound-dormant")
	r6.power_on()
	await until(func() -> bool: return r6.hounds.any(func(h: PatrolHound) -> bool: return h.visual.clip_name == &"wake" and h.visual.event_active(&"flash_amber")), 400)
	await save("hound-wake-visor")
	world.player.invulnerability = 60.0
	await until(func() -> bool: return r6.hounds.any(func(h: PatrolHound) -> bool: return h.action_state() == &"wait"), 400)
	await physics(14)
	await save("hound-prowl-waiting")
	var hound: PatrolHound = r6.hounds[0]
	hound.position = Vector2((r6.PUDDLE.x + r6.PUDDLE.y) / 2.0, hound.position.y)
	hound.reset_physics_interpolation()
	hound.shock()
	await physics(20)
	await save("hound-shocked")


## R6 C3: Bulwark tell, bash and Elias's knockdown; a strike off its shield
## (block + Elias's deflect); the slow turn; a rear-vent hit; the overload.
func shoot_bulwark() -> void:
	await load_slice(&"r6")
	var r6 = world.rooms[&"r6"]
	r6.power_on()
	await physics(2)
	park_enemies()
	var bulwark: BulwarkHound = r6.bulwark
	bulwark.set_physics_process(true)
	place(bulwark.global_position.x - 300, 600)
	await until(func() -> bool: return bulwark.action_state() == &"tell" and bulwark.visual.event_active(&"flash_amber"), 600)
	await save("bulwark-tell-shield-flare")
	await until(func() -> bool: return bulwark.action_state() == &"bash", 60)
	await physics(4)
	await save("bulwark-bash")
	await until(func() -> bool: return world.player.action_state() == &"knockdown", 60)
	await physics(14)
	await save("elias-knockdown")
	await until(func() -> bool: return world.player.can_act(), 120)
	bulwark.set_physics_process(false)
	place(bulwark.global_position.x - 90, 600)
	world.player.invulnerability = 30.0
	world.player.request_attack(1.0)
	await until(func() -> bool: return world.player.action_state() == &"deflect", 40)
	await physics(3)
	await save("elias-deflect-bulwark-block")
	await physics(30)
	place(bulwark.global_position.x + 150, 600, -1)
	world.player.invulnerability = 60.0
	bulwark.set_physics_process(true)
	await until(func() -> bool: return bulwark.action_state() == &"turn", 120)
	await physics(45)
	await save("bulwark-turn")
	await until(func() -> bool: return bulwark.action_state() != &"turn", 120)
	bulwark.set_physics_process(false)
	bulwark.take_hit(1, bulwark.global_position + Vector2(-bulwark.facing * 60, 0))
	await physics(1)
	bulwark.set_physics_process(true)
	await physics(4)
	await save("bulwark-vent-hurt")
	while bulwark.health > 0:
		bulwark.take_hit(1, bulwark.global_position + Vector2(-bulwark.facing * 60, 0))
	await physics(90)
	await save("bulwark-overload")


## R2: the Scout's tell, bite, hop back and smoke canister.
func shoot_scout() -> void:
	await load_slice(&"r2")
	var r2 = world.rooms[&"r2"]
	if is_instance_valid(r2.hound):
		r2.hound.set_physics_process(false)
	var scout: HoundVariant = r2.scout
	place(r2.SCOUT_X - 380, 600)
	world.player.invulnerability = 60.0
	await until(func() -> bool: return scout.action_state() == &"tell", 600)
	await physics(8)
	await save("scout-bite-tell")
	await until(func() -> bool: return scout.action_state() == &"attack", 30)
	await physics(3)
	await save("scout-bite")
	await until(func() -> bool: return scout.action_state() == &"retreat", 30)
	await physics(5)
	await save("scout-retreat")
	scout._smoke_timer = 999.0
	await until(func() -> bool: return world.get_children().any(func(n: Node) -> bool: return n is HoundVariant.Canister), 300)
	await physics(10)
	await save("scout-canister")
	await until(func() -> bool: return world.get_children().any(func(n: Node) -> bool: return n is SmokeCloud), 120)
	await physics(25)
	await save("scout-smoke")


## R7 F2: the Arc's charge, discharge bolts, and its death field.
func shoot_arc() -> void:
	await load_slice(&"r7")
	var r7 = world.rooms[&"r7"]
	for id in [&"valve_a", &"valve_b", &"pump", &"distributor"]:
		r7._operate(null, id)
	await until(func() -> bool: return is_equal_approx(r7.bridge.position.y, r7.F2), 200)
	place(r7.F2_EAST.x + 20, r7.F2)
	world.player.invulnerability = 60.0
	var arc: HoundVariant = r7.arc
	await until(func() -> bool: return arc.action_state() == &"tell" and arc.visual.event_active(&"flash_amber"), 900)
	await save("arc-charge")
	await until(func() -> bool: return arc.action_state() == &"attack", 60)
	await physics(5)
	await save("arc-discharge")
	arc.take_hit(arc.health, world.player.global_position)
	await physics(30)
	await save("arc-death-field")


## R6 platform: the Gun's plant, volley of shells and reload.
func shoot_gun() -> void:
	await load_slice(&"r6")
	var r6 = world.rooms[&"r6"]
	r6.power_on()
	for h in r6.hounds: h.set_physics_process(false)
	r6.bulwark.set_physics_process(false)
	await physics(60)
	place(r6.PLATFORM.position.x - 420, 600)
	world.player.invulnerability = 60.0
	var gun: HoundVariant = r6.gun
	await until(func() -> bool: return gun.action_state() == &"tell", 900)
	await physics(10)
	await save("gun-plant")
	await until(func() -> bool: return gun.action_state() == &"attack", 60)
	await physics(12)
	await save("gun-volley-shells")
	await until(func() -> bool: return gun.weak_point_open(), 120)
	await physics(8)
	await save("gun-reload-weak")
