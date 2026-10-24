extends Node2D
const Fixtures = preload("res://opening/fixture_art.gd")
const MATERIALS = preload("res://assets/environment/facility-v7/materials-v027.png")
const MedicalWing = preload("res://opening/medical_wing_art.gd")
## Paired fixture artwork, attached to the real interaction coordinates (no parallax).
const Layout = preload("res://opening/facility_layout.gd")
var world: Node2D
var font := ThemeDB.fallback_font
var memory := false
var show_labels := false
var metal := Color.WHITE
var trim := Color.WHITE
var dark := Color.BLACK
var accent := Color.WHITE
var paper := Color.WHITE

func _ready() -> void:
	world = get_parent()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(_delta: float) -> void:
	queue_redraw()

func display_state(id: StringName, in_memory: bool) -> Dictionary:
	var at := Vector2.ZERO
	for item in world.interactables:
		if item.interaction_id == id:
			at = item.position
			break
	var state := {"at":at,"reference":in_memory}
	var p = world.pressure
	match id:
		&"log": state.read = false if in_memory else world.progress.log_read
		&"anchor": state.available = not in_memory and not world.anchor_acquired
		&"circuit": state.powered = in_memory or world.progress.local_power_restored
		&"valve_a": state.open = true if in_memory else p.a_open
		&"valve_b": state.open = false if in_memory else p.b_open
		&"pump":
			state.running = in_memory or p.pump_on
			state.pressure = in_memory or p.has_pressure()
		&"distributor":
			state.to_bridge = false if in_memory else p.to_bridge
			state.pressure = in_memory or p.has_pressure()
		&"pin": state.locked = in_memory or p.latched
		&"exit":
			state.powered = in_memory or (p.gate_supplied() and world.progress.local_power_restored)
			state.open = false if in_memory else world.progress.exit_opened
	return state

func _draw() -> void:
	if not is_instance_valid(world) or not is_instance_valid(world.player): return
	memory = world.current_layer == 1
	metal = Color("72818b") if memory else Color("414a51")
	trim = Color("c1cdd2") if memory else Color("849098")
	dark = Color("203038") if memory else Color("141d22")
	accent = Color("a7c4c6") if memory else Color("a3bdbb")
	paper = Color("c4c9c4") if memory else Color("beb79f")
	medical_pod()
	show_labels = false
	pipework()
	mechanisms()
	for item in world.interactables:
		var state := display_state(item.interaction_id,memory)
		show_labels = world.player.position.distance_to(state.at) < 140
		draw_set_transform(state.at)
		match item.interaction_id:
			&"log": record_terminal(state)
			&"anchor": anchor_bench(state)
			&"circuit": circuit_cabinet(state)
			&"valve_a", &"valve_b": valve(state,item.interaction_id)
			&"pump": pump(state)
			&"distributor": distributor(state)
			&"pin": load_pin(state)
			&"exit": exit_terminal(state)
		if item.available():
			var marker := Vector2(0,-64)
			if item.interaction_id == &"anchor": marker = MedicalWing.ANCHOR_SEAT + Vector2(0,-34)
			elif item.interaction_id == &"log": marker = Vector2(0,-51)
			elif item.interaction_id == &"pin": marker = Vector2(0,-32)
			elif item.interaction_id == &"exit": marker = Vector2(0,-53)
			var at := marker + Vector2(0,sin(world.elapsed * 2.4) * 3)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0,-4),at + Vector2(4,0),at + Vector2(0,4),at + Vector2(-4,0)]),accent)
		draw_set_transform(Vector2.ZERO)

func plate(rect: Rect2, color: Color, depth: Vector2 = Vector2(7,-5)) -> void:
	draw_rect(rect,color)
	draw_texture_rect_region(MATERIALS,rect,Rect2(2,2,764,506),Color(color,0.4))
	draw_colored_polygon(PackedVector2Array([rect.position,rect.position + depth,Vector2(rect.end.x,rect.position.y) + depth,Vector2(rect.end.x,rect.position.y)]),color.lightened(0.20))
	draw_colored_polygon(PackedVector2Array([Vector2(rect.end.x,rect.position.y),Vector2(rect.end.x,rect.position.y) + depth,rect.end + depth,rect.end]),color.darkened(0.38))

