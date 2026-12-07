extends "res://tests/surface_join_render_checks.gd"
## GPU regressions for the facade blackout and the R2 black foreground stamp.

func lightness(image: Image, rect: Rect2i) -> float:
	var total:=0.0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var c:=image.get_pixel(x,y)
			total+=c.r*0.2126+c.g*0.7152+c.b*0.0722
	return total/rect.get_area()

func fixture(past: bool) -> Image:
	var vp := view()
	var art := Image.create(384,180,false,Image.FORMAT_RGBA8)
	art.fill(Color(0.20,0.25,0.30,1.0))
	art.fill_rect(Rect2i(12,12,90,140),Color(0.63,0.64,0.65,1.0))
	art.fill_rect(Rect2i(12,12,90,48),Color(0.65,0.62,0.59,1.0))
	art.fill_rect(Rect2i(110,12,90,140),Color(0.38,0.52,0.70,1.0))
	art.fill_rect(Rect2i(220,70,6,8),Color(0.80,0.70,0.45,1.0))
	art.fill_rect(Rect2i(260,12,90,140),Color(0,0,0,0))
	art.fill_rect(Rect2i(300,70,4,8),Color(0.40,0.42,0.44,1.0))
	art.fill_rect(Rect2i(354,12,20,140),Color(0.30,0.40,0.50,0.5))
	var sprite := Sprite2D.new()
	sprite.centered=false
	sprite.texture=ImageTexture.create_from_image(art)
	var shader := Shader.new()
	shader.code='shader_type canvas_item;\nrender_mode unshaded;\n#include "res://core/shaders/city_lights.gdshaderinc"\nuniform bool past=false;\nvoid fragment(){vec4 art=texture(TEXTURE,UV);vec2 px=TEXTURE_PIXEL_SIZE; vec3 surround=city_surround(texture(TEXTURE,UV+vec2(8.0,0.0)*px),texture(TEXTURE,UV-vec2(8.0,0.0)*px),texture(TEXTURE,UV+vec2(0.0,8.0)*px),texture(TEXTURE,UV-vec2(0.0,8.0)*px),art); COLOR=unlit_city(art,surround,UV,past);}'
	var mat := ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("past",past)
	sprite.material=mat
	vp.add_child(sprite)
	await process_frame
	await RenderingServer.frame_post_draw
	var result := vp.get_texture().get_image()
	vp.queue_free()
	await process_frame
	return result

func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	var present := await fixture(false)
	var past := await fixture(true)
	check(present.get_pixel(50,70).is_equal_approx(past.get_pixel(50,70)),"neutral concrete facade keeps its daylight color")
	check(present.get_pixel(50,35).is_equal_approx(past.get_pixel(50,35)),"warm concrete is not mistaken for a large luminous window")
	check(present.get_pixel(150,70).is_equal_approx(past.get_pixel(150,70)),"cool daylight is not treated as a lit window")
	check(lightness(present,Rect2i(221,71,4,6))<0.24,"warm window light is extinguished in the ruined city")
	check(lightness(past,Rect2i(221,71,4,6))>0.60,"past city retains its original window lighting")
	check(present.get_pixel(301,73).is_equal_approx(past.get_pixel(301,73)),"transparent neighboring RGB cannot blacken opaque foreground detail")
	check(present.get_pixel(280,70).a==0,"foreground skyline keeps its transparent silhouette")
	check(absf(present.get_pixel(362,70).a-0.5)<0.01,"translucent foreground alpha is preserved")
	var world=load("res://slice/vertical_slice.tscn").instantiate()
	world.testing=true
	root.add_child(world)
	var bad_stamp:=false
	var lower_paving:=false
	var recesses:=0
	for node in world.find_children("*","",true,false):
		if node is Sprite2D and node.texture and "fg_cables_a.png" in node.texture.resource_path and node.global_position.x>2200 and node.global_position.x<2800:
			bad_stamp=true
		if node is FoundationFace and node.area.position.y==720 and node.area.position.x>=6720 and node.area.end.x<=6864:
			lower_paving=true
		if node.name=="RecessViewport": recesses+=1
	check(not bad_stamp,"R2 breach jamb has no solid-black foreground cable stamp")
	check(not lower_paving,"restored background does not restore the small pit's asphalt floor")
	check(recesses==0,"transfer backgrounds use the original 2D scenery again")
	check(world.find_children("*","OfficeGallery",true,false).size()==2,"shared office floors remain installed in both worlds")
	world.queue_free()
	await process_frame
	print("CITY SURFACE RENDER CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
