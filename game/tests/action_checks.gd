extends SceneTree
var world: Node
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		print("FAIL: " + message)

func frames(count: int) -> void:
	for i in count: await physics_frame

func reset_world() -> void:
	paused = false
	for action in ["move_left","move_right","jump","attack","interact","switch_layer","dodge","push","stairs_down"]:
		if InputMap.has_action(action): Input.action_release(action)
	if is_instance_valid(world):
		world.queue_free()
		await frames(2)
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(12)

func run() -> void:
	await test_jump_height()
	await test_edge_jump()
	await test_landing_buffer()
	await test_attack_and_hurt()
	await test_attack_obstruction()
	await test_interaction_rules()
	await test_input_priority()
	await test_pause_inputs()
	await test_death_recovery()
	await test_direction_attack_edge()
	await test_paused_jump_release()
	print("ACTION CHECKS PASSED (%d)" % checks if failures.is_empty() else "ACTION CHECKS FAILED %d/%d" % [failures.size(),checks])
	quit(0 if failures.is_empty() else 1)

func jump_apex(held_frames: int) -> float:
	await reset_world()
	var start: float = world.player.position.y
	var minimum := start
	Input.action_press("jump")
	for i in 75:
		if i == held_frames: Input.action_release("jump")
		await physics_frame
		minimum = minf(minimum,world.player.position.y)
	return start - minimum

func test_jump_height() -> void:
	var tap := await jump_apex(2)
	var held := await jump_apex(25)
	check(held > tap + 25,"holding jump rises higher than a short tap")
	await reset_world()
	Input.action_press("jump")
	await frames(100)
	check(world.player.is_on_floor(),"holding jump does not auto-repeat after landing")

func walk_off_edge() -> void:
	world.player.position = Vector2(1420,585)
	await frames(5)
	Input.action_press("move_right")
	var count := 0
	while world.player.is_on_floor() and count < 30:
		await physics_frame
		count += 1
	check(not world.player.is_on_floor(),"fixture walks off real platform edge")

func test_edge_jump() -> void:
	await reset_world()
	await walk_off_edge()
	await frames(2)
	Input.action_press("jump")
	await frames(2)
	check(world.player.velocity.y < -100,"jump shortly after leaving edge is accepted")
	await reset_world()
	await walk_off_edge()
	await frames(10)
	Input.action_press("jump")
	await frames(2)
	check(world.player.velocity.y > 0,"edge grace expires and does not grant an air jump")

func test_landing_buffer() -> void:
	await reset_world()
	world.player.position = Vector2(500,515)
	world.player.velocity.y = 230
	await frames(2)
	while world.player.position.y < 562: await physics_frame
	Input.action_press("jump")
	await frames(8)
	check(world.player.velocity.y < -100,"jump pressed just before landing is buffered")
	await reset_world()
	world.player.position = Vector2(500,250)
	world.player.velocity.y = 0
	await frames(3)
	Input.action_press("jump")
	await frames(70)
	check(world.player.is_on_floor(),"stale airborne jump request expires")

func test_attack_and_hurt() -> void:
	await reset_world()
	var p = world.player
	p.facing = 1
	p.request_attack()
	Input.action_press("move_left")
	await frames(3)
	check(p.facing == 1,"strike facing is locked while movement reverses")
	Input.action_release("move_left")
	p.cancel_attack()
	p.set_physics_process(false)
	p.request_attack()
	p.advance_attack(0.11)
	p.request_attack()
	p.request_attack()
	p.advance_attack(0.30)
	check(p.combo_step == 2,"single buffered follow-up accepts forgiving input window")
	p.advance_attack(0.41)
	check(p.combo_step == 0,"one queued press cannot chain an entire combo")
	p.request_attack()
	p.invulnerability = 0
	p.take_damage(1)
	check(p.combo_step == 0,"nonlethal damage interrupts attack")
	p.request_attack()
	check(p.combo_step == 0,"hurt reaction temporarily prevents new attacks")
	check(p.has_method("action_state"),"explicit character action state available for animation")
	if p.has_method("action_state"):
		check(p.action_state() == &"hurt","hurt has priority over locomotion state")
		world.anchor_acquired = true
		var hurt_before: float = p.hurt_remaining
		check(world.try_switch_layer() and p.hurt_remaining == hurt_before,"switch preserves hurt state while allowing escape")
	p.set_physics_process(true)
	await frames(16)
	p.request_attack()
	check(p.combo_step == 1,"attacks resume after hurt reaction")

