class_name FloorFissure
extends Node2D
## A dry chipped fissure projected onto the road; no reflective decal.
var width:=200.0
func _draw() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=39751
	var points:=PackedVector2Array()
	for i in 27:
		points.append(Vector2(width*i/26.0,-9+rng.randf_range(-4,4)))
	for i in points.size()-1:
		var a:=points[i]
		var b:=points[i+1]
		var breadth:=rng.randf_range(0.7,2.2)
		draw_colored_polygon(PackedVector2Array([a+Vector2(0,-breadth),b+Vector2(0,-breadth*0.7),b+Vector2(0,breadth),a+Vector2(0,breadth*0.6)]),Color("111b1c"))
		if i%4==2:
			var side:=1.0 if i%3==0 else -1.0
			var elbow:=a+Vector2(rng.randf_range(-5,7),side*4)
			draw_polyline(PackedVector2Array([a,elbow,elbow+Vector2(5,side*4),elbow+Vector2(2,side*7)]),Color("1a2525"),1,true)
		if i%5==1:
			draw_colored_polygon(PackedVector2Array([a+Vector2(1,-4),a+Vector2(4,-6),a+Vector2(7,-3)]),Color("424a46"))
