extends SceneTree
## Real R6 group: blocked vaults, free passage, overlap recovery and following.
var world: VerticalSlice
var actors: Array=[]
var checks:=0
var failures: Array[String]=[]
var metrics: Dictionary={}

func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await physics_frame
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)

func fixture(player_x := 14800.0) -> void:
	if is_instance_valid(world):
		world.queue_free()
		await frames(2)
	world=load("res://slice/vertical_slice.tscn").instantiate()
	world.testing=true
	root.add_child(world)
	world.begin_at(&"r6")
	world.player.invulnerability=100000
	world.player.set_physics_process(false)
	world.player.position=Vector2(player_x,546)
	world.fx.hit_stop_enabled=false
	for actor in world.enemies:
		actor.set_physics_process(false)
		actor.collision_layer=0
	var r=world.rooms[&"r6"]
	r.set_physics_process(false)
	r.hatch.close()
	actors=[r.hounds[0],r.hounds[1],r.gun,r.bulwark]
	for dog in actors:
		dog.reset_enemy()
		dog.room_span=Vector2(13720,15024)
		if dog is PatrolHound or dog is BulwarkHound: dog.dormant=false
		dog.set_physics_process(false)
		dog.collision_layer=0
	await frames(2)

func place(index: int,x: float,active := true) -> void:
	var dog=actors[index]
	EnemyBody.make_solid(dog,dog.layer_id)
	dog.position=Vector2(x,600-dog.body_size.y/2)
	dog.velocity=Vector2.ZERO
	dog.facing=1
	dog.reset_physics_interpolation()
	if dog is PatrolHound: dog._set_state(PatrolHound.State.CHASE)
	elif dog is BulwarkHound: dog._set_state(BulwarkHound.State.ADVANCE)
	else: dog._set_state(HoundVariant.State.CHASE)
	dog.visual.play(&"idle",true)
	dog.set_physics_process(active)

func penetrating_pairs() -> int:
	var count:=0
	for i in actors.size():
		if actors[i].collision_layer==0: continue
		for j in range(i+1,actors.size()):
			if actors[j].collision_layer==0 or actors[j].layer_id!=actors[i].layer_id: continue
			var o:=EnemyBody.overlap(actors[i].hurtbox(),actors[j].hurtbox())
			if o.x>1 and o.y>1: count+=1
	return count

func blocked_then_free() -> void:
	await fixture()
	var gun=actors[2]
	var heavy=actors[3]
	place(2,14070,false)
	place(3,14210,false)
	var front_x: float=gun.position.x-(gun.body_size.x+actors[1].body_size.x)/2-10
	place(1,front_x)
	place(0,front_x-actors[0].body_size.x-10)
	await frames(12)
	var starts: Array=[actors[0].position,actors[1].position]
	var max_drift:=0.0
	var max_lift:=0.0
	var overlaps:=0
	var bad_animation:=0
	for tick in 240:
		await physics_frame
		overlaps+=penetrating_pairs()
		for i in 2:
			max_drift=maxf(max_drift,absf(actors[i].position.x-starts[i].x))
			max_lift=maxf(max_lift,absf(actors[i].hurtbox().end.y-600))
			if tick>4 and actors[i].visual.clip_name!=&"idle": bad_animation+=1
	check(max_lift<1,"occupied landing: hounds stay grounded instead of repeatedly vaulting onto the pack")
	check(max_drift<0.5 and bad_animation==0,"occupied landing: queued hounds hold a stable idle pose")
	check(overlaps==0,"occupied landing: pack bodies remain separate")
	# Removing the obstruction must release passage; waiting is not permanent.
	heavy.collision_layer=0
	var crossed:=false
	var max_airborne:=0
	overlaps=0
	for tick in 360:
		await physics_frame
		var airborne:=0
		for i in 2:
			if not actors[i].is_on_floor(): airborne+=1
		max_airborne=maxi(max_airborne,airborne)
		overlaps+=penetrating_pairs()
		if actors[0].position.x>gun.hurtbox().end.x+130 and actors[1].position.x>gun.hurtbox().end.x+130:
			crossed=true
			break
	check(crossed,"free landing: both hounds vault the gunner and resume pursuit")
	check(max_airborne<=1,"only one hound uses the gunner passage at a time")
	check(overlaps==0,"free passage never lands a hound inside another live body")
	metrics["blocked"]={"max_drift":max_drift,"max_lift":max_lift,"bad_animation_frames":bad_animation,"released_both":crossed,"max_simultaneous_airborne":max_airborne}

