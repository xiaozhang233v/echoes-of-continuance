extends "res://tests/capture_seam_sweep.gd"
## Compare the final 4px ceiling stitch to its obsolete 190px backing.
## Removing the stitch must visibly fail: it is not a blanket seam exemption.
var checks:=0
var failures: Array[String]=[]
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)
func frame_image() -> Image:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
func changes(a: Image,b: Image) -> int:
	var count:=0
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x,y)!=b.get_pixel(x,y): count+=1
	return count
func load_slice() -> void:
	world=load("res://slice/vertical_slice.tscn").instantiate()
	world.testing=true
	world.skip_intro=true
	root.add_child(world)
	current_scene=world
	display.adopt(world)
	world.anchor_acquired=true
	world.rooms[&"r5"]._power_on()
	for enemy in world.enemies:
		if is_instance_valid(enemy): enemy.set_physics_process(false)
	world.camera.set_physics_process(false)
	park()
	await physics(240)
func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	root.size=Vector2i(1280,720)
	display=root.get_node("PixelDisplay")
	await load_slice()
	for node in world.find_children("*","",true,false):
		node.set_physics_process(false)
		node.set_process(false)
		# Dust simulation is unrelated to static wall coverage.
		if node is CPUParticles2D or node is GPUParticles2D: node.visible=false
	world.set_physics_process(false)
	world.set_process(false)
	world.camera.bounds=Rect2()
	world.camera.limit_top=-4000
	world.camera.limit_bottom=4000
	world.camera.limit_left=-10000
	world.camera.limit_right=40000
	var stitches: Array[ShaftRecess]=[]
	for node: ShaftRecess in world.find_children("*","ShaftRecess",true,false):
		if node.global_position.x==13700 and node.global_position.y==162: stitches.append(node)
	check(stitches.size()==2,"both eras retain only a ceiling stitch above the modeled offices")
	for stitch in stitches:
		check(stitch.size.y==4 and stitch.get_child(0).region_rect.size.y==4,"no full hidden office backing remains")
	for era in 2:
		for x in [13700.0,14402.0,15104.0]:
			set_layer(era)
			look(Vector2(x,300))
			world.camera.reset_physics_interpolation()
			world.backdrop._process(0.0)
			for stitch in stitches: stitch.get_child(0).region_rect.size.y=190
			var original:=await frame_image()
			for stitch in stitches: stitch.get_child(0).region_rect.size.y=4
			var trimmed:=await frame_image()
			var removed:=changes(original,trimmed)
			check(removed==0,"removing covered backing pixels preserves the complete image: era=%s x=%s"%[era,x])
			for stitch in stitches: stitch.visible=false
			var missing:=await frame_image()
			var exposed:=changes(trimmed,missing)
			check(exposed>0,"removing the necessary ceiling stitch exposes a real seam")
			print("OFFICE BACKING era=",era," x=",x," removed_hidden_pixels_change=",removed," missing_stitch_change=",exposed)
	world.queue_free()
	await process_frame
	print("OFFICE BACKING RENDER CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
