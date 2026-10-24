extends RefCounted
## All interactive variants sample one atlas and retain one local-space footprint.
const ATLAS = preload("res://assets/environment/facility-v7/interactive-v027.png")
const SOURCES := [
    Rect2(129,64,163,331),Rect2(509,51,234,344),Rect2(877,92,326,304),
    Rect2(37,484,357,298),Rect2(464,485,323,299),Rect2(857,548,367,235),
    Rect2(61,909,297,273),Rect2(540,873,172,327),Rect2(854,954,376,221)
]

# Repaint crop bounds only; SOURCES above remain the original world-footprint reference.
const ATLAS_SOURCES := [
    Rect2(113,65,184,343),Rect2(502,51,249,357),Rect2(866,94,346,314),
    Rect2(30,484,379,312),Rect2(456,483,342,313),Rect2(842,552,387,244),
    Rect2(52,891,311,290),Rect2(528,859,187,332),Rect2(834,944,395,230)
]

static func sprite(c: Node2D, index: int, bounds: Rect2, memory: bool, clinical: bool = false) -> Rect2:
    var source: Rect2 = SOURCES[index]
    var scale := minf(bounds.size.x/source.size.x,bounds.size.y/source.size.y)
    var size := source.size*scale
    var rect := Rect2(Vector2(bounds.get_center().x-size.x/2,bounds.end.y-size.y),size)
    var tint := Color(0.94,0.95,0.94) if memory else (Color(0.78,0.81,0.82) if clinical else Color(0.48,0.52,0.55))
    contact_shadow(c,rect,memory)
    c.draw_texture_rect_region(ATLAS,rect,ATLAS_SOURCES[index],tint)
    return rect

static func contact_shadow(c: Node2D, rect: Rect2, memory: bool) -> void:
    var x := rect.position.x+rect.size.x*0.08
    var right := rect.end.x-rect.size.x*0.08
    var y := rect.end.y
    c.draw_colored_polygon(PackedVector2Array([Vector2(x+2,y-1),Vector2(right-2,y-1),Vector2(right+2,y+1),Vector2(right,y+2),Vector2(x,y+2),Vector2(x-2,y+1)]),Color(0.02,0.035,0.045,0.28 if memory else 0.43))

static func point(rect: Rect2, x: float, y: float) -> Vector2:
    return rect.position+rect.size*Vector2(x,y)
