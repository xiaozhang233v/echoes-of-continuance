extends "res://tests/surface_join_render_checks.gd"
## Compare the actual shaded rear plane and textured returns, not their bounds.

func scene_image(left_bank: bool, depth_on: bool) -> Image:
	var vp := view()
	vp.canvas_transform=Transform2D(0,Vector2(96-6720,-576))
	var recess := ShaftRecess.new()
	recess.position=Vector2(6656 if left_bank else 6520,600)
	recess.size=Vector2(264,600)
	recess.depth_shading=1.0 if depth_on else 0.0
	recess.z_index=-9
	vp.add_child(recess)
	var slab := Sprite2D.new()
	slab.centered=false
	slab.texture=KitCatalog.texture(KitCatalog.file("floor_slab_a.png",&"present"))
	slab.position=Vector2(6464 if left_bank else 6720,600)
	slab.z_index=-2
	vp.add_child(slab)
	EnvironmentSurface.foundation(slab,"env_outerlab_pre_floor_slab_a.png",Rect2(slab.position,Vector2(256,160)))
	var face := slab.get_node("FoundationFace") as FoundationFace
	face.break_edge(not left_bank,600)
	if depth_on:
		var edge := CliffDepth.new()
		edge.position=Vector2(6720,600)
		edge.left_bank=left_bank
		edge.z_index=-3
		vp.add_child(edge)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := vp.get_texture().get_image()
	vp.queue_free()
	await process_frame
	return image

func lightness(image: Image, rect: Rect2i) -> float:
	var total := 0.0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var color := image.get_pixel(x,y)
			total += color.r*0.2126+color.g*0.7152+color.b*0.0722
	return total/rect.get_area()

func pixel_changes(a: Image, b: Image, rect: Rect2i, alpha_only := false) -> int:
	var count := 0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var first := a.get_pixel(x,y)
			var second := b.get_pixel(x,y)
			if (absf(first.a-second.a)>0.01) if alpha_only else first!=second: count+=1
	return count

func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	for left in [true,false]:
		var before := await scene_image(left,false)
		var after := await scene_image(left,true)
		var wall := Rect2i(166,60,26,80) if left else Rect2i(4,60,24,80)
		var ratio := lightness(after,wall)/lightness(before,wall)
		print("REAR WALL RATIO left=",left,": ",ratio)
		check(ratio>0.50 and ratio<0.78,"rear masonry is measurably recessed without becoming black")
		check(holes(after,Rect2i(48,30,96,120))==0,"textured backing still fills the torn edge")
		check(pixel_changes(before,after,Rect2i(48,0,96,24),true)==0,"returns never add paving or a floating ledge above the road")
		var front := Rect2i(10,44,14,100) if left else Rect2i(180,44,14,100)
		check(pixel_changes(before,after,front)==0,"original foreground masonry retains its exact material")
	print("CLIFF DEPTH RENDER CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