func label(key: String, at: Vector2, size: int = 12, color: Color = Color("d8e2d8")) -> void:
	if not show_labels: return
	var text := tr(key)
	var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	draw_rect(Rect2(at - Vector2(4,size),Vector2(width + 8,size + 5)),Color(dark,0.78))
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func light(at: Vector2, on: bool) -> void:
	var color := (Color("b6d6d4") if memory else Color("a0c6bf")) if on else Color("96764d")
	draw_circle(at,2.6,Color("273137"))
	draw_circle(at,1.7,color)
	if on: draw_circle(at,4.4,Color(color,0.075))

func gauge(at: Vector2, radius: float, high: bool) -> void:
	draw_circle(at,radius+0.8,Color("595448"))
	draw_circle(at,radius,Color("b7b7a8") if memory else Color("777c74"))
	for i in 5:
		var a := -2.6+i*0.54
		draw_line(at+Vector2.from_angle(a)*(radius-1.0),at+Vector2.from_angle(a)*(radius-2.3),Color("3a4244"),0.65,true)
	var angle := -0.38 if high else -2.6
	draw_line(at,at+Vector2.from_angle(angle)*(radius-1.7),Color("243439"),1.0,true)
	draw_circle(at,1.1,Color("454d4b"))

func weathering(rect: Rect2) -> void:
	if memory: return
	for i in 12:
		var at := rect.position + Vector2(3 + fposmod(i * 17.0,rect.size.x - 9),3 + fposmod(i * 23.0,rect.size.y - 7))
		draw_rect(Rect2(at,Vector2(4 + i % 3 * 2,2)),Color("9f7045") if i % 2 else Color("39392e"))

func screen(rect: Rect2, on: bool = true) -> void:
	draw_rect(rect,Color("16252b"))
	draw_line(rect.position,Vector2(rect.end.x,rect.position.y),Color("51646a"),0.7,true)
	if on:
		for row in 3:
			draw_line(rect.position+Vector2(2,3+row*3),rect.position+Vector2(maxf(4,rect.size.x-3-row*2),3+row*3),Color(accent,0.80),0.8,true)
	elif not memory:
		draw_polyline(PackedVector2Array([rect.position+Vector2(3,0),rect.get_center(),rect.end-Vector2(3,0)]),Color("48595f"),0.65,true)

func medical_pod() -> void:
	MedicalWing.pod(self,memory)

func record_terminal(state: Dictionary) -> void:
	var r: Rect2 = Fixtures.sprite(self,0,Rect2(-19,-42,38,72),memory,true)
	var at := Fixtures.point(r,0.27,0.10)
	for row in 3:
		draw_line(at+Vector2(0,row*3),at+Vector2(11-row*2,row*3),Color("afc5c8"),0.8,true)
	light(Fixtures.point(r,0.58,0.34),state.read or memory)
	label("RECORD",Vector2(-22,-48),9,paper)

func anchor_bench(state: Dictionary) -> void:
	MedicalWing.bench(self,memory,state.available)
	label("ANCHOR / PROTOTYPE",Vector2(-48,-39),9,paper)

func circuit_cabinet(state: Dictionary) -> void:
	var r: Rect2 = Fixtures.sprite(self,1,Rect2(-30,-59,60,89),memory)
	var panel := Rect2(Fixtures.point(r,0.17,0.15),r.size*Vector2(0.28,0.25))
	screen(panel,state.powered)
	var lever := Fixtures.point(r,0.735,0.37 if state.powered else 0.51)
	draw_line(lever-Vector2(2.5,0),lever+Vector2(2.5,0),Color("b9a574"),3,true)
	light(Fixtures.point(r,0.76,0.67),state.powered)
	label("CIRCUIT_LABEL",Vector2(-49,-68),10,paper)
	label("ART_ONLINE" if state.powered else "ART_ISOLATED",Vector2(-24,43),9,accent)

