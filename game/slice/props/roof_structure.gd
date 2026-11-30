class_name RoofStructure
extends Node2D
## Non-walkable service plenum above the room ceiling, replacing flat void.
var size := Vector2.ZERO
var memory := false
var origin := Vector2.ZERO
var _concrete: Texture2D
var _beam: Texture2D
var _pipe: Texture2D

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Canvas drawing commands keep RIDs, not Resource references. Keep these
	# alive after _draw returns, including when no sprite uses the same art.
	var layer: StringName = &"memory" if memory else &"present"
	_concrete = KitCatalog.texture(KitCatalog.file("floor_slab_a.png",layer))
	_beam = KitCatalog.texture(KitCatalog.file("ceiling_slab_a.png",layer))
	_pipe = KitCatalog.texture(KitCatalog.file("prop_pipe_horizontal_a.png",layer))

func _draw() -> void:
	if size.x <= 0 or size.y <= 0:
		return
	var concrete := _concrete
	var beam := _beam
	draw_rect(Rect2(Vector2.ZERO, size), Color("637078") if memory else Color("3c474e"))
	# Original concrete grain, deeply shaded but still visible behind equipment.
	for y in range(0,ceili(size.y),58):
		for x in range(0,ceili(size.x),120):
			var rect := Rect2(x,y,minf(120,size.x - x),minf(58,size.y - y))
			draw_texture_rect_region(concrete,rect,Rect2(8,8,rect.size.x,rect.size.y),Color(0.72,0.76,0.79,1))
	# One recessed structural lintel replaces the repeated graphic rails.
	for x in range(0,ceili(size.x),240):
		var width := minf(240,size.x-x)
		draw_texture_rect_region(beam,Rect2(x,size.y-24,width,24),Rect2(0,7,width,24),Color(0.86,0.89,0.92))
	# Sparse native pipe assemblies terminate at wall brackets, rather than
	# two parallel lines spanning the entire room and HUD.
	var pipe := _pipe
	var start := floorf(origin.x/512.0)*512.0-origin.x+164
	for x in range(int(start),ceili(size.x),512):
		if x>=0 and x+pipe.get_width()<=size.x:
			draw_texture_rect(pipe,Rect2(x,size.y-92,pipe.get_width(),pipe.get_height()),false,Color(0.75,0.79,0.82))
