extends Node2D
## Three decorative depth planes; collision and interactive props stay in world space.
@export_enum("Deep interiors / distant city", "Fixed room shell", "Foreground") var plane := 0
@export var scroll_scale := Vector2(0.18,0.12)
const Layout = preload("res://opening/facility_layout.gd")
var world: Node2D
var view_left := -1000.0
var view_right := 7000.0
const INDUSTRIAL := preload("res://assets/environment/industrial-buildings.png")
const INDUSTRIAL_FAR := preload("res://assets/environment/industrial-far.png")
const CITY := preload("res://assets/environment/memory-city.png")
const CITY_FAR := preload("res://assets/environment/memory-buildings.png")

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	world = get_parent().world
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if plane == 2:
		var freight = load("res://opening/foreground_freight.gd").new()
		freight.name = "Freight"
		freight.world = world
		add_child(freight)

func _process(_delta: float) -> void:
	# Follow the actual smoothed/limited camera, including the shaft's look-ahead.
	var scroll: Vector2 = world.camera.get_screen_center_position() - Vector2(640,360)
	position = scroll * (Vector2.ONE - scroll_scale)
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(world): return
	var inverse := get_global_transform_with_canvas().affine_inverse()
	view_left = (inverse * Vector2.ZERO).x - 160
	view_right = (inverse * get_viewport_rect().size).x + 160
	var memory: bool = world.current_layer == 1
	match plane:
		0:
			skyline(memory)
			interior_backdrop(memory)
		1: architecture(memory)
		2: foreground(memory)

func in_view(x: float, width: float) -> bool:
	return x + width > view_left and x < view_right

func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a,b,c,d]),color)

func block(rect: Rect2, depth: Vector2, color: Color) -> void:
	# A front, upward bevel, and side face give the 2D model an actual volume cue.
	draw_rect(rect,color)
	quad(rect.position,rect.position + depth,Vector2(rect.end.x,rect.position.y) + depth,Vector2(rect.end.x,rect.position.y),color.lightened(0.18))
	quad(Vector2(rect.end.x,rect.position.y),Vector2(rect.end.x,rect.position.y) + depth,rect.end + depth,rect.end,color.darkened(0.34))

func glow_line(a: Vector2, b: Vector2, color: Color, width: float = 2) -> void:
	draw_line(a,b,Color(color,0.045),width + 18)
	draw_line(a,b,Color(color,0.10),width + 8)
	draw_line(a,b,color,width)

func skyline(memory: bool) -> void:
	var high := Color("0b122d") if memory else Color("282a30")
	var low := Color("25536a") if memory else Color("ae7857")
	for stripe in 80:
		var y := -220 + stripe * 16
		draw_rect(Rect2(-1800,y,10000,16),high.lerp(low,clampf((y + 100.0) / 850.0,0,1)))
	# One sun belongs to the world; it must not repeat with the skyline tiles.
	if not memory:
		for halo in range(6,0,-1):
			draw_circle(Vector2(715,265),34 + halo * 12,Color(0.92,0.59,0.35,0.014))
		draw_circle(Vector2(715,265),34,Color("c89566"))
	for lot in city_lots(memory):
		if in_view(lot.base.x - 80,lot.width + 160): city_building(lot,memory)
	if not memory:
		block(Rect2(1826,347,121,43),Vector2(4,-4),Color("544c40"))
		for home in 3:
			var hx := 1835.0 + home *  30
			block(Rect2(hx,326 - home % 2 * 7,24,22 + home % 2 * 7),Vector2(4,-3),Color("655a4b"))
			for window in 2: draw_rect(Rect2(hx + 5 + window * 9,333,4,6),Color("e0bb76"))
		draw_line(Vector2(1840,319),Vector2(1909,319),Color("413b35"),2)
		for bulb in 5: draw_rect(Rect2(1840 + bulb * 17,320,2,3),Color("cba868"))
	# Atmospheric bands separate the silhouettes from the building interior.
	for band in 6:
		draw_rect(Rect2(-1800,448 + band * 30,10000,31),Color(0.10,0.32,0.40,0.045) if memory else Color(0.66,0.46,0.30,0.075))
	if memory:
		for i in 8:
			var x := fposmod(i * 543.0 + world.elapsed * 22,6500) - 700
			draw_rect(Rect2(x,300 + i % 3 * 54,26,4),Color("98e4e8"))
			draw_rect(Rect2(x - 23,301 + i % 3 * 54,20,2),Color(0.2,0.8,0.9,0.22))
	else:
		for i in 46:
			var x := i * 139.0 + sin(world.elapsed * 0.16 + i) * 30
			var y := 270 + (i * 97) % 330
			draw_rect(Rect2(x,y,24 + i % 4 * 17,3),Color(0.82,0.66,0.45,0.08))

# A single district: varied blocks, service streets, and one landmark; no skyline tiling.
const CITY_SITES := [
	Vector4(80,118,185,155), Vector4(300,104,148,0),
	Vector4(530,138,220,161), Vector4(820, 90,165,165),
	Vector4(1030, 80,262,202), Vector4(1275,155,153,81),
	Vector4(1535,100,193,120), Vector4(1725, 90,226,174),
	Vector4(1980,142,172,143), Vector4(2260,114,210,0)
]
const DISTANT_SITES := [
	Vector4(-20,72,105,77), Vector4(185,88,170,144),
	Vector4(400,70,126,0), Vector4(690,106,194,110),
	Vector4(956, 80,137,137), Vector4(1160,68,176,132),
	Vector4(1460,82,135,62), Vector4(1620,64,180,118),
	Vector4(1850,76,146,109), Vector4(2180, 90,155,83),
	Vector4(2470,82,123,0)
]