func valve(state: Dictionary, id: StringName) -> void:
	var r: Rect2 = Fixtures.sprite(self,2,Rect2(-40,-45,80,75),memory)
	var hub := Fixtures.point(r,0.50,0.465)
	var angle := -0.50 if state.open else -2.6
	# A brass position pointer and the gauge show state on the sculpted handwheel.
	var pointer := hub+Vector2.from_angle(angle)*18
	draw_line(hub,pointer,Color("b6a078") if memory else Color("9b8b69"),2.4,true)
	draw_circle(hub,2.5,Color("3c4444"))
	draw_circle(pointer,2.0,Color("d2c09b") if memory else Color("aa9976"))
	gauge(Fixtures.point(r,0.742,0.12),6.0,state.open)
	light(Fixtures.point(r,0.24,0.88),state.open)
	label("PB_A" if id == &"valve_a" else "PB_B",Vector2(-48,-56),10,paper)
	label("PB_OPEN" if state.open else "PB_CLOSED",Vector2(-22,42),9,paper)

func pump(state: Dictionary) -> void:
	var r: Rect2 = Fixtures.sprite(self,3,Rect2(-50,-54,100,84),memory)
	var hub := Fixtures.point(r,0.285,0.545)
	var rotation: float = world.elapsed*5.0 if state.running else 0.4
	for i in 3:
		var a := rotation+i*TAU/3
		draw_line(hub+Vector2.from_angle(a)*3,hub+Vector2.from_angle(a+0.16)*10,Color(trim,0.45),1.2,true)
	draw_circle(hub,2.4,metal)
	gauge(Fixtures.point(r,0.57,0.102),6.5,state.pressure)
	light(Fixtures.point(r,0.76,0.76),state.running)
	label("PB_PUMP",Vector2(-31,-65),10,paper)
	label("PB_RUNNING" if state.running else "PB_STOPPED",Vector2(-29,42),9,paper)

func distributor(state: Dictionary) -> void:
	feed(PackedVector2Array([Vector2(0,-44),Vector2(0,-51),Vector2(46,-51),Vector2(46,-17)]),state.pressure and state.to_bridge)
	feed(PackedVector2Array([Vector2(39,-8),Vector2(42,-8),Vector2(42,18),Vector2(46,18)]),state.pressure and not state.to_bridge)
	var r: Rect2 = Fixtures.sprite(self,4,Rect2(-39,-44,78,74),memory)
	var hub := Fixtures.point(r,0.50,0.505)
	var tip := hub+Vector2(14,-11 if state.to_bridge else 11)
	draw_line(hub+Vector2(1,1),tip+Vector2(1,1),dark,5,true)
	draw_line(hub,tip,Color("b1a180") if memory else Color("9b8d70"),3.0,true)
	draw_circle(hub,3.8,metal)
	draw_circle(hub,1.4,trim)
	draw_circle(tip,3.0,Color("a99b78"))
	gauge(Fixtures.point(r,0.828,0.171),6.6,state.pressure)
	light(Fixtures.point(r,0.31,0.87),state.pressure)
	label("PB_SINGLE",Vector2(-43,-53),9,paper)
	label("PB_BRIDGE" if state.to_bridge else "PB_GATE",Vector2(-24,44),9,accent)

func load_pin(state: Dictionary) -> void:
	var r: Rect2 = Fixtures.sprite(self,5,Rect2(-31,-24,62,40),memory)
	var y := -10.0
	var left := -17.0 if state.locked else 4.0
	draw_line(Vector2(left,y+1),Vector2(24,y+1),dark,7,true)
	draw_line(Vector2(left,y),Vector2(24,y),Color("a6a699"),4.4,true)
	draw_line(Vector2(left,y-1),Vector2(24,y-1),Color("d0cab7"),0.9,true)
	draw_line(Vector2(24,y-6),Vector2(24,y+6),Color("ab9870"),3,true)
	draw_rect(Rect2(-20,16,40,8),metal.darkened(0.2))
	for x in [-18,14]: draw_rect(Rect2(x,24,4,6),metal)
	light(Fixtures.point(r,0.50,0.72),state.locked)
	var bridge_y: float = world.pressure.UP_Y if memory else world.pressure.visual_heights().x
	draw_arc(Vector2(0,bridge_y-220-state.at.y),7,0,TAU,24,Color("af9d76"),1.5,true)
	label("PB_PIN_LOCKED" if state.locked else "PB_TOP_STOP",Vector2(-88,47),10,paper)

