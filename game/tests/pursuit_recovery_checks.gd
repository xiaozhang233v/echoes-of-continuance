extends SceneTree
var world: VerticalSlice
var failures: Array[String]=[]
var checks := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)
func frames(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	world=load("res://slice/vertical_slice.tscn").instantiate()
	world.testing=true
	root.add_child(world)
	world.begin_at(&"r6")
	world.player.invulnerability=10000
	world.player.set_physics_process(false)
	var r=world.rooms[&"r6"]
	for actor in world.enemies: actor.set_physics_process(false)
	var front: PatrolHound=r.hounds[1]
	var rear: PatrolHound=r.hounds[0]
	for h in [front,rear]:
		h.wake()
		h.room_span=Vector2(r.x0,r.x1-80)
		h.set_physics_process(true)
	front.position=Vector2(13240,600-front.body_size.y/2)
	rear.position=Vector2(13060,600-rear.body_size.y/2)
	world.player.position=Vector2(13640,546)
	front._set_state(PatrolHound.State.CHASE)
	rear._set_state(PatrolHound.State.GUARD)
	await frames(8)
	check(rear.action_state()!=&"guard","rear hound acquires its pack's already discovered player")
	var start := rear.position.x
	front.take_hit(1,world.player.position)
	await frames(80)
	check(rear.position.x>start+70,"hitting the front hound does not permanently stop the rear pursuit")
	print("PURSUIT positions front=",front.position," rear=",rear.position," states=",front.action_state(),"/",rear.action_state())
	var crossed := false
	for i in 220:
		await physics_frame
		if front.position.x>r.PLATFORM.end.x+25 or rear.position.x>r.PLATFORM.end.x+25:
			crossed=true
			break
	check(crossed,"patrol hounds route over the 120px service platform instead of running at its wall")
	print("PURSUIT crossing front=",front.position," rear=",rear.position)
	# A lost landing may never reserve the pack's one attack indefinitely.
	front._set_state(PatrolHound.State.ATTACK)
	front.airborne_attack=true
	front.holding_slot=true
	world.melee_slot=front
	front.state_time=1.9
	await frames(1)
	check(front.action_state()!=&"attack" and world.melee_slot!=front,"stalled airborne attack releases the next hound")
	front._set_state(PatrolHound.State.HURT)
	world.melee_slot=front
	check(world.claim_melee_slot(rear),"stale hurt-state reservation cannot block another attack")
	world.release_melee_slot(rear)
	# Passing into the low corridor remains inside the same service chase.
	for h in [front,rear]:
		h.health=h.max_health
		h.position=Vector2(13620-(90 if h==rear else 0),600-h.body_size.y/2)
		h.velocity=Vector2.ZERO
		h._set_state(PatrolHound.State.CHASE)
	world.player.position=Vector2(14050,546)
	await frames(100)
	check(front.position.x>r.C3_X+30 or rear.position.x>r.C3_X+30,"passing the old encounter line does not strand the pursuing pack")
	# Actual displacement owns locomotion, not a desired speed into a wall.
	rear.set_physics_process(false)
	world.add_solid(Rect2(13700,300,30,300),1)
	front.position=Vector2(13700-front.body_size.x/2-0.5,600-front.body_size.y/2)
	front.velocity=Vector2.ZERO
	front._set_state(PatrolHound.State.CHASE)
	front._step_hop_left=0
	world.player.position=Vector2(14100,546)
	await frames(12)
	check(absf(front.get_real_velocity().x)<5 and front.visual.clip_name!=&"run","a physically blocked hound idles instead of looping a run clip")
	world.queue_free()
	await process_frame
	print("PURSUIT RECOVERY CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
