extends SceneTree
## Hound variants (Scout, Arc, Gun), attack/hit interactions, contact
## shadows and constant character scale. Headless, in the sandbox room.
##   godot --headless --path game -s res://tests/variant_and_feel_checks.gd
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


## The sandbox with its patrol hounds parked, Elias at [param x].
func load_world(x: float) -> void:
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
	world.player.position = Vector2(x, 600 - world.player.body_size.y / 2.0)
	world.player.velocity = Vector2.ZERO
	world.player.facing = 1
	await frames(2)


func spawn(scene_path: String, at: Vector2) -> HoundVariant:
	var variant: HoundVariant = load(scene_path).instantiate()
	variant.position = at
	world.add_child(variant)
	world.register(variant)
	return variant


func run() -> void:
	SliceWorld.new().configure_input()
	await test_scout()
	await test_arc()
	await test_gun()
	await test_interactions()
	await test_shadow_and_scale()
	await test_effects_read_physical()
	await test_batch_1_interactions()
	if failures.is_empty():
		print("VARIANT AND FEEL CHECKS PASSED (%d)" % checks)
		quit(0)
	else:
		print("VARIANT AND FEEL CHECKS FAILED %d/%d" % [failures.size(), checks])
		quit(1)


func test_scout() -> void:
	await load_world(300)
	var scout := spawn("res://enemies/variants/scout.tscn", Vector2(620, 560))
	check(await until(func() -> bool: return scout.action_state() == &"tell") >= 0, "the Scout closes in and tells")
	var tell := await until(func() -> bool: return scout.action_state() == &"attack")
	var tell_clip: int = scout.manifest.clip(&"bite_tell").ticks
	check(tell >= tell_clip - 1 and tell <= tell_clip + 1, "its tell is the locked bite_tell clip (%d ticks)" % tell)
	var health := world.player.health
	await until(func() -> bool: return scout.action_state() == &"retreat", 60)
	check(world.player.health == health - 1 and world.player.pinned_by == null, "the bite hurts without pinning")
	check(scout.action_state() == &"retreat", "after biting it backs off")
	world.player.invulnerability = 0.0
	scout.stagger(world.player.global_position)
	check(scout.action_state() == &"dead", "a push breaks a Scout")
	var other := spawn("res://enemies/variants/scout.tscn", Vector2(900, 560))
	var cloud := world.add_smoke(Vector2(620, 540), 90.0, 3.0)
	check(not world.has_clear_line(Vector2(450, 540), Vector2(800, 540), 0), "smoke blocks sight")
	check(world.has_clear_line(Vector2(450, 400), Vector2(800, 400), 0), "sight above the smoke is clear")
	other.take_hit(1, world.player.global_position)
	check(other.action_state() == &"dead", "any hit breaks a Scout")
	cloud.queue_free()


func test_arc() -> void:
	await load_world(300)
	var arc := spawn("res://enemies/variants/arc.tscn", Vector2(560, 560))
	check(await until(func() -> bool: return arc.action_state() == &"tell") >= 0, "the Arc hound charges its coil")
	var tell := await until(func() -> bool: return arc.action_state() == &"attack")
	check(tell >= arc.manifest.clip(&"charge").ticks - 1, "the coil charge is a readable tell (%d ticks)" % tell)
	world.player.invulnerability = 0.0
	var health := world.player.health
	await until(func() -> bool: return world.player.health < health, 30)
	# Paralysed: locked in the shocked reaction (hound-interaction-pass G1), or in hurt without that clip.
	var p := world.player
	var locked := maxf(p.hurt_remaining, p.reaction_lock if p.reaction == &"shocked" else 0.0)
	check(p.health == health - 1 and locked >= arc.paralyse_seconds - 0.05 and not p.can_act(), "the discharge hurts and paralyses")
	check(not world.player.can_act(), "paralysed Elias cannot act")
	await until(func() -> bool: return arc.action_state() == &"chase" or arc.action_state() == &"tell", 200)
	arc.take_hit(arc.health, world.player.global_position)
	var has_field := func() -> bool: return world.get_children().any(func(n: Node) -> bool: return n is ArcField)
	var field_at := await until(has_field, 40)
	check(field_at >= 10 and field_at <= 13, "an Arc hound leaves an arc field as its coil bursts (tick %d of death)" % field_at)
	world.player.position = Vector2(arc.global_position.x, world.player.position.y)
	world.player.invulnerability = 0.0
	health = world.player.health
	await frames(3)
	check(world.player.health == health - 1, "the field hurts Elias inside it")
	var victim := spawn("res://enemies/variants/gun.tscn", Vector2(arc.global_position.x + 20, 560))
	var before := victim.health
	await frames(4)
	check(victim.health < before, "the field hurts other enemies too")
	await frames(int(arc.field_seconds * 60.0) + 10)
	check(world.get_children().filter(func(n: Node) -> bool: return n is ArcField).is_empty(), "the field fades after 5 s")


