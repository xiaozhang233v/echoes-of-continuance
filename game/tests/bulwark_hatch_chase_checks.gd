extends SceneTree
var world: VerticalSlice
var failures: Array[String]=[]
var checks:=0
func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await physics_frame
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)
func run() -> void:
	world=load("res://slice/vertical_slice.tscn").instantiate()
	world.testing=true
	root.add_child(world)
	world.begin_at(&"r6")
	world.player.invulnerability=100000
	world.player.set_physics_process(false)
	for enemy in world.enemies: enemy.set_physics_process(false)
	var r=world.rooms[&"r6"]
	var dog: BulwarkHound=r.bulwark
	dog.set_physics_process(true)
	world.player.position=Vector2(r.LEVER_X-80,546)
	r.hatch.close()
	for i in 900:
		await physics_frame
		if dog.position.x<r.HATCH.x-20: break
	check(dog.position.x<r.HATCH.x-20,"closed hatch: dog continues across the entire plate beyond the old home radius")
	print("CLOSED HATCH dog_x=",dog.position.x)
	for direction in [-1,1]:
		dog.reset_enemy()
		dog.dormant=false
		dog.room_span=Vector2(r.C3_X+20,r.x1-80)
		dog.position=Vector2(r.HATCH.y+100 if direction==-1 else r.HATCH.x-100,600-dog.body_size.y/2)
		dog.facing=direction
		world.player.position=Vector2(r.HATCH.x-260 if direction==-1 else r.HATCH.y+260,546)
		world.melee_slot=null
		r.hatch.close()
		await frames(4)
		r.hatch.open()
		var fell:=false
		for i in 420:
			await physics_frame
			if dog.action_state()==&"falling":
				fell=true
				break
		print("OPEN HATCH dir=",direction," fell=",fell," dog=",dog.position," open=",r.hatch.is_open)
		check(fell,"open hatch: real chase drops the dog from direction "+str(direction))
		check(fell and dog.position.y>600+dog.body_size.y/2,"dog falls vertically under gravity instead of being teleported across")
		check(r.hatch.is_open,"lid cannot close under the crossing or falling dog")
		dog.set_physics_process(false)
		dog.position=Vector2(r.BULWARK_X,600-dog.body_size.y/2)
		world.player.position=Vector2(r.LEVER_X,546)
		await frames(200)
		check(not r.hatch.is_open,"unoccupied hatch eventually closes after dog clears it")
		dog.set_physics_process(true)
	world.queue_free()
	await process_frame
	print("BULWARK HATCH CHASE CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
