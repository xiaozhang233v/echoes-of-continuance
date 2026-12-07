class_name JunctionCabinet
extends Node2D
var memory := false
var _metal: Texture2D
func size() -> Vector2: return Vector2(62,94)
func _ready() -> void:
	_metal=KitCatalog.texture(KitCatalog.file("floor_slab_b.png",&"memory" if memory else &"present"))
func _draw() -> void:
	for x in [19,31,39]:
		draw_line(Vector2(x,1),Vector2(x,92),Color("263137"),4)
		draw_line(Vector2(x-1,1),Vector2(x-1,92),Color("7b8588"),1)
	draw_texture_rect_region(_metal,Rect2(6,20,38,55),Rect2(8,5,38,32))
	draw_rect(Rect2(7,21,36,53),Color("28363b"),false,2)
	for x in range(14,36,4): draw_line(Vector2(x,28),Vector2(x,54),Color("17252c"),2)
	for p in [Vector2(10,24),Vector2(39,24),Vector2(10,70),Vector2(39,70)]: draw_rect(Rect2(p,Vector2(2,2)),Color("b4b8ad"))
	# A hinged side cover has parallel opposite edges, with a visible thickness.
	var lid := PackedVector2Array([Vector2(44,22),Vector2(60,34),Vector2(60,83),Vector2(44,71)])
	draw_polygon(lid,PackedColorArray([Color(0.72,0.76,0.77)]),PackedVector2Array([Vector2(0.1,0.1),Vector2(0.6,0.1),Vector2(0.6,0.9),Vector2(0.1,0.9)]),_metal)
	draw_polyline(PackedVector2Array([lid[0],lid[1],lid[2],lid[3],lid[0]]),Color("29363b"),1)
	draw_line(Vector2(60,34),Vector2(60,83),Color("bac0b9"),1)
	draw_line(Vector2(48,39),Vector2(56,45),Color("303c40"),1)
	draw_line(Vector2(48,45),Vector2(56,51),Color("303c40"),1)