func existing_overlap() -> void:
	await fixture()
	for i in actors.size(): place(i,14080+i*12)
	var before:=[]
	for dog in actors: before.append(dog.position)
	var max_step:=0.0
	var max_x_step:=0.0
	var bad_floor:=0
	var settled_overlaps:=0
	var resumed:=false
	for tick in 360:
		await physics_frame
		for i in actors.size():
			if tick<100: max_step=maxf(max_step,actors[i].position.distance_to(before[i]))
			max_x_step=maxf(max_x_step,absf(actors[i].position.x-before[i].x))
			before[i]=actors[i].position
			if absf(actors[i].hurtbox().end.y-600)>1 and tick<100: bad_floor+=1
		if tick>=120: settled_overlaps+=penetrating_pairs()
		if tick>180 and actors[0].position.x>13900: resumed=true
	check(bad_floor==0,"existing deep overlap separates sideways without ejection or falling through the floor")
	check(settled_overlaps==0,"existing four-body overlap clears and stays cleared")
	check(max_step<7 and max_x_step<7,"recovery and later pursuit have bounded motion; a normal vault's vertical jump is allowed")
	var exceptions:=0
	for dog in actors:
		for other in dog.get_collision_exceptions():
			if other.is_in_group(EnemyBody.GROUP): exceptions+=1
	check(exceptions==0,"temporary pair exceptions are removed after separation")
	check(resumed,"recovered hounds continue the original pursuit")
	metrics["recovery"]={"max_recovery_step":max_step,"max_horizontal_step":max_x_step,"bad_floor_samples":bad_floor,"overlap_samples_after_settle":settled_overlaps,"remaining_exceptions":exceptions}

func moving_queue() -> void:
	await fixture(15000)
	for i in actors.size(): place(i,13830+i*120)
	var reverse:=0
	var heads:=0
	var overlap_samples:=0
	var speed_min:=INF
	var speed_max:=0.0
	for tick in 180:
		await physics_frame
		if tick<60: continue
		overlap_samples+=penetrating_pairs()
		for i in 3:
			var speed: float=actors[i].get_real_velocity().x
			speed_min=minf(speed_min,speed)
			speed_max=maxf(speed_max,speed)
			if speed < -1: reverse+=1
			if EnemyBody.head_side(actors[i])!=0: heads+=1
	check(overlap_samples==0 and heads==0,"slower moving leader: followers do not overlap or stack on heads")
	check(reverse==0 and speed_min>40 and speed_max<70,"followers match the 55px/s leader instead of alternating full-speed bursts")
	metrics["following"]={"minimum_speed":speed_min,"maximum_speed":speed_max,"reverse_samples":reverse,"head_samples":heads,"overlap_samples":overlap_samples}

func attack_release_and_layers() -> void:
	await fixture(14160)
	place(1,14050,false)
	place(0,14050-(actors[0].body_size.x+actors[1].body_size.x)/2-10)
	var premature:=false
	for tick in 120:
		await physics_frame
		premature=premature or actors[0].action_state() in [&"tell",&"attack"]
	check(not premature,"a rear hound does not pounce through a friendly body")
	actors[1].collision_layer=0
	var attacks:=false
	for tick in 180:
		await physics_frame
		if actors[0].action_state() in [&"tell",&"attack"]:
			attacks=true
			break
	check(attacks,"removing the front body releases a real autonomous attack")
	await fixture()
	place(0,13930)
	place(1,14048,false)
	actors[1].layer_id=1
	EnemyBody.make_solid(actors[1],1)
	await frames(2)
	check(not EnemyBody.enemy_ahead(actors[0],1,20),"the other world's enemy cannot reserve this world's queue space")
	place(1,actors[0].position.x+12)
	actors[1].layer_id=0
	EnemyBody.make_solid(actors[1],0)
	await frames(2)
	actors[0].reset_enemy()
	check(not actors[0].get_meta("pack_recovering",false) and not actors[0].get_collision_exceptions().has(actors[1]),"encounter reset clears overlap recovery and restores solidity")
	# At a virtual chase boundary there is no collider for test_move to see.
	# Recover toward the available side rather than running against keep_in.
	await fixture()
	var left_x: float=13720+actors[0].body_size.x/2+1
	place(0,left_x)
	place(1,left_x+12)
	var escaped_bounds:=false
	for tick in 150:
		await physics_frame
		escaped_bounds=escaped_bounds or actors[0].hurtbox().position.x<13719.9 or actors[1].hurtbox().position.x<13719.9
	check(not escaped_bounds and penetrating_pairs()==0,"overlap at a chase boundary separates toward free space without crossing the room limit")

func run() -> void:
	await blocked_then_free()
	await existing_overlap()
	await moving_queue()
	await attack_release_and_layers()
	print("PACK STABILITY METRICS ",JSON.stringify(metrics))
	world.queue_free()
	await process_frame
	print("PACK STABILITY CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
