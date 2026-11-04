extends "res://tests/capture_hound_interactions.gd"
## ONE windowed launch for Elias's plunge and pulse against the dogs
## (design/quick-specs/plunge-and-pulse-moves-2026-10-28.md), staged in R6
## with the power on, on the full-height C2 floor. The Bulwark is moved there
## for the plunge shots (the C3 corridor's 186 px ceiling leaves no room
## above it). Hit-stop moments are saved while the hit-stop holds them.
## Quits by itself; headless it prints the shot list only.
##   godot --path game --windowed -s res://tests/capture_plunge_pulse.gd -- --window=1920x1080
## Output: production/qa/evidence/plunge-pulse/NN-name.png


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
		out_dir = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/plunge-pulse")
	if not headless:
		DirAccess.make_dir_recursive_absolute(out_dir)
		root.get_window().size = window
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	await shoot_plunge()
	await shoot_plunge_head()
	await shoot_plunge_bulwark()
	await shoot_plunge_reactions()
	await shoot_pulse()
	await shoot_pulse_reactions()
	await shoot_pulse_bulwark()
	await shoot_charges()
	print("CAPTURE_PLUNGE_PULSE %d shots %s -> %s" % [shots.size(), "planned (headless)" if headless else "saved", out_dir])
	quit()


## Elias's feet [param height] px above the floor.
func lift(height: float) -> void:
	var p := world.player
	p.air_moves_enabled = true
	p.position.y = r6.ground - p.body_size.y / 2.0 - height
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()


## A frozen enemy standing at [param x] on the C2 floor.
func still(enemy: Node, x: float) -> Node:
	enemy.set_physics_process(false)
	enemy.position = Vector2(x, r6.ground - enemy.body_size.y / 2.0)
	enemy.reset_physics_interpolation()
	return enemy


## The hang, the fall, a landing that hits a hound beside him.
func shoot_plunge() -> void:
	var p := await stage()
	p.invulnerability = 9.0
	still(hound_at(p.global_position.x + 60), p.global_position.x + 60)
	lift(200)
	await physics(1)
	p.request_plunge()
	await physics(4)
	await save("plunge-hang")
	await until(func() -> bool: return p.action_state() == &"plunge_fall", 20)
	await physics(3)
	await save("plunge-fall")
	await until(func() -> bool: return p.plunge == EchoPlayer.Plunge.LAND, 40)
	await save("plunge-land-hits-hound-held")
	await resume()
	await physics(6)
	await save("plunge-land-hound-hurt")


## Onto a hound's head: it is hit and he bounces up off it.
func shoot_plunge_head() -> void:
	var p := await stage()
	p.invulnerability = 9.0
	still(hound_at(p.global_position.x), p.global_position.x)
	lift(200)
	await physics(1)
	p.request_plunge()
	await until(func() -> bool: return p.just_bounced, 60)
	await save("plunge-head-hit-held")
	await resume()
	await physics(6)
	await save("plunge-head-bounce-%s" % p.visual.clip_name)


## Staged on C2: the vent half takes the hit, the shield half blocks it.
func shoot_plunge_bulwark() -> void:
	for back in [true, false]:
		var p := await stage(420)
		p.invulnerability = 9.0
		var bulwark: BulwarkHound = still(r6.bulwark, p.global_position.x + 160)
		var behind := -bulwark.facing
		put(bulwark.global_position.x + (behind if back else -behind) * 24.0, 1)
		lift(130)
		await physics(1)
		p.request_plunge()
		await until(func() -> bool: return p.just_bounced, 60)
		await save("plunge-bulwark-%s-held" % ("vent" if back else "shield"))
		await resume()
		await physics(5)
		await save("plunge-bulwark-%s" % ("vent-steam" if back else "shield-%s" % bulwark.visual.clip_name))


