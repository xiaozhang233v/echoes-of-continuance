class_name OfficeGallery
extends Node2D
## One building section per era: all three offices share a camera, shell,
## lighting and floor. The former gaps are real interior floor, not 2D paving.
var memory:=false
var width:=1404.0
## Visible top of the lower storey's wall art, including its cable mounts.
var lower_wall_top:=364.0
var viewport: SubViewport
var scene: Node3D
var camera: Camera3D
var floor_mesh: MeshInstance3D
var structural_slab: MeshInstance3D
var partitions: Array[MeshInstance3D]=[]
var structural_depth:=0.0
var floor_width:=0.0
var pixels_per_metre:=0.0
var models: Array[Node3D]=[]
var _materials: Dictionary={}
var kit_wall_material: ShaderMaterial

func _ready() -> void:
	viewport=SubViewport.new()
	viewport.name="OfficeLevelViewport"
	# Include the full floor construction down to the corridor ceiling;
	# clipping the image just below the chairs made the offices look suspended.
	viewport.size=Vector2i(roundi(width*2),640)
	viewport.own_world_3d=true
	viewport.transparent_bg=true
	viewport.gui_disable_input=true
	viewport.msaa_3d=Viewport.MSAA_2X
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(viewport)
	scene=Node3D.new()
	scene.name="ContinuousOfficeLevel"
	viewport.add_child(scene)
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.background_mode=Environment.BG_CLEAR_COLOR
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color=Color("b7b9bd") if memory else Color("7d858c")
	environment.environment.ambient_light_energy=0.55 if memory else 0.36
	environment.environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	viewport.add_child(environment)
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-48,-28,0)
	key.light_color=Color("f2f3f5")
	key.light_energy=1.2 if memory else 0.8
	key.shadow_enabled=true
	viewport.add_child(key)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-22,150,0)
	fill.light_color=Color("b8bdc5")
	fill.light_energy=0.28 if memory else 0.16
	viewport.add_child(fill)
	camera=Camera3D.new()
	# Static architectural projection must not interpolate from the camera's
	# initial upright transform when rooms are created after the first frame.
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	# A long lens keeps a side view and one common vanishing point without
	# turning the end offices into oblique, independently projected dioramas.
	var near_height:=2*(11.2-1.55)*tan(deg_to_rad(9))
	# Preserve furniture scale when extending the view below the office floor.
	camera.fov=rad_to_deg(2*atan(near_height*float(viewport.size.y)/400.0/(2*(32.0-1.55))))
	camera.position=Vector3(0,1.94,32)
	viewport.add_child(camera)
	camera.look_at(Vector3(0,1.27,0))
	camera.current=true
	var anchor:=camera.unproject_position(Vector3(0,-0.10,1.55))
	pixels_per_metre=(camera.unproject_position(Vector3(1,-0.10,1.55)).x-anchor.x)*0.5
	floor_width=width/pixels_per_metre
	structural_depth=maxf(0.08,(lower_wall_top-global_position.y)/pixels_per_metre)
	build_shell()
	var art:=Sprite2D.new()
	art.name="RenderedOfficeLevel"
	art.centered=false
	art.texture=viewport.get_texture()
	art.scale=Vector2(0.5,0.5)
	art.position=Vector2(width/2,0)-anchor*0.5
	var unshaded:=CanvasItemMaterial.new()
	unshaded.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
	art.material=unshaded
	# The 3D viewport has its own lighting; bring its final exposure and hue
	# into the same ambient range as the surrounding kit in each era.
	art.self_modulate=Color(0.87,0.88,0.89) if memory else Color(0.57,0.61,0.66)
	# Stop at the lower wall's visible top, not its deeper gameplay ceiling.
	# Pixel clipping also contains the flange's perspective/antialias fringe.
	art.region_enabled=true
	art.region_rect=Rect2(0,0,viewport.size.x,ceilf((lower_wall_top-global_position.y-art.position.y)/art.scale.y))
	add_child(art)