func city_lots(memory: bool) -> Array[Dictionary]:
	var lots: Array[Dictionary] = []
	for row in 2:
		var sites: Array = DISTANT_SITES if row == 0 else CITY_SITES
		for i in sites.size():
			var site: Vector4 = sites[i]
			lots.append({"id":"%d/%d" % [row,i],
				"base":Vector2(site.x,365 if row == 0 else 390),
				"width":site.y,"height":site.z if memory else site.w,"intact_height":site.z,
				"distant":row == 0,"kind":2 if i == 4 and row == 1 else i % 2})
	return lots

func city_building(lot: Dictionary, memory: bool) -> void:
	var x: float = lot.base.x
	var base: float = lot.base.y
	var w: float = lot.width
	var h: float = lot.height
	var y := base - h
	var distant: bool = lot.distant
	var face := Color("25465a") if distant else Color("172f45")
	if not memory: face = Color("6c5b4d") if distant else Color("49473b")
	if h == 0:
		# Keep the plot empty except for its original footing and a few reinforcing rods.
		draw_rect(Rect2(x,base - 6,w,6),face)
		for stump in 4:
			var sx := x + 10 + stump * (w - 20) / 4
			draw_line(Vector2(sx,base),Vector2(sx + 2,base - 12 - stump % 2 * 9),face.darkened(0.12),2)
		return
	if memory:
		block(Rect2(x,y,w,h),Vector2(10,-8),face)
		draw_rect(Rect2(x + 6,y + 10,w - 12,5),face.lightened(0.18))
		for row in int((h - 34) / 22):
			for col in int((w - 14) / 13):
				var color := Color("467480") if distant else Color("57b6c4")
				if (row + col * 3) % 5 == 0: color = Color("6f6295")
				draw_rect(Rect2(x + 9 + col * 13,y + 26 + row * 22,5,8),Color(color,0.42 if distant else 0.68))
		# Use the source as facade detail *inside* one shared building footprint.
		var tex: Texture2D = CITY_FAR if distant else CITY
		var sample := Rect2(40,78,70,46) if distant else Rect2(76,78,80,108)
		draw_texture_rect_region(tex,Rect2(x + 8,base - minf(h - 30,156),w - 16,minf(h - 36,148)),sample,Color(0.7,0.9,1,0.32 if distant else 0.52))
		if lot.kind == 2:
			var center := Vector2(x + w / 2,y + 52)
			draw_line(center + Vector2(-19,0),center + Vector2(19,0),Color("4b829e"),4)
			draw_rect(Rect2(center - Vector2(22,11),Vector2(44,8)),Color("78dce8"))
			glow_line(Vector2(center.x,y - 20),Vector2(center.x,base - 8),Color("65dce8"),3)
			draw_line(Vector2(center.x,y - 49),Vector2(center.x,y - 20),Color("74a9bd"),2)
		else:
			draw_rect(Rect2(x + w * 0.25,y - 9,w * 0.45,9),face)
			if not distant: glow_line(Vector2(x + 4,y + h * 0.6),Vector2(x + w - 4,y + h * 0.6),Color("458493"))
	else:
		var crown := PackedVector2Array([Vector2(x,base),Vector2(x,y + 22),Vector2(x + w * 0.17,y + 3),Vector2(x + w * 0.32,y + 29),Vector2(x + w * 0.47,y + 17),Vector2(x + w * 0.63,y),Vector2(x + w * 0.79,y + 34),Vector2(x + w,y + 26),Vector2(x + w,base)])
		if h == lot.intact_height:
			block(Rect2(x,y,w,h),Vector2(10,-8),face)
		else:
			draw_colored_polygon(crown,face)
		quad(Vector2(x + w - 10,y + 33),Vector2(x + w,y + 26),Vector2(x + w,base),Vector2(x + w - 10,base),face.darkened(0.28))
		for deck in int((h - 42) / 38):
			var dy := y + 43 + deck * 38
			draw_rect(Rect2(x + 4,dy,w - 15,5),face.lightened(0.16))
			for hole in int((w - 13) / 21):
				draw_rect(Rect2(x + 7 + hole * 21,dy + 10,11,17),face.darkened(0.43))
		var tex: Texture2D = INDUSTRIAL_FAR if distant else INDUSTRIAL
		draw_texture_rect_region(tex,Rect2(x + 10,base - minf(h - 44,98),w - 24,minf(h - 48,90)),Rect2(60,70,60,60),Color(0.78,0.70,0.53,0.20))
		for rod in (0 if h == lot.intact_height else 3):
			var rx := x + 9 + rod * (w - 20) / 3
			draw_line(Vector2(rx,y + 32),Vector2(rx + 5,y - 14 + rod % 2 * 8),face.darkened(0.2),2)
		draw_polyline(PackedVector2Array([Vector2(x + w * 0.47,y + 26),Vector2(x + w * 0.38,y + 60),Vector2(x + w * 0.57,y + 85),Vector2(x + w * 0.44,base)]),face.darkened(0.5),3)

func exterior_openings() -> Array:
	# The exit shutter shares the hydraulic gate supply, not the medical reserve.
	return [Layout.OUTSIDE] if world.current_layer == 1 or world.pressure.gate_supplied() else []

func wall(bounds: Rect2, openings: Array, color: Color) -> void:
	for fragment in Layout.wall_fragments(bounds,openings): draw_rect(fragment,color)

