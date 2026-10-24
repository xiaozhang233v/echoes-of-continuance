extends SceneTree
var failures: Array[String] = []
var checks := 0
var world: Node

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		print("FAIL: " + label)

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	if not ResourceLoader.exists("res://opening/opening.tscn"):
		check(false, "playable opening scene must exist")
		finish()
		return
	world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(10)
	await test_player_movement()
	await test_layers()
	await test_interactions()
	await test_combat()
	test_saves()
	await test_recovery()
	await test_enemy_destination()
	await test_pause()
	test_save_failure_feedback()
	finish()

func test_player_movement() -> void:
	var p = world.player
	var start: Vector2 = p.position
	Input.action_press("move_right")
	await frames(25)
	Input.action_release("move_right")
	await frames(10)
	check(p.position.x > start.x + 60, "right input moves player")
	check(absf(p.velocity.x) < 1.0, "release stops player")
	check(p.is_on_floor(), "player settles on floor")
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	check(p.velocity.y < 0, "jump leaves floor")
	await frames(8)
	var before: float = p.velocity.y
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	check(p.velocity.y > before, "air input cannot double jump")
	await frames(70)
	check(p.is_on_floor(), "landing resolves on floor")
	p.position = Vector2(world.Layout.START_X + 40,575)
	p.velocity = Vector2.ZERO
	Input.action_press("move_left")
	await frames(25)
	Input.action_release("move_left")
	print("Wall contact x=", p.position.x, "; player half-width=12"); check(p.position.x >= world.Layout.START_X + 11.9, "wall prevents leaving room")

func finish() -> void:
	if failures.is_empty():
		print("ALL CHECKS PASSED (%d)" % checks)
	else:
		print("FAILED %d/%d checks" % [failures.size(), checks])
	quit(0 if failures.is_empty() else 1)



func test_layers() -> void:
	if not world.has_method("try_switch_layer"):
		check(false, "safe layer switching exists")
		return
	var p = world.player
	p.set_physics_process(false)
	p.position = Vector2(700, 540)
	p.velocity = Vector2(127,-81)
	p.facing = -1
	p.health = 3
	check(not world.try_switch_layer(), "switch denied before anchor pickup")
	world.anchor_acquired = true
	world.data_available = false
	check(not world.try_switch_layer(), "switch requires memory data")
	world.data_available = true
	world.access_allowed = false
	check(not world.try_switch_layer(), "switch requires region permission")
	world.access_allowed = true
	var old_position: Vector2 = p.position
	check(world.try_switch_layer(), "clear destination accepts switching")
	check(p.position == old_position and p.velocity == Vector2(127,-81), "switch preserves position and momentum")
	check(p.health == 3 and p.facing == -1, "switch preserves injury and facing")
	check(world.current_layer == 1 and p.collision_mask == 2, "only target layer becomes active")
	check(not world.try_switch_layer(), "same-frame repeated request is rejected")
	world.cooldown_remaining = 0.0
	p.position = Vector2(970,530)
	await frames(2)
	check(not world.try_switch_layer(), "target solid obstruction denies switch")
	check(p.position == Vector2(970,530) and p.health == 3 and world.current_layer == 1, "rejected switch has no damage or relocation")
	p.position = Vector2(720, 540)
	world.cooldown_remaining = 0.0
	check(world.try_switch_layer(), "valid return accepted")
	world.cooldown_remaining = 0.0
	var moving = world.create_floor(Rect2(708,516,24,48),2)
	await frames(2)
	check(not world.try_switch_layer(), "changed destination is checked at transition time")
	moving.position.x += 300
	await frames(2)
	check(world.try_switch_layer(), "moving destination clears without cached obstruction")
	moving.queue_free()
	world.cooldown_remaining = 0.0
	p.health = 0
	check(not world.try_switch_layer(), "dead player cannot switch")
	p.health = 5
	p.position = Vector2(720,586)
	p.velocity = Vector2.ZERO
	await frames(2)
	check(world.try_switch_layer(), "touching target floor is legal")
	p.set_physics_process(true)
	await frames(4)
	check(p.is_on_floor(), "player stays grounded after transition")

