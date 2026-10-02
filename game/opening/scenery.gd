extends Node2D
var world: Node2D
var font := ThemeDB.fallback_font

func word(text: String, at: Vector2, size: int, color: Color) -> void:
	draw_string(font,at,tr(text),HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw() -> void:
	var memory: bool = world.current_layer == 1
	var accent := Color("79dbd2") if memory else Color("dba575")
	var ink := Color("243f4b") if memory else Color("243437")
	var panel := Color("162c3b") if memory else Color("17292f")
	var pale := Color("adc3c4")
	var time: float = world.elapsed
	# Atmospheric background and recessed architectural bays.
	for i in 14:
		draw_rect(Rect2(0,i * 52,3800,53),Color(0.027 + i * 0.001,0.057 + i * 0.002,0.079 + i * 0.003))
	for bay in 9:
		var x := 55.0 + bay * 425
		draw_rect(Rect2(x,180,350,334),panel)
		draw_rect(Rect2(x + 12,193,326,304),Color("0c1d28"))
		for bar in 4:
			draw_line(Vector2(x + 12 + bar * 109,193),Vector2(x + 12 + bar * 109,497),ink,3)
		draw_line(Vector2(x,329),Vector2(x + 350,329),ink,3)
		draw_rect(Rect2(x + 35,155,215,3),Color(accent,0.8 if memory else 0.28))
		draw_colored_polygon(PackedVector2Array([Vector2(x + 35,160),Vector2(x + 250,160),Vector2(x + 338,610),Vector2(x - 50,610)]),Color(accent,0.027))
		for tower in 5:
			var tx := x + 15 + tower * 63
			var top := 245 + (tower * 73 + bay * 31) % 120
			draw_rect(Rect2(tx,top,45,250),Color("102632") if memory else Color("132932"))
			if memory:
				for window in 5:
					draw_rect(Rect2(tx + 7,top + 14 + window * 29,5,9),Color(accent,0.3))
		if not memory:
			draw_line(Vector2(x + 88,193),Vector2(x + 164,303),Color("405253"),1)
			draw_line(Vector2(x + 164,303),Vector2(x + 138,370),Color("405253"),1)
			draw_line(Vector2(x + 164,303),Vector2(x + 241,321),Color("405253"),1)
	# Overhead conduit and repeated support columns.
	draw_rect(Rect2(0,132,3800,10),ink)
	draw_line(Vector2(0,147),Vector2(3800,147),Color(accent,0.2),2)
	for column in 10:
		var x := column * 425.0 + 25
		draw_rect(Rect2(x,135,13,475),ink)
		draw_rect(Rect2(x + 4,165,3,270),Color(accent,0.12))
		draw_rect(Rect2(x - 8,589,29,21),Color("33464a"))
	for body in world.bodies:
		if not is_instance_valid(body) or body.is_queued_for_deletion() or body.has_meta("gate"):
			continue
		if int(body.get_meta("layer")) & (1 << world.current_layer) == 0:
			continue
		var rect := Rect2(body.position,body.get_meta("size"))
		draw_rect(rect,Color("2b444c") if memory else Color("354047"))
		draw_rect(Rect2(rect.position,Vector2(rect.size.x,6)),Color("79949a") if memory else Color("797b6c"))
		draw_line(rect.position + Vector2(0,10),rect.position + Vector2(rect.size.x,10),Color(accent,0.35),1)
		for tile in int(rect.size.x / 75):
			draw_line(rect.position + Vector2(tile * 75,18),rect.position + Vector2(tile * 75,rect.size.y),Color("1b2d36"),2)
	# Medical pod, chair, and local archive terminal.
	draw_rect(Rect2(102,491,66,118),Color("4a5d5e"))
	draw_rect(Rect2(110,504,48,88),Color("183b42"))
	draw_rect(Rect2(118,510,31,66),Color(accent,0.2))
	draw_line(Vector2(163,493),Vector2(190,580),Color("708584"),5)
	draw_rect(Rect2(89,601,98,9),Color("708584"))
	word("POD_LABEL",Vector2(92,473),12,pale)
	draw_rect(Rect2(250,546,30,64),Color("405558"))
	draw_rect(Rect2(245,526,44,30),Color("567171"))
	draw_rect(Rect2(250,531,33,19),Color("0b252d"))
	for i in 3:
		draw_line(Vector2(255,536 + i * 5),Vector2(274 - i * 3,536 + i * 5),accent,1)
	# Anchor bench and abandoned instrument.
	draw_rect(Rect2(489,582,105,8),Color("617777"))
	draw_line(Vector2(497,590),Vector2(497,610),ink,5)
	draw_line(Vector2(584,590),Vector2(584,610),ink,5)
	if not world.anchor_acquired and not memory:
		draw_circle(Vector2(535,568),22 + sin(time * 3) * 2,Color(accent,0.06))
		draw_arc(Vector2(535,568),11,0,TAU,24,accent,3)
		draw_circle(Vector2(535,568),4,Color("d9ebd9"))
	word("BAY_LABEL",Vector2(470,485),12,pale)
	word("SECTOR_01",Vector2(55,220),16,Color(accent,0.8))
	word("SECTOR_02",Vector2(1290,220),16,Color(accent,0.8))
	word("SECTOR_03",Vector2(2580,220),16,Color(accent,0.8))
	# The obstruction has a readable broken silhouette in Present.
	if not memory:
		draw_colored_polygon(PackedVector2Array([Vector2(900,385),Vector2(927,352),Vector2(957,384),Vector2(1001,333),Vector2(1050,370),Vector2(1080,385)]),Color("53605c"))
		for i in 5:
			draw_line(Vector2(911,405 + i * 37),Vector2(1071,430 + i * 32),Color("263238"),3)
		word("COLLAPSE_SIGN",Vector2(854,312),13,accent)
	else:
		word("MEMORY_SIGN",Vector2(854,312),13,accent)
	# Gaps: water or missing archive floor. No invisible support.
	var gap_list := [Vector2(1450,270),Vector2(2600,180)] if not memory else [Vector2(2420,190)]
	for gap in gap_list:
		draw_rect(Rect2(gap.x,690,gap.y,30),Color("0c3946"))
		for i in 5:
			draw_line(Vector2(gap.x + 8,695 + i * 4),Vector2(gap.x + gap.y - 8,695 + i * 4),Color(accent,0.15 + sin(time + i) * 0.06),1)
		for stripe in 3:
			draw_line(Vector2(gap.x - 30 + stripe * 10,598),Vector2(gap.x - 23 + stripe * 10,606),accent,3)
	# Switch cabinet and exit gate.
	draw_rect(Rect2(2150,504,64,106),Color("354e53"))
	draw_rect(Rect2(2158,514,48,45),Color("10262e"))
	var powered: bool = world.progress.local_power_restored
	var lamp := Color("85dfb8") if powered else Color("dfa478")
	draw_circle(Vector2(2182,532),6,lamp)
	draw_line(Vector2(2172,577),Vector2(2192,561 if powered else 587),lamp,5)
	word("CIRCUIT_LABEL",Vector2(2095,480),12,pale)
	draw_line(Vector2(2216,521),Vector2(3057,521),Color(lamp,0.5 if powered else 0.13),2)
	draw_rect(Rect2(3027,305,78,20),ink)
	draw_rect(Rect2(3033,325,11,285),ink)
	draw_rect(Rect2(3084,325,11,285),ink)
	if memory or not powered:
		draw_rect(Rect2(3050,320,28,290),Color("617578"))
		for i in 10:
			draw_line(Vector2(3052,331 + i * 27),Vector2(3076,345 + i * 27),Color("273b41"),3)
	word("EXIT_SIGN",Vector2(3095,313),16,accent)
	# Settlement lights beyond the final observation window.
	for i in 6:
		var x := 3210 + i * 63.0
		draw_rect(Rect2(x,422 - i % 3 * 22,40,86 + i % 3 * 22),Color("1a3039"))
		if not memory:
			draw_rect(Rect2(x + 11,451,4,5),Color("e7b67d"))
	word("HORIZON_LABEL",Vector2(3300,366),13,pale)
	draw_rect(Rect2(3570,514,46,96),Color("2f5055"))
	draw_line(Vector2(3595,534),Vector2(3595,585),accent,2)
	# Quiet routine figures in Memory do not react to the player.
	if memory:
		for i in 3:
			var x := 1290 + i * 850 + sin(time * 0.45 + i) * 40
			draw_circle(Vector2(x,555),7,Color(accent,0.23))
			draw_line(Vector2(x,564),Vector2(x,590),Color(accent,0.18),12)
			draw_line(Vector2(x - 4,589),Vector2(x - 7,610),Color(accent,0.18),4)
			draw_line(Vector2(x + 4,589),Vector2(x + 7,610),Color(accent,0.18),4)
	else:
		for i in 42:
			var x := i * 89.0 + sin(time * 0.25 + i) * 9
			var y := 260 + (i * 79) % 325 + sin(time * 0.5 + i * 0.2) * 5
			draw_circle(Vector2(x,y),1,Color("7b9694"))
		for i in 27:
			var x := 300 + i * 131.0
			if (x > 1450 and x < 1720) or (x > 2600 and x < 2780): continue
			draw_line(Vector2(x,609),Vector2(x - 7,587 - i % 4 * 5),Color("466957"),2)
			draw_line(Vector2(x - 4,601),Vector2(x - 15,596),Color("466957"),2)
	for item in world.interactables:
		if item.available():
			var bob := sin(time * 2.4) * 3
			var at: Vector2 = item.position + Vector2(0,-63 + bob)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0,-4),at + Vector2(4,0),at + Vector2(0,4),at + Vector2(-4,0)]),accent)

