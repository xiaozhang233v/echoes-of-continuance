extends "res://tests/capture_feel_round.gd"
## ONE windowed launch for the hound interaction pass
## (design/quick-specs/hound-interaction-pass-2026-10-28.md; matrix
## production/qa/hound-interaction-matrix-2026-10-28.md): every cell the pass
## touched, staged in R6 with the power on (C2 floor for the hounds and the
## variants, the C3 corridor for the Bulwark). Hit-stop moments are saved
## while the hit-stop holds them. Quits by itself; headless it prints the
## shot list only.
##   godot --path game --windowed -s res://tests/capture_hound_interactions.gd -- --window=1920x1080
## Output: production/qa/evidence/hound-interactions/NN-name.png

const SCOUT := preload("res://enemies/variants/scout.tscn")
const ARC := preload("res://enemies/variants/arc.tscn")
const GUN := preload("res://enemies/variants/gun.tscn")

var r6: Node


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
		out_dir = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/hound-interactions")
	if not headless:
		DirAccess.make_dir_recursive_absolute(out_dir)
		root.get_window().size = window
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	await shoot_pin()
	await shoot_blast()
	await shoot_scout()
	await shoot_arc()
	await shoot_air_slash()
	await shoot_pushes()
	await shoot_sleeping()
	await shoot_bulwark()
	print("CAPTURE_HOUND_INTERACTIONS %d shots %s -> %s" % [shots.size(), "planned (headless)" if headless else "saved", out_dir])
	quit()


## R6 lit, every enemy parked, Elias on the C2 floor [param ahead] px past
## the room's start, facing right and unprotected.
func stage(ahead := 260.0) -> EchoPlayer:
	await load_slice(&"r6")
	r6 = world.rooms[&"r6"]
	r6.power_on()
	# Let the lights-on sequence finish: it wakes the C2 hounds as it goes.
	await until(func() -> bool: return r6._lights_time < 0.0, 600)
	park_enemies()
	for hound in r6.hounds:
		hound.position.x += 9000
	put(r6.x0 + ahead, 1)
	await physics(4)
	world.player.invulnerability = 0.0
	return world.player


## The first C2 hound awake at [param x] on the floor.
func hound_at(x: float) -> PatrolHound:
	var hound: PatrolHound = r6.hounds[0]
	hound.position = Vector2(x, r6.ground - hound.body_size.y / 2.0)
	hound.home = hound.position
	hound.velocity = Vector2.ZERO
	if hound.state == PatrolHound.State.DORMANT:
		hound.wake()
	hound.state = PatrolHound.State.GUARD
	hound.visual.emissive_gain = 1.0
	hound.visual.play(&"idle", true)
	hound.set_physics_process(true)
	hound.reset_physics_interpolation()
	return hound


## A variant scene standing on the floor at [param x], hunting.
func spawn(scene: PackedScene, x: float) -> Node:
	var enemy: Node = scene.instantiate()
	enemy.position = Vector2(x, r6.ground - 60)
	world.add_child(enemy)
	world.register(enemy)
	enemy.position.y = r6.ground - enemy.body_size.y / 2.0
	enemy.reset_physics_interpolation()
	return enemy


## place() of the base script, keeping Elias solid to enemy bodies (it sets
## the mask to the world only).
func put(x: float, facing: int) -> void:
	place(x, r6.ground, facing)
	world.player.collision_mask = world.body_mask(0)


## Waits out a hit-stop (time scale 0) on process frames.
func resume() -> void:
	while Engine.time_scale == 0.0:
		await process_frame


func shoot_pin() -> void:
	var p := await stage()
	var hound := hound_at(p.global_position.x + 240)
	await until(func() -> bool: return hound.action_state() == &"pin", 400)
	await save("pin-pounce-lands-held")
	await resume()
	var health := p.health
	await until(func() -> bool: return p.health < health, 90)
	await save("pin-bite-spark")
	await resume()
	await physics(10)
	p.request_push()
	await physics(1)
	await save("pin-break-held")
	await resume()
	await physics(8)
	await save("pin-break-hound-thrown")


func shoot_blast() -> void:
	var p := await stage()
	var hound := hound_at(p.global_position.x + 60)
	hound.take_hit(hound.health, p.global_position + Vector2(-200, 0))
	await until(func() -> bool: return hound.action_state() == &"gone", 260)
	await save("hound-blast-held")
	await resume()
	await physics(12)
	await save("hound-blast-knockdown")


func shoot_scout() -> void:
	var p := await stage()
	var scout: HoundVariant = spawn(SCOUT, p.global_position.x + 170)
	await until(func() -> bool: return p.health < p.MAX_HEALTH, 300)
	await save("scout-bite-held")
	await resume()
	await physics(12)
	await save("hurt-tail-standing-%s" % p.visual.clip_name)
	p.invulnerability = 9.0
	await until(func() -> bool: return scout.action_state() == &"attack" and scout._hit_done, 300)
	await physics(1)
	await save("scout-bite-blocked-spark")


