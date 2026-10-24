extends Node2D
## Boardable service shuttle: one shared bay, operational only in the live Memory reconstruction.
const DOCK := Vector2(1290,520)
const FAR_X := 1618.0
const SIZE := Vector2(104,14)
const SPEED := 160.0
const ACCELERATION := 480.0
const DWELL := 0.9
var world: Node2D
var deck: AnimatableBody2D
var direction := 1
var dwell := DWELL
var next_position := DOCK
var motion_speed := 0.0
var render_previous := DOCK
var render_current := DOCK
var artwork: Node2D

func setup(owner_world: Node2D) -> void:
	world = owner_world
	z_index = -6
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	deck = world.create_floor(Rect2(DOCK,SIZE),2,true)
	deck.set_meta("carrier",true)
	deck.set_meta("structure_id",&"TR-02")
	deck.z_index = -6
	artwork = load("res://opening/carrier_deck_art.gd").new()
	artwork.carrier = self
	deck.add_child(artwork)
	reset()

func reset() -> void:
	direction = 1
	dwell = DWELL
	next_position = DOCK
	motion_speed = 0
	render_previous = DOCK
	render_current = DOCK
	deck.sync_to_physics = false
	deck.position = DOCK
	PhysicsServer2D.body_set_state(deck.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,deck.global_transform)
	deck.sync_to_physics = true
	deck.reset_physics_interpolation()
	queue_redraw()

func advance(delta: float) -> void:
	render_previous = render_current
	render_current = deck.position
	if dwell > 0:
		dwell = maxf(0,dwell - delta)
		motion_speed = 0
	else:
		var target := FAR_X if direction == 1 else DOCK.x
		var distance := absf(target - deck.position.x)
		var desired := direction * minf(SPEED,sqrt(2.0 * ACCELERATION * distance))
		motion_speed = move_toward(motion_speed,desired,ACCELERATION * delta)
		next_position.x = move_toward(deck.position.x,target,absf(motion_speed) * delta)
		deck.position = next_position
		if is_equal_approx(next_position.x,target):
			direction *= -1
			dwell = DWELL
			motion_speed = 0
	queue_redraw()

func visual_position() -> Vector2:
	return render_previous.lerp(render_current,Engine.get_physics_interpolation_fraction())

func blocks_switch(rect: Rect2, target: int) -> bool:
	if target != 1: return false
	return rect.intersects(Rect2(deck.position,SIZE)) or rect.intersects(Rect2(next_position,SIZE))

func _process(_delta: float) -> void:
	artwork.visible = world.current_layer == 1
	artwork.queue_redraw()
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(world): return
	var memory: bool = world.current_layer == 1
	var steel := Color("6e7f88") if memory else Color("465761")
	var edge := Color("c4d0d6") if memory else Color("788d9b")
	# Rail, stops and wall brackets retain identical anchors across eras.
	for x in [1272,1390,1510,1632,1714]:
		draw_rect(Rect2(x,356,8,39),steel.darkened(0.4))
		draw_rect(Rect2(x - 4,358,16,6),steel)
		for y in [362,388]: draw_rect(Rect2(x + 2,y,3,3),edge)
	var spans := [Vector2(1264,476)] if memory else [Vector2(1264,46),Vector2(1416,324)]
	for span in spans:
		draw_rect(Rect2(span.x,370,span.y,9),steel.darkened(0.55))
		draw_rect(Rect2(span.x,370,span.y,3),steel)
		for x in range(int(span.x + 6),int(span.x + span.y),12): draw_rect(Rect2(x,377,3,3),steel)
	for x in [1264,1732]:
		draw_rect(Rect2(x,366,7,23),steel)
		draw_rect(Rect2(x + 1,370,3,7),edge if memory else edge.darkened(0.6))
	var caption := "TR-02 / TO ELECTRICAL BAY >" if memory else "TR-02 / CARRIER COLLAPSED"
	draw_string(ThemeDB.fallback_font,Vector2(1270,342),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,10,edge)
	if not memory:
		# The missing central rail and the deck at x1300 below tell one collapse story.
		draw_polyline(PackedVector2Array([Vector2(1308,374),Vector2(1324,393),Vector2(1356,399)]),steel,5)
		draw_polyline(PackedVector2Array([Vector2(1418,375),Vector2(1400,390),Vector2(1407,420)]),steel.darkened(0.3),3)
		var sway: float = sin(world.elapsed * 0.9) * 3
		draw_polyline(PackedVector2Array([Vector2(1330,397),Vector2(1328 + sway,425),Vector2(1340 + sway,440)]),Color("3b3730"),2)