func exit_terminal(state: Dictionary) -> void:
	var r: Rect2 = Fixtures.sprite(self,7,Rect2(-21,-43,42,73),memory)
	var panel := Rect2(Fixtures.point(r,0.20,0.09),r.size*Vector2(0.59,0.19))
	draw_rect(panel,Color("19272d"))
	if state.powered:
		var at := panel.get_center()
		draw_line(at-Vector2(5,0),at+Vector2(5,0),accent,1.4,true)
		draw_polyline(PackedVector2Array([at+Vector2(1,-4),at+Vector2(5,0),at+Vector2(1,4)]),accent,1.4,true)
	light(Fixtures.point(r,0.67,0.39),state.powered)
	label("ART_REFERENCE" if memory else ("ART_ONLINE" if state.powered else "ART_ISOLATED"),Vector2(-26,-51),9,paper)

func pipe(points: PackedVector2Array, powered: bool) -> void:
	draw_polyline(points,dark,9,true)
	draw_polyline(points,metal,6.2,true)
	draw_polyline(points,Color("809b9f") if powered else trim.darkened(0.43),1.0,true)
	for at in points:
		draw_circle(at,4.5,Color("675f50") if memory else Color("43443f"))
		draw_circle(at,2.8,metal)
		draw_line(at-Vector2(3,0),at+Vector2(3,0),trim.darkened(0.3),0.7,true)

func pipework() -> void:
	var p = world.pressure
	var running: bool = memory or p.pump_on
	var bypass: bool = not memory and p.has_pressure()
	pipe(PackedVector2Array([Vector2(3664,570),Vector2(3678,570),Vector2(3678,498),Vector2(3220,498),Vector2(3220,570)]),running)
	pipe(PackedVector2Array([Vector2(3400,570),Vector2(3390,570),Vector2(3390,498)]),running)
	pipe(PackedVector2Array([Vector2(3480,570),Vector2(3494,570),Vector2(3494,480),Vector2(3900,480),Vector2(3900,450)]),bypass)
	pipe(PackedVector2Array([Vector2(3300,570),Vector2(3311,570),Vector2(3311,450),Vector2(3350,450)]),running and (memory or p.a_open))
	pipe(PackedVector2Array([Vector2(3350 if memory else 3372,450),Vector2(3900,450)]),memory)
	pipe(PackedVector2Array([Vector2(3900,450),Vector2(3935,450),Vector2(3935,392),Vector2(3951,392)]),memory or p.has_pressure())
	if memory:
		label("PB_OLD_ROUTES",Vector2(3145,390),14,accent)
	else:
		for i in 3: draw_line(Vector2(3347 + i * 7,443),Vector2(3350 + i * 7,458),Color("ee8e61"),2)
		if p.pump_on and p.a_open:
			for drop in 3:
				var y: float = 460 + fposmod(world.elapsed * 53 + drop * 11,44)
				draw_rect(Rect2(3356 + drop * 4,y,3,6),Color("9bc2b9"))
		label("PB_RUPTURE",Vector2(3300,430),12,paper)
	# Trace both distributor outlets to their actuators; the narrow pipes are not walkable ledges.
	var bridge_supply: bool = not memory and p.has_pressure() and p.to_bridge
	var gate_supply: bool = memory or p.gate_supplied()
	feed(PackedVector2Array([Vector2(4036,383),Vector2(4052,383),Vector2(4052,594),Vector2(4107,594)]),bridge_supply)
	feed(PackedVector2Array([Vector2(4036,418),Vector2(4062,418),Vector2(4062,264),Vector2(4860,264),Vector2(4860,116),Vector2(4905,116)]),gate_supply)
	# Local physical power and reconstructed power are separate visual states.
	var cabinet: Vector2 = Layout.CIRCUIT_POSITION
	pipe(PackedVector2Array([cabinet + Vector2(27,-31),cabinet + Vector2(67,-31),Vector2(cabinet.x + 67,242),Vector2(3017,242),Vector2(3017,330),Vector2(3037,330)]),memory or world.progress.local_power_restored)

