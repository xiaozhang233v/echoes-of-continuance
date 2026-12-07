class_name CyberOfficeModel
extends Node3D
## Source for editable low-poly furniture scenes. Every face is real mesh
## geometry; no billboard desks/chairs or imported furniture photographs.
var memory:=true
var variant:=0
var _materials: Dictionary={}

func _ready() -> void:
	if get_child_count()==0: build()

func surface(color: Color,metal:=0.0,glow:=false,finish:=0) -> Material:
	var key:=str(color)+str(metal)+str(glow)+str(finish)
	if _materials.has(key): return _materials[key]
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://core/shaders/office_material.gdshader")
	mat.set_shader_parameter("paint",color)
	mat.set_shader_parameter("metalness",metal)
	mat.set_shader_parameter("ruined",not memory)
	mat.set_shader_parameter("powered",glow and memory)
	mat.set_shader_parameter("finish",finish)
	_materials[key]=mat
	return mat

func box(parent: Node3D,at: Vector3,size: Vector3,color: Color,metal:=0.0,glow:=false,finish:=0) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var body:=MeshInstance3D.new()
	body.mesh=mesh
	body.material_override=surface(color,metal,glow,finish)
	body.position=at
	parent.add_child(body)
	return body

func cylinder(parent: Node3D,at: Vector3,radius: float,height: float,color: Color) -> MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=radius
	mesh.bottom_radius=radius
	mesh.height=height
	mesh.radial_segments=10
	var body:=MeshInstance3D.new()
	body.mesh=mesh
	body.material_override=surface(color,0.6)
	body.position=at
	parent.add_child(body)
	return body

func part(label: String,at: Vector3) -> Node3D:
	var node:=Node3D.new()
	node.name=label+"_"+str(get_child_count())
	node.position=at
	add_child(node)
	return node

func desk(at: Vector3,width:=1.9,meeting:=false) -> void:
	var node:=part("ConferenceTable" if meeting else "Workstation",at)
	var depth:=1.12 if meeting else 0.80
	box(node,Vector3(0,0.83,0),Vector3(width,0.14,depth),Color("455a64"),0.7)
	box(node,Vector3(0,0.91,0),Vector3(width-0.09,0.025,depth-0.08),Color("74818a"),0.5)
	box(node,Vector3(0,0.79,depth/2+0.004),Vector3(width-0.15,0.025,0.022),Color("579caa"),0.2,true)
	for x in [-width/2+0.14,width/2-0.14]:
		box(node,Vector3(x,0.40,0),Vector3(0.12,0.8,depth-0.2),Color("263942"),0.8)
		box(node,Vector3(x,0.08,0),Vector3(0.25,0.08,depth+0.08),Color("5b6870"),0.8)
		for z in [-depth/2+0.08,depth/2-0.08]: cylinder(node,Vector3(x,0.045,z),0.04,0.06,Color("202c31"))
	if not meeting:
		box(node,Vector3(width/2-0.4,0.44,0.03),Vector3(0.48,0.57,0.6),Color("3c515c"),0.6)
		for row in 3:
			box(node,Vector3(width/2-0.4,0.28+row*0.17,0.337),Vector3(0.42,0.14,0.025),Color("68747d"),0.5)
			box(node,Vector3(width/2-0.4,0.29+row*0.17,0.359),Vector3(0.14,0.025,0.025),Color("25343d"),0.6)
	else:
		box(node,Vector3(0,0.938,0),Vector3(width*0.58,0.012,0.42),Color("244c57"),0.4,true)
		for i in 7: box(node,Vector3(-0.85+i*0.28,0.948,0.04),Vector3(0.09,0.01,0.18+0.06*(i%3)),Color("6f9c9e"),0.1,true)
	if not memory:
		for i in 7:
			var scratch:=box(node,Vector3(-width/2+0.2+i*width/8,0.935,0.12),Vector3(0.18,0.004,0.012),Color("b19c79"))
			scratch.rotation.y=0.5+float(i%3)*0.3