func test_attack_obstruction() -> void:
	await reset_world()
	var p = world.player
	p.set_physics_process(false)
	p.position = Vector2(1800,586)
	p.facing = 1
	var first = world.units[0]
	first.set_physics_process(false)
	first.position = Vector2(1850,586)
	var second = load("res://opening/maintenance_unit.tscn").instantiate()
	second.world = world
	second.position = Vector2(1865,580)
	world.add_child(second)
	world.units.append(second)
	second.set_physics_process(false)
	var wall = world.create_floor(Rect2(1820,535,8,70),1)
	await frames(2)
	p.request_attack()
	p.advance_attack(0.13)
	world.resolve_player_attack()
	check(first.health == 5 and second.health == 5,"melee attacks cannot hit through a wall")
	wall.queue_free()
	await frames(2)
	world.resolve_player_attack()
	world.resolve_player_attack()
	check(first.health == 4 and second.health == 4,"one swing hits each visible target once")

func test_interaction_rules() -> void:
	await reset_world()
	var p = world.player
	p.set_physics_process(false)
	p.position = world.Layout.LOG_POSITION + Vector2(-35,6)
	var wall = world.create_floor(Rect2(world.Layout.LOG_POSITION.x - 21,535,8,70),1)
	await frames(2)
	check(not world.interact() and not world.progress.log_read,"interacting through a wall is refused")
	wall.queue_free()
	await frames(2)
	check(world.interact(),"unblocked record can be read")
	check(world.interact() and world.progress.log_read,"records remain readable after first interaction")
	p.position = Vector2(world.Layout.ANCHOR_POSITION.x,586)
	p.request_attack()
	check(not world.interact() and not world.anchor_acquired,"attack cannot simultaneously collect an object")
	p.cancel_attack()
	p.invulnerability = 0
	p.take_damage(1)
	check(not world.interact(),"hurt reaction prevents object interaction")

func test_input_priority() -> void:
	await reset_world()
	world.player.position = Vector2(world.Layout.ANCHOR_POSITION.x,575)
	await frames(8)
	Input.action_press("interact")
	Input.action_press("attack")
	await frames(2)
	check(world.anchor_acquired and world.player.combo_step == 0,"successful interaction wins over same-frame attack")
	await reset_world()
	world.anchor_acquired = true
	world.player.position = Vector2(700,575)
	await frames(8)
	Input.action_press("switch_layer")
	Input.action_press("attack")
	await frames(2)
	check(world.current_layer == 1 and world.player.combo_step == 0,"same-frame layer switch consumes attack input")

func test_pause_inputs() -> void:
	await reset_world()
	var p = world.player
	p.request_attack()
	p.advance_attack(0.25)
	p.request_attack()
	world.testing = false
	world._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	world.testing = true
	check(paused,"losing application focus pauses the world")
	check(not p.attack_queued,"focus loss clears queued follow-up attack")
	Input.action_press("jump")
	Input.action_press("attack")
	world.resume_game()
	await frames(40)
	check(p.is_on_floor() and p.combo_step == 0,"keys held during pause do not replay on resume")
	await reset_world()
	world.player.position = Vector2(world.Layout.LOG_POSITION.x,575)
	await frames(8)
	world.testing = false
	world.save_path = "user://action_modal_test.json"
	Input.action_press("interact")
	await frames(2)
	check(paused and world.hud.modal_kind == "log","real interaction opens a modal and pauses world")
	world.resume_game()
	await frames(4)
	check(not paused and not world.hud.overlay.visible,"held E does not immediately reopen record")
	Input.action_release("interact")
	await frames(2)
	Input.action_press("interact")
	await frames(2)
	check(paused and world.hud.modal_kind == "log","fresh E press can reread record")
	world.testing = true
	world.resume_game()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.save_path))

func test_death_recovery() -> void:
	await reset_world()
	var p = world.player
	p.invulnerability = 0
	p.take_damage(5)
	await frames(2)
	Input.action_press("jump")
	Input.action_press("attack")
	await frames(45)
	check(p.health == 5 and p.is_on_floor(),"actual death timer restores safe grounded character without held-key jump")
	check(p.combo_step == 0,"held attack during death does not fire after recovery")


func test_direction_attack_edge() -> void:
	await reset_world()
	world.player.facing = 1
	Input.action_press("move_left")
	Input.action_press("attack")
	await frames(2)
	check(world.player.combo_step == 1 and world.player.facing == -1,"first strike samples same-frame directional input")
	Input.action_release("move_left")
	Input.action_press("move_right")
	await frames(2)
	check(world.player.facing == -1,"strike direction remains locked after initial input is sampled")

func test_paused_jump_release() -> void:
	await reset_world()
	Input.action_press("jump")
	await frames(4)
	var before: float = world.player.velocity.y
	check(before < -300,"pause-release fixture is still rising at full jump speed")
	world.pause_game()
	Input.action_release("jump")
	world.resume_game()
	await frames(2)
	check(world.player.velocity.y >= -world.player.jump_speed * world.player.jump_release_factor,"release during pause cuts upward momentum on resume")
