class_name FracturedEdge
extends Node2D
## Exposed aggregate and bent rebar below the unchanged landing line.
var left_bank := true
var memory := false

func _draw() -> void:
	var direction := 1.0 if left_bank else -1.0
	for i in 3:
		var y := 19.0 + i * 21.0
		var length := 11.0 + FoundationFace.noise(int(global_position.x) + i, 43) * 12.0
		var start := Vector2(-direction * 13, y)
		var bend := Vector2(direction * length * 0.7, y + 2 + i)
		var end := Vector2(direction * length, y + 7 + i * 2)
		draw_polyline(PackedVector2Array([start,bend,end]),Color("252c2e"),3)
		draw_polyline(PackedVector2Array([start,bend,end]),Color("746c5c"),1)
	for i in 5:
		var y := 9.0 + i * 18.0
		var inset := 3.0 + FoundationFace.noise(int(global_position.x),i + 71) * 9.0
		var p := Vector2(-direction * inset,y)
		draw_polyline(PackedVector2Array([p + Vector2(-direction * 7,-3),p,p + Vector2(-direction * 4,6)]),Color(0.48,0.49,0.46,0.7),1)