func test_gun() -> void:
	await load_world(300)
	var gun := spawn("res://enemies/variants/gun.tscn", Vector2(520, 560))
	check(gun.manifest.clip(&"reload").ticks == 56 and gun.manifest.first_event(&"reload", &"weak_point").ticks == 52, "Gun reload preserves the approved 56-tick clip and 52-tick weak window")
	await frames(30)
	check(gun.global_position.x > 520.0 or gun.action_state() == &"tell", "a Gun hound too close backs off to its range")
	check(world.melee_slot != gun, "the Gun never takes the melee slot")
	check(await until(func() -> bool: return gun.action_state() == &"attack", 400) >= 0, "it plants and fires")
	check(not gun.weak_point_open(), "the volley is not a weak window")
	world.player.invulnerability = 0.0
	var slugs := 0
	for i in 60:
		slugs = maxi(slugs, world.get_children().filter(func(n: Node) -> bool: return n is HoundVariant.Slug).size())
		await physics_frame
	check(slugs >= 1, "visible slugs fly toward Elias")
	await until(func() -> bool: return gun.action_state() == &"recover", 200)
	check(await until(func() -> bool: return gun.weak_point_open(), 10) >= 0, "the reload's weak_point window opens")
	var x := gun.global_position.x
	gun.take_hit(1, world.player.global_position)
	check(gun.action_state() == &"recover" and absf(gun.velocity.x) < 1.0 and is_equal_approx(gun.global_position.x, x), "a hit during the reload lands without hurt or knockback")
	gun.set_physics_process(false)
	for n in world.get_children():
		if n is HoundVariant.Slug: n.queue_free()
	var wall := world.add_solid(Rect2(400, 460, 20, 140), 3)
	await frames(1)
	var slug := HoundVariant.Slug.new()
	slug.world = world
	slug.position = Vector2(470, 540)
	slug.velocity = Vector2(-520, 0)
	world.add_child(slug)
	var health := world.player.health
	world.player.invulnerability = 0.0
	await frames(30)
	check(not is_instance_valid(slug) and world.player.health == health, "walls stop slugs")
	wall.queue_free()


func test_interactions() -> void:
	await load_world(600)
	var p := world.player
	p.facing = 1
	p.take_damage(1, p.global_position + Vector2(-80, 0))
	check(p.facing == -1, "a hit from behind turns Elias to face it")
	check(p.velocity.x > 0, "and knocks him away from it")
	await frames(30)
	var bulwark: BulwarkHound = load("res://enemies/bulwark/bulwark.tscn").instantiate()
	bulwark.position = Vector2(760, 556)
	world.add_child(bulwark)
	world.register(bulwark)
	await frames(4)
	p.position = Vector2(680, 546)
	p.facing = 1
	p.invulnerability = 5.0
	p.request_attack(1.0)
	await until(func() -> bool: return p.attack_active(), 30)
	await frames(1)
	check(p.velocity.x < 0, "a strike that bounces off the front pushes Elias back")
	var hurt := bulwark.hurtbox()
	var contact := world.strike_contact(hurt)
	check(hurt.has_point(contact), "sparks are placed inside the target, at the blade")
	bulwark.queue_free()
	await frames(2)
	var hound: PatrolHound = world.hounds[0]
	hound.set_physics_process(true)
	hound.position = Vector2(p.global_position.x + 240, 560)
	p.invulnerability = 0.0
	await until(func() -> bool: return hound.action_state() == &"pin", 400)
	await frames(3)
	check(hound.action_state() == &"pin" and hound.visual.clip_name == &"pin" and absf(hound.global_position.x - p.global_position.x) < p.body_size.x * 2.0, "a pinning hound stands over Elias in its pin clip")


