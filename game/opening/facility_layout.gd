extends RefCounted
## Architectural coordinates are shared by both eras and never follow parallax.
const HULL := Rect2(-100,-400,5500,1600)
const OUTSIDE := Rect2(4970,174,216,182)
# Permanent structural bays. Damage changes their covers, never moves the opening.
const FLOOR_BAYS := [
	{"id":&"F-02","rect":Rect2(1450,610,270,110),"kind":&"floor_span"},
	{"id":&"H-01","rect":Rect2(2420,610,190,110),"kind":&"service_hatch"}
]
const ELECTRICAL_LANDING := Rect2(1740,465,160,18)
const CIRCUIT_POSITION := Vector2(1820,435)
const TRANSFER_RAMP := Rect2(1090,565,160,45)
const CEILING_SOURCE := Rect2(740,152,160,18)
const BEAM_SOURCE := Rect2(900,152,230,70)
const BEAM_FALL := [Vector2(900,610),Vector2(958,387),Vector2(1026,405),Vector2(973,610)]
const CEILING_FALL := [Vector2(740,610),Vector2(880,556),Vector2(900,556),Vector2(900,573),Vector2(749,624)]
const WEST_RAMP := [Vector2(3720,610),Vector2(3960,430),Vector2(3970,443),Vector2(3730,623)]
const WEST_FALL := [Vector2(3720,610),Vector2(4016,566),Vector2(4018,582),Vector2(3722,626)]
const EAST_STEPS := [Rect2(4520,385,80,45),Rect2(4600,340,80,90),Rect2(4680,295,80,135)]
const EAST_FALL := [Vector2(4520,430),Vector2(4660,398),Vector2(4674,413),Vector2(4534,445)]
const CARRIER_FALL := [Vector2(1310,610),Vector2(1406,582),Vector2(1410,595),Vector2(1314,623)]
const HATCH_FALL := [Vector2(2420,610),Vector2(2486,678),Vector2(2476,688),Vector2(2420,626)]
const ROOMS := [
	{"left":0.0,"right":410.0,"name":"ROOM_WARD"},
	{"left":410.0,"right":850.0,"name":"ROOM_LAB"},
	{"left":850.0,"right":1260.0,"name":"ROOM_TRANSFER"},
	{"left":1260.0,"right":2320.0,"name":"ROOM_INTERNAL"},
	{"left":2320.0,"right":3095.0,"name":"ROOM_SERVICE"},
	{"left":3095.0,"right":4900.0,"name":"ROOM_HYDRAULIC"},
	{"left":4900.0,"right":5200.0,"name":"ROOM_OUTER"}
]
const RECESSES := [
	{"rect":Rect2(60,245,292,182),"kind":&"medical"},
	{"rect":Rect2(454,259,322,187),"kind":&"lab"},
	{"rect":Rect2(1302,248,390,220),"kind":&"staff"},
	{"rect":Rect2(1740,262,200,191),"kind":&"power"},
	{"rect":Rect2(2808,259,180,190),"kind":&"duct"},
	{"rect":Rect2(3164,255,544,163),"kind":&"hydraulic"}
]

static func wall_fragments(bounds: Rect2, openings: Array) -> Array[Rect2]:
	var fragments: Array[Rect2] = [bounds]
	for opening: Rect2 in openings:
		var next: Array[Rect2] = []
		for fragment in fragments:
			if not fragment.intersects(opening):
				next.append(fragment)
				continue
			var cut := fragment.intersection(opening)
			for part in [Rect2(fragment.position,Vector2(cut.position.x - fragment.position.x,fragment.size.y)),
				Rect2(cut.end.x,fragment.position.y,fragment.end.x - cut.end.x,fragment.size.y),
				Rect2(cut.position.x,fragment.position.y,cut.size.x,cut.position.y - fragment.position.y),
				Rect2(cut.position.x,cut.end.y,cut.size.x,fragment.end.y - cut.end.y)]:
				if part.has_area(): next.append(part)
		fragments = next
	return fragments
