extends Node2D
const Structure = preload("res://opening/structural_art.gd")
const Layout = preload("res://opening/facility_layout.gd")
const MedicalWing = preload("res://opening/medical_wing_art.gd")
const MATERIALS = preload("res://assets/environment/facility-v7/materials-v027.png")
var world: Node2D
var font := ThemeDB.fallback_font

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func word(text: String, at: Vector2, size: int, color: Color) -> void:
	draw_string(font,at,tr(text),HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw() -> void:
	var memory: bool = world.current_layer == 1
	var accent := Color("80e9ee") if memory else Color("e0b47a")
	var time: float = world.elapsed
	structural_bays(memory)
	electrical_landing(memory)
	for body in world.bodies:
		if not is_instance_valid(body) or body.is_queued_for_deletion() or body.has_meta("gate") or body.has_meta("pressure_mover") or body.has_meta("carrier") or body.has_meta("service_stair"):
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



	if not memory:
		for i in  20:
			var x := 720 + i * 142.0 + sin(time * 0.2 + i) * 5
			var y := 295 + i * 67 % 250
			draw_rect(Rect2(x,y,1,1),Color(0.6,0.59,0.48,0.24))
		# A small leak darkens the pump-room floor, without vegetation across sealed rooms.
		draw_rect(Rect2(3327,608,87,2),Color("45534a"))

func routine_positions(time: float) -> Array[Vector2]:
	return [Vector2(1458 + sin(time * 0.22) * 7,454),Vector2(1600 + sin(time * 0.19 + 1.0) * 7,454)]

func surface(rect: Rect2, memory: bool, tint: Color) -> void:
	var swatch := Rect2(2,2,764,506)
	var camera_x: float = world.camera.get_screen_center_position().x
	var half_width: float = 680/world.camera.zoom.x
	var visible := rect.intersection(Rect2(camera_x-half_width,-400,half_width*2,1600))
	if not visible.has_area(): return
	var tile_size := Vector2(380,252)
	for row in range(floori(visible.position.y/tile_size.y),ceili(visible.end.y/tile_size.y)):
		for col in range(floori(visible.position.x/tile_size.x),ceili(visible.end.x/tile_size.x)):
			var tile := Rect2(Vector2(col,row)*tile_size,tile_size)
			var part := visible.intersection(tile)
			if not part.has_area(): continue
			var source := Rect2(swatch.position+(part.position-tile.position)/tile_size*swatch.size,part.size/tile_size*swatch.size)
			draw_texture_rect_region(MATERIALS,part,source,tint)
			if not memory:
				source.position.x += 768
				draw_texture_rect_region(MATERIALS,part,source,Color(tint,0.22))
	draw_rect(visible,Color(tint,0.50 if memory else 0.4))

func floor_fascia(rect: Rect2, memory: bool, _clinical: bool) -> void:
	if rect.size.y<25: return
	var face := Rect2(rect.position+Vector2(0,10),rect.size-Vector2(0,10))
	Structure.cladding(self,face,memory,true)
	draw_line(face.position,Vector2(face.end.x,face.position.y),Color("171f24"),3,true)

func solid(rect: Rect2, memory: bool) -> void:
	if rect.position.y>=610 and rect.position.x<850 and rect.end.x>850:
		solid(Rect2(rect.position,Vector2(850-rect.position.x,rect.size.y)),memory)
		solid(Rect2(850,rect.position.y,rect.end.x-850,rect.size.y),memory)
		return
	if rect.position.x>=Layout.START_X and rect.end.x<=Layout.WING_END and rect.position.y==610:
		MedicalWing.floor_art(self,rect,memory)
		floor_fascia(rect,memory,rect.position.x< -500)
		return
	if rect.size.y<=24 and rect.size.x>30:
		Structure.deck(self,rect,memory)
		return
	Structure.cladding(self,rect,memory,rect.position.y>=385 or rect.size.x<=100)
	var edge := Color("a3adaf") if memory else Color("515c61")
	draw_line(rect.position,Vector2(rect.end.x,rect.position.y),edge,2,true)
	draw_line(rect.position+Vector2(0,3),Vector2(rect.end.x,rect.position.y+3),Color(0.04,0.06,0.07,0.6),2,true)
	draw_rect(Rect2(rect.end.x-5,rect.position.y+4,5,rect.size.y-4),Color(0.025,0.04,0.05,0.32))
	if rect.position.y<0:
		draw_line(Vector2(rect.position.x,rect.end.y-1),rect.end,edge.darkened(0.26),3,true)
	elif rect.position.y>=250 and rect.size.x>=45:
		Structure.deck(self,Rect2(rect.position,Vector2(rect.size.x,7)),memory)

func ramp(rect: Rect2, points: PackedVector2Array, memory: bool) -> void:
	Structure.ramp(self,rect,points,memory)

func slab(at: Vector2, points: PackedVector2Array, memory: bool, identity: StringName) -> void:
	Structure.slab(self,at,points,memory,identity)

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
			Structure.deck(self,Rect2(r.position,Vector2(r.size.x,18)),true)
			if bay.kind == &"service_hatch":
				draw_line(Vector2(r.get_center().x,610),Vector2(r.get_center().x,627),Color("202b30"),2,true)
		else:
			Structure.broken_lip(self,r.position.x,610,true)
			Structure.broken_lip(self,r.end.x,610,false)
			if bay.kind == &"service_hatch":
				# The second hatch leaf remains on its original right hinge.
				var pts := PackedVector2Array([Vector2(r.end.x,611),Vector2(r.end.x-16,693),Vector2(r.end.x-29,691),Vector2(r.end.x-13,611)])
				Structure.slab(self,Vector2.ZERO,pts,false,&"H-01")
		for x in [r.position.x-18,r.end.x+9]:
			draw_line(Vector2(x,606),Vector2(x+8,606),color.darkened(0.20),2,true)

		var status := " / COVER SECURED" if memory else " / COVER COLLAPSED"
		if bay.kind == &"floor_span": status = " / TRANSFER DECK" if memory else " / DECK COLLAPSED"
		if absf(world.player.position.x-r.get_center().x)<235:
			word(String(bay.id) + status,Vector2(r.position.x + 8,596),9,Color(color,0.7))

func electrical_landing(memory: bool) -> void:
	var r: Rect2 = Layout.ELECTRICAL_LANDING
	var face := Color("61717b") if memory else Color("485660")
	var edge := Color("becad0") if memory else Color("85939d")
	# Wall-mounted steel brackets support the same surviving electrical platform in both eras.
	for x in [r.position.x + 16,r.end.x - 24]:
		draw_rect(Rect2(x,r.position.y + 18,8,87),face.darkened(0.3))
		draw_line(Vector2(x + 4,r.position.y + 94),Vector2(x + 42,r.position.y + 18),face,7)
		for y in [r.position.y + 28,r.position.y + 89]:
			draw_rect(Rect2(x - 4,y,16,8),face)
			draw_rect(Rect2(x + 2,y + 2,3,3),edge.darkened(0.25))
	solid(r,memory)
	# A rear guardrail leaves the approach and the drop back to the corridor unobstructed.
	for x in [r.position.x + 8,r.end.x - 8]:
		draw_line(Vector2(x,r.position.y - 35),Vector2(x,r.position.y),face,4)
	draw_line(Vector2(r.position.x + 8,r.position.y - 35),Vector2(r.end.x - 8,r.position.y - 35),face,3)
	word("E-01",r.position + Vector2(5,33),10,edge)