func test_interactions() -> void:
	if not world.has_method("interact"):
		check(false, "proximity interactions exist")
		return
	var p = world.player
	p.set_physics_process(false)
	world.anchor_acquired = false
	world.current_layer = 0
	p.current_layer = 0
	p.collision_mask = 1
	p.position = Vector2(350,586)
	check(not world.interact(), "out-of-range interaction rejected")
	p.position = Vector2(world.Layout.ANCHOR_POSITION.x,586)
	check(world.interact(), "nearby anchor can be collected")
	check(world.anchor_acquired, "anchor acquired state retained")
	check(not world.interact(), "anchor cannot be awarded twice")
	world.current_layer = 1
	p.position = world.Layout.CIRCUIT_POSITION + Vector2(-25,6)
	check(not world.interact(), "wrong-layer circuit cannot be operated")
	world.current_layer = 0
	check(world.interact(), "Present circuit can be restored")
	check(world.progress.local_power_restored, "circuit progress saved")
	check(not world.interact(), "completed circuit is idempotent")
	world.cooldown_remaining = 0
	p.position = Vector2(2220,540)
	check(world.try_switch_layer(), "post-puzzle layer switch accepted")
	world.cooldown_remaining = 0
	check(world.try_switch_layer(), "post-puzzle return accepted")
	check(world.progress.local_power_restored, "reentering layer preserves solved puzzle")
	p.set_physics_process(true)

func test_combat() -> void:
	var p = world.player
	if not p.has_method("request_attack"):
		check(false, "three-hit combat exists")
		return
	p.set_physics_process(false)
	p.position = Vector2(1850,586)
	p.facing = 1
	p.current_layer = 0
	world.current_layer = 0
	p.health = 5
	var unit = world.units[0]
	unit.set_physics_process(false)
	unit.position = Vector2(1900,586)
	unit.health = 8
	p.request_attack()
	check(p.combo_step == 1, "attack starts at step one")
	p.advance_attack(0.13)
	world.resolve_player_attack()
	world.resolve_player_attack()
	check(unit.health == 7, "one hit per target per attack window")
	p.advance_attack(0.12)
	p.request_attack()
	p.advance_attack(0.16)
	check(p.combo_step == 2, "buffered attack advances to second step")
	p.advance_attack(0.13)
	world.resolve_player_attack()
	check(unit.health == 6, "second strike can hit same target again")
	p.advance_attack(0.12)
	p.request_attack()
	p.advance_attack(0.16)
	check(p.combo_step == 3, "buffered attack advances to third step")
	p.advance_attack(0.13)
	world.resolve_player_attack()
	check(unit.health == 4, "third strike deals fixed two damage")
	p.advance_attack(0.3)
	check(p.combo_step == 0, "combo terminates after third strike")
	p.request_attack()
	p.advance_attack(0.41)
	check(p.combo_step == 0, "unbuffered attack times out")
	p.request_attack()
	p.advance_attack(0.13)
	unit.layer_id = 1
	world.resolve_player_attack()
	check(unit.health == 4, "cross-layer enemy cannot be hit")
	p.invulnerability = 0
	p.take_damage(1)
	p.take_damage(1)
	check(p.health == 4, "damage invulnerability avoids per-frame damage")
	world.anchor_acquired = true
	world.cooldown_remaining = 0
	check(world.try_switch_layer(), "can interrupt attack with valid layer switch")
	check(p.combo_step == 0 and p.health == 4, "switch cancels attack without resetting injury")
	unit.layer_id = 0
	p.set_physics_process(true)
	unit.set_physics_process(true)

