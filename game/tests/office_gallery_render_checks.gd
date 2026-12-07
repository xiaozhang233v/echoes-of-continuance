extends SceneTree
## Test the actual floor pixels through former room gaps, not only node bounds.
var checks:=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)
func frames(count: int) -> void:
	for i in count: await process_frame

func check_kit_color(era: StringName) -> void:
	# Isolate the production texture sampler from lighting and compare it
	# with the 2D wall's actual pixel response, catching double gamma changes.
	var vp:=SubViewport.new()
	vp.size=Vector2i(64,64)
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2
	camera.position.z=3
	vp.add_child(camera)
	camera.current=true
	var face:=MeshInstance3D.new()
	face.mesh=QuadMesh.new()
	face.mesh.size=Vector2(2,2)
	var shader:=Shader.new()
	shader.code=FileAccess.get_file_as_string("res://core/shaders/office_kit_wall.gdshader").replace("render_mode diffuse_burley, specular_schlick_ggx;","render_mode unshaded;")
	var material:=ShaderMaterial.new()
	material.shader=shader
	var texture:=KitCatalog.texture(KitCatalog.file("wall_bay_plain_a.png",era))
	material.set_shader_parameter("wall_kit",texture)
	material.set_shader_parameter("pixels_per_metre",0.0)
	material.set_shader_parameter("grid_phase",Vector2(29,23))
	face.material_override=material
	vp.add_child(face)
	await frames(3)
	await RenderingServer.frame_post_draw
	var actual:=vp.get_texture().get_image().get_pixel(32,32)
	var source:=texture.get_image().get_pixel(140,190)
	var expected:=Color(clampf((source.r-0.32)*1.16+0.34,0,1),clampf((source.g-0.32)*1.16+0.34,0,1),clampf((source.b-0.32)*1.16+0.34,0,1))
	print("KIT COLOR ",era," actual=",actual," expected=",expected)
	check(maxf(maxf(absf(actual.r-expected.r),absf(actual.g-expected.g)),absf(actual.b-expected.b))<0.012,"3D wall sampling keeps the 2D kit color response: "+str(era))
	vp.queue_free()
	await process_frame