func chair(at: Vector3,turn:=0.0) -> void:
	var node:=part("TaskChair",at)
	node.rotation.y=turn
	if not memory: node.rotation.z=-0.10
	cylinder(node,Vector3(0,0.25,0),0.055,0.4,Color("77848a"))
	for i in 5:
		var angle:=i*TAU/5
		var spoke:=box(node,Vector3(sin(angle)*0.14,0.08,cos(angle)*0.14),Vector3(0.035,0.04,0.35),Color("334650"),0.7)
		spoke.rotation.y=angle
		cylinder(node,Vector3(sin(angle)*0.29,0.045,cos(angle)*0.29),0.05,0.06,Color("202a31"))
	box(node,Vector3(0,0.49,0),Vector3(0.56,0.13,0.55),Color("253e4c"),0.15)
	box(node,Vector3(0,0.57,0.03),Vector3(0.48,0.055,0.47),Color("546476"))
	box(node,Vector3(0,0.90,-0.23),Vector3(0.58,0.66,0.12),Color("304554"),0.3)
	box(node,Vector3(0,1.01,-0.16),Vector3(0.45,0.36,0.035),Color("526676"))
	box(node,Vector3(0,1.25,-0.22),Vector3(0.35,0.13,0.13),Color("273b48"))
	for x in [-0.33,0.33]:
		box(node,Vector3(x,0.66,0.04),Vector3(0.035,0.25,0.08),Color("72848b"),0.8)
		box(node,Vector3(x,0.80,0.06),Vector3(0.09,0.06,0.36),Color("35434e"))
	# Rear shell is visible from the room front: ribbing, lumbar plate,
	# mounting screws and a small serial plate replace the blank blue back.
	box(node,Vector3(0,0.96,-0.305),Vector3(0.44,0.42,0.025),Color("283c47"),0.35,false,1)
	for row in 5: box(node,Vector3(0,0.80+row*0.075,-0.325),Vector3(0.40,0.014,0.025),Color("61757e"),0.35)
	for x in [-0.23,0.23]:
		for y in [0.64,1.16]: cylinder(node,Vector3(x,y,-0.31),0.018,0.018,Color("a3aaa1"))
	box(node,Vector3(0,1.15,-0.337),Vector3(0.14,0.035,0.008),Color("b09b72"))

func monitor(at: Vector3) -> void:
	var node:=part("Terminal",at)
	box(node,Vector3(0,0.04,0),Vector3(0.42,0.035,0.28),Color("273844"),0.7)
	box(node,Vector3(0,0.18,-0.03),Vector3(0.06,0.3,0.06),Color("788c93"),0.75)
	box(node,Vector3(0,0.40,-0.03),Vector3(0.73,0.42,0.08),Color("293d47"),0.6)
	box(node,Vector3(0,0.40,0.013),Vector3(0.65,0.34,0.012),Color("1e4b60") if memory else Color("263138"),0.15,memory)
	if memory:
		for i in 4: box(node,Vector3(-0.12,0.49-i*0.065,0.021),Vector3(0.30+float(i%2)*0.12,0.016,0.006),Color("73b7bc"),0.0,true)
	else:
		var scratch:=box(node,Vector3(0.06,0.40,0.024),Vector3(0.008,0.30,0.005),Color("656c69"))
		scratch.rotation.z=0.55
	box(node,Vector3(0,0.02,0.35),Vector3(0.64,0.055,0.22),Color("364d5a"),0.4)
	for i in 8: box(node,Vector3(-0.25+i*0.07,0.052,0.35),Vector3(0.045,0.012,0.13),Color("7a8990"))

func folders(at: Vector3,count: int) -> void:
	var palette: Array[Color]=[Color("6197a4"),Color("957d9d"),Color("b49a70"),Color("7f9b8c")]
	for i in count:
		var node:=part("FileBinder",at+Vector3(i*0.075,0,0))
		if not memory and i%3==0: node.rotation.z=0.28
		box(node,Vector3(0,0.15,0),Vector3(0.055,0.30,0.20),palette[i%4])
		box(node,Vector3(0,0.22,0.105),Vector3(0.035,0.06,0.007),Color("d1d0bc"))

