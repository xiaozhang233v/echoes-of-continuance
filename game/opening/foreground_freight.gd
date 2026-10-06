extends Node2D
## A near-side logistics lane: artwork only, separate from the boardable TR-02 shuttle.
const Layout = preload("res://opening/facility_layout.gd")
const START := 1260.0
const END := 2860.0
const WIDTH := 176.0
const SPEED := 200.0
const PERIOD := END - START + WIDTH
const BASE_Y := 657.0
var world: Node2D
var travel := 0.0

func _process(delta: float) -> void:
	if world.current_layer == 1: travel += SPEED * delta
	queue_redraw()

func current_positions() -> PackedFloat32Array:
	var positions := PackedFloat32Array()
	for i in 3: positions.append(START - WIDTH + fposmod(-travel + i * PERIOD / 3.0,PERIOD))
	return positions

func _draw() -> void:
	if not is_instance_valid(world): return
	var memory: bool = world.current_layer == 1
	if memory:
		rail(START,END,true)
		for x in current_positions(): cargo(Vector2(x,BASE_Y),true)
	else:
		# The foreground rails break above the same damaged building bays.
		var left := START
		for bay in Layout.FLOOR_BAYS:
			var gap_start: float = to_local(Vector2(bay.rect.position.x,0)).x
			var gap_end: float = to_local(Vector2(bay.rect.end.x,0)).x
			if gap_end <= START or gap_start >= END: continue
			rail(left,minf(gap_start - 10,END),false)
			left = maxf(left,gap_end + 10)
		rail(left,END,false)
		cargo(Vector2(1950,BASE_Y + 4),false)
	# These opaque machine housings cover the complete sprite at each recycle position.
	housing(START - WIDTH,"< OUT",memory)
	housing(END,"FEED",memory)

func rail(left: float, right: float, memory: bool) -> void:
	if right <= left: return
	var steel := Color("294b56") if memory else Color("534e40")
	draw_rect(Rect2(left,BASE_Y + 15,right - left,12),steel.darkened(0.35))
	draw_rect(Rect2(left,BASE_Y + 15,right - left,3),steel.lightened(0.35))
	for x in range(int(left + 14),int(right - 8),96):
		draw_rect(Rect2(x,BASE_Y + 19,8,25),steel)
		draw_rect(Rect2(x - 6,BASE_Y + 39,20,4),steel.darkened(0.1))

func cargo(at: Vector2, memory: bool) -> void:
	draw_set_transform(at)
	var metal := Color("315868") if memory else Color("685b46")
	var trim := Color("829b95") if memory else Color("a3906c")
	var accent := Color("ceae65") if memory else Color("826444")
	var dark := Color("152e37") if memory else Color("302f27")
	for x in [22,150]:
		draw_circle(Vector2(x,11),4,dark)
		draw_circle(Vector2(x,11),2,trim)
		if memory: draw_line(Vector2(x,11),Vector2(x,11) + Vector2.from_angle(-travel / 4.0) * 3,trim,1)
	draw_rect(Rect2(0,0,WIDTH,8),metal.darkened(0.3))
	draw_rect(Rect2(0,0,WIDTH,3),trim)
	# Loaded, low cargo silhouettes sit below the playable floor edge at y610.
	draw_colored_polygon(PackedVector2Array([Vector2(20,-39),Vector2(30,-45),Vector2(148,-45),Vector2(138,-39)]),metal.lightened(0.22))
	draw_rect(Rect2(20,-39,118,39),metal)
	draw_colored_polygon(PackedVector2Array([Vector2(138,-39),Vector2(148,-45),Vector2(148,-6),Vector2(138,0)]),dark)
	for x in [30,58,87,117]: draw_rect(Rect2(x,-32,3,24),metal.lightened(0.22))
	draw_rect(Rect2(24,-9,110,5),accent)
	draw_rect(Rect2(67,-31,35,16),dark)
	draw_string(ThemeDB.fallback_font,Vector2(72,-19),"FRT",HORIZONTAL_ALIGNMENT_LEFT,-1,10,trim)
	if memory:
		draw_colored_polygon(PackedVector2Array([Vector2(171,3),Vector2(159,3),Vector2(159,1),Vector2(153,4),Vector2(159,7),Vector2(159,5),Vector2(171,5)]),accent)
	else:
		draw_polyline(PackedVector2Array([Vector2(41,-38),Vector2(60,-22),Vector2(48,-2)]),dark,3)
		for x in [30,74,124]: draw_rect(Rect2(x,-22 + int(x) % 14,12,3),trim.darkened(0.3))
	draw_set_transform(Vector2.ZERO)

func housing(x: float, caption: String, memory: bool) -> void:
	var face := Color("233d46") if memory else Color("4b493c")
	var trim := Color("567a83") if memory else Color("8e7d60")
	draw_rect(Rect2(x,BASE_Y - 53,WIDTH,88),face)
	draw_rect(Rect2(x,BASE_Y - 53,WIDTH,7),trim)
	for edge_x in [x,x + WIDTH - 7]: draw_rect(Rect2(edge_x,BASE_Y - 46,7,73),face.lightened(0.18))
	draw_rect(Rect2(x + 18,BASE_Y - 32,139,25),face.darkened(0.25))
	draw_string(ThemeDB.fallback_font,Vector2(x + 27,BASE_Y - 15),"FRT-01 / " + caption,HORIZONTAL_ALIGNMENT_LEFT,-1,10,trim.lightened(0.32))
	for rib in 9: draw_rect(Rect2(x + 15 + rib * 17,BASE_Y + 6,8,17),face.darkened(0.25))
	draw_rect(Rect2(x + WIDTH - 18,BASE_Y - 44,6,4),Color("7de0c6") if memory else Color("6c5841"))
