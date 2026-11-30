extends SceneTree
## Audit every paired kit placement, including art whose internal geometry
## differed despite equal canvas dimensions. Then replay the real vent event.
var checks := 0
var failures: Array[String] = []
var world: VerticalSlice
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)
func layer_of(node: Node) -> int:
	while node and node != world:
		if node.is_in_group(&"present_only"): return 0
		if node.is_in_group(&"memory_only"): return 1
		node = node.get_parent()
	return -1
func frames(n: int) -> void:
	for i in n: await physics_frame
func roof_texture_reference() -> WeakRef:
	return weakref(KitCatalog.texture(KitCatalog.file("prop_pipe_horizontal_a.png",&"present")))
func run() -> void:
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	await frames(3)
	var roof_texture := roof_texture_reference()
	await frames(30)
	check(is_instance_valid(roof_texture.get_ref()),"draw-only roof texture survives after temporary load references expire")
	var pairs := {}
	for node in world.find_children("*","",true,false):
		if node is ShaftRecess:
			var walls := node.get_children().filter(func(child: Node) -> bool: return child is Sprite2D and child.has_meta("shaft_wall"))
			check(walls.size()==2,"each recess has a textured backing and the room's real wall surface")
			for wall in walls:
				check(wall.texture!=null and wall.region_rect.size==node.size,"shaft texture covers the full former color block")
		if not node.has_meta("authored_kit_file"): continue
		var file: String = node.get_meta("authored_kit_file")
		var short := file.trim_prefix("env_outerlab_pre_").trim_prefix("env_outerlab_mem_")
		var layer := layer_of(node)
		if layer<0: continue
		var key := "%s|%s|%s" % [short,node.get_meta("placement_anchor"),node.get_meta("placement_mode")]
		if not pairs.has(key): pairs[key] = {}
		pairs[key][layer] = node
	var audited := 0
	var structural := 0
	for key in pairs:
		var pair: Dictionary = pairs[key]
		if pair.size()!=2: continue
		var a: Node2D = pair[0]
		var b: Node2D = pair[1]
		var sa: Vector2 = a.texture.get_size() if a is Sprite2D else a.size()
		var sb: Vector2 = b.texture.get_size() if b is Sprite2D else b.size()
		var mode: String = a.get_meta("placement_mode")
		check(absf((a.global_position.x+sa.x/2)-(b.global_position.x+sb.x/2))<=0.5,"fixed horizontal placement centre: "+key)
		if mode in ["bl","bc"]:
			check(absf((a.global_position.y+sa.y)-(b.global_position.y+sb.y))<=0.5,"same grounded base in both worlds: "+key)
		if a.has_meta("registered_shape"):
			structural += 1
			check(a.texture == b.texture and a.global_position == b.global_position and a.scale == b.scale,"fixed chassis has identical pixel geometry: "+key)
		audited += 1
	check(audited>50 and structural>=15,"audit covers the full slice and every registered chassis family in use")
	var r6 = world.rooms[&"r6"]
	for node in world.find_children("*","Sprite2D",true,false):
		if not node.texture: continue
		var file: String = node.texture.resource_path
		check(not file.contains("prop_drum_a.png"),"requested barrel is absent in both layers")
		if file.contains("prop_cables_floor_a.png"):
			check(node.global_position.x<r6.x0 or node.global_position.x>=r6.x1,"service floor has no discarded cable")
	var r7 = world.rooms[&"r7"]
	check(not r7.controls.has("lamp") and not r7.memory_controls.has("lamp"),"redundant right-hand box is removed from both worlds")
	check(r7.controls.pin is LockingPin and r7.memory_controls.pin is LockingPin,"both pin rams use machined textured artwork")
	var r2 = world.rooms[&"r2"]
	world.begin_at(&"r2")
	r2._spring(null)
	var cover = r2.vent_cover
	check(is_instance_valid(cover),"ambush creates one physical-looking detached cover")
	check(not r2.vent_intact.visible and r2.vent_burst.visible,"closed cover swaps to an empty fixed opening")
	check(r2.vent_burst.material.shader.resource_path.ends_with("open_vent.gdshader"),"open frame cannot contain a second hanging cover")
	r2._spring(null)
	check(r2.vent_cover == cover,"re-entering the trigger cannot spawn another cover")
	await frames(45)
	var count := 0
	for node in world.find_children("*","",true,false):
		if node.has_meta("detached_vent_cover"): count+=1
	check(count==1,"exactly one loose cover remains after landing")
	check(absf(cover.position.y+cover.texture.get_height()-r2.ground)<1,"loose cover lands on the existing floor")
	world.current_layer=1
	world.apply_layer()
	check(not cover.is_visible_in_tree() and not r2.vent_burst.is_visible_in_tree(),"switching preserves independent intact Memory vent")
	print("REGISTRATION AUDIT pairs=",audited," shared_chassis=",structural)
	world.queue_free()
	await process_frame
	print("MATERIAL REGISTRATION CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