func partition(x: float,depth:=1.9) -> void:
	var node:=part("Partition",Vector3(x,0,-0.1))
	for z in [-depth/2,depth/2]:
		box(node,Vector3(0,0.86,z),Vector3(0.065,1.72,0.065),Color("536975"),0.75)
		box(node,Vector3(0,0.05,z),Vector3(0.25,0.08,0.16),Color("32434c"),0.65)
	box(node,Vector3(0,0.55,0),Vector3(0.055,0.92,depth),Color("384f5b"),0.6)
	# A real tinted upper panel with physical edge thickness, no billboard frame.
	box(node,Vector3(0,1.29,0),Vector3(0.025,0.52,depth-0.09),Color("557d86"),0.35)
	box(node,Vector3(0,1.62,0),Vector3(0.075,0.06,depth),Color("728c93"),0.75)
	box(node,Vector3(0.04,0.99,0),Vector3(0.018,0.025,depth-0.14),Color("588b9a"),0.2,true)

func cabinet(at: Vector3) -> void:
	var node:=part("ArchiveCabinet",at)
	box(node,Vector3(0,0.87,0),Vector3(0.95,1.74,0.53),Color("3f5562"),0.75)
	box(node,Vector3(0,0.87,0.28),Vector3(0.81,1.59,0.045),Color("7d8792"),0.55)
	for row in 4:
		box(node,Vector3(0,0.28+row*0.38,0.308),Vector3(0.77,0.34,0.025),Color("405462"),0.5)
		box(node,Vector3(0.24,0.29+row*0.38,0.33),Vector3(0.13,0.035,0.025),Color("9baba8"),0.7)
		folders(at+Vector3(-0.30,0.13+row*0.38,0.35),5)
	for x in [-0.38,0.38]: box(node,Vector3(x,0.05,0),Vector3(0.08,0.1,0.4),Color("2b3940"),0.6)

func pipe(parent: Node3D,a: Vector3,b: Vector3,radius: float,color: Color) -> void:
	var tube:=cylinder(parent,(a+b)/2,radius,a.distance_to(b),color)
	tube.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func room_shell(width: float) -> void:
	var room:=part("CutawayRoom",Vector3.ZERO)
	# A permanent section of building: front edge is supported by the shared
	# mezzanine. No isolated diagonal display plinth or isometric camera.
	box(room,Vector3(0,-0.08,-0.03),Vector3(width+0.24,0.16,3.18),Color("717674"),0.12,false,3)
	box(room,Vector3(0,1.30,-1.65),Vector3(width+0.24,2.76,0.16),Color("7b8582"),0.12)
	box(room,Vector3(0,2.68,-0.03),Vector3(width+0.24,0.16,3.18),Color("6c7573"),0.25)
	for x in [-width/2-0.06,width/2+0.06]:
		box(room,Vector3(x,1.30,-0.03),Vector3(0.12,2.76,3.18),Color("5b6b6d"),0.35)
		box(room,Vector3(x,1.30,1.53),Vector3(0.14,2.76,0.10),Color("536165"),0.55)
	# Individual wall panels, recessed joints, skirting and fastening heads.
	for row in 3:
		for col in 6:
			var x:=-width/2+0.5+col
			var y:=0.41+row*0.73
			box(room,Vector3(x,y,-1.556),Vector3(0.96,0.69,0.025),Color("89918d") if (row+col)%3 else Color("788481"),0.1,false,2)
			for dx in [-0.41,0.41]: box(room,Vector3(x+dx,y+0.27,-1.538),Vector3(0.025,0.025,0.012),Color("535e5e"),0.65)
	box(room,Vector3(0,0.12,-1.51),Vector3(width,0.16,0.08),Color("4d6064"),0.45)
	for x in [-2.4,-1.2,0.0,1.2,2.4]:
		box(room,Vector3(x,0.006,-0.03),Vector3(0.012,0.005,2.94),Color("3f4c4d"))
	for z in [-1.0,0.0,1.0]: box(room,Vector3(0,0.006,z),Vector3(width,0.005,0.012),Color("465254"))
	# Ceiling conduits and bolted brackets continue into the cutaway walls.
	for y in [2.30,2.43]:
		pipe(room,Vector3(-2.9,y,-1.47),Vector3(2.9,y,-1.47),0.035,Color("596c73"))
		for x in [-2.5,-0.7,1.2,2.6]: box(room,Vector3(x,y,-1.46),Vector3(0.055,0.13,0.11),Color("8a9288"),0.6)
	pipe(room,Vector3(2.72,0.20,-1.43),Vector3(2.72,2.43,-1.43),0.04,Color("61777c"))
	# Vent slats have actual depth; ceiling light is a fitted housing.
	box(room,Vector3(2.12,1.96,-1.44),Vector3(0.68,0.44,0.10),Color("40565e"),0.55)
	for i in 6: box(room,Vector3(2.12,1.79+i*0.061,-1.37),Vector3(0.56,0.018,0.06),Color("8b9893"),0.55)
	for x in [-1.65,1.55]:
		box(room,Vector3(x,2.55,-0.1),Vector3(0.90,0.12,0.30),Color("394f58"),0.6)
		box(room,Vector3(x,2.48,-0.1),Vector3(0.73,0.025,0.22),Color("b5c6bf") if memory else Color("47544f"),0.0,memory)
	if memory:
		var lamp:=OmniLight3D.new()
		lamp.position=Vector3(0,2.35,0.2)
		lamp.light_color=Color("c0d0ca")
		lamp.light_energy=1.5
		lamp.omni_range=5.5
		room.add_child(lamp)
	else:
		for i in 13:
			var nick:=box(room,Vector3(-2.7+fposmod(i*0.81,5.4),0.5+fposmod(i*0.57,1.6),-1.525),Vector3(0.012,0.20,0.008),Color("4b5149"))
			nick.rotation.z=float(i%3-1)*0.35

