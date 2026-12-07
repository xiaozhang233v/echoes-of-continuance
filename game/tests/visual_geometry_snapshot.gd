extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var world = load("res://slice/vertical_slice.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	var solids: Array[String] = []
	for node in world.get_children():
		if node is StaticBody2D and node.has_meta("rect"):
			solids.append(str(node.get_meta("rect")) + "|" + str(node.collision_layer))
	solids.sort()
	print("GEOMETRY_SNAPSHOT ", JSON.stringify(solids))
	world.queue_free()
	await process_frame
	quit(0)
