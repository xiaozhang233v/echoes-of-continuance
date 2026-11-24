extends "res://tests/capture_feel_round.gd"
## ONE windowed launch for Elias's shot reaction
## (design/quick-specs/elias-shot-reaction-2026-10-28.md): R6's Gun hound
## fires on him from its platform. A volley on the ground (impact held by the
## hit-stop, stagger, the next shells hitting again), a hit in the air and its
## landing, a shell stopped by the knockdown's protection and a slide passing
## a shell. Quits by itself; headless it prints the shot list only.
##   godot --path game --windowed -s res://tests/capture_shot_reaction.gd -- --window=1920x1080
## Output: production/qa/evidence/elias-shot-reaction/NN-name.png

var gun: HoundVariant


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
		out_dir = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/elias-shot-reaction")
	if not headless:
		DirAccess.make_dir_recursive_absolute(out_dir)
		root.get_window().size = window
	display = root.get_node("PixelDisplay")
	SliceWorld.new().configure_input()
	await shoot_ground_volley()
	await shoot_air_hit()
	await shoot_blocked()
	await shoot_slide()
	print("CAPTURE_SHOT_REACTION %d shots %s -> %s" % [shots.size(), "planned (headless)" if headless else "saved", out_dir])
	quit()


## R6 with every enemy parked, the Gun on its platform in its volley pose
## facing Elias, who stands [param distance] px short of it on the floor.
func stage(distance: float) -> EchoPlayer:
	await load_slice(&"r6")
	park_enemies()
	gun = world.rooms[&"r6"].gun
	var ground: float = world.rooms[&"r6"].ground
	place(gun.global_position.x - distance, ground, 1)
	gun.facing = -1
	gun.visual.facing = -1
	gun.visual.play(&"volley", true)
	gun.visual.step()
	await physics(30)
	world.player.invulnerability = 0.0
	return world.player


## One shell from the Gun's muzzle at Elias (the volley's fire event).
func fire() -> void:
	gun._fire({"point": gun.manifest.first_event(&"volley", &"fire").get("point", [-51, -54])})


## A shell on the line from the Gun's muzzle, [param ahead] px short of
## Elias: an air shot lands while he is still near the top of his jump.
func fire_close(p: EchoPlayer, ahead: float) -> void:
	var target := p.global_position + Vector2(0, -10)
	var dir := (target - gun.global_position).normalized()
	var slug := HoundVariant.Slug.new()
	slug.position = target - dir * ahead
	slug.velocity = dir * gun.scaled(gun.slug_speed)
	slug.world = world
	slug.layer_id = gun.layer_id
	slug.art = gun.manifest.raw.get("projectiles", {}).get("shell", {})
	slug.base_dir = gun.manifest.base_path
	slug.volley = gun._volley
	world.add_child(slug)


## Waits out a hit-stop (time scale 0) on process frames.
func resume() -> void:
	while Engine.time_scale == 0.0:
		await process_frame


## Waits for the next shot reaction (or [param limit] physics frames).
func next_reaction(p: EchoPlayer, limit := 120) -> void:
	var count := p.reaction_count
	await until(func() -> bool: return p.reaction_count != count, limit)


func shoot_ground_volley() -> void:
	var p := await stage(380)
	gun._volley = {"hits": 0}
	fire()
	await physics(14)
	await save("ground-shell-incoming")
	await next_reaction(p)
	await save("ground-impact-held")
	await resume()
	await physics(5)
	await save("ground-stagger-smoke")
	for i in 2:
		fire()
		await next_reaction(p)
		await save("ground-next-shell-%d-impact" % (i + 2))
		await resume()
		await physics(4)
	await physics(14)
	await save("ground-after-volley")


func shoot_air_hit() -> void:
	var p := await stage(380)
	gun._volley = {"hits": 0}
	p.velocity.y = -p.jump_speed
	await until(func() -> bool: return p.velocity.y > -p.jump_speed * 0.25, 60)
	fire_close(p, 90.0)
	await next_reaction(p)
	await save("air-impact-held")
	await resume()
	await physics(8)
	await save("air-tipping-back")
	await until(func() -> bool: return p.is_on_floor(), 120)
	await physics(2)
	await save("air-landed-%s" % p.action_state())


func shoot_blocked() -> void:
	var p := await stage(300)
	p.knockdown(1, p.global_position + Vector2(40, 0))
	await physics(6)
	fire()
	var count := p.health
	await until(func() -> bool: return get_root().get_children().is_empty() or world.get_children().all(func(n: Node) -> bool: return not n is HoundVariant.Slug), 120)
	await save("knockdown-shell-stopped-health-%d" % (count - p.health))


func shoot_slide() -> void:
	var p := await stage(420)
	fire()
	await physics(20)
	p.request_dodge(1.0)
	await until(func() -> bool: return p.dodge_guarded(), 20)
	await until(func() -> bool: return world.get_children().any(func(n: Node) -> bool: return n is HoundVariant.Slug and absf(n.global_position.x - p.global_position.x) < 12.0), 40)
	await save("slide-shell-passing")
