extends SceneTree
## GPU alpha regression for asphalt, the original 7px rim and concrete.
## Run without --headless: godot --rendering-method gl_compatibility --path game
## --script res://tests/fractured_road_checks.gd
var checks := 0
var failures: Array[String] = []

func _initialize() -> void: call_deferred("run")

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)

func opaque_pixels(image: Image,rect: Rect2i) -> int:
	var count:=0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			if image.get_pixel(x,y).a>0.1: count+=1
	return count

func sample(left: bool,right: bool,memory: bool,offset := 0.0) -> Image:
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(320,160)
	viewport.transparent_bg=true
	viewport.disable_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	viewport.world_2d=World2D.new()
	root.add_child(viewport)
	viewport.canvas_transform=Transform2D(0,Vector2(-offset,-560))
	# An opaque source isolates silhouette errors from painted texture holes.
	var white:=Image.create(256,72,false,Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	var texture:=ImageTexture.create_from_image(white)
	var slab:=Sprite2D.new()
	slab.centered=false
	slab.texture=texture
	slab.position=Vector2(32+offset,600)
	var rim:=ShaderMaterial.new()
	rim.shader=EnvironmentSurface.SURFACE
	rim.set_shader_parameter("hide_surface",true)
	rim.set_shader_parameter("keep_top",7.0)
	slab.material=rim
	viewport.add_child(slab)
	var face:=FoundationFace.new()
	face.area=Rect2(32+offset,600,256,72)
	face.top_lip=7
	face.source_texture=texture
	face.memory=memory
	slab.add_child(face)
	if left: face.break_edge(true,600)
	if right: face.break_edge(false,600)
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=viewport.get_texture().get_image()
	var label:="left=%s right=%s memory=%s" % [left,right,memory]
	check(image.get_pixel(160,30).a>0.9 and image.get_pixel(160,60).a>0.9,label+": supported road and concrete remain opaque")
	if right:
		check(opaque_pixels(image,Rect2i(288,18,18,26))==0,label+": the far asphalt edge never projects beyond the broken bank")
		check(opaque_pixels(image,Rect2i(284,40,4,4))==0,label+": the original slab rim cannot survive over the missing edge")
		check(absf(image.get_pixel(238,30).r-image.get_pixel(160,30).r)<0.12,label+": edge material stays within the existing road palette")
	if left:
		check(opaque_pixels(image,Rect2i(32,18,4,26))==0,label+": the left paving breaks with its supporting bank")
		check(opaque_pixels(image,Rect2i(32,40,4,4))==0,label+": the left retained rim is also clipped")
		check(absf(image.get_pixel(82,30).r-image.get_pixel(160,30).r)<0.12,label+": the left edge has no recoloured shoulder")
	if left or right:
		var support_min:=320
		var support_max:=-1
		for x in 320:
			if image.get_pixel(x,48).a>0.1:
				support_min=mini(support_min,x)
				support_max=maxi(support_max,x)
		var unsupported:=0
		for y in range(18,44):
			for x in 320:
				if image.get_pixel(x,y).a>0.1 and ((left and x<support_min) or (right and x>support_max)):
					unsupported+=1
		check(support_max>=support_min and unsupported==0,label+": every paving pixel on a fractured side has concrete beneath it")
	else:
		check(image.get_pixel(292,20).a>0.9,label+": intact perspective and its rear corner are preserved")
		check(opaque_pixels(image,Rect2i(284,40,4,4))==16,label+": intact rim is unaffected")
	if left or right:
		# Isolate the old rim to verify its removal without a colour cue.
		face.hide()
		await process_frame
		await RenderingServer.frame_post_draw
		var rim_image:=viewport.get_texture().get_image()
		if right: check(opaque_pixels(rim_image,Rect2i(238,40,3,4))==0,label+": the straight rim is removed before the right fracture")
		if left: check(opaque_pixels(rim_image,Rect2i(82,40,3,4))==0,label+": the straight rim is removed before the left fracture")
	viewport.queue_free()
	await process_frame
	return image

func silhouette_difference(a: Image,b: Image) -> int:
	var changes:=0
	for y in range(44,112):
		for x in 320:
			if (a.get_pixel(x,y).a>0.1)!=(b.get_pixel(x,y).a>0.1): changes+=1
	return changes

func run() -> void:
	if DisplayServer.get_name()=="headless":
		print("FRACTURED ROAD CHECKS require a renderer; run without --headless")
		quit(1)
		return
	await sample(false,false,false)
	var first:=await sample(false,true,false)
	await sample(true,false,false)
	await sample(true,true,false)
	await sample(false,false,true)
	var second:=await sample(false,true,false,96)
	var third:=await sample(false,true,false,352)
	var repeat:=await sample(false,true,false)
	check(silhouette_difference(first,second)>50 and silhouette_difference(first,third)>50 and silhouette_difference(second,third)>50,"different world-space banks render different actual fracture silhouettes")
	check(silhouette_difference(first,repeat)==0,"returning to a bank preserves its exact silhouette")
	print("FRACTURED ROAD CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
