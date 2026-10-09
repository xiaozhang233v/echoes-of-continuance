extends Node2D
## One local-coordinate assembly, parented to the physical deck for native render interpolation.
var carrier: Node2D
func _draw() -> void:
	var steel := Color("517987")
	var edge := Color("a0e4e1")
	var angle: float = (carrier.visual_position().x - carrier.DOCK.x) / 7.0
	for x in [22,82]:
		# The roller bottom touches the rail top at world y480; the hanger suspends the deck.
		draw_rect(Rect2(x - 2,-38,4,38),steel)
		draw_rect(Rect2(x - 7,-38,14,5),steel.darkened(0.3))
		draw_circle(Vector2(x,-47),7,Color("203b47"))
		draw_circle(Vector2(x,-47),4,edge)
		draw_line(Vector2(x,-47),Vector2(x,-47) + Vector2.from_angle(angle) * 5,steel,2)
		draw_rect(Rect2(x - 4,-3,8,5),steel)
	draw_rect(Rect2(Vector2.ZERO,carrier.SIZE),Color("294b5a"))
	draw_rect(Rect2(0,0,carrier.SIZE.x,3),edge)
	draw_rect(Rect2(3,7,98,3),steel)
	for i in 8: draw_line(Vector2(8 + i * 12,4),Vector2(4 + i * 12,11),Color("172f3a"),3)
	draw_rect(Rect2(91 if carrier.direction > 0 else 7,3,5,3),Color("c7bd78") if carrier.dwell > 0 else Color("79eee5"))
