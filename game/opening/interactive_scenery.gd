extends Node2D
## Paired fixture artwork, attached to the real interaction coordinates (no parallax).
const Layout = preload("res://opening/facility_layout.gd")
var world: Node2D
var font := ThemeDB.fallback_font
var memory := false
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
	metal = Color("36596d") if memory else Color("69553e")
	trim = Color("a0cbd5") if memory else Color("c1a073")
	dark = Color("0b2639") if memory else Color("242824")
	accent = Color("69eced") if memory else Color("ecb662")
	paper = Color("d8edf0") if memory else Color("e0c79f")
	medical_pod()
	pipework()
	mechanisms()
	for item in world.interactables:
		var state := display_state(item.interaction_id,memory)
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
			var at := Vector2(48,-42 + sin(world.elapsed * 2.4) * 3)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0,-4),at + Vector2(4,0),at + Vector2(0,4),at + Vector2(-4,0)]),accent)
		draw_set_transform(Vector2.ZERO)

func plate(rect: Rect2, color: Color, depth: Vector2 = Vector2(7,-5)) -> void:
	draw_rect(rect,color)
	draw_colored_polygon(PackedVector2Array([rect.position,rect.position + depth,Vector2(rect.end.x,rect.position.y) + depth,Vector2(rect.end.x,rect.position.y)]),color.lightened(0.20))
	draw_colored_polygon(PackedVector2Array([Vector2(rect.end.x,rect.position.y),Vector2(rect.end.x,rect.position.y) + depth,rect.end + depth,rect.end]),color.darkened(0.38))

func label(key: String, at: Vector2, size: int = 12, color: Color = Color("d8e2d8")) -> void:
	var text := tr(key)
	var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	draw_rect(Rect2(at - Vector2(4,size),Vector2(width + 8,size + 5)),Color(dark,0.90))
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func light(at: Vector2, on: bool) -> void:
	var color := (accent if memory else Color("9bdfad")) if on else Color("c77b52")
	if on: draw_circle(at,9,Color(color,0.08))
	draw_rect(Rect2(at - Vector2(3,3),Vector2(6,6)),color)

func weathering(rect: Rect2) -> void:
	if memory: return
	for i in 12:
		var at := rect.position + Vector2(3 + fposmod(i * 17.0,rect.size.x - 9),3 + fposmod(i * 23.0,rect.size.y - 7))
		draw_rect(Rect2(at,Vector2(4 + i % 3 * 2,2)),Color("9f7045") if i % 2 else Color("39392e"))

func screen(rect: Rect2, on: bool = true) -> void:
	draw_rect(rect,dark)
	if memory:
		draw_rect(rect,Color(accent,0.58),false,1)
		for y in range(int(rect.position.y) + 5,int(rect.end.y) - 2,6):
			draw_line(Vector2(rect.position.x + 4,y),Vector2(rect.end.x - 4,y),Color(accent,0.11),1)
	if on:
		for row in 3:
			draw_rect(Rect2(rect.position + Vector2(5,6 + row * 6),Vector2(maxf(3,rect.size.x - 12 - row * 4),2)),Color(accent,0.85))
	if not memory:
		draw_polyline(PackedVector2Array([rect.position + Vector2(8,0),rect.position + Vector2(15,rect.size.y * 0.42),rect.position + Vector2(10,rect.size.y * 0.72)]),Color("506454"),1)

func medical_pod() -> void:
	draw_set_transform(Vector2(135,610))
	plate(Rect2(-43,-8,88,8),metal)
	plate(Rect2(-34,-126,68,116),metal,Vector2(11,-7))
	if memory:
		draw_colored_polygon(PackedVector2Array([Vector2(-21,-119),Vector2(17,-119),Vector2(27,-104),Vector2(27,-27),Vector2(16,-15),Vector2(-21,-15),Vector2(-27,-27),Vector2(-27,-103)]),Color("174c60"))
		draw_line(Vector2(-26,-107),Vector2(-26,-27),accent,3)
		draw_line(Vector2(26,-107),Vector2(26,-27),Color(accent,0.60),2)
		draw_rect(Rect2(-17,-109,10,80),Color(accent,0.13))
		draw_rect(Rect2(-10,-72,21,4),Color("bef8eb"))
		draw_rect(Rect2(-2,-80,5,21),Color("bef8eb"))
	else:
		# The emergency cover is retracted; the empty cradle explains the physical awakening.
		draw_rect(Rect2(-24,-113,46,88),dark)
		draw_rect(Rect2(-17,-103, 30,23),Color("49554d"))
		draw_rect(Rect2(-14,- 70, 24, 39),Color("626959"))
		plate(Rect2( 34,-119, 19,96),metal,Vector2(12,-4))
		draw_line(Vector2( 40,-105),Vector2( 40,-35),Color("596f64"),5)
		draw_polyline(PackedVector2Array([Vector2(37,-110),Vector2(47,-87),Vector2(38,-66),Vector2(49,-38)]),Color("88a18c"),2)
		draw_line(Vector2(47,-87),Vector2(52,-94),Color("88a18c"),1)
		draw_polyline(PackedVector2Array([Vector2(40,-110),Vector2(52,-70),Vector2(45,-46),Vector2(53,-17)]),dark,6)
		weathering(Rect2(-32,-122,62,108))
	light(Vector2(1,-20),memory)
	label("POD_LABEL",Vector2(- 24,-130),12,paper)
	draw_set_transform(Vector2.ZERO)

