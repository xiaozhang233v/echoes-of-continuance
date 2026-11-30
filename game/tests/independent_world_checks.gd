extends SceneTree
var world: VerticalSlice
var failures: Array[String]=[]
var checks := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		print("FAIL: ",label," at ",world.player.position)
func frames(n: int) -> void:
	for i in n: await physics_frame
func layer(id: int) -> void:
	world.current_layer=id
	world.player.current_layer=id
	world.player.collision_mask=world.body_mask(id)
	world.apply_layer()
	world.layer_changed.emit(id)
func run() -> void:
	world=load("res://slice/vertical_slice.tscn").instantiate()
	world.testing=true
	root.add_child(world)
	world.begin_at(&"r7")
	world.player.invulnerability=10000
	for enemy in world.enemies: enemy.set_physics_process(false)
	var r=world.rooms[&"r7"]
	await frames(180)
	check(not r.memory_power_on and not r.memory_latched and is_equal_approx(r.memory_bridge.position.y,r.F1),"Memory never runs an automatic replay")
	check(r.memory_bridge.collision_layer==2 and r.bridge.collision_layer==1,"both decks are real independent layer-owned bodies")
	r._operate(null,&"power")
	r._operate(null,&"distributor")
	await frames(90)
	check(is_equal_approx(r.bridge.position.y,r.F2),"manual Present supply raises Present deck")
	check(not r.memory_power_on and is_equal_approx(r.memory_bridge.position.y,r.F1),"Present cannot raise or power Memory")
	r._operate(null,&"pin")
	r._operate(null,&"distributor")
	await frames(50)
	check(r.latched and r.gate_supplied() and r.gate.position.y<=r.GATE.position.y-r.GATE.size.y+1,"Present pin and gate remain functional")
	r._operate(null,&"power")
	layer(1)
	r._operate(null,&"power")
	r._operate(null,&"distributor")
	await frames(90)
	check(r.memory_power_on and is_equal_approx(r.memory_bridge.position.y,r.F2),"Memory requires and responds to its own power and selector")
	check(not r.power_on and r.latched,"Memory never changes Present power or pin")
	r._operate(null,&"distributor")
	check(r.memory_to_bridge and not r.memory_gate_supplied(),"Memory keeps its own pin interlock")
	r._operate(null,&"pin")
	r._operate(null,&"distributor")
	await frames(50)
	check(r.memory_latched and r.memory_gate_supplied() and r.memory_gate.position.y<=r.GATE.position.y-r.GATE.size.y+1,"Memory pin opens only the Memory gate")
	check(r.gate.position.y>=r.GATE.position.y-1,"unpowered Present gate stays shut")
	for i in 8: layer(i%2)
	check(r.memory_latched and r.memory_power_on and not r.power_on and r.latched,"repeated switches preserve both independent machines")
	layer(0)
	r._read_board(null)
	check(not world.hud.is_card_open(),"illegible ruined board cannot be enlarged")
	layer(1)
	world.testing=false
	world.player.position=Vector2(r.BOARD_AT.x,r.F1-54)
	world.player.velocity=Vector2.ZERO
	world.player.reset_physics_interpolation()
	await frames(4)
	check(world.nearest_interactable()!=null and world.nearest_interactable().id==&"instructions","E targets the wall board beside the lever")
	Input.action_press(&"interact")
	for i in 30:
		await process_frame
		if paused: break
	Input.action_release(&"interact")
	check(paused and world.hud.is_card_open() and world.hud.card_body=="__HYDRAULICS_BOARD__","Memory instructions open the actual paused reading interface")
	var close := InputEventAction.new()
	close.action=&"interact"
	close.pressed=true
	world.hud._input(close)
	check(not paused,"E/Esc card closure restores gameplay")
	world.testing=true
	# Reproduce the screenshot: fall to F1 just right of the west stairs,
	# then walk back below the flight without jumping or changing worlds.
	world.player.position=Vector2(r.WEST_STAIRS.y+50,r.F1-54)
	world.player.velocity=Vector2.ZERO
	world.player.reset_physics_interpolation()
	await frames(8)
	Input.action_press(&"move_left")
	var returned := false
	for i in 180:
		await physics_frame
		if world.player.position.x<r.WEST_STAIRS.x-35:
			returned=true
			break
	Input.action_release(&"move_left")
	check(returned,"fallen player can walk home under the Memory stairs")
	# A destination query must respect the same one-way underside rule.
	world.player.position=Vector2(r.WEST_STAIRS.x+95,r.F1-54)
	world.player.velocity=Vector2.ZERO
	layer(0)
	await frames(3)
	world.cooldown_remaining=0
	check(world.try_switch_layer(),"switching below a one-way flight is not rejected as a solid triangle")
	var p:=FoundationFace.road_points(226)
	check((p[1]-p[0]).is_equal_approx(p[2]-p[3]) and (p[3]-p[0]).is_equal_approx(p[2]-p[1]),"road and hatch top have parallel opposite edges")
	check(p[3].x>p[0].x and p[3].y<p[0].y,"top plane has actual oblique depth")
	var boards := 0
	var offices := 0
	for node in world.find_children("*","",true,false):
		if node is ChalkInstructionBoard: boards+=1
		if node is OfficeAlcove: offices+=1
		if node is Sprite2D and node.texture and "prop_terminal_wall" in node.texture.resource_path:
			check(node.global_position.x<r.x0 or node.global_position.x>=r.x1,"R7 replay computers are removed")
	check(boards==2 and offices==6,"worlds have readable/damaged boards and paired office alcoves")
	world.queue_free()
	await process_frame
	print("INDEPENDENT WORLD CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
