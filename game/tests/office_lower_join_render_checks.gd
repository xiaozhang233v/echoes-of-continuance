extends SceneTree
## Compare the actual composited cable/frame strip with the office hidden.
## Any office pixel below the join must fail, even if it is the same gray.
var failures: Array[String]=[]
var checks:=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)
func screenshot() -> Image:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
func changed(a: Image,b: Image,rect: Rect2i) -> int:
	var count:=0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			if a.get_pixel(x,y)!=b.get_pixel(x,y): count+=1
	return count
func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	root.size=Vector2i(1280,720)
	var world: VerticalSlice=load("res://slice/vertical_slice.tscn").instantiate()
	world.testing=true
	world.skip_intro=true
	root.add_child(world)
	current_scene=world
	root.get_node("PixelDisplay").adopt(world)
	world.rooms[&"r5"]._power_on()
	for node in world.find_children("*","",true,false):
		node.set_physics_process(false)
		node.set_process(false)
	world.set_physics_process(false)
	world.set_process(false)
	world.camera.bounds=Rect2()
	world.camera.limit_top=-4000
	world.camera.limit_bottom=4000
	world.camera.limit_left=-10000
	world.camera.limit_right=40000
	world.camera.offset=Vector2.ZERO
	world.camera.global_position=Vector2(14402,300)
	world.camera.reset_physics_interpolation()
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	for i in 3: await physics_frame
	for era in 2:
		world.current_layer=era
		world.apply_layer()
		world.backdrop.memory=era==1
		world.backdrop._process(0.0)
		var gallery: OfficeGallery
		for candidate: OfficeGallery in world.find_children("*","OfficeGallery",true,false):
			if candidate.memory==(era==1): gallery=candidate
		var art:=gallery.get_node("RenderedOfficeLevel") as Sprite2D
		var original: Material=art.material
		var marker_shader:=Shader.new()
		marker_shader.code='shader_type canvas_item;render_mode unshaded;void fragment(){COLOR=vec4(1.0,0.0,1.0,texture(TEXTURE,UV).a);}'
		var marker:=ShaderMaterial.new()
		marker.shader=marker_shader
		art.material=marker
		for phase: float in [0.0,0.25,0.75]:
			world.camera.global_position=Vector2(14402,300+phase)
			world.camera.reset_physics_interpolation()
			world.camera.force_update_scroll()
			gallery.visible=true
			var active:=await screenshot()
			gallery.visible=false
			var hidden:=await screenshot()
			var seam_y:=roundi(gallery.lower_wall_top-world.camera.get_screen_center_position().y+360)
			var below:=changed(active,hidden,Rect2i(8,seam_y,1264,64))
			var above:=changed(active,hidden,Rect2i(8,seam_y-12,1264,10))
			var contact:=changed(active,hidden,Rect2i(8,seam_y-1,1264,1))
			print("JOIN PIXELS era=",era," below=",below," above=",above," contact=",contact," seam_y=",seam_y)
			check(below==0,"office never overwrites lower floor frame, cables or lamp art: era="+str(era))
			check(above>1000,"actual office slab is rendered immediately above the join: era="+str(era))
			check(contact==1264,"office reaches the frame with no empty row between the storeys: era="+str(era))
			gallery.visible=true
		art.material=original
		gallery.visible=true
	world.queue_free()
	await process_frame
	print("OFFICE LOWER JOIN RENDER CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
