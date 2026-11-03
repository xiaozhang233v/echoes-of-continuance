extends Node2D
## One local-coordinate assembly, parented to the physical deck for native render interpolation.
const Structure = preload("res://opening/structural_art.gd")
const MATERIALS = preload("res://assets/environment/facility-v7/materials-v027.png")
var carrier: Node2D
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _draw() -> void:
	var steel := Color("818b8c")
	var edge := Color("c0c9c7")
	var angle: float = (carrier.visual_position().x - carrier.DOCK.x) / 7.0
	for x in [22,82]:
		# The roller bottom touches the rail top at world y370; the hanger suspends the deck.
		draw_rect(Rect2(x-4,-148,8,148),steel.darkened(0.5))
		draw_texture_rect_region(MATERIALS,Rect2(x-3,-145,6,141),Rect2(20,60,160,350),steel)
		draw_line(Vector2(x-2,-143),Vector2(x-2,-6),edge.darkened(0.18),0.8,true)
		for y in [-139,-42,-9]: draw_rect(Rect2(x-5,y,10,4),Color("77715d"))
		draw_rect(Rect2(x - 7,-148,14,5),steel.darkened(0.3))
		draw_circle(Vector2(x,-157),7,Color("203b47"))
		draw_circle(Vector2(x,-157),4,edge)
		draw_line(Vector2(x,-157),Vector2(x,-157) + Vector2.from_angle(angle) * 5,steel,2)
		draw_rect(Rect2(x - 4,-3,8,5),steel)
	Structure.deck(self,Rect2(Vector2.ZERO,carrier.SIZE),true)
	draw_rect(Rect2(0,0,carrier.SIZE.x,2),edge)
	draw_rect(Rect2(91 if carrier.direction > 0 else 7,3,5,3),Color("c7bd78") if carrier.dwell > 0 else Color("79eee5"))

	# The rear safety rail does not change the deck collider or the boarding edge.
	for x in [9,95]: draw_line(Vector2(x,-27),Vector2(x,0),Color("9b8f6e"),2,true)
	draw_line(Vector2(9,-27),Vector2(95,-27),Color("b0a17a"),2,true)