func test_shadow_and_scale() -> void:
	await load_world(600)
	var p := world.player
	var shadow: ContactShadow = p.get_node_or_null("ContactShadow")
	check(shadow != null, "Elias has a contact shadow")
	await frames(3)
	var grounded := shadow._alpha
	check(grounded > 0.2 and absf(shadow.global_position.y - 600) < 2.0, "the shadow sits on the floor under him (%.2f)" % grounded)
	p.velocity.y = -p.jump_speed
	await frames(12)
	check(shadow._alpha < grounded and shadow._width < p.body_size.x * shadow.width_ratio, "in the air it shrinks and fades")
	check(world.camera.zoom == Vector2.ONE, "the camera never zooms: Elias keeps one size")
	check(p.visual.art_scale == 1.0 and p.visual.scale.y == 1.0, "Elias is drawn 1 canvas px per art px")
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://ui/main_menu/main_menu.tscn", "the game starts at the title screen")


## Lead 2026-10-27: effects must read real, not AI; no clean rings.
func test_effects_read_physical() -> void:
	await load_world(300)
	var arc := spawn("res://enemies/variants/arc.tscn", Vector2(520, 560))
	world.player.invulnerability = 60.0
	await until(func() -> bool: return arc.action_state() == &"attack", 600)
	await frames(4)
	var bolts: Array[PackedVector2Array] = arc._bolts
	var jagged := bolts.size() >= 3
	for bolt in bolts:
		var chord := bolt[bolt.size() - 1] - bolt[0]
		var widest := 0.0
		for point in bolt:
			widest = maxf(widest, absf((point - bolt[0]).cross(chord.normalized())))
		jagged = jagged and bolt.size() >= 9 and widest >= 1.0
	check(jagged, "the Arc discharge is jagged bolts, not a ring (%d bolts)" % bolts.size())
	arc.take_hit(arc.health, world.player.global_position)
	await until(func() -> bool: return world.get_children().any(func(n: Node) -> bool: return n is ArcField), 40)
	await frames(6)
	var field: ArcField = world.get_children().filter(func(n: Node) -> bool: return n is ArcField)[0]
	var grounded := true
	for crawl in field._arcs:
		for point in crawl:
			grounded = grounded and point.y <= 0.0
	check(grounded and field._embers.size() > 0, "the arc field crawls along the floor with scorch embers")
	var cloud := world.add_smoke(Vector2(400, 540), 90.0, 3.0)
	var rect := cloud.get_child(0) as ColorRect
	check(rect != null and (rect.material as ShaderMaterial).shader.resource_path.ends_with("canvas_fx_smoke.gdshader"), "smoke is shader-drawn pixel smoke, not discs")
	cloud.queue_free()
	var p := world.player
	check(Array(p.visual.replaced_vfx) == ["double_jump", "heavy_land", "plunge_land", "push", "pin_break"], "Elias's ring and wave strips are replaced")
	var seen: Array[StringName] = []
	var listen := func(event: Dictionary) -> void:
		if event.type == &"vfx_replaced": seen.append(event.clip)
	p.animation_event.connect(listen)
	var was_processing := p.is_physics_processing()
	p.set_physics_process(false)
	p.position.y -= 300
	p.velocity.y = -50
	p._physics_process(1.0 / 60.0)
	# Isolate this clip from the takeoff strip started by the airborne setup.
	p.visual._vfx = {}
	p.visual.play(&"double_jump", true)
	p.visual.sync_from(p)
	check(seen.is_empty() and p.visual.tick == 0 and p.visual._vfx.is_empty(), "double jump tick 0 suppresses its ring and has no early cloud")
	p.visual.sync_from(p)
	check(seen.is_empty() and p.visual.tick == 1, "double jump tick 1 still has no early cloud")
	p.visual.sync_from(p)
	check(seen == [&"double_jump"] and p.visual.tick == 2 and p.visual._vfx.is_empty(), "double-jump tick 2 fires exactly one replacement instead of its ring strip")
	p.animation_event.disconnect(listen)
	p.set_physics_process(was_processing)
	var seam := LayerSeam.new()
	root.add_child(seam)
	await frames(1)
	var spread := func() -> float:
		var distances: Array[float] = []
		for i in 300:
			var at := seam.front_point(0.4, 64)
			if at.is_finite(): distances.append(at.distance_to(Vector2(640, 400)))
		var mean := 0.0
		for d in distances: mean += d / distances.size()
		var deviation := 0.0
		for d in distances: deviation += pow(d - mean, 2) / distances.size()
		return sqrt(deviation) / mean
	seam.field_weight = 0.0
	seam.grain_weight = 0.0
	seam.prepare(Vector2(1280, 720), Vector2(640, 400), 7)
	var circle: float = spread.call()
	seam.field_weight = 0.3
	seam.grain_weight = 0.08
	seam.prepare(Vector2(1280, 720), Vector2(640, 400), 7)
	var lobes: float = spread.call()
	check(circle < 0.05 and lobes > circle * 2.5, "the switch front spreads in irregular lobes, not a ring (spread %.2f vs circle %.2f)" % [lobes, circle])
	seam.queue_free()