func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	await check_kit_color(&"memory")
	await check_kit_color(&"present")
	var world: VerticalSlice=load("res://slice/vertical_slice.tscn").instantiate()
	world.testing=true
	root.add_child(world)
	world.set_physics_process(false)
	for node in world.find_children("*","",true,false): node.set_physics_process(false)
	await frames(4)
	await RenderingServer.frame_post_draw
	var galleries:=world.find_children("*","OfficeGallery",true,false)
	check(galleries.size()==2,"each era has one continuous office building section")
	var viewports: Dictionary={}
	for slot: OfficeAlcove in world.find_children("*","OfficeAlcove",true,false):
		viewports[slot.viewport.get_instance_id()]=true
		check(slot.viewport==slot.gallery.viewport,"office slots use their building's common camera and floor")
	check(viewports.size()==2,"six office slots use two shared projections, not six isolated images")
	for gallery: OfficeGallery in galleries:
		var era: StringName=&"memory" if gallery.memory else &"present"
		var kit:=gallery.kit_wall_material.get_shader_parameter("wall_kit") as Texture2D
		check(kit==KitCatalog.texture(KitCatalog.file("wall_bay_plain_a.png",era)),"office uses the same era-specific wall bitmap as the player's corridor")
		check(is_equal_approx(gallery.kit_wall_material.get_shader_parameter("pixels_per_metre"),gallery.pixels_per_metre),"wall grain and joints use native kit pixel density")
		var source:=kit.get_image()
		var source_holes:=0
		for y in range(167,216):
			for x in range(111,193):
				if source.get_pixel(x,y).a<0.99: source_holes+=1
		check(source_holes==0,"sampled wall panels exclude transparent edges and fixtures")
		for label in ["SharedOfficeFloor","StructuralStoreySlab","ContinuousBackWall","ContinuousCeiling","OuterReturn*","RoomDivider*"]:
			var meshes:=gallery.scene.find_children(label,"MeshInstance3D",false,false)
			check(not meshes.is_empty() and meshes.all(func(mesh: MeshInstance3D) -> bool: return mesh.material_override==gallery.kit_wall_material),"same kit wall material covers "+label)
		check(gallery.scene.find_children("SpandrelPanel*","MeshInstance3D",false,false).is_empty(),"old decorative slab panels do not cover the kit texture")
		check(gallery.models.size()==3,"workstations, meeting room and records remain distinct")
		check(gallery.floor_mesh.mesh.size.x>=gallery.floor_width,"one floor spans the whole level including both former gaps")
		check(gallery.partitions.size()==2,"two full-height modeled partitions divide the offices")
		check(gallery.structural_slab.mesh.size.x>=gallery.floor_width,"bearing slab supports the full office width")
		check(gallery.has_complete_backing(),"seam coverage comes from the actual modeled storey slab")
		gallery.structural_slab.visible=false
		check(not gallery.has_complete_backing(),"removing the slab cannot be masked by a blanket seam exception")
		gallery.structural_slab.visible=true
		for label in ["ContinuousBackWall","ContinuousCeiling","OuterReturnWest","OuterReturnEast"]:
			var backing:=gallery.scene.get_node(label) as MeshInstance3D
			backing.visible=false
			check(not gallery.has_complete_backing(),"missing modeled wall/ceiling cannot be hidden by audit coverage: "+label)
			backing.visible=true
		for wall: MeshInstance3D in gallery.partitions:
			check(wall.position.y-wall.mesh.size.y/2<=0.001 and wall.position.y+wall.mesh.size.y/2>=2.679,"divider meets the shared floor and ceiling")
		var structure_image:=gallery.viewport.get_texture().get_image()
		for ratio in [-0.46,-0.25,0.0,0.25,0.46]:
			for height in [0.20,0.70]:
				var at:=Vector3(gallery.floor_width*ratio,-0.10-gallery.structural_depth*height,1.62)
				var pixel:=Vector2i(gallery.camera.unproject_position(at).round())
				check(pixel.y<structure_image.get_height() and structure_image.get_pixel(pixel.x,pixel.y).a>0.95,"visible storey slab has no transparent support gaps")
		var art:=gallery.get_node("RenderedOfficeLevel") as Sprite2D
		var lower:=gallery.camera.unproject_position(Vector3(0,-0.10-gallery.structural_depth,1.56))
		var lower_world:=gallery.global_position+art.position+lower*art.scale
		print("STRUCTURE JOIN y=",lower_world.y," ppm=",gallery.pixels_per_metre," art=",art.position)
		check(absf(lower_world.y-gallery.lower_wall_top)<1.0,"modeled floor abuts the lower wall's visible frame")
		var final_edge:=gallery.global_position.y+art.position.y+art.region_rect.size.y*art.scale.y
		check(ceilf(final_edge-0.5)<=gallery.lower_wall_top,"office render stops before the lower wall's first pixel row")
		for model: Node3D in gallery.models:
			var old_slabs:=0
			for shell in model.find_children("CutawayRoom*","Node3D",true,false):
				for mesh in shell.get_children():
					if mesh is MeshInstance3D and mesh.mesh is BoxMesh:
						var dims: Vector3=mesh.mesh.size
						if dims.x>6 and dims.z>3 and mesh.position.y<0: old_slabs+=1
			check(old_slabs==0,"individual display slabs never overlap the shared floor")
		# An unlit marker temporarily isolates the real floor surface from
		# wall/furniture colors and shadows. Read it at both former gaps.
		var original: Material=gallery.floor_mesh.material_override
		var marker:=StandardMaterial3D.new()
		marker.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		marker.albedo_color=Color(1,0,1)
		gallery.floor_mesh.material_override=marker
		gallery.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		await frames(3)
		await RenderingServer.frame_post_draw
		var image:=gallery.viewport.get_texture().get_image()
		var stations: Array[float]=[-gallery.floor_width*0.43,0.11,gallery.floor_width*0.43]
		for i in 2: stations.append((gallery.models[i].position.x+gallery.models[i+1].position.x)/2+0.11)
		for x in stations:
			var pixel:=Vector2i(gallery.camera.unproject_position(Vector3(x,0.005,1.49)).round())
			var color:=image.get_pixel(pixel.x,pixel.y)
			print("FLOOR PROBE memory=",gallery.memory," x=",x," pixel=",pixel," color=",color)
			check(color.r>0.85 and color.b>0.85 and color.g<0.15,"floor plane is continuous across room interiors and gap at "+str(x))
		gallery.floor_mesh.material_override=original
		gallery.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	world.current_layer=0
	var asphalt:=false
	for node in world.find_children("*","Sprite2D",true,false):
		if node.texture and ["floor_slab_", "floor_front_", "ceiling_slab_", "ceiling_cut_"].any(func(prefix: String) -> bool: return prefix in node.texture.resource_path):
			if node.global_position.x>=13700 and node.global_position.x<15104 and node.global_position.y>=350 and node.global_position.y<414:
				asphalt=true
	check(not asphalt,"no outdoor road or separate slab bitmap remains below the offices")
	world.apply_layer()
	for gallery: OfficeGallery in galleries:
		check(gallery.is_visible_in_tree()!=gallery.memory,"only the active era's shared architecture is visible")
	world.current_layer=1
	world.apply_layer()
	for gallery: OfficeGallery in galleries:
		check(gallery.is_visible_in_tree()==gallery.memory,"switching reveals the matching whole office level")
	world.queue_free()
	await process_frame
	print("OFFICE GALLERY RENDER CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