func interior_backdrop(memory: bool) -> void:
	# The city is masked in WORLD coordinates. Moving the camera cannot expose it indoors.
	draw_set_transform(-position)
	wall(Layout.HULL,exterior_openings(),Color("10252d") if memory else Color("202421"))
	for recess in Layout.RECESSES:
		var r: Rect2 = recess.rect
		draw_rect(r,Color("162e38") if memory else Color("242a28"))
		# Recess contents sit deeper than the fixed opening, with bounded subtle parallax.
		var offset: float = clampf((world.camera.get_screen_center_position().x - r.get_center().x) * -0.035,-16,16)
		var base := r.end.y - 12
		draw_rect(Rect2(r.position.x,base,r.size.x,12),Color("203d46") if memory else Color("393b32"))
		# Perspective flooring and a second interior wall reveal the depth behind the glazing.
		var inner := Color("294751") if memory else Color("383e35")
		quad(Vector2(r.position.x,base - 28),Vector2(r.end.x,base - 28),Vector2(r.end.x,base + 10),Vector2(r.position.x,base + 10),inner.darkened(0.18))
		for i in range(1,int(r.size.x / 48)):
			var gx: float = r.position.x + i * 48
			draw_line(Vector2(gx + offset * 0.5,base - 28),Vector2(gx,base + 9),inner.lightened(0.09),1)
		for j in 3: draw_line(Vector2(r.position.x + 2,base - 20 + j * 12),Vector2(r.end.x - 2,base - 20 + j * 12),inner.lightened(0.06),1)
		draw_rect(Rect2(r.position.x + 11,r.position.y + 12,r.size.x - 22,5),inner)
		for gx in range(int(r.position.x + 18),int(r.end.x - 20),73):
			draw_line(Vector2(gx,r.position.y + 19),Vector2(gx,base - 29),inner.darkened(0.3),2)
		if recess.kind == &"staff" or recess.kind == &"lab":
			var sx := r.position.x + r.size.x * 0.44 + offset
			block(Rect2(sx,r.position.y + 30,86,65),Vector2(6,-4),inner)
			draw_rect(Rect2(sx + 6,r.position.y + 36,74,49),Color("112832") if memory else Color("242d28"))
			for row in 4:
				var y: float = r.position.y + 44 + row * 9
				draw_rect(Rect2(sx + 13,y,9,3),Color("66b5c0") if memory else Color("475045"))
				draw_rect(Rect2(sx + 27,y,18 + (row * 11) % 27,2),Color("477c8a") if memory else Color("333b33"))
			if memory:
				var scan: float = floorf(fposmod(world.elapsed * 8,40))
				draw_rect(Rect2(sx + 8,r.position.y + 39 + scan,69,2),Color(0.4,0.8,0.8,0.18))
			else:
				draw_polyline(PackedVector2Array([Vector2(sx + 50,r.position.y + 37),Vector2(sx + 35,r.position.y + 57),Vector2(sx + 44,r.position.y + 78)]),Color("576054"),1)
		var body := Color("294853") if memory else Color("43463b")
		var detail := Color("6ab7ba") if memory else Color("717365")
		var count := 2 if r.size.x < 350 else 4
		for i in count:
			var x: float = r.position.x + 34 + i * (r.size.x - 80) / count + offset
			var height := 42.0 if recess.kind == &"staff" else (66.0 if recess.kind == &"lab" else 117.0)
			block(Rect2(x,base - height,42,height),Vector2(8,-6),body)
			for bx in [x + 3,x + 36]:
				draw_rect(Rect2(bx,base - height + 3,2,2),detail.darkened(0.15))
				draw_rect(Rect2(bx,base - 5,4,5),body.darkened(0.4))
			draw_line(Vector2(x + 42,base - height + 10),Vector2(x + 46,base - height + 7),body.darkened(0.4),2)
			draw_line(Vector2(x + 6,base - 3),Vector2(x + 35,base - 3),body.lightened(0.16),2)
			if recess.kind == &"hydraulic":
				draw_line(Vector2(x + 10,base - height + 9),Vector2(x + 10,base - 10),detail,3)
				for belt in 3: draw_rect(Rect2(x,base - height + 20 + belt *  30,42,4),body.darkened(0.4))
			else:
				draw_rect(Rect2(x + 6,base - height + 9,30,22),Color("0f232a") if memory else Color("252a25"))
				for vent in 4: draw_rect(Rect2(x + 7,base -  40 + vent * 7,28,2),detail.darkened(0.35))
				if memory: draw_rect(Rect2(x + 11,base - height + 16,18,2),detail)
		if recess.kind == &"medical":
			draw_rect(Rect2(r.position.x + 50 + offset,base - 78,18,4),detail.darkened(0.1))
			draw_rect(Rect2(r.position.x + 57 + offset,base - 85,4,18),detail.darkened(0.1))
			draw_line(Vector2(r.position.x + 18,r.position.y + 26),Vector2(r.end.x - 18,r.position.y + 26),detail.darkened(0.4),5)
			for unit in 4:
				draw_rect(Rect2(r.position.x + 24 + unit * 48,r.position.y + 45,32,22),body)
				draw_rect(Rect2(r.position.x + 28 + unit * 48,r.position.y + 50,5,11),detail if memory else Color("655946"))
		if memory and recess.kind == &"staff":
			for at in world.scenery.routine_positions(world.elapsed): routine_worker(at)
	draw_set_transform(Vector2.ZERO)

func routine_worker(at: Vector2) -> void:
	# Ordinary staff working behind observation glass, not ghosts on the player route.
	draw_circle(at + Vector2(0,- 30),5,Color("899fa5"))
	draw_rect(Rect2(at + Vector2(-6,-25),Vector2(12,17)),Color("5a7e8a"))
	draw_line(at + Vector2(-3,-8),at,Color("283f50"),4)
	draw_line(at + Vector2(3,-8),at + Vector2(5,0),Color("283f50"),4)
	var reach: float = floorf(sin(world.elapsed * 0.6) * 2) * 2
	draw_line(at + Vector2(4,-22),at + Vector2(13,-20 + reach),Color("91a6a6"),3)

