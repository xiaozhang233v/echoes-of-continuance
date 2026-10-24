extends "res://tests/combat_checks.gd"

func run() -> void:
	await test_dodge_input()
	await test_dodge_collision_and_air()
	await test_push_input()
	await test_defense_priority()
	await reset_world()
	check(world.player.has_method("request_dodge"),"dodge rules expose a callable entry point")
	check(world.player.has_method("request_push"),"push rules expose a callable entry point")
	if world.player.has_method("request_dodge") and world.player.has_method("request_push"):
		await test_dodge_rules()
		await test_defense_transitions()
		await test_push_obstruction()
		await test_push_interruption()
		await test_defense_edges()
		await test_dodge_unit_collision()
		await test_real_enemy_dodge()
		await test_push_pause()
	print("DEFENSE CHECKS PASSED (%d)" % checks if failures.is_empty() else "DEFENSE CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)

func test_dodge_input() -> void:
	await reset_world()
	var p = world.player
	var start: Vector2 = p.position
	tap(KEY_SHIFT)
	await frames(2)
	check(p.action_state() == &"dodge","quick Shift tap starts dodge")
	p.take_damage(1)
	check(p.health == 5,"early dodge protects against enemy damage")
	await frames(10)
	check(p.position.x > start.x + 65,"dodge moves the physical body a short distance")
	p.take_damage(1)
	check(p.health == 4,"late dodge is vulnerable after brief protection")

func test_dodge_collision_and_air() -> void:
	await reset_world()
	world.create_floor(Rect2(330,430,30,180),1)
	world.player.position = Vector2(286,585)
	await frames(3)
	tap(KEY_SHIFT)
	await frames(20)
	check(world.player.position.x <= 318.1,"dodge cannot cross solid wall")
	await reset_world()
	world.player.position = Vector2(600,450)
	await frames(3)
	tap(KEY_SHIFT)
	await frames(2)
	check(world.player.action_state() != &"dodge","ground dodge cannot become an air dash")

func test_push_input() -> void:
	await reset_world()
	world.player.position = Vector2(1845,585)
	await frames(3)
	var unit = world.units[0]
	var start: float = unit.position.x
	tap(KEY_K)
	await frames(2)
	check(world.player.action_state() == &"push","quick K tap starts defensive push")
	await frames(8)
	check(unit.health == 5 and unit.position.x > start + 10,"push physically displaces enemy without damage")
	check(unit.action_state() == &"hurt","push interrupts enemy attack with stagger")

func test_defense_priority() -> void:
	await reset_world()
	tap(KEY_J)
	tap(KEY_K)
	await frames(2)
	check(world.player.action_state() == &"push" and world.player.combo_step == 0,"push wins over same-frame attack")
	await reset_world()
	tap(KEY_K)
	tap(KEY_SHIFT)
	await frames(2)
	check(world.player.action_state() == &"dodge","dodge wins over same-frame push")
	await reset_world()
	world.player.position = Vector2(world.Layout.ANCHOR_POSITION.x,585)
	await frames(3)
	tap(KEY_SHIFT)
	tap(KEY_K)
	tap(KEY_E)
	await frames(2)
	check(world.anchor_acquired and world.player.action_state() != &"dodge" and world.player.action_state() != &"push","interaction consumes simultaneous defensive actions")

func test_dodge_rules() -> void:
	await reset_world()
	var p = world.player
	Input.action_press("move_left")
	p.request_dodge()
	Input.action_release("move_left")
	Input.action_press("move_right")
	await frames(3)
	check(p.facing == -1 and p.velocity.x < 0,"dodge locks direction at start")
	p.request_attack()
	p.request_push()
	check(p.combo_step == 0 and p.push_remaining == 0,"dodge excludes attack and push")
	Input.action_release("move_right")
	await frames(15)
	p.request_dodge()
	check(p.dodge_remaining == 0,"cooldown prevents immediate repeated dodge")
	await frames(40)
	p.request_dodge()
	check(p.dodge_remaining > 0,"dodge becomes available after cooldown")
	await reset_world()
	p = world.player
	p.request_attack()
	p.request_dodge()
	check(p.combo_step == 1 and p.dodge_remaining == 0,"dodge cannot cancel attack startup")
	p.advance_attack(0.23)
	p.request_dodge()
	check(p.combo_step == 0 and p.dodge_remaining > 0,"dodge cancels attack recovery after hit window")
	await reset_world()
	p = world.player
	p.invulnerability = 0
	p.take_damage(1)
	p.request_dodge()
	p.request_push()
	check(p.dodge_remaining == 0 and p.push_remaining == 0,"hurt blocks defensive actions")

func test_defense_transitions() -> void:
	await reset_world()
	var p = world.player
	world.anchor_acquired = true
	p.request_dodge()
	await frames(2)
	var momentum: Vector2 = p.velocity
	var remaining: float = p.dodge_remaining
	var cooldown: float = p.dodge_cooldown_remaining
	var protection: float = p.dodge_guard_remaining
	check(world.try_switch_layer() and p.velocity == momentum and p.dodge_remaining == remaining and p.dodge_cooldown_remaining == cooldown,"switch preserves dodge motion duration and cooldown")
	check(p.dodge_guard_remaining == protection,"switch preserves remaining dodge protection")
	world.pause_game()
	await frames(25)
	check(p.dodge_remaining == remaining and p.dodge_cooldown_remaining == cooldown,"pause freezes dodge and cooldown")
	world.resume_game()
	await frames(20)
	check(p.dodge_remaining == 0,"resuming finishes remaining dodge")
	world.restore_checkpoint()
	check(p.dodge_remaining == 0 and p.dodge_cooldown_remaining == 0 and p.push_cooldown_remaining == 0,"checkpoint resets defensive state")
	await frames(5)
	p.request_push()
	var push_cooldown: float = p.push_cooldown_remaining
	world.cooldown_remaining = 0
	check(world.try_switch_layer() and p.push_remaining == 0 and p.push_cooldown_remaining == push_cooldown,"switch cancels push without refunding cooldown")
	world.restore_checkpoint()
	await frames(5)
	tap(KEY_SHIFT)
	tap(KEY_K)
	world.pause_game()
	Input.action_press("dodge")
	Input.action_press("push")
	world.resume_game()
	await frames(70)
	check(p.dodge_remaining == 0 and p.push_remaining == 0 and p.dodge_cooldown_remaining == 0 and p.push_cooldown_remaining == 0,"pause clears taps and consumes held defensive keys")
	Input.action_release("dodge")
	Input.action_release("push")

func test_push_obstruction() -> void:
	await reset_world()
	var p = world.player
	p.position = Vector2(1845,585)
	var unit = world.units[0]
	unit.set_physics_process(false)
	unit.position = Vector2(1900,586)
	var before_velocity: Vector2 = unit.velocity
	world.create_floor(Rect2(1870,530,6,80),1)
	await frames(3)
	tap(KEY_K)
	await frames(10)
	check(unit.hurt_time == 0 and unit.velocity == before_velocity,"push cannot cross wall")
	await reset_world()
	p = world.player
	p.position = Vector2(1845,585)
	unit = world.units[0]
	unit.layer_id = 1
	unit.set_physics_process(false)
	unit.position = Vector2(1900,586)
	await frames(3)
	tap(KEY_K)
	await frames(10)
	check(unit.hurt_time == 0,"push cannot hit another layer")

func test_push_interruption() -> void:
	await reset_world()
	var p = world.player
	p.request_push()
	p.request_attack()
	check(p.combo_step == 0,"push excludes basic attack")
	p.invulnerability = 0
	p.take_damage(1)
	check(p.push_remaining == 0,"damage interrupts push before it hits")
	await frames(18)
	p.request_push()
	check(p.push_remaining == 0,"interrupted push retains cooldown")
	await frames(50)
	p.request_push()
	check(p.push_remaining > 0,"push recovers after cooldown")
	p.invulnerability = 0
	p.take_damage(5)
	check(p.push_remaining == 0 and p.action_state() == &"dead","death clears defensive action")
	await frames(45)
	check(p.health == 5 and p.push_cooldown_remaining == 0,"death recovery restores defensive actions")

func test_defense_edges() -> void:
	await reset_world()
	var p = world.player
	var start: float = p.position.x
	Input.action_press("dodge")
	await frames(70)
	check(p.position.x > start + 60 and p.position.x < start + 170 and p.dodge_cooldown_remaining == 0,"held dodge does not repeat when cooldown expires")
	Input.action_release("dodge")
	await frames(2)
	Input.action_press("dodge")
	await frames(2)
	check(p.dodge_remaining > 0,"fresh dodge press works after releasing held key")
	Input.action_release("dodge")
	p.position.y = 830
	await frames(2)
	check(p.health == 0 and p.dodge_guard_remaining == 0,"fall boundary kills even during protected dodge")
	await reset_world()
	p = world.player
	p.position = Vector2(1430,585)
	await frames(3)
	tap(KEY_SHIFT)
	await frames(14)
	check(p.position.x > 1450 and p.velocity.y > 0 and not p.is_on_floor(),"dodge off a ledge obeys gravity")
	await reset_world()
	p = world.player
	p.position = Vector2(1845,585)
	world.create_floor(Rect2(1940,520,8,90),1)
	await frames(3)
	var unit = world.units[0]
	tap(KEY_K)
	await frames(25)
	check(unit.position.x <= 1921.1 and unit.health == 5,"pushed enemy collides with wall without taking push damage")
	await reset_world()
	p = world.player
	p.position = Vector2(1380,585)
	unit = world.units[0]
	unit.position = Vector2(1430,589)
	unit.home_x = 1430
	await frames(3)
	tap(KEY_K)
	await frames(65)
	check(unit.health == 0 and unit.collision_layer == 0,"enemy pushed off ledge is removed at fall boundary")
	world.restore_checkpoint()
	check(unit.health == 5 and unit.action_state() == &"patrol","checkpoint restores fallen enemy")

func test_dodge_unit_collision() -> void:
	await reset_world()
	var p = world.player
	p.position = Vector2(1845,585)
	var unit = world.units[0]
	unit.set_physics_process(false)
	unit.position = Vector2(1900,586)
	await frames(3)
	tap(KEY_SHIFT)
	await frames(7)
	check(p.position.x <= unit.position.x - 30.9,"solid maintenance unit blocks dodge displacement")
	check(p.dodge_remaining == 0 and p.dodge_guard_remaining == 0 and p.dodge_cooldown_remaining > 0,"unit collision stops dodge and protection without refunding cooldown")

func test_real_enemy_dodge() -> void:
	await encounter(40)
	var p = world.player
	var unit = world.units[0]
	p.set_physics_process(true)
	var budget := 45
	while (unit.phase != &"windup" or unit.phase_remaining > 0.025) and budget > 0:
		await physics_frame
		budget -= 1
	p.facing = -1
	tap(KEY_SHIFT)
	await frames(5)
	check(budget > 0 and unit.strike_hit and p.health == 5,"timed dodge protects against a real enemy strike within reach")
	await encounter(50)
	p = world.player
	p.set_physics_process(true)
	p.facing = 1
	tap(KEY_SHIFT)
	await frames(32)
	check(p.health == 4,"dodging into solid enemy stops protection and allows its warned strike")

func test_push_pause() -> void:
	await reset_world()
	var p = world.player
	p.position = Vector2(1845,585)
	var unit = world.units[0]
	unit.set_physics_process(false)
	unit.position = Vector2(1900,586)
	unit.velocity = Vector2.ZERO
	await frames(3)
	tap(KEY_K)
	await frames(5)
	world.pause_game()
	var remaining: float = p.push_remaining
	var cooldown: float = p.push_cooldown_remaining
	await frames(20)
	check(p.push_remaining == remaining and p.push_cooldown_remaining == cooldown and unit.hurt_time == 0,"pause before push hit freezes window and cooldown")
	world.resume_game()
	await frames(4)
	check(unit.hurt_time > 0 and p.hit_targets.has(unit.get_instance_id()),"resumed push hits once when its window arrives")
	# Frozen target has no physics; clearing its impulse exposes a duplicate hit.
	unit.velocity = Vector2.ZERO
	world.pause_game()
	remaining = p.push_remaining
	await frames(20)
	check(p.push_remaining == remaining,"pause after push hit freezes remaining action")
	world.resume_game()
	await frames(3)
	check(unit.velocity == Vector2.ZERO,"resuming an active push does not apply a second impulse")