func build() -> void:
	var width:=6.0
	room_shell(width)
	for x in [-2.45,2.45]: partition(x,1.45)
	# Fitted notices, a service cabinet and corner guards differ by room.
	var fittings:=part("RoomFittings",Vector3.ZERO)
	for x in [-2.85,2.85]:
		box(fittings,Vector3(x,0.45,1.44),Vector3(0.08,0.65,0.06),Color("9b927a"),0.45)
	if variant!=1:
		box(fittings,Vector3(0,1.90,-1.49),Vector3(1.36,0.42,0.06),Color("5c6962"),0.1)
		for i in 5:
			var note:=box(fittings,Vector3(-0.48+i*0.24,1.89+float(i%2)*0.03,-1.45),Vector3(0.16,0.23,0.012),Color("bba98a") if i%2==0 else Color("89a3a0"))
			note.rotation.z=float(i%3-1)*0.1
			for row in 3: box(fittings,Vector3(-0.48+i*0.24,1.94-row*0.044,-1.44),Vector3(0.10,0.008,0.004),Color("66726c"))
	if variant==0:
		for x in [-1.17,1.17]:
			desk(Vector3(x,0,0),2.0)
			monitor(Vector3(x-0.18,0.94,-0.22))
			folders(Vector3(x+0.44,0.94,-0.1),4)
			chair(Vector3(x-0.2,0,0.88),PI)
		var divider:=part("DeskDivider",Vector3.ZERO)
		box(divider,Vector3(0,1.10,-0.12),Vector3(0.06,0.6,0.8),Color("4b727f"),0.4)
		box(divider,Vector3(0,1.41,-0.12),Vector3(0.08,0.035,0.8),Color("80a2a7"),0.5)
	elif variant==1:
		desk(Vector3(0,0,0.05),3.85,true)
		for x in [-1.3,0.0,1.3]:
			chair(Vector3(x,0,-0.98))
			chair(Vector3(x,0,1.08),PI)
		var board:=part("BriefingScreen",Vector3(0,1.65,-1.43))
		box(board,Vector3.ZERO,Vector3(2.2,1.0,0.10),Color("2b434e"),0.6)
		box(board,Vector3(0,0,0.056),Vector3(2.05,0.85,0.012),Color("345e70") if memory else Color("27333b"),0.15,memory)
		if memory:
			for i in 5: box(board,Vector3(-0.25,0.26-i*0.12,0.066),Vector3(0.9+float(i%2)*0.35,0.025,0.006),Color("82b7b9"),0.0,true)
	else:
		cabinet(Vector3(-1.55,0,-0.32))
		desk(Vector3(0.65,0,0),2.2)
		monitor(Vector3(0.8,0.94,-0.22))
		folders(Vector3(-0.26,0.94,0),6)
		chair(Vector3(0.6,0,0.88),PI)
	if not memory:
		for i in 15:
			var paper:=box(self,Vector3(-width/2+0.3+fposmod(i*0.73,width-0.6),0.012,0.5+fposmod(i*0.31,0.8)),Vector3(0.16,0.008,0.23),Color("9a9b85"))
			paper.rotation.y=i*1.73