## Batch 1 clips (2026-10-27): the hound's pin and stagger, Elias's pinned,
## pin_break, deflect and knockdown, and the Bulwark's clips.
func test_batch_1_interactions() -> void:
	await load_world(600)
	var p := world.player
	var hound: PatrolHound = world.hounds[0]
	hound.set_physics_process(true)
	hound.position = Vector2(p.global_position.x + 240, 560)
	await until(func() -> bool: return hound.action_state() == &"pin", 400)
	await frames(2)
	var feet := p.global_position + Vector2(0, p.body_size.y / 2.0)
	var pivot := hound.visual.global_position
	check(hound.visual.clip_name == &"pin" and p.visual.clip_name == &"pinned", "the pin plays the hound's pin clip over Elias's pinned clip")
	check(absf(absf(pivot.x - feet.x) - 37.0) < 1.5 and absf(pivot.y - feet.y) < 1.5, "the hound stands 37 px from Elias's pivot (%.1f)" % (pivot.x - feet.x))
	p.request_push()
	await frames(2)
	check(p.action_state() == &"pin_break" and p.visual.clip_name == &"pin_break" and hound.visual.clip_name == &"stagger", "a push plays pin_break and throws the hound into stagger")
	check(not p.can_act(), "pin_break holds Elias until its cancel_from")
	await until(func() -> bool: return p.can_act(), 40)
	await load_world(600)
	p = world.player
	var bulwark: BulwarkHound = load("res://enemies/bulwark/bulwark.tscn").instantiate()
	bulwark.position = Vector2(760, 556)
	world.add_child(bulwark)
	world.register(bulwark)
	bulwark.set_physics_process(false)
	await frames(4)
	p.position = Vector2(680, 546)
	p.facing = 1
	p.invulnerability = 5.0
	p.request_attack(1.0)
	await until(func() -> bool: return p.attack_active(), 30)
	await frames(1)
	check(p.action_state() == &"deflect" and p.visual.clip_name == &"deflect", "a strike off the shield plays Elias's deflect")
	check(bulwark.visual.clip_name == &"block", "and the Bulwark's block")
	await until(func() -> bool: return p.can_act(), 40)
	bulwark.set_physics_process(true)
	p.invulnerability = 0.0
	var health := p.health
	check(await until(func() -> bool: return bulwark.action_state() == &"tell", 200) >= 0, "the Bulwark raises its shield")
	var tell := await until(func() -> bool: return bulwark.action_state() == &"bash", 60)
	check(tell >= 33 and tell <= 35, "its tell is the locked 34-tick clip (%d)" % tell)
	await until(func() -> bool: return p.health < health, 30)
	await frames(1)
	check(p.health == health - 1 and p.action_state() == &"knockdown" and p.visual.clip_name == &"knockdown", "the bash knocks Elias down")
	check(p.invulnerability >= 0.7, "with i-frames for the whole knockdown")
	await until(func() -> bool: return p.action_state() != &"knockdown", 60)
	p.position.x = bulwark.global_position.x + 140
	p.invulnerability = 9.0
	await until(func() -> bool: return bulwark.action_state() == &"turn", 120)
	var turn := await until(func() -> bool: return bulwark.action_state() != &"turn", 200)
	check(turn >= 85 and bulwark.facing == 1, "the turn plays the full 87-tick clip, then it faces Elias (%d)" % turn)
	bulwark.queue_free()
