extends SceneTree
## GPU alpha checks: torn banks have a backing; hatch jambs survive opening.
var checks := 0
var failures: Array[String] = []

func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)

func view() -> SubViewport:
	var vp := SubViewport.new()
	vp.size=Vector2i(384,180)
	vp.transparent_bg=true
	vp.disable_3d=true
	vp.world_2d=World2D.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	return vp

func holes(image: Image, rect: Rect2i) -> int:
	var count := 0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			if image.get_pixel(x,y).a<0.95: count+=1
	return count

func bank(edge: float, left_bank: bool, lap: float) -> int:
	var vp := view()
	vp.canvas_transform=Transform2D(0,Vector2(96-edge,-596))
	var recess := ShaftRecess.new()
	recess.position=Vector2(edge-lap if left_bank else edge-200,600)
	recess.size=Vector2(200+lap,600)
	recess.z_index=-9
	vp.add_child(recess)
	var slab := Sprite2D.new()
	slab.centered=false
	slab.texture=KitCatalog.texture(KitCatalog.file("floor_slab_a.png",&"present"))
	slab.position=Vector2(edge-256 if left_bank else edge,600)
	slab.z_index=-2
	vp.add_child(slab)
	EnvironmentSurface.foundation(slab,"env_outerlab_pre_floor_slab_a.png",Rect2(slab.position,Vector2(256,160)))
	var face := slab.get_node("FoundationFace") as FoundationFace
	face.break_edge(not left_bank,600)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := vp.get_texture().get_image()
	var result := holes(image,Rect2i(48,8,96,124))
	vp.queue_free()
	await process_frame
	return result

func hatch_frame(memory: bool, opened: bool) -> void:
	var vp := view()
	var chute := RefuseChute.new()
	chute.position=Vector2(64,48)
	chute.memory=memory
	chute.z_index=-3
	vp.add_child(chute)
	var deck := HatchDeck.new()
	deck.position=chute.position
	deck.memory=memory
	deck.opened=opened
	vp.add_child(deck)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := vp.get_texture().get_image()
	check(holes(image,Rect2i(63,48,3,100))==0,"left fixed hatch jamb stays opaque: memory=%s open=%s" % [memory,opened])
	check(holes(image,Rect2i(289,48,3,100))==0,"right fixed hatch jamb stays opaque: memory=%s open=%s" % [memory,opened])
	check((image.get_pixel(172,36).a>0.95)==not opened,"only the lid occupies the centre of the road plane")
	vp.queue_free()
	await process_frame

func run() -> void:
	if DisplayServer.get_name()=="headless":
		print("SURFACE JOIN RENDER CHECKS require a GPU renderer")
		quit(1)
		return
	const R4=preload("res://slice/rooms/r4_transfer.gd")
	for span in [R4.CRACK,R4.FAULT]:
		check(await bank(span.x,true,R4.BANK_BACKING_LAP)==0,"torn left bank has continuous textured backing at "+str(span.x))
		check(await bank(span.y,false,R4.BANK_BACKING_LAP)==0,"torn right bank has continuous textured backing at "+str(span.y))
	check(await bank(R4.CRACK.x,true,0)>20,"negative control detects an actual unbacked fracture")
	for memory in [false,true]:
		for opened in [false,true]: await hatch_frame(memory,opened)
	print("SURFACE JOIN RENDER CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
