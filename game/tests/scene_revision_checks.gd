extends SceneTree
## Roof coverage, real broken banks, time-layer registration and lamp feedback.
var checks := 0
var failures: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)
func run() -> void:
	var world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await process_frame
	world.set_physics_process(false)
	for node in world.find_children("*","",true,false):
		node.set_physics_process(false)
	var roof_count := 0
	var covered_present := false
	var covered_memory := false
	var damaged := 0
	var banks := 0
	var invisible_lines := 0
	var broken_supports := 0
	for node in world.find_children("*","",true,false):
		if node is RoofStructure:
			roof_count += 1
			check(node.size.x > 0 and node.size.y > 0,"roof structure has complete bounds")
			if Rect2(node.position,node.size).has_point(Vector2(400,40)):
				if node.memory: covered_memory = true
				else: covered_present = true
		elif node is FoundationFace and (node.damaged_left or node.damaged_right):
			damaged += 1
			check(node.get_parent().is_in_group(&"present_only"),"ruin damage never opens the intact Memory floor")
		elif node is FracturedEdge:
			banks += 1
		elif node is PowerLine:
			if node.has_meta("logic_only"):
				invisible_lines += 1
				check(node.modulate.a == 0,"layer toggles cannot reveal removed R5 cable artwork")
			else:
				check(false,"all puzzle cable routes use local pilot lamps")
		elif node is Sprite2D and node.has_meta("broken_support"):
			broken_supports += 1
			check(node.region_enabled and node.region_rect.size.y == 16,"later-layer pier is reduced to its grounded stump")
		elif node is Sprite2D and node.texture and "light_floor_glint" in node.texture.resource_path:
			check(node.global_position.x < 6400 or node.global_position.x >= 9472,"R4 banks contain no yellow strip")
	check(roof_count >= 18 and covered_present and covered_memory,"both opening layers cover the former top black band")
	# The middle standing run has damage at both ends, so four banks share
	# six slab/fill faces rather than requiring eight distinct faces.
	check(damaged >= 6 and banks == 4,"all four natural jumping banks are fractured")
	check(invisible_lines == 9,"all R5 and R7 cable routes are visually removed")
	check(broken_supports == 1,"only the requested ruined middle pier is removed")
	var r5=world.rooms[&"r5"]
	check(r5.lever_indicator.state == &"off","R5 starts disconnected")
	r5._operate(null,&"a")
	check(r5.breaker_indicators[&"a"].state == &"on" and r5.lever_indicator.state == &"off","closing one contact does not falsely signal restored power")
	r5._operate(null,&"b")
	check(r5.resetting and r5.lever_indicator.state == &"fault","wrong sequence still trips and shows fault")
	await create_timer(0.45).timeout
	check(not r5.resetting and r5.progress.is_empty(),"tripped contacts still reset in the original sequence")
	r5._operate(null,&"a")
	r5._operate(null,&"c")
	r5._operate(null,&"lever")
	check(r5.powering and not r5.is_powered and r5.lever_indicator.state == &"pending","main pilot shows pending during the original power delay")
	check(r5.door_body.collision_layer == 3,"door stays shut before power completes")
	await create_timer(1.2).timeout
	check(r5.is_powered and r5.lever_indicator.state == &"on" and r5.door_body.collision_layer == 0,"completed connection lights the pilot and opens the actual door")
	r5._memory_action(&"reset")
	r5._memory_action(&"a")
	check(r5.memory_breaker_indicators[&"a"].state == &"on" and r5.memory_lever_indicator.state == &"off","Memory pilots follow the observed demonstration")
	r5._memory_action(&"c")
	r5._memory_action(&"lever")
	check(r5.memory_lever_indicator.state == &"on","Memory main pilot follows its demonstrated lever")
	world.queue_free()
	await process_frame
	print("SCENE REVISION CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