func record_terminal(state: Dictionary) -> void:
	plate(Rect2(-14,-17,28,45),metal)
	plate(Rect2(-30,-65,60,43),metal)
	screen(Rect2(-24,-58,47,29))
	if memory:
		draw_rect(Rect2(-24,-102,48,27),Color(accent,0.055))
		draw_rect(Rect2(-24,-102,48,27),Color(accent,0.6),false,1)
		draw_line(Vector2(-17,-91),Vector2(13,-91),accent,2)
		draw_line(Vector2(-17,-85),Vector2(6,-85),accent,1)
	else:
		weathering(Rect2(-29,-64,58,40))
		draw_polyline(PackedVector2Array([Vector2(26,-37),Vector2(35,-13),Vector2(23,20)]),Color("413a2c"),3)
	light(Vector2(-3,-8),memory)
	label("ART_RECORD",Vector2(-45,-114 if memory else -82),12,paper)
	if state.read: draw_line(Vector2(11,-49),Vector2(18,-45),Color("b0d4a4"),2)

func anchor_bench(state: Dictionary) -> void:
	plate(Rect2(-54,3,108,9),metal,Vector2(8,-5))
	draw_line(Vector2(-44,12),Vector2(-44,30),trim,5)
	draw_line(Vector2(45,12),Vector2(45 if memory else 51,30),trim,5)
	plate(Rect2(-29,-8,58,10),dark)
	if memory:
		draw_rect(Rect2(-28,-48,56,40),Color(accent,0.07))
		draw_rect(Rect2(-28,-48,56,40),Color(accent,0.58),false,1)
		draw_arc(Vector2(0,-29),13,-PI,PI,24,Color(accent,0.55),2)
		draw_line(Vector2(-20,-16),Vector2(20,-16),Color(accent,0.4),1)
		label("PROTOTYPE_HOLD",Vector2(-28,-56),10,accent)
	else:
		plate(Rect2(-32,-32,14,24),metal.darkened(0.15),Vector2(-7,-5))
		weathering(Rect2(-50,3,94,9))
		if state.available:
			draw_circle(Vector2(0,-24),23,Color(accent,0.09))
			draw_arc(Vector2(0,-24),13,0,TAU,24,trim,4)
			draw_arc(Vector2(0,-24),10,0.2,2.7,16,accent,2)
			draw_rect(Rect2(-3,-27,6,6),Color("d9e3c7"))
		else:
			draw_arc(Vector2(0,-9),11,0,TAU,20,Color("514832"),2)
	label("BAY_LABEL",Vector2(-65,-86),12,paper)

func circuit_cabinet(state: Dictionary) -> void:
	plate(Rect2(-34,-97,68,127),metal,Vector2(9,-7))
	if memory:
		draw_rect(Rect2(-27,-89,54,98),Color("193e50"))
		draw_line(Vector2(-29,-88),Vector2(-29,20),accent,2)
		draw_line(Vector2(27,-88),Vector2(27,20),Color(accent,0.6),2)
	else:
		plate(Rect2(-51,-89,15,93),metal.darkened(0.18),Vector2(-10,-3))
		draw_rect(Rect2(-25,-48,48,63),dark)
		for wire in 4:
			draw_polyline(PackedVector2Array([Vector2(-16 + wire * 10,-45),Vector2(-19 + wire * 11,-24),Vector2(-10 + wire * 8,-3)]),Color("b17e48") if wire % 2 else Color("817754"),2)
		weathering(Rect2(-33,-96,66,124))
	screen(Rect2(-23,-83,44,29),state.powered)
	for fuse in 3:
		plate(Rect2(-21 + fuse * 16,-34,9,21),Color("8a9a94") if memory else Color("af9161"),Vector2(2,-2))
	draw_line(Vector2(3,10),Vector2(17,-4 if state.powered else 21),trim,5)
	light(Vector2(-15,16),state.powered)
	label("CIRCUIT_LABEL",Vector2(-79,-115),12,paper)
	label("ART_ONLINE" if state.powered else "ART_ISOLATED",Vector2(-25,-43),10,accent)

