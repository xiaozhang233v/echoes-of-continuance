class_name SliceRoom
extends Node2D
## One room of the vertical slice. Builds its graybox in [method build],
## reacts to triggers and interactables, and resets its stage state when Elias
## respawns at one of its checkpoints. Entering the room's x range frames the
## camera on [member frame_rect].

var world: SliceWorld
var b: SliceBuilder
var room_id: StringName
var data: Dictionary
var frame_rect := Rect2()
var x0 := 0.0
var x1 := 0.0
var ground := 0.0


func setup(owner_world: SliceWorld, builder: SliceBuilder, id: StringName) -> void:
	world = owner_world
	b = builder
	room_id = id
	data = SliceLayout.room(id)
	x0 = data.x0
	x1 = data.x1
	ground = data.ground
	frame_rect = SliceLayout.frame(id)
	build()
	var entry := trigger(Rect2(x0, -2000, x1 - x0, 4000), _on_entered, 3, false)
	entry.id = StringName("enter_" + str(id))
	world.respawned.connect(_on_respawned)


## Override: geometry, dressing, triggers, interactables, enemies.
func build() -> void:
	pass


## Override: called when Elias enters the room's x range.
func entered() -> void:
	pass


## Override: called after Elias respawns at [param checkpoint].
func on_respawn(_checkpoint: StringName) -> void:
	pass


func _on_entered(_trigger: SliceTrigger) -> void:
	world.camera.bounds = frame_rect
	world.current_room = room_id
	entered()


func _on_respawned(checkpoint: StringName) -> void:
	if world.current_room == room_id or str(checkpoint).begins_with(str(room_id)):
		on_respawn(checkpoint)


## Adds a trigger rectangle (world space) calling [param callback](trigger).
func trigger(rect: Rect2, callback: Callable, layers := 3, once := true) -> SliceTrigger:
	var zone := SliceTrigger.new()
	zone.rect = rect
	zone.layers = layers
	zone.once = once
	zone.entered.connect(callback)
	add_child(zone)
	world.register(zone)
	return zone


## Adds an E-usable spot calling [param callback](interactable).
func interactable(id: StringName, at: Vector2, prompt: String, callback: Callable, layers := 1, radius := 110.0) -> SliceInteractable:
	var spot := SliceInteractable.new()
	spot.id = id
	spot.prompt = prompt
	spot.position = at
	spot.layers = layers
	spot.radius = radius
	spot.used.connect(callback)
	add_child(spot)
	world.register(spot)
	return spot


## Spawns an enemy scene at [param at] in [param encounter].
func enemy(scene: PackedScene, at: Vector2, encounter: StringName, extra := {}) -> Node:
	var node := scene.instantiate()
	node.position = at
	node.set("encounter", encounter)
	for key: String in extra:
		node.set(key, extra[key])
	world.add_child(node)
	world.register(node)
	return node


## A partition between rooms: wall above a door-height opening, drawn as a
## kit pillar from the floor to the ceiling (the door piece stands in front).
func partition(x: float, floor_y: float, ceiling_y: float, door := true, bits := 3) -> void:
	var opening := SliceLayout.DOOR_HEIGHT if door else 0.0
	var rect := Rect2(x - SliceLayout.WALL / 2.0, ceiling_y - 60.0, SliceLayout.WALL, (floor_y - opening) - (ceiling_y - 60.0))
	world.add_solid(rect, bits)
	b.pillar(x, floor_y, ceiling_y)
