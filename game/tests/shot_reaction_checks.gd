extends SceneTree
## Elias's reaction to Gun hound shells
## (design/quick-specs/elias-shot-reaction-2026-10-28.md): the ground and
## air clips, knockback along the shell, the volley hitting through the
## post-hit protection, protection from other sources stopping shells,
## slide protection passing them, the pin, and the gap between volleys.
## Headless, in the sandbox room (hit-stop off in tests).
##   godot --headless --path game -s res://tests/shot_reaction_checks.gd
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


## Condition: [param node] has been freed.
func gone(node: Node) -> Callable:
	var id := node.get_instance_id()
	return func() -> bool: return not is_instance_id_valid(id)


func until(condition: Callable, limit: int = 900) -> int:
	for i in limit:
		if condition.call():
			return i
		await physics_frame
	return -1


## The sandbox with its patrol hounds parked, Elias standing at [param x]
## facing right, full health, no protection.
func load_world(x: float) -> EchoPlayer:
	if is_instance_valid(world):
		world.queue_free()
		await frames(2)
	for action in ["move_left", "move_right", "jump", "attack", "dodge", "push", "switch_layer", "interact"]:
		if InputMap.has_action(action): Input.action_release(action)
	world = load("res://slice/sandbox.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(2)
	for hound in world.hounds:
		hound.set_physics_process(false)
		hound.position.x += 9000
	var p := world.player
	p.position = Vector2(x, 600 - p.body_size.y / 2.0)
	p.velocity = Vector2.ZERO
	p.facing = 1
	await until(func() -> bool: return p.is_on_floor(), 30)
	p.invulnerability = 0.0
	return p


## A shell [param ahead] px in front of Elias's chest (negative: behind him),
## flying at [param velocity]; [param volley] is shared like a Gun's.
func shell(p: EchoPlayer, ahead: float, velocity: Vector2, volley: Dictionary = {"hits": 0}, rise: float = 0.0) -> HoundVariant.Slug:
	var slug := HoundVariant.Slug.new()
	slug.world = world
	slug.layer_id = world.current_layer
	slug.position = p.global_position + Vector2(ahead, -10.0 - rise)
	slug.velocity = velocity
	slug.volley = volley
	world.add_child(slug)
	return slug


func run() -> void:
	SliceWorld.new().configure_input()
	await test_ground_hit()
	await test_knockback_direction()
	await test_air_hit()
	await test_volley_keeps_hitting()
	await test_other_protection_blocks()
	await test_slide_passes()
	await test_pinned()
	await test_volley_gap()
	if failures.is_empty():
		print("SHOT REACTION CHECKS PASSED (%d)" % checks)
		quit(0)
	else:
		print("SHOT REACTION CHECKS FAILED %d/%d" % [failures.size(), checks])
		quit(1)


func test_ground_hit() -> void:
	var p := await load_world(400)
	check(p.visual.manifest.has_clip(&"shot_hit") and p.visual.manifest.has_clip(&"shot_hit_air"), "Elias's manifest has the shot clips")
	check(p.visual.manifest.effects.has("shot_impact") and p.visual.manifest.effects.has("shot_impact_smoke"), "and the impact burst strips")
	var health := p.health
	var x := p.global_position.x
	var slug := shell(p, 60, Vector2(-520, 0))
	await until(gone(slug), 30)
	check(not is_instance_valid(slug), "a shell stops on Elias")
	check(p.health == health - 1, "a shell hit costs its damage")
	check(p.action_state() == &"shot_hit" and p.visual.clip_name == &"shot_hit", "on the ground it plays shot_hit")
	check(p.facing == 1, "facing the shooter")
	check(world.fx.get_children().any(func(n: Node) -> bool: return n is FeelFx.StripFx), "the impact burst plays at the contact")
	check(not p.can_act(), "the reaction holds Elias")
	await frames(14)
	check(p.global_position.x < x - 20.0, "knocked back away from the shell (%.1f px)" % (x - p.global_position.x))
	await until(func() -> bool: return p.can_act(), 30)
	check(p.reaction_remaining > 0.0, "controls come back at cancel_from, before the clip ends")
	Input.action_press("move_right")
	await frames(2)
	Input.action_release("move_right")
	check(p.action_state() != &"shot_hit", "past cancel_from, moving ends the reaction")
	# The last drop of health: death, not the reaction.
	p.invulnerability = 0.0
	p.health = 1
	slug = shell(p, 60, Vector2(-520, 0))
	await until(gone(slug), 30)
	await frames(1)
	check(p.health == 0 and p.action_state() == &"dead", "a shell that takes the last health plays death")


func test_knockback_direction() -> void:
	var p := await load_world(400)
	var x := p.global_position.x
	var slug := shell(p, -60, Vector2(520, 0))
	await until(gone(slug), 30)
	check(p.facing == -1, "a shell from behind turns him to face it")
	await frames(14)
	check(p.global_position.x > x + 20.0, "and knocks him the way it flew")
	# From a platform: falling steeply, still pushed along its horizontal travel.
	p = await load_world(400)
	x = p.global_position.x
	slug = shell(p, 30, Vector2(-260, 450), {"hits": 0}, 60)
	await until(gone(slug), 30)
	await frames(14)
	check(p.action_state() == &"shot_hit" or p.global_position.x < x, "a steep shell from above still hits")
	check(p.global_position.x < x - 10.0, "and knocks him along its horizontal travel")


func test_air_hit() -> void:
	var p := await load_world(400)
	p.velocity.y = -p.jump_speed
	await until(func() -> bool: return not p.is_on_floor() and p.velocity.y > 0.0, 90)
	var slug := shell(p, 18, Vector2(-520, 0))
	await until(gone(slug), 30)
	check(p.action_state() == &"shot_hit_air" and p.visual.clip_name == &"shot_hit_air", "in the air it plays shot_hit_air")
	check(p.velocity.x < 0.0, "knocked away from the shell in the air")
	check(p.velocity.y <= -p.shot_air_lift + p.gravity / 30.0, "with a small upward pop (vy %.0f)" % p.velocity.y)
	await until(func() -> bool: return p.is_on_floor(), 120)
	await frames(1)
	var landed := p.action_state()
	check(landed == &"shot_hit" or landed in [&"idle", &"running"], "landing joins the ground stagger or ends the reaction (%s)" % landed)
	# Landing inside the lock: the ground clip from its stagger frame.
	p = await load_world(400)
	p.velocity.y = -p.jump_speed * 0.35
	await until(func() -> bool: return not p.is_on_floor(), 20)
	slug = shell(p, 40, Vector2(-520, 0))
	await until(gone(slug), 30)
	check(p.action_state() == &"shot_hit_air", "a low hop hit is an air hit")
	await until(func() -> bool: return p.is_on_floor(), 60)
	await frames(1)
	check(p.action_state() == &"shot_hit" and p.visual.clip_name == &"shot_hit" and p.visual.tick >= p.shot_land_tick, "landing inside the lock goes on in shot_hit's stagger")


func test_volley_keeps_hitting() -> void:
	var p := await load_world(400)
	var volley := {"hits": 0}
	var health := p.health
	var a := shell(p, 40, Vector2(-520, 0), volley)
	var b := shell(p, 40 + 70, Vector2(-520, 0), volley)
	var c := shell(p, 40 + 140, Vector2(-520, 0), volley)
	await until(gone(a), 30)
	var count := p.reaction_count
	check(p.invulnerability > 0.5, "the first hit gives the usual protection")
	await until(gone(b), 60)
	check(p.health == health - 2, "the volley's next shell still hits through it")
	check(p.reaction_count == count + 1 and p.action_state() == &"shot_hit" and p.visual.tick <= 2, "and plays the impact again")
	await until(gone(c), 60)
	check(p.health == health - 3 and volley.hits == 3, "a full volley lands three times")
	# The shell protection keeps the other enemies off.
	var before := p.health
	p.take_damage(1, p.global_position + Vector2(40, 0))
	check(p.health == before, "the post-shot protection still keeps other enemies off")


func test_other_protection_blocks() -> void:
	var p := await load_world(400)
	p.knockdown(1, p.global_position + Vector2(40, 0))
	var health := p.health
	var slug := shell(p, 40, Vector2(-520, 0))
	await until(gone(slug), 30)
	check(not is_instance_valid(slug), "a shell during the knockdown stops on him")
	check(p.health == health and p.action_state() == &"knockdown", "without damage or a new reaction")
	# Protection from another enemy's hit blocks shells too.
	p = await load_world(400)
	p.take_damage(1, p.global_position + Vector2(40, 0))
	health = p.health
	slug = shell(p, 40, Vector2(-520, 0))
	await until(gone(slug), 30)
	check(p.health == health, "after another enemy's hit, a shell stops without damage")


func test_slide_passes() -> void:
	var p := await load_world(400)
	var health := p.health
	p.request_dodge(1.0)
	await until(func() -> bool: return p.dodge_guarded(), 20)
	var slug := shell(p, 40, Vector2(-520, 0))
	await frames(4)
	check(is_instance_valid(slug) and slug.global_position.x < p.hurt_rect().position.x, "the slide's protection lets a shell fly through")
	check(p.health == health and p.action_state() == &"dodge", "without damage or a reaction")
	if is_instance_valid(slug):
		slug.queue_free()


func test_pinned() -> void:
	var p := await load_world(400)
	var holder := Node2D.new()
	holder.position = p.global_position + Vector2(30, 0)
	world.add_child(holder)
	p.apply_pin(holder)
	await frames(2)
	var health := p.health
	var slug := shell(p, 40, Vector2(-520, 0))
	await until(gone(slug), 30)
	check(p.health == health - 1, "pinned, a shell still costs its damage")
	check(p.pinned_by == holder and p.action_state() == &"pinned" and absf(p.velocity.x) < 1.0, "but the pin holds: no reaction, no knockback")
	p.release_pin()
	holder.queue_free()


func test_volley_gap() -> void:
	var p := await load_world(300)
	p.health = 1000
	var gun: HoundVariant = load("res://enemies/variants/gun.tscn").instantiate()
	gun.position = Vector2(760, 560)
	world.add_child(gun)
	world.register(gun)
	var seen := {}
	var shots: Array[int] = []
	for i in 900:
		for n in world.get_children():
			if n is HoundVariant.Slug and not seen.has(n.get_instance_id()):
				seen[n.get_instance_id()] = true
				shots.append(i)
		if shots.size() >= 4:
			break
		p.invulnerability = 0.0
		await physics_frame
	check(shots.size() >= 4, "the Gun fires a second volley (%d shells seen)" % shots.size())
	if shots.size() >= 4:
		var gap := (shots[3] - shots[2]) / 60.0
		print("volley gap %.2f s, shells at ticks %s" % [gap, shots])
		check(gap >= gun.gun_volley_gap - 1.0 / 30.0, "volleys are at least gun_volley_gap apart (%.2f s)" % gap)
		check(gap <= gun.gun_volley_gap + 0.5, "but not much longer (%.2f s)" % gap)
		check(shots[1] - shots[0] <= 10 and shots[2] - shots[1] <= 10, "the shells of one volley stay close together")
	gun.queue_free()