func valve(state: Dictionary, id: StringName) -> void:
	plate(Rect2(-29,-54,58,83),metal)
	pipe(PackedVector2Array([Vector2(-39,-15),Vector2(39,-15)]),false)
	draw_circle(Vector2(0,-15),25,dark)
	draw_arc(Vector2(0,-15),22,0,TAU,24,accent if memory else trim,4)
	var angle := 0.0 if state.open else PI / 2
	for spoke in 4:
		var tip := Vector2.from_angle(angle + spoke * PI / 2) * 19
		draw_line(Vector2(0,-15),Vector2(0,-15) + tip,trim,3)
	draw_circle(Vector2(0,-15),6,metal.lightened(0.3))
	var direction := Vector2.from_angle(angle) * 29
	draw_line(Vector2(0,-15),Vector2(0,-15) + direction,accent,4)
	weathering(Rect2(-27,-51,54,76))
	light(Vector2(-19,19),state.open)
	label("PB_OPEN" if state.open else "PB_CLOSED",Vector2(-10,23),10,paper)
	label("PB_A" if id == &"valve_a" else "PB_B",Vector2(-61,-73),12,paper)

func pump(state: Dictionary) -> void:
	plate(Rect2(-45,22,94,8),metal)
	plate(Rect2(-34,-39,68,58),metal,Vector2(13,-7))
	if memory:
		draw_rect(Rect2(-29,-34,58,44),Color("174b60"))
		draw_line(Vector2(-27,-32),Vector2(27,-32),accent,2)
	else:
		for fin in 5: draw_rect(Rect2(19 + fin * 5,-28,3,39),trim.darkened(0.27))
		weathering(Rect2(-33,-38,66,55))
	draw_circle(Vector2(-8,-8),25,dark)
	draw_arc(Vector2(-8,-8),23,0,TAU,24,trim,3)
	var rotation := floorf(world.elapsed * 8) * 0.20 if state.running else 0.4
	for blade in 6:
		var a := rotation + blade * TAU / 6
		draw_line(Vector2(-8,-8) + Vector2.from_angle(a) * 7,Vector2(-8,-8) + Vector2.from_angle(a + 0.34) * 18,accent if memory else trim,5)
	draw_circle(Vector2(-8,-8),5,trim)
	draw_circle(Vector2(21,-54),15,dark)
	draw_arc(Vector2(21,-54),13,-PI * 0.9,PI * 0.1,18,trim,2)
	var needle := -0.3 if state.pressure else -2.55
	draw_line(Vector2(21,-54),Vector2(21,-54) + Vector2.from_angle(needle) * 11,accent,2)
	light(Vector2(35,5),state.running)
	label("PB_PUMP",Vector2(-42,-79),12,paper)
	label("PB_RUNNING" if state.running else "PB_STOPPED",Vector2(-27,19),10,paper)

func distributor(state: Dictionary) -> void:
	plate(Rect2(-35,-31,70,60),metal,Vector2(8,-6))
	pipe(PackedVector2Array([Vector2(-44,2),Vector2(0,2),Vector2(29,-17),Vector2(46,-17)]),state.pressure and state.to_bridge)
	pipe(PackedVector2Array([Vector2(0,2),Vector2(29,18),Vector2(46,18)]),state.pressure and not state.to_bridge)
	draw_circle(Vector2(0,1),13,dark)
	draw_arc(Vector2(0,1),11,0,TAU,20,trim,2)
	draw_line(Vector2(0,1),Vector2(23,-16 if state.to_bridge else 18),accent,5)
	light(Vector2(-23,19),state.pressure)
	weathering(Rect2(-34,-30,67,58))
	label("PB_SINGLE",Vector2(-65,-55),12,paper)
	label("PB_BRIDGE" if state.to_bridge else "PB_GATE",Vector2(-24,-37),10,accent)
	label("PB_REFERENCE" if memory else ("PB_PRESSURE" if state.pressure else "PB_NO_PRESSURE"),Vector2(-76,51),12,paper)

