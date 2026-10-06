extends Node2D
const Layout = preload("res://opening/facility_layout.gd")
var world: Node2D
var font := ThemeDB.fallback_font

func word(text: String, at: Vector2, size: int, color: Color) -> void:
	draw_string(font,at,tr(text),HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw() -> void:
	var memory: bool = world.current_layer == 1
	var accent := Color("80e9ee") if memory else Color("e0b47a")
	var time: float = world.elapsed
	structural_bays(memory)
	electrical_landing(memory)
	for body in world.bodies:
		if not is_instance_valid(body) or body.is_queued_for_deletion() or body.has_meta("gate") or body.has_meta("pressure_mover") or body.has_meta("carrier"):
			continue
		if int(body.get_meta("layer")) & (1 << world.current_layer) == 0:
			continue
		var rect := Rect2(body.position,body.get_meta("size"))
		if body.has_meta("floor_cover"):
			continue
		if body.get_meta("structure_id",&"") == &"E-01":
			continue
		if body.has_meta("slab"):
			slab(body.position,body.get_meta("slab"),memory,body.get_meta("structure_id"))
		elif body.has_meta("ramp"):
			ramp(rect,body.get_meta("ramp"),memory)
		else:
			solid(rect,memory)
	word("SECTOR_02",Vector2(1290,210),16,Color(accent,0.8))
	word("SECTOR_03",Vector2(2580,210),16,Color(accent,0.8))
	word("MEMORY_SIGN" if memory else "COLLAPSE_SIGN",Vector2(865,311),13,accent)
	if not memory:
		for i in  20:
			var x := 720 + i * 142.0 + sin(time * 0.2 + i) * 5
			var y := 295 + i * 67 % 250
			draw_rect(Rect2(x,y,1,1),Color(0.6,0.59,0.48,0.24))
		# A small leak darkens the pump-room floor, without vegetation across sealed rooms.
		draw_rect(Rect2(3327,608,87,2),Color("45534a"))

func routine_positions(time: float) -> Array[Vector2]:
	return [Vector2(1458 + sin(time * 0.22) * 7,454),Vector2(1600 + sin(time * 0.19 + 1.0) * 7,454)]

func solid(rect: Rect2, memory: bool) -> void:
	var face := Color("28414f") if memory else Color("605345")
	var top := Color("789aa4") if memory else Color("a59374")
	draw_rect(rect,face)
	# Bevels are kept inside the collider footprint: its top is the exact landing edge.
	draw_rect(Rect2(rect.position,Vector2(rect.size.x,minf(6,rect.size.y))),top)
	if rect.size.y < 12: return
	draw_rect(Rect2(rect.position + Vector2(0,6),Vector2(rect.size.x,4)),face.darkened(0.48))
	draw_rect(Rect2(rect.end - Vector2(minf(10,rect.size.x),rect.size.y - 10),Vector2(minf(10,rect.size.x),rect.size.y - 10)),face.darkened(0.35))
	if rect.size.y < 24: return
	for tile in int(rect.size.x / 68):
		var x := rect.position.x + tile * 68
		draw_line(Vector2(x,rect.position.y + 13),Vector2(x,rect.end.y),face.darkened(0.4),2)
		draw_rect(Rect2(x + 7,rect.position.y + 16,4,3),top.darkened(0.15))
		if memory:
			draw_rect(Rect2(x + 12,rect.position.y + 29,44,2),Color("385c6a"))
		else:
			for chip in (1 if x < 820 else 4):
				var y := rect.position.y + 19 + (tile * 29 + chip * 19) % maxi(1,int(rect.size.y - 21))
				draw_rect(Rect2(x + 15 + chip * 11,y,4 + chip * 3,3),Color("796344") if chip % 2 else Color("403e33"))
			if rect.size.y > 80 and x >= 820:
				draw_polyline(PackedVector2Array([Vector2(x + 26,rect.position.y + 9),Vector2(x + 31,rect.position.y + 31),Vector2(x + 22,rect.position.y + 40)]),Color("342f2b"),2)

func ramp(rect: Rect2, points: PackedVector2Array, memory: bool) -> void:
	# R-01 is original construction, not an unrelated heap added to the second timeline.
	draw_set_transform(rect.position)
	var face := Color("365466") if memory else Color("615e4f")
	var edge := Color("92c6cc") if memory else Color("aa997b")
	draw_colored_polygon(points,face)
	draw_line(points[0] + Vector2(2,1),points[1] + Vector2(0,2),edge,4)
	draw_line(points[1] + Vector2(0,2),points[2] + Vector2(0,2),edge,4)
	for i in range(1,8):
		var at := points[0].lerp(points[1],float(i) / 8)
		draw_line(at + Vector2(0,6),at + Vector2(9,6),face.darkened(0.45),2)
		if not memory: draw_line(at + Vector2(3,10),at + Vector2(13,16),face.darkened(0.3),2)
	draw_set_transform(Vector2.ZERO)
	word("R-01 / LOADING APPROACH",rect.position + Vector2(5,-14),10,edge)

func slab(at: Vector2, points: PackedVector2Array, memory: bool, identity: StringName) -> void:
	# A thick plate, with a broken underside and separate supports: never a filled triangle.
	draw_set_transform(at)
	var steel: bool = identity in [&"TR-02",&"H-01",&"R-02"]
	var face := Color("486975") if memory else Color("757565" if steel else "827c67")
	var edge := Color("a2d2d3") if memory else Color("c0b294")
	draw_colored_polygon(points,face.darkened(0.15))
	var a := points[0]
	var b := points[1]
	var direction := (b - a).normalized()
	var inside := Vector2(-direction.y,direction.x)
	draw_colored_polygon(PackedVector2Array([a,b,b + inside * 6,a + inside * 6]),edge)
	for i in range(1,int(a.distance_to(b) / 21)):
		var p := a + direction * i * 21
		draw_line(p + inside * 6,p + inside * 13,face.darkened(0.5),3)
		if steel:
			draw_rect(Rect2(p + inside * 8,Vector2(3,3)),edge.darkened(0.2))
		else:
			draw_line(p + inside * 8,p + direction * 10 + inside * 12,face.lightened(0.25),2)
	if identity == &"CL-05":
		# The 230 px overhead beam has rotated down; the lower end is buried at the floor.
		var normal := inside
		draw_colored_polygon(PackedVector2Array([a + normal * 12,b + normal * 12,points[2] - normal * 8,points[3] - normal * 7]),face)
		draw_polyline(PackedVector2Array([a + normal * 37,a + direction * 76 + normal * 43,a + direction * 128 + normal * 26,b + normal * 36]),face.darkened(0.55),3)
		for i in 12:
			var chip := a + direction * (18 + i * 16) + normal * (15 + i * 13 % 37)
			draw_line(chip,chip + normal * (4 + i % 3),edge.darkened(0.15),2)
		draw_line(b,points[2],edge,4)
		draw_set_transform(Vector2.ZERO)
		return
	if not memory:
		for i in 3:
			var p := b - direction * (8 + i * 14) + inside * 14
			draw_polyline(PackedVector2Array([p,p + Vector2(-4,10),p + Vector2(8,16)]),Color("554b3e"),2)
		if identity != &"H-01":
			var ground := 430.0 if identity == &"S-03" else 610.0
			var support_x := b.x - 22
			var support_top := b.y + 18
			var bottom := ground - at.y
			if bottom > support_top:
				draw_colored_polygon(PackedVector2Array([Vector2(support_x - 12,bottom),Vector2(support_x,support_top),Vector2(support_x + 19,support_top + 6),Vector2(support_x + 28,bottom)]),Color("535348"))
				for j in 3: draw_line(Vector2(support_x - 2,support_top + 9 + j * 8),Vector2(support_x + 19,support_top + 12 + j * 8),Color("95907a"),2)
	draw_set_transform(Vector2.ZERO)

func structural_bays(memory: bool) -> void:
	for bay in Layout.FLOOR_BAYS:
		var r: Rect2 = bay.rect
		var color := Color("719aa5") if memory else Color("a79372")
		draw_rect(r,Color("10272e") if memory else Color("182721"))
		# The same shaft wall and pipe run remain visible below the cover in both eras.
		for x in [r.position.x + 12,r.end.x - 17]:
			draw_rect(Rect2(x,632,5,88),Color("33515a") if memory else Color("465144"))
			for y in [645,687]: draw_rect(Rect2(x - 3,y,11,4),color.darkened(0.3))
		draw_line(Vector2(r.position.x,683),Vector2(r.end.x,683),color.darkened(0.5),6)
		for x in [r.position.x - 12,r.end.x]:
			draw_rect(Rect2(x,610,12,110),Color("38545e") if memory else Color("676353"))
			draw_rect(Rect2(x,610,12,5),color)
		if memory:
			draw_rect(Rect2(r.position,Vector2(r.size.x,18)),Color("365465"))
			draw_rect(Rect2(r.position,Vector2(r.size.x,4)),color)
			for x in range(int(r.position.x + 10),int(r.end.x - 3),24):
				draw_rect(Rect2(x,617,3,3),color)
				draw_line(Vector2(x + 7,615),Vector2(x + 12,623),Color("1c3442"),2)
			if bay.kind == &"service_hatch":
				draw_line(Vector2(r.get_center().x,610),Vector2(r.get_center().x,627),Color("152a34"),3)
		else:
			for side in [-1,1]:
				var x: float = r.position.x if side == 1 else r.end.x
				for rod in 3:
					draw_polyline(PackedVector2Array([Vector2(x,617 + rod * 7),Vector2(x + side * (20 + rod * 7),622 + rod * 8),Vector2(x + side * (30 + rod * 7),635 + rod * 8)]),color.darkened(0.22),2)
		if bay.kind == &"service_hatch" and not memory:
			# Both halves retain the hinge positions of the same H-01 cover.
			draw_colored_polygon(PackedVector2Array([Vector2(r.end.x,611),Vector2(r.end.x - 16,693),Vector2(r.end.x - 29,691),Vector2(r.end.x - 13,611)]),Color("646656"))
		for x in [r.position.x - 28,r.end.x + 12]:
			for stripe in 2: draw_line(Vector2(x + stripe * 8,600),Vector2(x + stripe * 8 + 5,606),color,2)
		var status := " / COVER SECURED" if memory else " / COVER COLLAPSED"
		if bay.kind == &"floor_span": status = " / TRANSFER DECK" if memory else " / DECK COLLAPSED"
		word(String(bay.id) + status,Vector2(r.position.x + 8,587),11,color)

func electrical_landing(memory: bool) -> void:
	var r: Rect2 = Layout.ELECTRICAL_LANDING
	var face := Color("355463") if memory else Color("625e4c")
	var edge := Color("9ccbd0") if memory else Color("b9a17b")
	# Wall-mounted steel brackets support the same surviving electrical platform in both eras.
	for x in [r.position.x + 16,r.end.x - 24]:
		draw_rect(Rect2(x,r.position.y + 18,8,87),face.darkened(0.3))
		draw_line(Vector2(x + 4,r.position.y + 94),Vector2(x + 42,r.position.y + 18),face,7)
		for y in [r.position.y + 28,r.position.y + 89]:
			draw_rect(Rect2(x - 4,y,16,8),face)
			draw_rect(Rect2(x + 2,y + 2,3,3),edge.darkened(0.25))
	solid(r,memory)
	for x in range(int(r.position.x + 6),int(r.end.x - 4),16):
		draw_line(Vector2(x,r.position.y + 9),Vector2(x + 6,r.position.y + 15),edge,2)
	# A rear guardrail leaves the approach and the drop back to the corridor unobstructed.
	for x in [r.position.x + 8,r.end.x - 8]:
		draw_line(Vector2(x,r.position.y - 35),Vector2(x,r.position.y),face,4)
	draw_line(Vector2(r.position.x + 8,r.position.y - 35),Vector2(r.end.x - 8,r.position.y - 35),face,3)
	word("E-01 / ELECTRICAL SERVICE",r.position + Vector2(-2,43),10,edge)
	word("BOARD / SPACE >" if memory else "SHUTTLE OUT OF SERVICE",Vector2(1100,511),10,edge)