func plaque(text: String, at: Vector2, color: Color, size: int = 12) -> void:
	var text_size := ThemeDB.fallback_font.get_string_size(tr(text),HORIZONTAL_ALIGNMENT_LEFT,-1,size)
	draw_rect(Rect2(at - Vector2(6,size + 4),text_size + Vector2(12,9)),Color("182a2d"))
	draw_rect(Rect2(at - Vector2(6,size + 4),Vector2(2,text_size.y + 9)),color)
	draw_string(ThemeDB.fallback_font,at,tr(text),HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func architecture(memory: bool) -> void:
	# The structural shell is fixed to floors, fixtures and doorways; depth lives inside recesses.
	draw_set_transform(-position)
	var steel := Color("385660") if memory else Color("49483e")
	var wall_color := Color("293e45") if memory else Color("343a35")
	var light := Color("85d3d4") if memory else Color("b3a483")
	var apertures: Array = [Layout.OUTSIDE]
	for recess in Layout.RECESSES: apertures.append(recess.rect)
	wall(Layout.HULL,apertures,wall_color)
	for room in Layout.ROOMS:
		for row in 7:
			wall(Rect2(room.left,174 + row *  60,room.right - room.left, 60),apertures,wall_color.lightened(0.035 - row * 0.012))
		for x in range(int(room.left) + 25,int(room.right),190):
			wall(Rect2(x,182,2,410),apertures,wall_color.darkened(0.18))
		wall(Rect2(room.left,495,room.right - room.left,3),apertures,steel)
		wall(Rect2(room.left,576,room.right - room.left,34),apertures,wall_color.darkened(0.25))
		if room.left < 850: plaque(room.name,Vector2(room.left + 28,210),light,12)
	# An uninterrupted ceiling establishes enclosure, with a local collapse over the actual obstruction.
	draw_rect(Rect2(-70,80,5340,84),wall_color.darkened(0.5))
	for span in [Vector2(-70,810),Vector2(1130,4140)] if not memory else [Vector2(-70,5340)]:
		block(Rect2(span.x,152,span.y,22),Vector2(0,-9),steel)
	if not memory:
		draw_colored_polygon(PackedVector2Array([Vector2(878,152),Vector2(913,170),Vector2(940,238),Vector2(913,229)]),Color("797261"))
		draw_polyline(PackedVector2Array([Vector2(1088,151),Vector2(1058,191),Vector2(1068,240),Vector2(1030,278)]),Color("3a3028"),5)
		draw_polyline(PackedVector2Array([Vector2(989,92),Vector2(964,141),Vector2(1016,163),Vector2(996,214)]),Color("171e1c"),4)
		for rod in 4: draw_line(Vector2(910 + rod * 34,153),Vector2(923 + rod * 32,180 + rod * 11),Color("686353"),2)
	for x in [398,822,1230,2290,2786,3090,3765,4458,4870,5190]:
		block(Rect2(x,174,18,436),Vector2(7,-5),steel.darkened(0.12))
		draw_rect(Rect2(x + 3,185,3,410),steel.lightened(0.20))
	for recess in Layout.RECESSES:
		var r: Rect2 = recess.rect
		block(Rect2(r.position - Vector2(7,7),Vector2(r.size.x + 14,7)),Vector2(3,-3),steel)
		block(Rect2(r.position - Vector2(7,0),Vector2(7,r.size.y)),Vector2(3,-3),steel)
		draw_rect(Rect2(r.end.x,r.position.y,8,r.size.y),steel.darkened(0.45))
		block(Rect2(r.position.x - 7,r.end.y,r.size.x + 15,11),Vector2(5,-4),steel)
		# Quiet glass reflections still reveal the enclosed room beyond, never an exterior skyline.
		if memory or recess.kind == &"staff":
			draw_rect(r,Color(0.22,0.52,0.56,0.07 if memory else 0.025))
			for mullion in range(1,int(r.size.x / 170)):
				var x := r.position.x + mullion * 167
				draw_line(Vector2(x,r.position.y),Vector2(x,r.end.y),steel,4)
			quad(r.position + Vector2(20,4),r.position + Vector2(39,4),r.position + Vector2(95,r.size.y - 5),r.position + Vector2(76,r.size.y - 5),Color(0.6,0.8,0.8,0.045))
		if not memory:
			draw_polyline(PackedVector2Array([r.position + Vector2(37,2),r.position + Vector2(62, 30),r.position + Vector2(49,58)]),Color("697469"),1)
	structure_origins(memory)
	room_details(memory)
	# One independent medical reserve. Downstream facility lighting stays off until its cabinet is restored.
	medical_reserve(memory)
	for x in [680,1370,2020,2870,3280,3690,4530,5020]:
		var powered: bool = memory or (world.progress.local_power_restored and x >= 1260)
		draw_rect(Rect2(x,182,78,9),Color("182727"))
		draw_rect(Rect2(x + 5,184,66,3),light if powered else Color("6b6555"))
		if powered: quad(Vector2(x + 9,194),Vector2(x +  60,194),Vector2(x + 106,450),Vector2(x - 36,450),Color(light,0.025))
	# Sealed cable trays terminate at their wall-mounted cabinets, away from doors and hands.
	for span in [Vector2(1238,1050),Vector2(2330,712),Vector2(3108,1660)]:
		draw_rect(Rect2(span.x,225,span.y,13),steel.darkened(0.3))
		draw_line(Vector2(span.x,228),Vector2(span.x + span.y,228),steel.lightened(0.15),2)
		for x in range(int(span.x),int(span.x + span.y),112): draw_rect(Rect2(x,222,5,19),steel)
	if not memory:
		# Dampness belongs to pipework and damaged thresholds; the sealed ward has no vegetation.
		for i in 12:
			var x := 3140.0 + i * 47
			draw_rect(Rect2(x,511 + i % 4 * 16,16 + i % 3 * 13,70 - i % 4 * 11),Color(0.12,0.19,0.16,0.3))
		for x in [874,1105,1460,1690,2410,2618]:
			draw_polyline(PackedVector2Array([Vector2(x,184),Vector2(x + 14,236),Vector2(x - 8,264),Vector2(x + 16,307)]),Color("242b27"),2)
	service_well(memory)
	exit_window(memory,steel,light)
	draw_set_transform(Vector2.ZERO)

func medical_reserve(memory: bool) -> void:
	var body := Color("3e5e65") if memory else Color("555749")
	block(Rect2( 40,476,41,105),Vector2(7,-5),body)
	for cell in 4:
		draw_rect(Rect2(48,489 + cell * 20,24,12),Color("6ccece") if memory else Color("373b31"))
		if not memory and cell == 3: draw_rect(Rect2(48,549,4,12),Color("c98f55"))
	draw_polyline(PackedVector2Array([Vector2(62,580),Vector2(62,596),Vector2(195,596),Vector2(195,567),Vector2(246,567)]),body.lightened(0.14),4)
	plaque("RESERVE_NORMAL" if memory else "RESERVE_LOW",Vector2( 30,456),Color("89cece") if memory else Color("c6a074"),10)
	plaque("LOCAL_ISOLATION",Vector2( 40,235),Color("789798") if memory else Color("a7a18a"),10)
	# The short ward light belongs to the reserve rather than the restored maintenance circuit.
	draw_rect(Rect2(121,184,83,5),Color("91dada") if memory else Color("ae8a52"))
	quad(Vector2(135,193),Vector2(190,193),Vector2(240,580),Vector2(76,580),Color(0.68,0.65,0.42,0.028) if not memory else Color(0.35,0.75,0.8,0.025))

func service_well(memory: bool) -> void:
	var r: Rect2 = Layout.FLOOR_BAYS[1].rect
	var color := Color("748f93") if memory else Color("978568")
	plaque("INSPECTION_WELL",Vector2(r.position.x - 35,338),color,12)
	# A sealed floor hatch accesses pipes below; the corridor itself has no arbitrary open well.
	draw_rect(Rect2(r.position.x - 24,365,r.size.x + 48,185),Color("20373d") if memory else Color("2b332d"))
	for x in [r.position.x - 18,r.end.x + 8]:
		block(Rect2(x,372,10,179),Vector2(3,-3),color.darkened(0.45))
		for y in [382,540]: draw_rect(Rect2(x + 3,y,3,3),color)
	draw_rect(Rect2(r.position.x + 20,392,r.size.x - 40,68),Color("14272c") if memory else Color("222a24"))
	for pipe in 3:
		var y := 410 + pipe * 17
		draw_line(Vector2(r.position.x + 28,y),Vector2(r.end.x - 28,y),color.darkened(0.27),5)
		for x in [r.position.x + 45,r.end.x - 50]: draw_rect(Rect2(x,y - 5,6,10),color.darkened(0.05))
	plaque("WELL_OPEN" if memory else "FALLEN_PANEL",Vector2(r.position.x - 12,357),color,10)
	for x in [r.position.x - 3,r.end.x - 5]:
		draw_line(Vector2(x,556),Vector2(x,606),color.darkened(0.28),4)
		draw_rect(Rect2(x - 5,598,14,8),color)

func structure_origins(memory: bool) -> void:
	var steel := Color("50717a") if memory else Color("77715c")
	var trim := Color("9bcbcc") if memory else Color("bfae89")
	var r: Rect2 = Layout.CEILING_SOURCE
	# CL-04 has the same ribs, pale concrete edge and end cleats as the fallen plate below.
	if memory:
		block(r,Vector2(0,-6),steel)
		for x in range(int(r.position.x + 10),int(r.end.x),21):
			draw_rect(Rect2(x,r.position.y + 6,4,10),steel.darkened(0.4))
			draw_rect(Rect2(x,r.position.y + 6,3,3),trim)
	else:
		draw_rect(Rect2(r.position.x,146,r.size.x,36),Color("17231f"))
		for x in [r.position.x + 4,r.end.x - 5]:
			draw_rect(Rect2(x,144,7,24),steel)
			draw_polyline(PackedVector2Array([Vector2(x,164),Vector2(x + 8,187),Vector2(x - 1,195)]),trim.darkened(0.3),2)
	plaque("CL-04 / SOFFIT PANEL",Vector2(742,211),trim,10)
	# CL-05 is the adjacent structural beam, the same length and thickness as the fallen piece.
	var beam: Rect2 = Layout.BEAM_SOURCE
	if memory:
		block(beam,Vector2(0,-6),Color("647f83"))
		draw_rect(Rect2(beam.position + Vector2(0,57),Vector2(beam.size.x,8)),trim)
		for x in range(int(beam.position.x + 15),int(beam.end.x),41):
			draw_rect(Rect2(x,beam.position.y + 16,4,29),steel.darkened(0.25))
	else:
		for x in [beam.position.x,beam.end.x - 8]:
			draw_rect(Rect2(x,154,8,35),steel)
			for y in [164,177]: draw_line(Vector2(x + 4,y),Vector2(x + 17,y + 7),trim.darkened(0.3),2)
	# The west ramp pivots down about the same lower fixing; broken upper bolts remain at W1.
	for x in [3720,3960]:
		var y := 610.0 if x == 3720 else 430.0
		draw_rect(Rect2(x - 6,y - 4,18,15),steel)
		for bx in [x - 3,x + 6]: draw_rect(Rect2(bx,y,3,3),trim)
	if memory:
		for x in [3800,3880]:
			var y: float = 610 - (x - 3720) * 0.75 + 15
			draw_line(Vector2(x,y),Vector2(x,608),steel.darkened(0.25),5)
			draw_line(Vector2(x - 28,608),Vector2(x,y + 5),steel.darkened(0.25),3)
	else:
		for x in [3800,3880]:
			draw_polyline(PackedVector2Array([Vector2(x,608),Vector2(x + 8,596),Vector2(x - 4,590)]),steel,5)
		draw_polyline(PackedVector2Array([Vector2(3958,445),Vector2(3938,452),Vector2(3923,476)]),steel,5)
	plaque("R-02 / WEST ACCESS",Vector2(3780,349),trim,10)
	# East stair sockets remain in place after the tread flight falls.
	if not memory:
		for step: Rect2 in Layout.EAST_STEPS:
			var x := step.position.x + 8
			draw_rect(Rect2(x,step.position.y + 6,22,9),steel.darkened(0.3))
			draw_line(Vector2(x + 5,step.position.y + 10),Vector2(x + 14,step.position.y + 21),steel,3)
	plaque("S-03 / SERVICE FLIGHT",Vector2(4530,318),trim,10)

func exit_window(memory: bool, steel: Color, light: Color) -> void:
	var r: Rect2 = Layout.OUTSIDE
	block(Rect2(r.position - Vector2(9,9),Vector2(r.size.x + 18,9)),Vector2(0,-6),steel)
	block(Rect2(r.position - Vector2(9,0),Vector2(9,r.size.y)),Vector2(3,-3),steel)
	draw_rect(Rect2(r.end.x,r.position.y,8,r.size.y),steel.darkened(0.4))
	block(Rect2(r.position.x - 9,r.end.y,r.size.x + 18,12),Vector2(4,-4),steel)
	if not memory and not world.pressure.gate_supplied():
		draw_rect(r,steel.darkened(0.25))
		for y in range(int(r.position.y) + 8,int(r.end.y),17):
			draw_line(Vector2(r.position.x + 2,y),Vector2(r.end.x - 2,y),steel.lightened(0.08),3)
		plaque("SHUTTER_SUPPLY",r.position + Vector2(13,96),light,10)
	else:
		draw_rect(r,Color(0.5,0.65,0.67,0.05))
		draw_line(Vector2(r.position.x + 148,r.position.y),Vector2(r.position.x + 148,r.end.y),steel,5)
		if not memory:
			# Old grime stays on the inside sill: this route has not recently been scavenged.
			for i in 10: draw_rect(Rect2(r.position.x + 8 + i * 18,r.end.y - 3,7,2),Color("958b71"))
	plaque("OUTER_WINDOW",Vector2(4990,153),light,11)

func foreground_alpha(at: Vector2) -> float:
	# Compare in this parallax plane, not in unshifted world coordinates.
	var player_at := to_local(world.player.global_position)
	var alpha := lerpf(0.18,0.96,smoothstep(45,160,absf(at.x - player_at.x)))
	# Keep the whole label/handle area around every usable mechanism readable.
	for item in world.interactables:
		var item_at := to_local(item.global_position)
		if absf(item_at.x - at.x) < 150: alpha = minf(alpha,0.20)
	# Sector and obstruction signs are information, even when no nearby E target is present.
	var world_x := to_global(at).x
	for sign in [Vector2(1250,1580),Vector2(2560,2840),Vector2(848,1250)]:
		if world_x >= sign.x - 25 and world_x <= sign.y: alpha = minf(alpha,0.16)
	return alpha

func supported(x: float, width: float, base_y: float = 660) -> bool:
	# A parallax prop's current world projection must sit over real solid floor.
	var left := to_global(Vector2(x,base_y))
	var right := left + Vector2(width,0)
	for body in world.bodies:
		if not is_instance_valid(body) or body.is_queued_for_deletion(): continue
		if body.has_meta("pressure_mover") or body.has_meta("gate") or body.has_meta("ramp") or body.has_meta("carrier"): continue
		if int(body.get_meta("layer")) & (1 << world.current_layer) == 0: continue
		var rect := Rect2(body.position,body.get_meta("size"))
		# These near props sit 50 px in front of the floor edge, not on a platform's side wall.
		if absf(rect.position.y - (left.y - 50)) <= 12 and rect.has_point(left) and rect.has_point(right): return true
	return false

func foreground(memory: bool) -> void:
	for x: float in [-50,806,1250,2860,3110,4460,5210]:
		if to_global(Vector2(x,0)).x >= 3095: continue
		if not in_view(x - 18,100): continue
		var alpha := foreground_alpha(Vector2(x,590))
		var front := Color("192e35") if memory else Color("242c28")
		front.a = alpha
		block(Rect2(x,142,22,568),Vector2(13,-10),front)
		draw_rect(Rect2(x + 4,167,4,477),Color(0.025,0.05,0.055,alpha))
		quad(Vector2(x + 22,149),Vector2(x + 83,149),Vector2(x + 22,213),Vector2(x + 22,183),front)
		if supported(x - 10,60): block(Rect2(x - 10,668,45, 40),Vector2(12,-9),front)
		for bolt in [186,385,651]: draw_rect(Rect2(x + 15,bolt,3,3),Color(0.4,0.48,0.45,alpha * 0.55))
		if memory:
			draw_line(Vector2(x + 19,193),Vector2(x + 19,295),Color(0.3,0.65,0.7,alpha * 0.6),2)
		elif to_global(Vector2(x,0)).x > 800:
			draw_polyline(PackedVector2Array([Vector2(x +  30,151),Vector2(x + 46,198),Vector2(x +  30,238)]),Color(0.08,0.10,0.08,alpha),3)
	# Low objects sit on the near face of the floor. Unlike tall columns they do not hide prompts.
	var sites := [Vector3(85,660,0),Vector3(324,660,1),Vector3(650,660,2),Vector3(805,660,3),
		Vector3(1100,660,0),Vector3(1280,660,2),Vector3(1820,660,3),Vector3(2150,660,1),
		Vector3(2355,660,2),Vector3(2820,660,0),Vector3(3070,660,3),Vector3(3370,660,1),
		Vector3(3665,660,2),Vector3(4610,480,0),Vector3(4830,480,3),Vector3(5130,480,2),Vector3(5430,480,1)]
	for site in sites:
		# The dedicated freight lane occupies this near-side strip in both eras.
		if site.x >= 1080 and site.x <= 3036: continue
		var width := 132.0 if int(site.z) != 3 else 180.0
		if not in_view(site.x,width) or not supported(site.x,width,site.y): continue
		var at := Vector2(site.x,site.y)
		var player_at := to_local(world.player.global_position)
		var alpha := 0.94
		if absf(player_at.x - at.x - width / 2) < width / 2 + 18 and player_at.y + 24 > at.y - 45:
			alpha = 0.55
		# The upper bank has route signage just below its edge; use its deeper near face.
		if site.y < 600: at.y += 34
		foreground_prop(at,int(site.z),memory,alpha)

func foreground_prop(at: Vector2, kind: int, memory: bool, alpha: float) -> void:
	draw_set_transform(at)
	var metal := Color("315060") if memory else Color("5d5948")
	var edge := Color("6e9fa9") if memory else Color("b6a384")
	var shadow := Color("13292f") if memory else Color("302f27")
	metal.a = alpha
	edge.a = alpha
	shadow.a = alpha
	# A contact shadow binds every silhouette to the near floor, then a top face exposes its thickness.
	draw_rect(Rect2(-8,18,154 if kind != 3 else 193,9),Color(0.035,0.055,0.05,alpha * 0.7))
	if memory:
		match kind:
			0, 2:
				block(Rect2(3,-15,116,35),Vector2(12,-9),metal)
				draw_rect(Rect2(11,-9,98,21),shadow)
				for rib in 8: draw_rect(Rect2(16 + rib * 11,-6,4,15),metal.lightened(0.12))
				for x in [10,103]: draw_rect(Rect2(x,14,4,3),edge)
				draw_line(Vector2(14,-16),Vector2(107,-16),edge,2)
			1:
				for i in 3:
					block(Rect2(i * 29,-8 - i * 5,27,26 + i * 5),Vector2(9,-6),metal)
					draw_rect(Rect2(i * 29 + 4,-3 - i * 5,18,3),edge)
					draw_rect(Rect2(i * 29 + 8,8,9,4),shadow)
			3:
				block(Rect2(0,-1,174,18),Vector2(10,-8),metal)
				for x in [8,155]:
					draw_rect(Rect2(x,-31,6,32),metal)
					draw_rect(Rect2(x + 2,-29,2,27),edge)
				draw_rect(Rect2(7,-31,158,5),metal)
				draw_line(Vector2(8,-31),Vector2(164,-31),edge,2)
	else:
		match kind:
			0:
				# Broken concrete slab, pale aggregate, and exposed bent reinforcement.
				var slab := PackedVector2Array([Vector2(0,17),Vector2(15,-13),Vector2(56,-30),Vector2(92,-17),Vector2(122,8),Vector2(114,23)])
				draw_colored_polygon(slab,metal)
				quad(Vector2(15,-13),Vector2(56,-30),Vector2(92,-17),Vector2(47,-4),edge.darkened(0.14))
				quad(Vector2(47,-4),Vector2(92,-17),Vector2(122,8),Vector2(111,16),metal.darkened(0.24))
				draw_polyline(PackedVector2Array([Vector2(24,-7),Vector2(49,4),Vector2(47,17)]),shadow,3)
				for i in 3:
					draw_polyline(PackedVector2Array([Vector2(48 + i * 13,-20),Vector2(41 + i * 16,-37),Vector2(49 + i * 17,-43)]),edge.darkened(0.37),2)
				for i in 11: draw_rect(Rect2(18 + i * 8,3 + (i * 7) % 13,3 + i % 3,2),edge.darkened(0.24))
			1:
				# Dropped casing, buckled service pipe and cable spool.
				quad(Vector2(0,10),Vector2(34,-14),Vector2(74,-4),Vector2(49,23),metal)
				draw_line(Vector2(0,10),Vector2(34,-14),edge,3)
				for i in 5: draw_line(Vector2(14 + i * 7,5 - i * 3),Vector2(27 + i * 7,9 - i * 3),shadow,2)
				draw_arc(Vector2(92,6),15,0,TAU,16,shadow,7)
				draw_arc(Vector2(92,6),15,0.5,4.8,12,edge.darkened(0.25),3)
				draw_polyline(PackedVector2Array([Vector2(103,13),Vector2(121,19),Vector2(132,9),Vector2(125,2)]),shadow,3)
			2:
				# An air duct with a torn rectangular mouth and peeled sheet metal.
				quad(Vector2(0,6),Vector2(68,-27),Vector2(120,-16),Vector2(52,18),metal)
				quad(Vector2(52,18),Vector2(120,-16),Vector2(128,1),Vector2(58,31),metal.darkened(0.3))
				quad(Vector2(4,9),Vector2(48,19),Vector2(56,29),Vector2(5,20),shadow)
				draw_polyline(PackedVector2Array([Vector2(0,6),Vector2(68,-27),Vector2(120,-16)]),edge,3)
				for i in 4: draw_line(Vector2(18 + i * 17,-2 - i * 8),Vector2(63 + i * 15,7 - i * 8),edge.darkened(0.32),2)
				quad(Vector2(110,-19),Vector2(123,-35),Vector2(135,-23),Vector2(120,-16),edge.darkened(0.2))
			3:
				# Fallen balustrade: the same end brackets survive beside a twisted I-beam.
				quad(Vector2(0,5),Vector2(168,-20),Vector2(179,-5),Vector2(10,21),metal)
				quad(Vector2(0,5),Vector2(168,-20),Vector2(174,-15),Vector2(6,10),edge)
				quad(Vector2(13,15),Vector2(173,-9),Vector2(179,-5),Vector2(10,21),shadow)
				for i in 6: draw_rect(Rect2(18 + i * 26,6 - i * 4,4,4),edge.darkened(0.16))
				draw_polyline(PackedVector2Array([Vector2(27,8),Vector2(19,-22),Vector2(4,-27)]),metal.lightened(0.2),5)
				draw_polyline(PackedVector2Array([Vector2(140,-10),Vector2(132,-38),Vector2(112,-40)]),metal.lightened(0.2),5)
		for chip in 6:
			var x := -6 + chip * 25
			var y := 29 + chip % 3 * 5
			draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x + 5,y - 6),Vector2(x + 11,y - 3),Vector2(x + 8,y + 3)]),edge.darkened(0.32 + chip % 2 * 0.12))
	draw_set_transform(Vector2.ZERO)

