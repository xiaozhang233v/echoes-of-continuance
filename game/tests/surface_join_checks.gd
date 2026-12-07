extends "res://tests/background_seam_checks.gd"
## Verify live seams and prove that removing a real cap still fails the audit.
var checks := 0
var failures: Array[String] = []

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ",label)

func run() -> void:
	SliceWorld.new().configure_input()
	world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	for i in 4: await physics_frame
	world.set_physics_process(false)
	for node in world.find_children("*","",true,false): node.set_physics_process(false)
	collect()
	build_columns()
	audit_stacking()
	audit_repeats()
	audit_run_ends()
	check(observations.is_empty(),"all real repeated surfaces and floor ends are clean")
	var walls := world.find_children("*","ShaftRecess",true,false)
	check(walls.size()==8,"six pit walls and both office backings use the continuous surface")
	for wall: ShaftRecess in walls:
		check(wall.get_child_count()==1,"no hidden coincident floor remains behind the wall")
		var art := wall.get_child(0) as Sprite2D
		check(art.region_rect.size==wall.size,"backing completely covers its declared geometry")
		check(wall.z_index < -8 or wall.global_position.y < 600,"pit walls sit behind the main wall")
		var image := art.texture.get_image()
		for axis in 2:
			check(is_zero_approx(_wrap_step(image,axis).x),"actual tiled masonry has matching wrap pixels")
	# Not a new ACCEPTED rectangle: remove one torn shader cap in memory and
	# the corresponding end must return as an error at any world coordinate.
	var torn: FoundationFace
	for node in world.find_children("FoundationFace","",true,false):
		if node is FoundationFace and node.damaged_right:
			torn=node
			break
	check(torn!=null,"a real fractured road edge is exercised")
	if torn:
		observations.clear()
		var saved := torn.damaged_right
		torn.damaged_right=false
		torn._refresh_damage()
		audit_run_ends()
		check(observations.any(func(o: Dictionary) -> bool: return o.room=="r4" and o.kind=="run end"),"removing a torn edge exposes an unfinished R4 end")
		torn.damaged_right=saved
		torn._refresh_damage()
	# Both eras must be inspected while their actual component is visible.
	var room=world.rooms[&"r6"]
	for hatch: HatchTrap in [room.hatch,room.memory_hatch]:
		observations.clear()
		hatch.chute.hide()
		audit_run_ends()
		var era: String=LAYERS[hatch.layer_id]
		check(observations.filter(func(o: Dictionary) -> bool: return o.room=="r6" and o.layer==era and o.kind=="run end").size()==2,"missing fixed jambs exposes both hatch banks in "+era)
		hatch.chute.show()
		hatch.is_open=true
		hatch._refresh()
		observations.clear()
		audit_run_ends()
		check(observations.is_empty(),"open hatch retains permanent joins in "+era)
		hatch.close()
	world.queue_free()
	await process_frame
	print("SURFACE JOIN CHECKS ","PASSED" if failures.is_empty() else "FAILED"," (",checks,"), failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