## A sleeping hound clanks; a Scout breaks.
func shoot_plunge_reactions() -> void:
	var p := await stage()
	p.invulnerability = 9.0
	var hound := hound_at(p.global_position.x + 60)
	hound._sleep()
	still(hound, p.global_position.x + 60)
	lift(160)
	await physics(1)
	p.request_plunge()
	await until(func() -> bool: return p.plunge == EchoPlayer.Plunge.LAND, 40)
	await save("plunge-sleeping-hound-clank-held")
	await resume()
	await physics(6)
	await save("plunge-sleeping-hound-still-%s" % hound.action_state())
	p = await stage()
	p.invulnerability = 9.0
	still(spawn(SCOUT, p.global_position.x + 60), p.global_position.x + 60)
	lift(160)
	await physics(1)
	p.request_plunge()
	await until(func() -> bool: return p.plunge == EchoPlayer.Plunge.LAND, 40)
	await save("plunge-scout-shatter-held")


## The pulse: fire tick aimed down at a hound, the bolt in flight, the hit;
## then a hound right under the bracer.
func shoot_pulse() -> void:
	var p := await stage()
	p.invulnerability = 9.0
	var hound: PatrolHound = still(hound_at(p.global_position.x + 260), p.global_position.x + 260)
	p.request_pulse(1.0)
	await until(func() -> bool: return p.pulse_left < p.pulse_charges, 20)
	await save("pulse-fire-aimed")
	await physics(6)
	await save("pulse-bolt-flight")
	await until(func() -> bool: return hound.health < hound.max_health, 30)
	await save("pulse-hits-hound-held")
	await resume()
	await physics(4)
	await save("pulse-hound-hurt")
	p = await stage()
	p.invulnerability = 9.0
	hound = still(hound_at(p.global_position.x + 52), p.global_position.x + 52)
	p.request_pulse(1.0)
	await until(func() -> bool: return hound.health < hound.max_health, 20)
	await save("pulse-point-blank-held")


## Two bolts finish an Arc from 300 px and its field stays far from him; a
## bolt into the Gun's reload.
func shoot_pulse_reactions() -> void:
	var p := await stage()
	var arc: HoundVariant = still(spawn(ARC, p.global_position.x + 300), p.global_position.x + 300)
	for shot in 2:
		p.request_pulse(1.0)
		await until(func() -> bool: return p.can_act(), 40)
		await resume()
	await until(func() -> bool: return arc.action_state() == &"dead", 60)
	await resume()
	arc.set_physics_process(true)
	var field: Node = null
	for i in 200:
		for child in world.get_children():
			if child is ArcField: field = child
		if field != null: break
		await physics_frame
	await physics(20)
	await save("pulse-arc-killed-field-far")
	p = await stage()
	p.invulnerability = 9.0
	var gun: HoundVariant = spawn(GUN, p.global_position.x + 260)
	gun._set_state(HoundVariant.State.RECOVER)
	await physics(1)
	p.request_pulse(1.0)
	await until(func() -> bool: return gun.health < gun.health_by_kind[HoundVariant.Kind.GUN], 40)
	await save("pulse-gun-reload-hit-held")


## The C3 corridor: a bolt from the front bursts on the shield, one from
## behind hits the vent.
func shoot_pulse_bulwark() -> void:
	var bulwark := await bulwark_stage(-260)
	var p := world.player
	p.invulnerability = 9.0
	bulwark.set_physics_process(false)
	p.request_pulse(1.0)
	await until(func() -> bool: return bulwark.visual.clip_name == &"block", 40)
	await physics(2)
	await save("pulse-bulwark-front-shield")
	bulwark = await bulwark_stage(260)
	p = world.player
	p.invulnerability = 9.0
	bulwark.set_physics_process(false)
	p.request_pulse(-1.0)
	await until(func() -> bool: return bulwark.health < bulwark.max_health, 40)
	await save("pulse-bulwark-vent-held")
	await resume()
	await physics(5)
	await save("pulse-bulwark-vent-steam")


## The HUD's three charge arcs: two left, none left and blinking, one coming
## back.
func shoot_charges() -> void:
	var p := await stage()
	p.request_pulse(1.0)
	await until(func() -> bool: return p.can_act(), 40)
	await save("hud-charges-two")
	for shot in 2:
		p.request_pulse(1.0)
		await until(func() -> bool: return p.can_act(), 40)
	p.request_pulse(1.0)
	await physics(4)
	await save("hud-charges-empty-blink")
	await physics(60)
	await save("hud-charge-coming-back")