func room_details(memory: bool) -> void:
	var frame := Color("486673") if memory else Color("686859")
	var trim := Color("77929c") if memory else Color("a09175")
	var dark := Color("1a2d33") if memory else Color("272d27")
	# Short trusses and louvered bulkheads produce a readable ceiling thickness.
	for x in range(85,5180,286):
		if x > 800 and x < 1110: continue
		draw_rect(Rect2(x,112,139,27),dark)
		for i in 4:
			draw_line(Vector2(x + i * 34,137),Vector2(x + 30 + i * 34,115),frame,3)
			draw_rect(Rect2(x + i * 34,115,3,3),trim)
		draw_line(Vector2(x,141),Vector2(x + 144,141),frame.darkened(0.3),3)
	# Each equipment alcove has liners, hinge hardware, mounting feet and cable drops.
	for recess in Layout.RECESSES:
		var r: Rect2 = recess.rect
		for x in [r.position.x - 5,r.end.x + 2]:
			for y in [r.position.y + 9,r.end.y - 8]:
				draw_rect(Rect2(x,y,4,4),trim)
		for i in range(1,int(r.size.x / 50)):
			draw_rect(Rect2(r.position.x + i * 50,r.end.y + 4,15,3),frame.darkened(0.3))
		var cx := r.position.x + 14
		draw_polyline(PackedVector2Array([Vector2(cx,r.end.y + 15),Vector2(cx,r.end.y + 30),Vector2(cx + 42,r.end.y + 30),Vector2(cx + 42,490)]),dark,4)
		for y in range(int(r.end.y + 25),490,23): draw_rect(Rect2(cx + 38,y,8,3),frame)
		if not memory:
			# Chipped lining reveals masonry only around damaged apertures.
			for i in 7:
				var x: float = r.position.x + 12 + i * (r.size.x - 28) / 7
				var y: float = r.end.y + 11
				draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x + 26,y),Vector2(x + 22,y + 8),Vector2(x + 15,y + 6),Vector2(x + 12,y + 14 + i % 2 * 6),Vector2(x + 4,y + 10)]),frame.darkened(0.22))
	# Main electrical branch: a plugged junction box and shielded harness, not loose lines.
	for x in [1140,1955,2720,3500,4630]:
		block(Rect2(x,270,52,66),Vector2(5,-4),frame.darkened(0.25))
		draw_rect(Rect2(x + 7,279,37,45),dark)
		for slot in 5: draw_rect(Rect2(x + 11,284 + slot * 7,29,2),frame)
		for y in [276,328]: draw_rect(Rect2(x + 3,y,3,3),trim)
		draw_line(Vector2(x + 25,237),Vector2(x + 25,268),frame,6)
		var live: bool = memory or (world.progress.local_power_restored and x > 1260)
		draw_rect(Rect2(x + 39,274,4,3),Color("83e1db") if live else Color("735a3e"))
		if not memory:
			var sway: float = floorf(sin(world.elapsed * 0.65 + x) * 2)
			draw_polyline(PackedVector2Array([Vector2(x + 16,336),Vector2(x + 12,367),Vector2(x + 19 + sway,391)]),dark,3)
	# Fans sit in their own maintenance grilles. Only powered facilities turn.
	for x in [1172,2900,3730,4568]:
		var center := Vector2(x,383)
		draw_rect(Rect2(center - Vector2(33,33),Vector2(66,66)),dark)
		draw_rect(Rect2(center - Vector2(29,29),Vector2(58,58)),frame.darkened(0.35))
		var live: bool = memory or (world.progress.local_power_restored and x >= 1260)
		var angle: float = world.elapsed * (2.8 if memory else 1.1) if live else 0.7
		for blade in 4:
			var direction := Vector2.from_angle(angle + blade * PI / 2)
			var side := direction.orthogonal()
			draw_colored_polygon(PackedVector2Array([center,center + direction * 23 - side * 9,center + direction * 27 + side * 3,center + side * 8]),trim.darkened(0.25))
		draw_circle(center,6,dark)
		for line in 5: draw_line(center + Vector2(-29,-24 + line * 12),center + Vector2(29,-24 + line * 12),Color(dark,0.5),2)
		for offset in [Vector2(-29,-29),Vector2(26,-29),Vector2(-29,26),Vector2(26,26)]: draw_rect(Rect2(center + offset,Vector2(3,3)),trim)
	# Floor skirting and chips belong to each room; clusters grow denser toward the collapse.
	for x in range(105,3060,135):
		if x > 890 and x < 1090: continue
		draw_rect(Rect2(x,553,56,17),dark)
		for slot in 5: draw_rect(Rect2(x + 6 + slot * 9,557,4,9),frame.darkened(0.3))
		if not memory and x > 650:
			for i in 4:
				draw_rect(Rect2(x + i * 14,591 + i % 2 * 8,5 + i * 2,2 + i % 3),trim.darkened(0.4))
	if not memory:
		# Leak animation ends at the actual pump-room floor.
		for i in 3:
			var y: float = 482 + fposmod(world.elapsed * 94 + i * 43,125)
			draw_rect(Rect2(3338 + i * 23,y,2,4),Color(0.43,0.6,0.54,0.42))
		for x in [887,1085,1450,1708,2420,2600]:
			quad(Vector2(x,182),Vector2(x + 16,207),Vector2(x + 12,230),Vector2(x - 3,208),frame.darkened(0.03))
			draw_polyline(PackedVector2Array([Vector2(x + 9,238),Vector2(x + 24,260),Vector2(x + 12,282),Vector2(x + 32,312)]),dark,2)
