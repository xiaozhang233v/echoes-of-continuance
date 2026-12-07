extends SceneTree
## Regression: an event keeps its origin layer even when its timer finishes
## after a switch. Real particles, lights, damage and hatch art are exercised.
var world: VerticalSlice
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)

func layer(id: int) -> void:
	world.current_layer = id
	world.player.current_layer = id
	world.player.collision_mask = world.body_mask(id)
	world.apply_layer()

func run() -> void:
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await process_frame
	world.set_physics_process(false)
	for node in world.find_children("*","",true,false):
		node.set_physics_process(false)
	world.player.invulnerability = 1000
	var start := world.fx.get_children()
	world.fx.dust(world.player.position,1)
	world.fx.crackle(world.player,world.player.body_size,0.6)
	var dust: Node
	for node in world.fx.get_children():
		if not node in start: dust = node
	check(dust != null and dust.is_visible_in_tree(),"active-layer dust renders normally")
	world.camera.trauma = 0.8
	layer(1)
	check(not dust.is_visible_in_tree(),"switch hides existing particles immediately")
	check(not world.player.get_node("Crackle").is_visible_in_tree(),"body-attached electrical arcs also stay in their origin layer")
	check(world.camera.trauma == 0 and world.camera.offset == Vector2.ZERO,"switch removes residual shake")
	layer(0)
	check(dust.is_visible_in_tree(),"return before expiry restores the still-live effect in its own world")
	layer(1)
	var r4 = world.rooms[&"r4"]
	r4._collapse()
	var hidden_particles: Array[WeakRef] = []
	for node in world.fx.get_children():
		check(not node.is_visible_in_tree(),"collapse completed off-layer has no particles or light in Memory")
		if node is CPUParticles2D: hidden_particles.append(weakref(node))
	check(not r4.platform_remains.is_visible_in_tree(),"collapse debris remains inside its layer holder")
	check(world.camera.trauma == 0,"off-layer collapse never shakes Memory")
	var hound = world.hounds[0]
	var hp := world.player.health
	world.player.invulnerability = 0
	world.hound_exploded(hound,world.player.position,120,1)
	check(world.player.health == hp,"off-layer explosion does not damage the player")
	check(world.camera.trauma == 0,"off-layer explosion does not shake the camera")
	for node in world.fx.get_children():
		check(not node.is_visible_in_tree(),"off-layer blast flash and debris stay hidden")
	for node in world.get_children():
		if node is SliceWorld.EffectSprite:
			check(not node.is_visible_in_tree(),"animated blast sprite stays hidden in Memory")
	var arc := world.add_arc_field(world.player.position,120,5,1,0.6,0)
	check(not arc.is_visible_in_tree(),"new off-layer electrical field is hidden immediately")
	arc._physics_process(0.1)
	check(world.player.health == hp,"off-layer electrical field cannot damage")
	var smoke := world.add_smoke(Vector2(400,500),100,3,0)
	check(not smoke.is_visible_in_tree(),"off-layer smoke is hidden immediately")
	check(world.has_clear_line(Vector2(350,500),Vector2(450,500),1),"Present smoke cannot block Memory sight")
	check(not world.has_clear_line(Vector2(350,500),Vector2(450,500),0),"smoke still blocks sight in its own layer")
	var r6 = world.rooms[&"r6"]
	r6.hatch.open()
	check(not r6.hatch.is_visible_in_tree() and r6.hatch.lid.collision_layer == 0,"opening ruined hatch leaves Memory art unaffected")
	var memory_floor := false
	for node in world.find_children("*","",true,false):
		if node is ObstacleVolume: check(false,"no generic collision bounds are rendered")
		if node is Sprite2D and node.texture:
			if "prop_drum_a.png" in node.texture.resource_path:
				check(not node.is_visible_in_tree(),"barrel is removed from Memory")
			if "floor_hatch_" in node.texture.resource_path:
				check(not node.is_visible_in_tree(),"ruined hatch plate never overlays Memory floor")
		if node is StaticBody2D and node.has_meta("rect"):
			var rect: Rect2 = node.get_meta("rect")
			if rect.has_point(Vector2(r6.HATCH.x+50,r6.ground+10)) and node.collision_layer == 2:
				memory_floor = true
	check(memory_floor and not r6.memory_hatch.is_open,"opening Present leaves the independently operable Memory lid closed")
	layer(0)
	var r7 = world.rooms[&"r7"]
	check(r7.controls.power_indicator.state == &"off","R7 pilot starts unpowered")
	r7._operate(null,&"power")
	check(r7.controls.power_indicator.state == &"pending","power pilot waits for the original bus delay")
	await create_timer(1.0).timeout
	check(r7.controls.power_indicator.state == &"on","power pilot confirms completed supply")
	r7._operate(null,&"distributor")
	check(r7.controls.bridge_indicator.state == &"on" and r7.controls.gate_indicator.state == &"off","distributor lights the selected bridge circuit")
	r7._operate(null,&"distributor")
	check(r7.to_bridge and not r7.gate_supplied(),"new lamps never bypass the load-pin puzzle")
	r7.bridge.sync_to_physics = false
	r7.bridge.position.y = r7.F2
	r7._operate(null,&"pin")
	r7._operate(null,&"distributor")
	check(r7.controls.pin_indicator.state == &"locked" and r7.controls.gate_indicator.state == &"on","pin and gate pilots follow the original interlock")
	layer(0)
	world.player.invulnerability = 0
	world.hound_exploded(hound,world.player.position,120,1)
	check(world.player.health < hp,"same-layer explosion still damages normally")
	check(world.camera.trauma > 0,"same-layer explosion keeps its impact feedback")
	layer(1)
	await create_timer(2.5).timeout
	for reference in hidden_particles:
		check(not is_instance_valid(reference.get_ref()),"hidden one-shot particles expire instead of replaying on return")
	world.queue_free()
	await process_frame
	print("LAYER FX DEPTH CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
