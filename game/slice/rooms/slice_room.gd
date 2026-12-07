class_name SliceRoom
extends Node2D
## One room of the vertical slice. Builds its graybox in [method build],
## reacts to triggers and interactables, and resets its stage state when Elias
## respawns at its entry. Entering the room's x range frames the
## camera on [member frame_rect].

const SlidingDoor := preload("res://slice/props/sliding_door.gd")

var sliding_door: SlidingDoor
var world: SliceWorld
var b: SliceBuilder
var room_id: StringName
var data: Dictionary
var frame_rect := Rect2()
var x0 := 0.0
var x1 := 0.0
var ground := 0.0
var depth: RoomDepth
var _entry_trigger: SliceTrigger
var _staff: Array[BehaviorModel] = []
var _hint_target: Node2D
var _hint_on_arrive := Callable()
var _hint_previous_target: Node2D
var _hint_previous_bounds := Rect2()
var _hint_move_scale := 1.0
var _past_done := false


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
	if sliding_door:
		sliding_door.check_fights(false)
		world.ready.connect(func() -> void: world.player.died.connect(_restore_hint_camera), CONNECT_ONE_SHOT)
	if depth == null:
		enable_depth()
	_entry_trigger = trigger(Rect2(x0, -2000, x1 - x0, 4000), _on_entered, 3, false)
	_entry_trigger.id = StringName("enter_" + str(id))
	_entry_trigger.use_body_center = true


## Override: geometry, dressing, triggers, interactables, enemies.
func build() -> void:
	pass


func _span_in_room(span: Dictionary) -> bool:
	var center_x: float = (span.x0 + span.x1) * 0.5
	return center_x >= x0 and center_x < x1


func enable_depth() -> RoomDepth:
	depth = RoomDepth.new()
	depth.process_mode = Node.PROCESS_MODE_ALWAYS
	depth.name = "RoomDepth"
	add_child(depth)
	depth.setup(world, x0, x1, ground, b.floor_spans.filter(_span_in_room), b.ceiling_spans.filter(_span_in_room))
	for face: FoundationFace in world.find_children("FoundationFace", "", true, false):
		var slab := face.get_parent()
		if not slab.has_meta("walkable_surface_y"):
			continue
		var group := SliceBuilder.MEMORY if face.memory else SliceBuilder.PRESENT
		for plane in depth.planes:
			if plane.group != group or plane.front_y != slab.get_meta("walkable_surface_y"):
				continue
			if face.area.position.x >= plane.area.position.x and face.area.end.x <= plane.area.end.x:
				face.draw_road = false
				face.queue_redraw()
				if not face.memory and face.top_lip > 0:
					plane.copy_floor_edges(face.material)
				break
	return depth


## Override: called when Elias enters the room's x range.
func entered() -> void:
	pass


## Completion belongs to this room and survives its checkpoint resets.
func update_past_hint() -> void:
	if _past_done or room_id not in [&"r4", &"r5", &"r7"]:
		return
	if world.current_layer == 1:
		_past_done = true
		world.hud.clear_head(&"past")
	else:
		world.hud.show_head(&"past", tr("PAST_HINT"))


## Rewind only this room's triggers, actors and encounter progress.
func reset_room() -> void:
	# Latch cleared fights before their enemies and encounter flags reset.
	if sliding_door:
		sliding_door.check_fights(false)
	_restore_hint_camera()
	for zone in world.triggers:
		if zone != _entry_trigger and is_ancestor_of(zone):
			zone.rearm()
	for spot in world.interactables:
		if is_ancestor_of(spot):
			spot.enabled = true
	for actor in world.enemies:
		if is_instance_valid(actor) and actor.home.x >= x0 and actor.home.x < x1:
			world.cleared_encounters.erase(actor.encounter)
			actor.reset_enemy()
	for node in world.get_children():
		if node is SmokeCloud or node is ArcField or node is HoundVariant.Slug or node is HoundVariant.Canister or node is PulseBolt:
			if node.global_position.x >= x0 and node.global_position.x < x1:
				node.queue_free()
				world.remove_child(node)
	world.active_encounter = &""
	for model in _staff:
		model.restart()


