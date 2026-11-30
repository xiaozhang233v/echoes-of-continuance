class_name ChalkInstructionBoard
extends Node2D
## Wall-mounted maintenance display; old class name retained for QA tools.
var damaged := false
const WALL_RECT := Rect2(-30,-35,60,70)

func _draw() -> void:
	draw_rect(WALL_RECT.grow(2),Color(0.01,0.02,0.025,0.5))
	draw_style_box(frame_style(),WALL_RECT)
	draw_rect(WALL_RECT.grow(-4),Color("14282d") if not damaged else Color("252b2b"))
	for p in [Vector2(-27,-32),Vector2(27,-32),Vector2(-27,32),Vector2(27,32)]: draw_circle(p,0.8,Color("b0b7af"))
	if damaged:
		draw_polyline(PackedVector2Array([Vector2(-14,-30),Vector2(4,-9),Vector2(-2,5),Vector2(17,29)]),Color("101b1d"),2,true)
		for i in 5: draw_line(Vector2(-22,-19+i*10),Vector2(15-i*3,-18+i*10),Color(0.5,0.58,0.55,0.1))
	else:
		draw_string(ThemeDB.fallback_font,Vector2(-22,-20),"LIFT / LOCK",HORIZONTAL_ALIGNMENT_LEFT,-1,7,Color("b9d5cf"))
		for i in 4:
			var at := Vector2(-21+(i%2)*25,-10+(i/2)*19)
			draw_rect(Rect2(at,Vector2(20,15)),Color("284246"),false,0.7)
			draw_circle(at+Vector2(5,4),1.6,Color("8fb5b3"),false,0.7,true)
			draw_line(at+Vector2(5,6),at+Vector2(5,11),Color("8fb5b3"),0.7)
			draw_polyline(PackedVector2Array([at+Vector2(5,7),at+Vector2(9,8),at+Vector2(12,5)]),Color("b4ccc6"),0.7,true)
			draw_line(at+Vector2(13,11),at+Vector2(17,4),Color("8fb5b3"),0.7)
		draw_circle(Vector2(-20,27),1.2,Color("80bdb2"))
		draw_string(ThemeDB.fallback_font,Vector2(-15,29),"E : VIEW",HORIZONTAL_ALIGNMENT_LEFT,-1,7,Color("abc4be"))
	# Stable paint chips, dust and tarnish follow the same chassis in both eras.
	for i in 28:
		var x := -28.0+fposmod(i*17.3,56)
		var y := -33.0 if i%2==0 else 33.0
		var tint := Color("524b3d") if damaged else Color("6c7369")
		draw_line(Vector2(x,y),Vector2(x+2+(i%3),y-1),tint,1)
		if damaged and i%3==0: draw_line(Vector2(x,y),Vector2(x-1,y+5),Color(0.20,0.18,0.13,0.7),1)
	for i in 12:
		var y := -30.0+fposmod(i*19.1,59)
		var x := -28.0 if i%2==0 else 28.0
		draw_line(Vector2(x,y),Vector2(x-1,y+3),Color("303e3c") if damaged else Color("78827a"),1)

