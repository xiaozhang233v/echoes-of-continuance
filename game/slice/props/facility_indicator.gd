class_name FacilityIndicator
extends Node2D
## Small physical pilot lamp. Steady shapes distinguish states without strobe.
var state: StringName = &"off"

func _ready() -> void:
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded

func set_state(value: StringName) -> void:
	if state == value:
		return
	state = value
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-14,-5,28,13),Color(0.01,0.02,0.025,0.7))
	draw_rect(Rect2(-14,-7,28,12),Color("526068"))
	draw_rect(Rect2(-12,-5,24,8),Color("18272d"))
	var color := Color("39474d")
	match state:
		&"on": color = Color("60d8d5")
		&"pending": color = Color("bd9b5e")
		&"fault": color = Color("c47853")
		&"locked": color = Color("b1d8bf")
	if state != &"off":
		draw_rect(Rect2(-10,-4,20,6),Color(color,0.16))
	draw_rect(Rect2(-7,-3,14,4),color)
	if state == &"pending":
		draw_rect(Rect2(0,-3,7,4),Color("28343a"))
	elif state == &"locked":
		draw_line(Vector2(-4,-1),Vector2(-1,1),Color("203b32"),1)
		draw_line(Vector2(-1,1),Vector2(4,-3),Color("203b32"),1)
	for x in [-11,11]:
		draw_rect(Rect2(x,-2,1,1),Color("b0babf"))