func feed(points: PackedVector2Array, supplied: bool) -> void:
	draw_polyline(points,dark,7)
	draw_polyline(points,metal.lightened(0.1),5)
	draw_polyline(points,accent if supplied else trim.darkened(0.5),1)

func gate_panel(rect: Rect2) -> void:
	# Cladding and narrow runners remain inside the moving collision footprint.
	draw_rect(rect,metal.darkened(0.22))
	draw_texture_rect_region(MATERIALS,rect,Rect2(2,2,764,506),Color(metal,0.65))
	draw_rect(Rect2(rect.position,Vector2(3,rect.size.y)),trim.darkened(0.3))
	draw_rect(Rect2(rect.end-Vector2(4,rect.size.y),Vector2(4,rect.size.y)),dark)
	for y in range(int(rect.position.y)+10,int(rect.end.y)-20,46):
		draw_rect(Rect2(rect.position.x+7,y,rect.size.x-14,28),metal.darkened(0.19))
		draw_line(Vector2(rect.position.x+8,y),Vector2(rect.end.x-8,y),trim.darkened(0.30),0.8,true)
		for x in [rect.position.x+8,rect.end.x-8]:
			draw_circle(Vector2(x,y+23),1.0,trim.darkened(0.15))

func mechanisms() -> void:
	var p = world.pressure
	plate(Rect2(3027,305,78,15),metal)
	plate(Rect2(3033,325,11,285),metal,Vector2(4,-3))
	plate(Rect2(3084,325,11,285),metal,Vector2(4,-3))
	if memory or not world.progress.local_power_restored: gate_panel(Rect2(3050,320,28,290))
	label("EXIT_SIGN",Vector2(3095,313),14,paper)
	var by: float = p.UP_Y if memory else p.visual_heights().x
	if not memory:
		# The lift deck exists in Present. Memory's solid service compartment must read as blocked.
		draw_rect(Rect2(4100,by,320,20),metal)
		draw_texture_rect_region(MATERIALS,Rect2(4100,by+4,320,12),Rect2(2,2,764,506),Color(metal,0.7))
		draw_rect(Rect2(4100,by,320,4),trim)
		draw_rect(Rect2(4100,by + 16,320,4),dark)
		for i in range(0,302,32):
			draw_line(Vector2(4105 + i,by + 6),Vector2(4118 + i,by + 14),accent,2)
			draw_rect(Rect2(4104 + i,by + 10,3,3),dark)
		# Guides and diagonal braces give the suspended deck an explicit mechanical load path.
		for x in [4107,4397]:
			draw_line(Vector2(x,300),Vector2(x,700),metal.darkened(0.25),10)
			draw_line(Vector2(x + 2,303),Vector2(x + 2,697),trim.darkened(0.3),2)
			draw_rect(Rect2(x - 8,by + 4,17,22),trim)
		draw_line(Vector2(4132,by + 18),Vector2(4260,by + 65),metal,5)
		draw_line(Vector2(4260,by + 65),Vector2(4390,by + 18),metal,5)
		draw_line(Vector2(4406,by),Vector2(4406,by - 220),trim,7)
		draw_line(Vector2(4406,by - 220),Vector2(4830,by - 220),trim,7)
		draw_line(Vector2(4404,by),Vector2(4404,by - 220),accent,2)
	else:
		draw_line(Vector2(4440,210),Vector2(4830,210),trim,7)
	# The upper captive pin transfers load into a bracket anchored to the service platform.
	draw_line(Vector2(4780,249),Vector2(4780,198),metal,6)
	draw_line(Vector2(4780,198),Vector2(4809,198),metal,6)
	draw_line(Vector2(4806,244),Vector2(4779,218),trim.darkened(0.25),4)
	gate_panel(p.GATE_RECT if memory else Rect2(Vector2(p.GATE_RECT.position.x,p.visual_heights().y),p.GATE_RECT.size))
	draw_line(Vector2(4893,0),Vector2(4893,430),accent,3)
