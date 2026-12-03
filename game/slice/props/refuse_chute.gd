class_name RefuseChute
extends Node2D
## Permanent shaft interior. Opening the lid never spawns/removes masonry.
var width := 226.0
var memory := false
const DEPTH := 590.0
var _wall: Texture2D
var _frame: Texture2D
func _ready() -> void:
	_wall=KitCatalog.texture(KitCatalog.file("wall_bay_plain_b.png",&"memory" if memory else &"present"))
	_frame=KitCatalog.texture(KitCatalog.file("floor_slab_b.png",&"memory" if memory else &"present"))

## Fixed metal jambs join the cut masonry even while both lid leaves are up.
func edge_trim_rect(left: bool) -> Rect2:
	return Rect2(-3 if left else width-3, 0, 6, DEPTH+10)

func _draw() -> void:
	draw_texture_rect_region(_wall,Rect2(0,10,width,DEPTH),Rect2(0,0,208,252),Color(0.53,0.57,0.56) if memory else Color(0.40,0.45,0.44))
	draw_colored_polygon(PackedVector2Array([Vector2(0,10),Vector2(24,32),Vector2(24,DEPTH),Vector2(0,DEPTH+10)]),Color("39494b") if memory else Color("293639"))
	draw_colored_polygon(PackedVector2Array([Vector2(width,10),Vector2(width-22,32),Vector2(width-22,DEPTH),Vector2(width,DEPTH+10)]),Color("25383b"))
	for y in range(42,int(DEPTH)-40,76):
		draw_line(Vector2(24,y),Vector2(width-22,y),Color(0.08,0.13,0.14,0.7),3)
		draw_line(Vector2(25,y+3),Vector2(width-23,y+3),Color(0.56,0.61,0.55,0.18),1)
		for x in [10,width-11]:
			draw_rect(Rect2(x-3,y-7,6,14),Color("4c5b58"))
			draw_circle(Vector2(x,y-3),1,Color("9a9e89"))
	# Permanent textured jambs, not a horizontal quad across the opening.
	for left in [true,false]:
		var trim := edge_trim_rect(left)
		draw_texture_rect_region(_frame,trim,Rect2(3,8,6,20),Color(0.76,0.80,0.78))
		var inner_x := 3.0 if left else width-3
		draw_line(Vector2(inner_x,0),Vector2(inner_x,DEPTH+10),Color(0.07,0.10,0.11,0.8),1)
	for x in [28,width-30]:
		draw_line(Vector2(x,30),Vector2(x,DEPTH-60),Color("1a2c30"),5)
		draw_line(Vector2(x-1,30),Vector2(x-1,DEPTH-60),Color("66776f"),1)
	# Sloped sheet-metal hopper and a collection bin are part of the shaft.
	draw_colored_polygon(PackedVector2Array([Vector2(27,DEPTH-157),Vector2(width-26,DEPTH-157),Vector2(width-58,DEPTH-90),Vector2(60,DEPTH-90)]),Color("405451") if memory else Color("34433f"))
	for i in 9:
		var x:=40.0+i*17
		draw_line(Vector2(x,DEPTH-153),Vector2(width/2+(x-width/2)*0.6,DEPTH-96),Color(0.1,0.16,0.16,0.45),1)
	draw_rect(Rect2(39,DEPTH-81,width-78,72),Color("314543"))
	draw_rect(Rect2(36,DEPTH-86,width-72,7),Color("788176") if memory else Color("535e51"))
	for i in 15:
		var at:=Vector2(44+fposmod(i*37.7,width-92),DEPTH-91-fposmod(i*19.1,28))
		var color:=Color("99927d") if i%3 else Color("667f78")
		if not memory: color=color.darkened(0.25)
		draw_colored_polygon(PackedVector2Array([at,at+Vector2(14,-4),at+Vector2(20,4),at+Vector2(5,8)]),color)
		draw_line(at+Vector2(3,1),at+Vector2(12,-1),Color(0.15,0.2,0.18,0.5))
