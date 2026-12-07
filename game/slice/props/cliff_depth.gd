class_name CliffDepth
extends Node2D
## Textured returns and soft occlusion between the torn slab and rear wall.
## All geometry is below the walkable plane and behind the existing face.
var left_bank := true
var _stone: Texture2D
const DEPTHS := [10.0,18.0,34.0,57.0,82.0,112.0,150.0,190.0,220.0,240.0]

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	_stone=KitCatalog.texture(KitCatalog.file("floor_slab_a.png",&"present"))

func front_point(depth: float) -> Vector2:
	var direction := 1.0 if left_bank else -1.0
	return Vector2(-direction*FoundationFace.fracture_inset(global_position.x,not left_bank,depth),depth)

func return_offset(depth: float) -> Vector2:
	var direction := 1.0 if left_bank else -1.0
	var thickness := 20.0+FoundationFace.noise(floori(global_position.x),853)*5.0
	var taper := 1.0-smoothstep(214.0,240.0,depth)
	return Vector2(direction*thickness*taper,-6.0*taper)

func _draw() -> void:
	if not _stone: return
	var direction := 1.0 if left_bank else -1.0
	# Occlusion follows the broken contour, with a feathered outer edge.
	# It is painted on the rear plane rather than outlining the paving.
	for pass_index in 3:
		var shadow := PackedVector2Array()
		var width := 38.0-pass_index*9.0
		for depth in DEPTHS:
			shadow.append(front_point(depth)+Vector2(direction*4,2))
		for i in range(DEPTHS.size()-1,-1,-1):
			var depth: float=DEPTHS[i]
			var taper := 1.0-smoothstep(202.0,240.0,depth)
			shadow.append(front_point(depth)+Vector2(direction*(width*taper+4),8))
		draw_colored_polygon(shadow,Color(0.018,0.025,0.028,0.075+pass_index*0.025))
	var texture_size := Vector2(_stone.get_size())
	var source_x := floorf(FoundationFace.noise(floori(global_position.x),877)*(texture_size.x-72))
	for i in range(DEPTHS.size()-1):
		var a := front_point(DEPTHS[i])
		var b := front_point(DEPTHS[i+1])
		var back_a := a+return_offset(DEPTHS[i])
		var back_b := b+return_offset(DEPTHS[i+1])
		var points := PackedVector2Array([a,back_a,back_b,b])
		var height: float=(DEPTHS[i+1]-DEPTHS[i])*0.85
		var uv := PackedVector2Array([
			Vector2(source_x,8)/texture_size,
			Vector2(source_x+25,8)/texture_size,
			Vector2(source_x+25,8+height)/texture_size,
			Vector2(source_x,8+height)/texture_size,
		])
		var tone := 0.68 if left_bank else 0.59
		var near := Color(tone,tone+0.025,tone+0.035)
		var far := Color(tone*0.68,tone*0.71,tone*0.73)
		draw_polygon(points,PackedColorArray([near,far,far,near]),uv,_stone)
		# A few aggregate catches define thickness without a continuous frame.
		if i%3==0:
			draw_line(a+Vector2(direction*2,1),a+return_offset(DEPTHS[i])*0.65,Color(0.34,0.36,0.35,0.48),0.7)