func load_pin(state: Dictionary) -> void:
	plate(Rect2(-21,-35,42,54),metal,Vector2(8,-5))
	draw_rect(Rect2(-14,-27,27,29),dark)
	for notch in 4: draw_rect(Rect2(-15 + notch * 9,-32,4,7),accent)
	draw_line(Vector2(-20,-10),Vector2(34,-10),dark,10)
	draw_line(Vector2(33,-10),Vector2(-15 if state.locked else 9,-10),trim,6)
	draw_rect(Rect2(29,-20,7,20),accent)
	light(Vector2(0,11),state.locked)
	weathering(Rect2(-20,-34,39,51))
	# The linkage eye remains visible over its housing at the physical bridge height.
	var bridge_y: float = world.pressure.UP_Y if memory else world.pressure.visual_heights().x
	draw_arc(Vector2(0,bridge_y - 220 - state.at.y),8,0,TAU,20,paper,2)
	label("PB_PIN_LOCKED" if state.locked else "PB_TOP_STOP",Vector2(-111,60),12,paper)

func exit_terminal(state: Dictionary) -> void:
	plate(Rect2(-12,-5,24,35),metal)
	plate(Rect2(-28,-41,56,40),metal)
	screen(Rect2(-21,-34,41,25),state.powered)
	if state.powered:
		draw_polyline(PackedVector2Array([Vector2(-8,-23),Vector2(8,-23),Vector2(1,-30)]),accent,3)
		draw_line(Vector2(8,-23),Vector2(1,-16),accent,3)
	light(Vector2(0,13),state.powered)
	weathering(Rect2(-27,-40,54,38))
	label("ART_REFERENCE" if memory else ("ART_ONLINE" if state.powered else "ART_ISOLATED"),Vector2(-25,-53),10,paper)

func pipe(points: PackedVector2Array, powered: bool) -> void:
	draw_polyline(points,dark,12)
	draw_polyline(points,metal.lightened(0.12),8)
	draw_polyline(points,accent if powered else trim.darkened(0.36),2)
	for at in points:
		draw_rect(Rect2(at - Vector2(5,5),Vector2(10,10)),metal)
		draw_rect(Rect2(at - Vector2(3,3),Vector2(6,6)),accent if powered else trim.darkened(0.32))

func pipework() -> void:
	var p = world.pressure
	var running: bool = memory or p.pump_on
	var bypass: bool = not memory and p.has_pressure()
	pipe(PackedVector2Array([Vector2(3620,540),Vector2(3620,498),Vector2(3260,498),Vector2(3260,540)]),running)
	pipe(PackedVector2Array([Vector2(3440,540),Vector2(3440,480),Vector2(3900,480),Vector2(3900,450)]),bypass)
	pipe(PackedVector2Array([Vector2(3260,498),Vector2(3260,450),Vector2(3350,450)]),running and (memory or p.a_open))
	pipe(PackedVector2Array([Vector2(3350 if memory else 3372,450),Vector2(3900,450)]),memory)
	pipe(PackedVector2Array([Vector2(3900,450),Vector2(3980,450),Vector2(3980,405)]),memory or p.has_pressure())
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
	pipe(PackedVector2Array([cabinet + Vector2(36,-97),cabinet + Vector2(67,-97),Vector2(cabinet.x + 67,242),Vector2(3017,242),Vector2(3017,330),Vector2(3037,330)]),memory or world.progress.local_power_restored)

func feed(points: PackedVector2Array, supplied: bool) -> void:
	draw_polyline(points,dark,7)
	draw_polyline(points,metal.lightened(0.1),5)
	draw_polyline(points,accent if supplied else trim.darkened(0.5),1)

func gate_panel(rect: Rect2) -> void:
	# Every face stays inside the real gate footprint, including while it moves.
	draw_rect(rect,metal)
	draw_rect(Rect2(rect.position,Vector2(4,rect.size.y)),trim)
	draw_rect(Rect2(rect.end - Vector2(5,rect.size.y),Vector2(5,rect.size.y)),dark)
	for y in range(int(rect.position.y) + 8,int(rect.end.y) - 12,25):
		draw_line(Vector2(rect.position.x + 6,y),Vector2(rect.end.x - 6,y + 12),accent if memory else trim,2)
		if not memory: draw_rect(Rect2(rect.position.x + 8,y + 5,5,3),Color("9b6e43"))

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