func structural_face_rect() -> Rect2:
	# Project the real front construction into world pixels for seam coverage.
	# The nosing overlaps its top and the bearing flange closes the bottom.
	var art:=get_node("RenderedOfficeLevel") as Sprite2D
	var top:=camera.unproject_position(Vector3(-floor_width/2,-0.0575,1.63))
	var bottom:=camera.unproject_position(Vector3(floor_width/2,-0.10-structural_depth,1.65))
	var start:=global_position+art.position+top*art.scale
	var end:=global_position+art.position+bottom*art.scale
	end.y=minf(end.y,lower_wall_top)
	return Rect2(start,end-start)

func has_complete_backing() -> bool:
	if not is_instance_valid(structural_slab) or not structural_slab.visible or not structural_slab.mesh is BoxMesh: return false
	var size: Vector3=structural_slab.mesh.size
	if size.x<floor_width or size.y<structural_depth-0.001 or size.z<3.18 or structural_slab.material_override==null: return false
	for label in ["ContinuousBackWall","ContinuousCeiling","OuterReturnWest","OuterReturnEast"]:
		var mesh:=scene.get_node_or_null(label) as MeshInstance3D
		if mesh==null or not mesh.visible or not mesh.mesh is BoxMesh or mesh.material_override==null: return false
	return true

func opaque_section_rect() -> Rect2:
	# The back wall, ceiling and two side returns together close this building
	# section. The narrow 2D stitch above it does not need a full hidden wall.
	var rect:=structural_face_rect()
	var cap:=scene.get_node("ContinuousCeiling") as MeshInstance3D
	var point:=Vector3(0,cap.position.y+cap.mesh.size.y/2,cap.position.z+cap.mesh.size.z/2)
	var art:=get_node("RenderedOfficeLevel") as Sprite2D
	var top: float=global_position.y+art.position.y+camera.unproject_position(point).y*art.scale.y
	var end:=rect.end
	rect.position.y=ceilf(top)
	rect.size.y=end.y-rect.position.y
	return rect

func surface(color: Color, finish:=0, metal:=0.1) -> ShaderMaterial:
	var key:=str(color)+str(finish)+str(metal)
	if _materials.has(key): return _materials[key]
	var material:=ShaderMaterial.new()
	material.shader=preload("res://core/shaders/office_material.gdshader")
	material.set_shader_parameter("paint",color)
	material.set_shader_parameter("finish",finish)
	material.set_shader_parameter("metalness",metal)
	material.set_shader_parameter("ruined",not memory)
	_materials[key]=material
	return material

func box(label: String, at: Vector3, dimensions: Vector3, color: Color, finish:=0, metal:=0.1) -> MeshInstance3D:
	var body:=MeshInstance3D.new()
	body.name=label
	var mesh:=BoxMesh.new()
	mesh.size=dimensions
	body.mesh=mesh
	body.position=at
	body.material_override=surface(color,finish,metal)
	scene.add_child(body)
	return body

func kit_wall() -> ShaderMaterial:
	if kit_wall_material: return kit_wall_material
	kit_wall_material=ShaderMaterial.new()
	kit_wall_material.shader=preload("res://core/shaders/office_kit_wall.gdshader")
	kit_wall_material.set_shader_parameter("wall_kit",KitCatalog.texture(KitCatalog.file("wall_bay_plain_a.png",&"memory" if memory else &"present")))
	kit_wall_material.set_shader_parameter("pixels_per_metre",pixels_per_metre)
	# The first corridor wall bay begins at the same building origin. Its
	# lower wall joint is at world y=531, not restarted for each room.
	kit_wall_material.set_shader_parameter("grid_phase",Vector2(width/2-111,global_position.y-0.10*pixels_per_metre-531))
	return kit_wall_material

