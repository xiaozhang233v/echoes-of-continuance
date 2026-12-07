extends SceneTree
var checks:=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)
func run() -> void:
	for kind in ["operations","briefing","records"]:
		for era in ["present","memory"]:
			var path: String="res://assets/environment/cyber_offices/%s_%s.tscn" % [kind,era]
			var scene:=load(path) as PackedScene
			check(scene!=null,"editable furniture scene loads: "+kind+"/"+era)
			if scene==null: continue
			var model:=scene.instantiate()
			root.add_child(model)
			var meshes:=model.find_children("*","MeshInstance3D",true,false)
			check(meshes.size()>70,"furniture consists of actual mesh components: "+kind+"/"+era)
			check(model.find_children("Partition*","Node3D",true,false).size()>=2,"physical cubicle partitions bound the work areas: "+kind+"/"+era)
			check(model.find_children("CutawayRoom*","Node3D",true,false).size()==1,"furniture belongs to a complete building section with walls, ceiling and structural floor: "+kind+"/"+era)
			check(model.find_children("*","Sprite3D",true,false).is_empty() and model.find_children("*","CollisionObject3D",true,false).is_empty(),"no billboard furniture or extra gameplay collision: "+kind+"/"+era)
			var has_thickness:=false
			for mesh: MeshInstance3D in meshes:
				var size:=mesh.mesh.get_aabb().size
				if size.x>1.5 and size.y>0.10 and size.z>0.7: has_thickness=true
			check(has_thickness,"table geometry has width, height and depth: "+kind+"/"+era)
			model.queue_free()
	var world=load("res://slice/vertical_slice.tscn").instantiate()
	world.testing=true
	root.add_child(world)
	var displays:=0
	var cracks:=0
	var old_decal:=false
	for node in world.find_children("*","",true,false):
		if node is OfficeAlcove:
			displays+=1
			check(node.viewport.own_world_3d and node.viewport.render_target_update_mode==SubViewport.UPDATE_ONCE,"static furniture renders once into the era's shared 3D building section")
			var camera: Camera3D=node.viewport.get_camera_3d()
			check(camera.projection==Camera3D.PROJECTION_PERSPECTIVE and absf(camera.global_basis.z.x)<0.001 and absf(camera.global_basis.z.y)<0.03,"long-lens front view retains depth with less than two degrees of downward pitch")
			check(is_equal_approx(node.global_position.y,352),"room floor stays registered to the building's shared bearing slab")
		if node is FloorFissure: cracks+=1
		if node is Sprite2D and node.texture and "decal_dust_steps_a.png" in node.texture.resource_path: old_decal=true
	check(displays==6,"all three spaces have both era-specific 3D versions")
	check(cracks==1 and not old_decal,"actual overlook dust/water-like stamp is removed and replaced by a dry crack")
	world.queue_free()
	await process_frame
	print("OFFICE MODEL CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