func shoot_arc() -> void:
	var p := await stage()
	spawn(ARC, p.global_position.x + 120)
	await until(func() -> bool: return p.health < p.MAX_HEALTH, 400)
	await save("arc-discharge-shocked-jolt-held")
	await resume()
	await physics(10)
	await save("arc-shocked-tremble-a")
	await physics(3)
	await save("arc-shocked-tremble-b")
	await physics(30)
	await save("arc-shocked-release")
	p = await stage()
	world.add_arc_field(p.global_position + Vector2(0, p.body_size.y / 2.0), 110.0, 5.0, 1, 0.6, 0)
	await until(func() -> bool: return p.health < p.MAX_HEALTH, 30)
	await resume()
	await physics(8)
	await save("arc-field-shocked")


func shoot_air_slash() -> void:
	var p := await stage()
	p.air_moves_enabled = true
	var hound := hound_at(p.global_position.x + 60)
	hound.set_physics_process(false)
	p.position.y -= 20.0
	p.velocity.y = -p.gravity * 0.1
	await physics(1)
	p.request_attack(1.0)
	await until(func() -> bool: return hound.health < hound.max_health, 20)
	await save("air-slash-hits-hound-held")
	await resume()
	await physics(4)
	await save("air-slash-hound-hurt")


func shoot_pushes() -> void:
	var p := await stage()
	p.invulnerability = 9.0
	var hound := hound_at(p.global_position.x + 70)
	hound._land_whiff()
	await physics(5)
	p.request_push(1.0)
	await until(func() -> bool: return p.push_active(), 14)
	await physics(1)
	await save("whiff-push-braced-hound-unmoved")
	p = await stage()
	p.invulnerability = 9.0
	var gun: HoundVariant = spawn(GUN, p.global_position.x + 80)
	gun._set_state(HoundVariant.State.RECOVER)
	await physics(1)
	p.request_push(1.0)
	await until(func() -> bool: return p.push_active(), 14)
	await physics(1)
	await save("gun-reload-push-braced")
	p = await stage()
	var scout: HoundVariant = spawn(SCOUT, p.global_position.x + 80)
	scout.set_physics_process(false)
	p.request_push(1.0)
	await until(func() -> bool: return scout.action_state() == &"dead", 14)
	await save("scout-push-shatter-held")
	p = await stage()
	p.invulnerability = 9.0
	var arc: HoundVariant = spawn(ARC, p.global_position.x + 90)
	p.request_push(1.0)
	await until(func() -> bool: return arc.action_state() == &"stagger", 20)
	await resume()
	await physics(14)
	await save("arc-pushed-holds-hurt-%s" % arc.visual.clip_name)


func shoot_sleeping() -> void:
	var p := await stage()
	var hound := hound_at(p.global_position.x + 70)
	hound._sleep()
	p.request_attack(1.0)
	await until(func() -> bool: return p.action_state() == &"deflect", 20)
	await save("sleeping-hound-strike-bounces-held")
	await resume()
	await physics(6)
	await save("sleeping-hound-still-asleep")


## The C3 corridor: the Bulwark in its own spot, Elias in front of or behind it.
func bulwark_stage(offset: float) -> BulwarkHound:
	var p := await stage()
	var bulwark: BulwarkHound = r6.bulwark
	put(bulwark.global_position.x + offset, -1 if offset > 0 else 1)
	bulwark.set_physics_process(true)
	await physics(2)
	p.invulnerability = 0.0
	return bulwark


func shoot_bulwark() -> void:
	var bulwark := await bulwark_stage(-260)
	var p := world.player
	await until(func() -> bool: return p.health < p.MAX_HEALTH, 400)
	await save("bulwark-bash-knockdown-held")
	await resume()
	await physics(10)
	await save("bulwark-bash-knockdown")
	await until(func() -> bool: return p.action_state() != &"knockdown", 90)
	p.invulnerability = 20.0
	await until(func() -> bool: return bulwark.action_state() == &"tell", 300)
	put(bulwark.global_position.x - 120, 1)
	p.request_attack(1.0)
	await until(func() -> bool: return p.action_state() == &"deflect", 20)
	await save("bulwark-tell-struck-shield-flare-held")
	await resume()
	await physics(3)
	await save("bulwark-tell-goes-on")
	bulwark = await bulwark_stage(-125)
	p = world.player
	p.invulnerability = 20.0
	bulwark.set_physics_process(false)
	p.request_push(1.0)
	await until(func() -> bool: return p.action_state() == &"deflect", 14)
	await save("bulwark-front-push-deflect-held")
	await resume()
	await physics(6)
	await save("bulwark-front-push-deflect")
	bulwark = await bulwark_stage(130)
	p = world.player
	p.invulnerability = 20.0
	await until(func() -> bool: return bulwark.action_state() == &"turn", 60)
	await physics(20)
	p.request_attack(-1.0)
	await until(func() -> bool: return bulwark.health < bulwark.max_health, 20)
	await save("bulwark-turn-vent-hit-held")
	await resume()
	await physics(5)
	await save("bulwark-turn-vent-steam")
	bulwark = await bulwark_stage(130)
	p = world.player
	p.invulnerability = 20.0
	p.request_push(-1.0)
	await until(func() -> bool: return bulwark.action_state() == &"stagger", 20)
	await resume()
	await physics(14)
	await save("bulwark-rear-push-holds-%s" % bulwark.visual.clip_name)
