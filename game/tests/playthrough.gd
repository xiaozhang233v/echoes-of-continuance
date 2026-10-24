extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var world = load("res://opening/opening.tscn").instantiate()
	world.testing = true
	root.add_child(world)
	world.add_child(load("res://verification.gd").new())