func test_saves() -> void:
	if not ResourceLoader.exists("res://save_game.gd"):
		check(false, "versioned checkpoint persistence exists")
		return
	var save = load("res://save_game.gd")
	var path := "user://automated_checks.json"
	var data := {"version":2,"checkpoint_id":"anchor","flags":{"anchor_acquired":true,"log_read":true,"local_power_restored":false,"exit_opened":false},"pressure":{"a_open":true,"b_open":false,"to_bridge":false,"latched":false}}
	check(save.write_checkpoint(data,path) == OK, "checkpoint writes successfully")
	check(save.read_checkpoint(path) == data, "checkpoint roundtrip preserves flags")
	check(save.write_checkpoint(data,path) == OK, "existing checkpoint can be atomically replaced")
	check(save.read_checkpoint("user://missing_test_927.json").is_empty(), "missing save safely returns empty state")
	for bad in ['{broken', '{"version":99}', '{"version":1,"checkpoint_id":"../../x","flags":{}}', '{"version":1,"checkpoint_id":"anchor","flags":{"anchor_acquired":"false"}}', '[]']:
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_string(bad)
		file.close()
		check(save.read_checkpoint(path).is_empty(), "malformed save safely rejected: " + bad)
	check(save.write_checkpoint(data,"user://nonexistent_dir_927/check.json") != OK, "unwritable save returns failure")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_recovery() -> void:
	var p = world.player
	p.set_physics_process(false)
	for checkpoint in ["pod","anchor","exit"]:
		for layer_id in [0,1]:
			world.progress = {"anchor_acquired":checkpoint != "pod","log_read":true,"local_power_restored":checkpoint == "exit","exit_opened":false}
			world.checkpoint_id = checkpoint
			world.current_layer = layer_id
			p.current_layer = layer_id
			p.health = 0
			p.velocity = Vector2(200,500)
			world.restore_checkpoint()
			check(p.health == 5 and p.velocity == Vector2.ZERO and world.current_layer == 0, "checkpoint resets transient state: %s/%d" % [checkpoint,layer_id])
			check(world.progress.log_read and world.anchor_acquired == (checkpoint != "pod"), "checkpoint preserves evidence and device")
			check(p.position == world.CHECKPOINTS[checkpoint], "checkpoint uses predefined safe position")
			check(world.gate.collision_layer == (0 if checkpoint == "exit" else 1), "door restored before player")
	world.save_path = "user://recovery_integration_test.json"
	var save = load("res://save_game.gd")
	var completed := {"version":2,"checkpoint_id":"pressure","flags":{"anchor_acquired":true,"log_read":true,"local_power_restored":true,"exit_opened":true},"pressure":{"a_open":false,"b_open":true,"to_bridge":false,"latched":true}}
	check(save.write_checkpoint(completed,world.save_path) == OK, "completed checkpoint writes")
	world.continue_game()
	check(world.finished, "continuing completed save returns to ending instead of softlocking exit")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.save_path))
	world.new_game()
	check(not world.anchor_acquired and not world.finished and world.checkpoint_id == "pod", "new game resets all previous progress")
	world.save_path = "user://checkpoint.json"
	p.set_physics_process(true)
	await frames(2)




func test_enemy_destination() -> void:
	world.new_game()
	world.anchor_acquired = true
	var p = world.player
	var unit = world.units[0]
	p.set_physics_process(false)
	unit.set_physics_process(false)
	world.current_layer = 1
	p.current_layer = 1
	p.collision_mask = 2
	p.position = unit.position
	await frames(2)
	check(not world.try_switch_layer(), "living destination occupant blocks transition")
	unit.take_damage(99)
	await frames(2)
	world.cooldown_remaining = 0
	check(world.try_switch_layer(), "destroyed unit no longer blocks destination")
	world.restore_checkpoint()
	p.set_physics_process(true)
	unit.set_physics_process(true)

func test_pause() -> void:
	var p = world.player
	world.cooldown_remaining = 0.8
	world.hud.show_pause()
	paused = true
	var before: Vector2 = p.position
	var cooldown: float = world.cooldown_remaining
	await frames(8)
	check(p.position == before and world.cooldown_remaining == cooldown, "pause freezes physics and cooldown")
	world.resume_game()
	await frames(8)
	check(world.cooldown_remaining < cooldown and not world.hud.overlay.visible, "resume restores world and hides overlay")


func test_save_failure_feedback() -> void:
	world.testing = false
	world.save_path = "user://nonexistent_dir_927/checkpoint.json"
	world.new_game()
	check(world.hud.message_label.text == tr("SAVE_FAILED"), "new game retains save failure instead of overwriting with awakening")
	world.testing = true
	world.save_path = "user://checkpoint.json"
