class_name HatchDeck
extends Node2D
## Thin warning-painted lid; the shaft below is permanent, not a fake floor.
var width := 226.0
var opened := false
var memory := false
var _steel: Texture2D
func _ready() -> void:
	_steel=KitCatalog.texture(KitCatalog.file("floor_slab_b.png",&"memory" if memory else &"present"))
func _draw() -> void:
	var face:=FoundationFace.road_points(width)
	if opened:
		# The side leaves fold up against the frame, leaving the shaft clear.
		for x in [2.0,width-11]:
			draw_colored_polygon(PackedVector2Array([Vector2(x,4),Vector2(x+18,-22),Vector2(x+13,-53),Vector2(x-4,-27)]),Color("6e7563") if memory else Color("4b574f"))
			draw_line(Vector2(x,-3),Vector2(x+12,-23),Color("a39452"),3)
	else:
		draw_colored_polygon(face,Color("323b36") if memory else Color("242e2c"))
		# Entire surface is a worn black/yellow warning pattern in its plane.
		for x in range(0,int(width),34):
			var end:=minf(x+17,width)
			draw_colored_polygon(PackedVector2Array([Vector2(x,4),Vector2(end,4),Vector2(end+18,-22),Vector2(x+18,-22)]),Color("b1a064") if memory else Color("8d8052"))
		draw_polygon(face,PackedColorArray([Color(0.62,0.65,0.60,0.18)]),PackedVector2Array([Vector2(0,0.9),Vector2(1,0.9),Vector2(1,0.1),Vector2(0,0.1)]),_steel)
		for i in 35:
			var p:=Vector2(6+fposmod(i*37.1,width-15),-18+fposmod(i*7.3,19))
			draw_line(p,p+Vector2(3+(i%4),-1),Color(0.18,0.23,0.20,0.5 if memory else 0.8),1)
		draw_polyline(PackedVector2Array([face[0],face[1],face[2],face[3],face[0]]),Color("25322f"),2)
		draw_polyline(PackedVector2Array([Vector2(width/2-15,-6),Vector2(width/2-10,-13),Vector2(width/2+13,-13),Vector2(width/2+8,-6)]),Color("222d2b"),2)
		for x in [10,width-14]:
			for y in [-16,0]: draw_circle(Vector2(x+18*(4-y)/26.0,y),1,Color("b9ba9e") if memory else Color("8a9078"))
		draw_rect(Rect2(0,4,width,6),Color("46534c"))
		draw_line(Vector2(0,5),Vector2(width,5),Color("909984"),1)
