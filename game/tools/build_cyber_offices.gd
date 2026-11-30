extends SceneTree
func _initialize() -> void: call_deferred("run")
func ownership(node: Node,root_node: Node) -> void:
	for child in node.get_children():
		child.owner=root_node
		ownership(child,root_node)
func run() -> void:
	var target:="res://assets/environment/cyber_offices"
	DirAccess.make_dir_recursive_absolute(target)
	for variant in 3:
		for era in 2:
			var model:=CyberOfficeModel.new()
			model.memory=era==1
			model.variant=variant
			model.name=["Operations","Briefing","Records"][variant]
			model.build()
			ownership(model,model)
			var scene:=PackedScene.new()
			if scene.pack(model)!=OK: quit(1); return
			var file:=target+"/%s_%s.tscn" % [["operations","briefing","records"][variant],"memory" if era==1 else "present"]
			if ResourceSaver.save(scene,file)!=OK: quit(1); return
			print("MODEL SAVED ",file)
			model.free()
	quit()