func add_staff(model: BehaviorModel) -> void:
	_staff.append(model)
	world.add_child(model)


## Explicit room starts register the entry before the first visible frame.
func enter_at_spawn() -> void:
	_entry_trigger.rearm()
	_entry_trigger.test(world.player.hurt_rect(), world.current_layer)


func _on_entered(_trigger: SliceTrigger) -> void:
	if world.room_wipe_active or world.death_timer >= 0.0 or world.player.health <= 0:
		return
	if sliding_door:
		sliding_door.check_fights(false)
	var from := world.current_room
	if from == &"" or from == room_id:
		world.camera.bounds = frame_rect
		world.current_room = room_id
		if from == &"":
			world.camera.snap_to_target()
		entered()
		update_past_hint()
		return
	var previous: SliceRoom = (world as VerticalSlice).rooms[from]
	world.play_room_wipe(func() -> void:
		previous._restore_hint_camera()
		world.hud.clear_head()
		world.camera.bounds = frame_rect
		world.current_room = room_id
		world.camera.snap_to_target()
		world.camera.reset_physics_interpolation()
		world.camera.force_update_scroll()
		entered()
		update_past_hint()
		world.room_changed.emit(from, room_id))


## Briefly frames a remote mechanism, restoring the camera and movement after.
func hint_camera(at: Vector2, seconds: float, on_arrive := Callable(), still_opening := Callable()) -> void:
	if world.reduced_motion or world.testing or world.current_room != room_id:
		if on_arrive.is_valid():
			on_arrive.call()
		return
	_restore_hint_camera()
	_hint_previous_target = world.camera.target
	_hint_previous_bounds = world.camera.bounds
	_hint_move_scale = world.player.move_speed_scale
	var focus := Node2D.new()
	add_child(focus)
	focus.global_position = at
	_hint_target = focus
	world.camera.target = focus
	# Doors sit at room edges; normal room framing would crop the hint.
	world.camera.bounds = Rect2()
	world.player.move_speed_scale = 0.0
	if on_arrive.is_valid():
		_hint_on_arrive = on_arrive
		var timeout := get_tree().create_timer(0.8, false, true)
		while timeout.time_left > 0.0 and world.camera.get_screen_center_position().distance_to(at) > 8.0:
			await get_tree().physics_frame
			if not is_instance_valid(focus) or _hint_target != focus:
				return
		_finish_hint_pan()
	while still_opening.is_valid() and still_opening.call():
		await get_tree().physics_frame
		if not is_instance_valid(focus) or _hint_target != focus:
			return
	await get_tree().create_timer(seconds, false).timeout
	if is_instance_valid(focus) and _hint_target == focus:
		_restore_hint_camera()


func _finish_hint_pan() -> void:
	if _hint_on_arrive.is_valid():
		_hint_on_arrive.call()
		_hint_on_arrive = Callable()


func _restore_hint_camera() -> void:
	if not is_instance_valid(_hint_target):
		return
	# Leaving mid-pan must still release the powered door.
	_finish_hint_pan()
	if sliding_door:
		sliding_door.finish_opening()
	world.camera.target = _hint_previous_target if is_instance_valid(_hint_previous_target) else world.player
	world.camera.bounds = _hint_previous_bounds
	world.player.move_speed_scale = _hint_move_scale
	_hint_target.queue_free()
	_hint_target = null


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


func checkpoint_trigger(id: StringName, at: Vector2, area: Rect2, layers := 3) -> SliceTrigger:
	world.checkpoint_positions[id] = at
	return trigger(area, func(_zone: SliceTrigger) -> void: world.reach_checkpoint(id), layers)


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
func partition(x: float, floor_y: float, ceiling_y: float, door := true, bits := 3, pillar_z := -2) -> void:
	var opening := SliceLayout.DOOR_HEIGHT if door else 0.0
	var rect := Rect2(x - SliceLayout.WALL / 2.0, ceiling_y - 60.0, SliceLayout.WALL, (floor_y - opening) - (ceiling_y - 60.0))
	world.add_solid(rect, bits)
	b.pillar(x, floor_y, ceiling_y, pillar_z)
