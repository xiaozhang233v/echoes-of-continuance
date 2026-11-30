extends SceneTree
var world: VerticalSlice
var checks:=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)
func frames(n: int) -> void:
	for i in n: await physics_frame
func layer(value: int) -> void:
	world.current_layer=value
	world.player.current_layer=value
	world.player.collision_mask=world.body_mask(value)
	world.apply_layer()
	world.layer_changed.emit(value)
func run() -> void:
	world=load("res://slice/vertical_slice.tscn").instantiate()
	world.testing=true
	root.add_child(world)
	world.begin_at(&"r6")
	world.player.invulnerability=100000
	for enemy in world.enemies: enemy.set_physics_process(false)
	var room=world.rooms[&"r6"]
	for era in 2:
		layer(era)
		room.hatch.close()
		room.memory_hatch.close()
		var hatch: HatchTrap=room.hatch if era==0 else room.memory_hatch
		var other: HatchTrap=room.memory_hatch if era==0 else room.hatch
		var shaft_id:=hatch.chute.get_instance_id()
		world.player.position=Vector2(room.HATCH.x+110,546)
		world.player.velocity=Vector2.ZERO
		await frames(12)
		check(world.player.is_on_floor(),"closed lid supports the player in era "+str(era))
		world.player.position=Vector2(room.LEVER_X,546)
		world.player.velocity=Vector2.ZERO
		await frames(4)
		check(world.nearest_interactable()!=null and world.nearest_interactable().id==&"hatch_lever","the same wall switch is reachable in era "+str(era))
		check(world.interact() and hatch.is_open and hatch.lid.collision_layer==0,"actual interaction opens the active era's physical lid "+str(era))
		check(not other.is_open and other.lid.collision_layer==(1<<(1-era)),"the other era's lid stays closed "+str(era))
		check(hatch.chute.get_instance_id()==shaft_id and hatch.chute.is_visible_in_tree(),"shaft remains present through opening "+str(era))
		check(hatch._closed_art.find_children("*","FoundationFace",true,false).is_empty(),"no masonry is attached to the moving lid "+str(era))
		world.player.position=Vector2(room.HATCH.x+110,546)
		world.player.velocity=Vector2.ZERO
		await frames(28)
		check(world.player.position.y>room.ground+20,"open lid actually lets the player fall into the shaft "+str(era))
		check(world.camera.bounds.end.y>room.frame_rect.end.y,"camera can follow the fall far enough to show the refuse shaft "+str(era))
		world.player.position=Vector2(room.LEVER_X,546)
		world.player.velocity=Vector2.ZERO
		await frames(185)
		check(world.camera.bounds==room.frame_rect,"ordinary corridor framing returns after leaving the shaft "+str(era))
		check(not hatch.is_open and hatch.lid.collision_layer==(1<<era),"timed closure restores only its era's collision "+str(era))
		check(hatch.chute.get_instance_id()==shaft_id and hatch.chute.is_visible_in_tree(),"shaft remains the same after closure "+str(era))
	var r7=world.rooms[&"r7"]
	check(r7.BOARD_AT.y==495,"electronic guide is lowered to a readable wall height")
	var r2=world.rooms[&"r2"]
	check(r2.vent_burst.material.shader.resource_path.ends_with("open_vent.gdshader"),"wear/opening shader is assigned to the actual vent sprite")
	world.queue_free()
	await process_frame
	print("REFUSE HATCH CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
