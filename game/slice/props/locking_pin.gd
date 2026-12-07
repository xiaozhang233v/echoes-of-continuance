class_name LockingPin
extends Node2D
## Moving steel ram; the room still owns the original pin travel and interlock.
var memory := false
var _steel: Texture2D
const SHAFT_RECT := Rect2(0,-1,52,10)

func get_rect() -> Rect2:
	return SHAFT_RECT

func _ready() -> void:
	_steel = KitCatalog.texture(KitCatalog.file("ceiling_slab_a.png",&"memory" if memory else &"present"))
func _draw() -> void:
	draw_texture_rect_region(_steel,SHAFT_RECT,Rect2(34,10,52,10))
	# Turned shaft: graduated light, machined grooves and an end bevel.
	for y in 8:
		var shade := 0.48-0.46*sin(float(y)/7.0*PI)
		draw_rect(Rect2(2,y,48,1),Color(0.025,0.035,0.04,shade))
	for x in [6,10,44,47]:
		draw_line(Vector2(x,1),Vector2(x,7),Color(0.02,0.025,0.03,0.65),1)
		draw_line(Vector2(x+1,1),Vector2(x+1,6),Color(0.75,0.79,0.80,0.40),1)
	draw_line(Vector2(3,0),Vector2(46,0),Color("a6afb0"),1)
	draw_polygon(PackedVector2Array([Vector2(48,0),Vector2(52,2),Vector2(52,6),Vector2(48,8)]),PackedColorArray([Color("7c898e"),Color("afb7b7"),Color("36424a"),Color("55636a")]))
