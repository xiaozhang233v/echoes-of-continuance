class_name FracturedEdge
extends Node2D
## Torn slab detailing over the original floor material, without a colour patch.
var left_bank := true
var memory := false

func _draw() -> void:
	var direction := 1.0 if left_bank else -1.0
	var seed:=floori(global_position.x)
	var is_left:=not left_bank
	var shoulder:=FoundationFace.fracture_inset(global_position.x,is_left,4)
	# Tension cracks widen at the break and taper into the remaining road.
	for i in 2:
		var y:=-4.0-i*9+FoundationFace.noise(seed,i+211)*3
		var start:=Vector2(-direction*(shoulder+20+i*5),y)
		var a:=start+Vector2(-direction*(13+FoundationFace.noise(seed,i+219)*9),-2)
		var b:=a+Vector2(-direction*17,3)
		var end:=b+Vector2(-direction*((17+FoundationFace.noise(seed,i+223)*20) if i==0 else 5),-4)
		draw_polyline(PackedVector2Array([start,a]),Color(0.06,0.08,0.09,0.9),2.2)
		draw_polyline(PackedVector2Array([a,b,end]),Color(0.07,0.09,0.10,0.75),1)
		draw_polyline(PackedVector2Array([a,a+Vector2(-direction*9,5),a+Vector2(-direction*20,6)]),Color(0.08,0.10,0.11,0.65),0.8)
	# Sparse coarse stones, without a bright fill or straight transition.
	for i in 3:
		var at:=Vector2(-direction*(shoulder+18+i*16+FoundationFace.noise(seed,i+201)*9),-11+FoundationFace.noise(seed,i+217)*12)
		var size:=2.0+FoundationFace.noise(seed,i+227)*3
		var stone:=PackedVector2Array([at+Vector2(-size,1),at+Vector2(-size*0.4,-size*0.5),at+Vector2(size*0.6,-size*0.3),at+Vector2(size,2)])
		draw_colored_polygon(stone,Color(0.23,0.25,0.26))
		draw_line(stone[1],stone[2],Color(0.34,0.36,0.36),0.7)
	# Thin attached facets and shadows retain the original painted texture.
	var outline:=PackedVector2Array()
	for depth in [18.0,34.0,57.0,82.0,112.0]:
		outline.append(Vector2(-direction*(FoundationFace.fracture_inset(global_position.x,is_left,depth)+1),depth))
	for i in range(outline.size()-1):
		if (i+seed)%2==0: draw_line(outline[i],outline[i+1],Color(0.32,0.35,0.35,0.55),0.7)
	for i in 4:
		var y:=14.0+i*25+FoundationFace.noise(seed,i+71)*17
		var inset:=FoundationFace.fracture_inset(global_position.x,is_left,y)
		var p:=Vector2(-direction*(inset+3),y)
		var size:=7.0+FoundationFace.noise(seed,i+83)*7
		var facet:=PackedVector2Array([p+Vector2(-direction*size,-7),p+Vector2(-direction*3,-3),p+Vector2(0,2),p+Vector2(-direction*7,11),p+Vector2(-direction*(size+4),3)])
		draw_colored_polygon(facet,Color(0.12,0.15,0.16,0.34))
		draw_polyline(PackedVector2Array([facet[0],facet[1],facet[2]]),Color(0.32,0.35,0.35,0.65),0.8)
		var crack:=PackedVector2Array([p+Vector2(-direction*4,3),p+Vector2(-direction*17,-2),p+Vector2(-direction*24,4),p+Vector2(-direction*(33+size),-7)])
		draw_polyline(crack,Color(0.06,0.08,0.09,0.68),1)
		if i%2==0:
			draw_line(crack[1],crack[1]+Vector2(-direction*8,10),Color(0.07,0.09,0.10,0.55),0.7)
	# Bent rods emerge from embedded roots at different depths and droop.
	for i in 1+int(FoundationFace.noise(seed,53)*3):
		var y:=29.0+i*29+FoundationFace.noise(seed+i,59)*14
		var inset:=FoundationFace.fracture_inset(global_position.x,is_left,y)
		var reach:=7.0+FoundationFace.noise(seed+i,43)*18
		var start:=Vector2(-direction*(inset+12),y)
		var root:=Vector2(-direction*(inset-1),y+1)
		var bend:=Vector2(direction*reach*0.5,y+7+i*3)
		var end:=Vector2(direction*reach,y+16+FoundationFace.noise(seed+i,61)*15)
		var rod:=PackedVector2Array([start,root,bend,end])
		draw_polyline(rod,Color("20282b"),2.5)
		draw_polyline(rod,Color("505651"),0.8)