func build_shell() -> void:
	floor_mesh=box("SharedOfficeFloor",Vector3(0,-0.08,-0.03),Vector3(floor_width+0.12,0.16,3.18),Color("929ba4"),3,0.0)
	floor_mesh.material_override=kit_wall()
	# A building section has a continuous load-bearing floor, not a thin
	# display plinth. Its lower edge abuts the lower storey's visible frame,
	# leaving that frame's cables, lamps and pilaster caps unobscured.
	structural_slab=box("StructuralStoreySlab",Vector3(0,-0.10-structural_depth/2,-0.03),Vector3(floor_width+0.12,structural_depth,3.18),Color("a5acb3"),2,0.18)
	structural_slab.material_override=kit_wall()
	box("FloorFrontNosing",Vector3(0,-0.10,1.58),Vector3(floor_width+0.12,0.085,0.10),Color("a1a7ae"),4,0.5)
	box("LowerBearingFlange",Vector3(0,-0.10-structural_depth+0.035,1.59),Vector3(floor_width+0.12,0.07,0.12),Color("889297"),4,0.65)
	box("ContinuousBackWall",Vector3(0,1.30,-1.65),Vector3(floor_width+0.30,2.76,0.16),Color.WHITE,2).material_override=kit_wall()
	box("ContinuousCeiling",Vector3(0,2.68,-0.03),Vector3(floor_width+0.12,0.16,3.18),Color.WHITE,2,0.25).material_override=kit_wall()
	for x in [-floor_width/2,floor_width/2]:
		box("OuterReturnWest" if x<0 else "OuterReturnEast",Vector3(x,1.30,-0.03),Vector3(0.12,2.76,3.18),Color.WHITE,2,0.25).material_override=kit_wall()
	# Full-height walls at the two room boundaries connect floor and ceiling.
	# Recessed faces reveal thickness in side view while keeping desks clear.
	for pixel_x: float in [464.0,912.0]:
		var x:=(pixel_x-width/2)/pixels_per_metre
		var wall:=box("RoomDivider",Vector3(x,1.30,-0.03),Vector3(0.14,2.76,3.18),Color("d1d5d8"),2,0.25)
		wall.material_override=kit_wall()
		partitions.append(wall)
		box("DividerFrontPost",Vector3(x,1.30,1.59),Vector3(0.18,2.76,0.12),Color("8e9aa4"),4,0.55)
		box("DividerFootBearing",Vector3(x,-0.10-structural_depth/2,1.60),Vector3(0.18,structural_depth,0.12),Color("8e9aa4"),4,0.55)
		for y in [0.14,1.34,2.50]:
			box("DividerPlate",Vector3(x,y,1.66),Vector3(0.21,0.09,0.03),Color("a3b0ba"),4,0.6)
	# Panel joints, bolts and paint grain now come from the corridor kit at
	# its native pixel scale, instead of a second decorative panel grid.

func add_office(variant: int, centre_x: float) -> Node3D:
	var path: String="res://assets/environment/cyber_offices/%s_%s.tscn" % [["operations","briefing","records"][variant],"memory" if memory else "present"]
	var model:=load(path).instantiate() as Node3D
	model.position.x=(centre_x-width/2)/pixels_per_metre
	# The fitted wall panels, lights, vents and furniture remain; independent
	# floors, side frames and ceilings no longer split the shared building.
	for shell in model.find_children("CutawayRoom*","Node3D",true,false):
		for child in shell.get_children():
			if not child is MeshInstance3D or not child.mesh is BoxMesh: continue
			var dims: Vector3=child.mesh.size
			var large_shell:=dims.x>6.0 or (dims.y>2.7 and absf(child.position.x)>2.9)
			var old_joint:=absf(child.position.y-0.006)<0.001 and dims.y<=0.006
			var old_wall_skin:=child.material_override is ShaderMaterial and int(child.material_override.get_shader_parameter("finish"))==2
			var old_wall_bolt: bool=dims.x<0.03 and dims.y<0.03 and child.position.z<-1.50
			if large_shell or old_joint or old_wall_skin or old_wall_bolt:
				child.free()
	# Neutral room lighting keeps white paint from reading as green/cyan.
	for lamp: Light3D in model.find_children("*","Light3D",true,false):
		lamp.light_color=Color("edeef0")
	for fitting in model.find_children("RoomFittings*","Node3D",true,false):
		for child in fitting.get_children():
			if child is MeshInstance3D and absf(child.position.x)>2.8 and child.position.z>1.4:
				child.free()
	scene.add_child(model)
	models.append(model)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	return model