static func frame_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color=Color("535f61")
	style.border_color=Color("29383b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.border_blend=true
	return style

static func stroke(canvas: CanvasItem,points: PackedVector2Array,color: Color,width := 2.0) -> void:
	canvas.draw_polyline(points,color,width,true)

static func arrow(canvas: CanvasItem,a: Vector2,b: Vector2,color: Color) -> void:
	var direction := (b-a).normalized()
	var side := Vector2(-direction.y,direction.x)
	canvas.draw_line(a,b,color,2,true)
	stroke(canvas,PackedVector2Array([b-direction*8+side*5,b,b-direction*8-side*5]),color,2)

static func hand(canvas: CanvasItem,at: Vector2,color: Color) -> void:
	canvas.draw_circle(at,3.5,color,false,1.5,true)
	for i in 3: canvas.draw_line(at+Vector2(1+i*1.8,-2),at+Vector2(3+i*1.8,-5),color,1,true)
	canvas.draw_line(at+Vector2(-2,1),at+Vector2(-5,-2),color,1,true)

static func person(canvas: CanvasItem,feet: Vector2,target: Vector2,color: Color,pushing := false) -> void:
	var head := feet+Vector2(0,-83)
	canvas.draw_circle(head,10,color,false,2,true)
	canvas.draw_circle(head+Vector2(4,-1),1.2,color)
	stroke(canvas,PackedVector2Array([head+Vector2(7,3),head+Vector2(4,5),head+Vector2(1,5)]),color,1)
	var shoulder := feet+Vector2(0,-65)
	var waist := feet+Vector2(5 if pushing else -2,-33)
	canvas.draw_colored_polygon(PackedVector2Array([shoulder+Vector2(-7,-2),shoulder+Vector2(7,-2),waist+Vector2(8,2),waist+Vector2(-8,2)]),Color(color,0.10))
	stroke(canvas,PackedVector2Array([shoulder+Vector2(-7,-2),shoulder+Vector2(7,-2),waist+Vector2(8,2),waist+Vector2(-8,2),shoulder+Vector2(-7,-2)]),color,1.7)
	for side in [-1,1]:
		var knee := feet+Vector2(side*9,-16)
		var foot := feet+Vector2(side*(22 if pushing else 12),0)
		stroke(canvas,PackedVector2Array([waist+Vector2(side*5,0),knee,foot,foot+Vector2(7,0)]),color,2.2)
	var elbow := shoulder.lerp(target,0.5)+Vector2(-2,12)
	stroke(canvas,PackedVector2Array([shoulder+Vector2(6,0),elbow,target]),color,2.3)
	canvas.draw_circle(elbow,2,color,false,1,true)
	hand(canvas,target,color)
	var other_hand := target+Vector2(-7,9) if pushing else waist+Vector2(-17,-3)
	stroke(canvas,PackedVector2Array([shoulder+Vector2(-6,1),shoulder+Vector2(-20,18),other_hand]),color,1.8)
	hand(canvas,other_hand,color)

static func lock_diagram(canvas: CanvasItem,x: float,ink: Color,accent: Color) -> void:
	var font:=ThemeDB.fallback_font
	# Same stationary receiver in both cross-sections: first a clear gap,
	# then the bolt physically extends through it and the check confirms lock.
	for row in 2:
		var y:=189.0+row*68
		var tint:=accent if row==0 else Color("a9c6a9")
		canvas.draw_string(font,Vector2(x+15,y-27),"BEFORE" if row==0 else "LOCKED",HORIZONTAL_ALIGNMENT_LEFT,-1,14,tint)
		canvas.draw_rect(Rect2(x+145,y-17,42,34),Color("14272c"))
		canvas.draw_rect(Rect2(x+145,y-17,42,34),tint,false,2)
		canvas.draw_rect(Rect2(x+142,y-6,48,12),Color("0c1b20"))
		canvas.draw_line(Vector2(x+145,y-6),Vector2(x+187,y-6),tint,1)
		canvas.draw_line(Vector2(x+145,y+6),Vector2(x+187,y+6),tint,1)
		var start:=x+29 if row==0 else x+77
		var length:=75.0 if row==0 else 106.0
		canvas.draw_rect(Rect2(start,y-4,length,8),ink)
		canvas.draw_rect(Rect2(start-5,y-10,6,20),ink)
		canvas.draw_line(Vector2(start+4,y+1),Vector2(start+length-3,y+1),Color("5e8589"),1)
		if row==0: arrow(canvas,Vector2(x+108,y),Vector2(x+138,y),accent)
		else: stroke(canvas,PackedVector2Array([Vector2(x+192,y+1),Vector2(x+199,y+8),Vector2(x+212,y-9)]),tint,2.5)

static func paint(canvas: CanvasItem,rect: Rect2,broken := false) -> void:
	canvas.draw_set_transform(rect.position,0,rect.size/Vector2(1000,430))
	canvas.draw_style_box(frame_style(),Rect2(0,0,1000,430))
	canvas.draw_rect(Rect2(7,7,986,416),Color("15282d"))
	var ink := Color("d2dfd6")
	var accent := Color("86b7b3")
	var font := ThemeDB.fallback_font
	if broken:
		stroke(canvas,PackedVector2Array([Vector2(610,8),Vector2(580,166),Vector2(636,218),Vector2(563,364),Vector2(600,512)]),Color("0e181a"),5)
	else:
		canvas.draw_string(font,Vector2(30,47),"HYDRAULICS / OPERATING GUIDE",HORIZONTAL_ALIGNMENT_LEFT,-1,26,ink)
		var labels := ["01   POWER","02   RAISE","03   LOCK","04   EXIT"]
		var captions := ["Pull the main lever down.","Climb stairs. Select BRIDGE.","At the top, slide the bolt into the socket.","Select GATE. Cross / climb."]
		for step in 4:
			var x := 24.0+step*243
			canvas.draw_rect(Rect2(x,80,223,320),Color("1d3338"))
			canvas.draw_rect(Rect2(x,80,223,320),Color("436063"),false,1)
			canvas.draw_string(font,Vector2(x+13,128),labels[step],HORIZONTAL_ALIGNMENT_LEFT,-1,21,ink)
			canvas.draw_line(Vector2(x+13,142),Vector2(x+209,142),Color("436063"),1)
			canvas.draw_line(Vector2(x+17,275),Vector2(x+207,275),accent,1)
			if step==0:
				canvas.draw_rect(Rect2(x+147,190,27,75),accent,false,2)
				stroke(canvas,PackedVector2Array([Vector2(x+160,239),Vector2(x+181,184)]),ink,3)
				canvas.draw_circle(Vector2(x+181,184),5,ink,false,2,true)
				person(canvas,Vector2(x+108,270),Vector2(x+178,186),ink)
				arrow(canvas,Vector2(x+199,192),Vector2(x+199,240),accent)
			elif step==1:
				canvas.draw_rect(Rect2(x+117,193,24,51),accent,false,2)
				canvas.draw_circle(Vector2(x+130,210),4,ink,false,2,true)
				person(canvas,Vector2(x+65,270),Vector2(x+129,210),ink)
				stroke(canvas,PackedVector2Array([Vector2(x+157,260),Vector2(x+207,260),Vector2(x+207,250),Vector2(x+157,250)]),ink,2)
				stroke(canvas,PackedVector2Array([Vector2(x+157,195),Vector2(x+207,195)]),accent,1.5)
				arrow(canvas,Vector2(x+181,243),Vector2(x+181,204),accent)
			elif step==2:
				lock_diagram(canvas,x,ink,accent)
			else:
				canvas.draw_rect(Rect2(x+106,203,21,49),accent,false,2)
				person(canvas,Vector2(x+55,270),Vector2(x+117,219),ink)
				stroke(canvas,PackedVector2Array([Vector2(x+155,273),Vector2(x+155,173),Vector2(x+202,173),Vector2(x+202,273)]),ink,2)
				for i in 3: canvas.draw_line(Vector2(x+166+i*12,177),Vector2(x+166+i*12,212),accent,2,true)
				arrow(canvas,Vector2(x+181,244),Vector2(x+181,222),accent)
				arrow(canvas,Vector2(x+142,264),Vector2(x+201,264),accent)
			canvas.draw_multiline_string(font,Vector2(x+12,309),captions[step],HORIZONTAL_ALIGNMENT_LEFT,200,16,-1,ink)
	canvas.draw_set_transform(Vector2.ZERO)
