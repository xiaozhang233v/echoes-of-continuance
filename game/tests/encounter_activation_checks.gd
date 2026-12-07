extends SceneTree
## Real-room regressions: bypassed pack and arrival from the other era.
var world: VerticalSlice
var failures: Array[String]=[]
var checks:=0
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
	world.player.set_physics_process(false)
	for actor in world.enemies: actor.set_physics_process(false)
	var r6=world.rooms[&"r6"]
	var dog: BulwarkHound=r6.bulwark
	dog.set_physics_process(true)
	world.player.position=Vector2(r6.C3_X-100,546)
	await frames(4)
	check(dog.dormant,"distant defender stays dormant while player remains in the pack area")
	world.player.position=Vector2(r6.HATCH.x+70,546)
	var start:=dog.position.x
	var tells:=false
	var attacks:=false
	for i in 480:
		await physics_frame
		tells=tells or dog.action_state()==&"tell"
		attacks=attacks or dog.action_state()==&"bash"
		if attacks: break
	check(not world.cleared_encounters.has(&"c2") and r6.hounds[0].health>0 and r6.gun.health>0,"earlier hounds are still alive during defender reproduction")
	check(not dog.dormant and dog.position.x<start-50,"bypassing living C2 enemies wakes the defender and makes it advance")
	check(tells and attacks,"defender autonomously tells and shield-bashes without being hit first")
	# The one-attacker rule must also protect the Bulwark's actual bash phase.
	if dog.action_state()==&"bash":
		world.melee_slot=dog
		check(not world.claim_melee_slot(r6.hounds[0]),"a real shield bash retains the pack attack slot")
	else: check(false,"defender reached its bash phase for the slot check")
	dog.set_physics_process(false)
	world.release_melee_slot(dog)
	world.begin_at(&"r7")
	world.player.set_physics_process(false)
	var r7=world.rooms[&"r7"]
	var arc: HoundVariant=r7.arc
	arc.set_physics_process(true)
	layer(1)
	world.player.position=Vector2(r7.F2_EAST.x+100,246)
	await frames(8)
	check(arc.action_state()==&"dormant","arriving in the past does not start a hidden ruined-world attack")
	layer(0)
	tells=false
	attacks=false
	for i in 240:
		await physics_frame
		tells=tells or arc.action_state()==&"tell"
		attacks=attacks or arc.action_state()==&"attack"
		if attacks: break
	check(not r7.power_on and not r7.latched and not r7.gate_supplied(),"ruined-world hydraulics remain unpowered in the reproduction")
	check(arc.action_state()!=&"dormant" and world.active_encounter==&"c4","switching beside the Arc starts its local encounter without gate-power prerequisites")
	check(tells and attacks,"Arc pursues, charges and discharges without requiring a player hit")
	layer(1)
	await frames(4)
	check(not arc.is_visible_in_tree() and not arc._target_valid(world.player),"switching away hides the ruined-world dog and invalidates its attack target")
	world.queue_free()
	await process_frame
	print("ENCOUNTER ACTIVATION CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
