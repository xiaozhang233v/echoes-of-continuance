extends Node2D
## Shared side-view stairs: jump to board, automatic switchback, S to drop.
## Only player collision exceptions change; both eras retain the same geometry.
const Layout = preload("res://opening/facility_layout.gd")
const MATERIALS = preload("res://assets/environment/facility-v7/materials-v027.png")
var world: Node2D
var solids: Array[StaticBody2D] = []
enum Route { GROUND, LOWER, UPPER, AIR, DROP }
var route := -1
var drop_held := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func setup(owner_world: Node2D) -> void:
	world = owner_world
	z_index = -1
	for i in Layout.STAIR_RUNS.size():
		var run: Vector4 = Layout.STAIR_RUNS[i]
		var a := Vector2(run.x,run.y)
		var b := Vector2(run.z,run.w)
		var body = world.create_slab([a,b,b+Vector2(0,11),a+Vector2(0,11)],3,StringName("STAIR-%d" % i))
		add_surface(body)
	for i in Layout.STAIR_LANDINGS.size():
		var body = world.create_floor(Layout.STAIR_LANDINGS[i],3)
		body.set_meta("structure_id",StringName("STAIR-LANDING-%d" % i))
		add_surface(body)
	select_route(0)

func add_surface(body: StaticBody2D) -> void:
	body.set_meta("service_stair",true)
	var shape: CollisionShape2D = body.get_child(0)
	shape.one_way_collision = true
	shape.one_way_collision_margin = 4.0
	solids.append(body)

func select_route(next: int) -> void:
	if route == next: return
	route = next
	for i in solids.size():
		var enabled := route != Route.DROP and (i>=2 or route==Route.AIR or route==i+1)
		if enabled:
			world.player.remove_collision_exception_with(solids[i])
		else:
			world.player.add_collision_exception_with(solids[i])

func synchronize_input() -> void:
	drop_held = Input.is_action_pressed("stairs_down")

func reset() -> void:
	route = -1
	select_route(Route.GROUND)
	synchronize_input()

func at_landing(rect: Rect2) -> bool:
	var foot: Vector2 = world.player.position+Vector2(0,24)
	return world.player.is_on_floor() and absf(foot.y-rect.position.y)<2 and foot.x>=rect.position.x and foot.x<=rect.end.x

func at_entrance() -> bool:
	var foot: Vector2 = world.player.position+Vector2(0,24)
	var base: Vector4 = Layout.STAIR_RUNS[0]
	return world.player.is_on_floor() and absf(foot.y-base.y)<3 and foot.x>=base.x-55 and foot.x<=base.x+35

func supporting_surface() -> int:
	for i in world.player.get_slide_collision_count():
		var hit: KinematicCollision2D = world.player.get_slide_collision(i)
		if hit.get_normal().dot(Vector2.UP)>0.7:
			return solids.find(hit.get_collider())
	return -1

func advance() -> void:
	var player = world.player
	var pressed := Input.is_action_pressed("stairs_down")
	var drop_requested: bool = (pressed and not drop_held) or world.pending_actions.has(&"stairs_down")
	drop_held = pressed
	var foot: Vector2 = player.position+Vector2(0,24)
	var outside: bool = foot.x<Layout.STAIR_LANDINGS[1].position.x-24 or foot.x>Layout.STAIR_LANDINGS[0].end.x+24
	var support := supporting_surface() if player.is_on_floor() else -1
	if route == Route.DROP:
		# A drop lasts until solid ground; it cannot be recaptured by the lower flight.
		# Consume buffered/coyote jumps as well as simultaneous S + Space.
		player.jump_buffer_remaining = 0
		player.coyote_remaining = 0
		player.previous_jump = Input.is_action_pressed("jump")
		if player.is_on_floor() and support<0 or outside:
			select_route(Route.GROUND)
		return
	if outside or player.is_on_floor() and foot.y>=Layout.STAIR_RUNS[0].y-2:
		select_route(Route.GROUND)
	elif player.is_on_floor():
		if at_landing(Layout.STAIR_LANDINGS[0]) or support==2 or support==3:
			select_route(Route.UPPER)
		elif support>=0:
			select_route(support+1)
		elif route!=Route.LOWER and route!=Route.UPPER:
			# Floor snapping can report on_floor without a slide collision.
			# Keep the current flight during those descending contact frames.
			select_route(Route.GROUND)
	elif route!=Route.GROUND or player.velocity.y<0:
		# One-way surfaces accept a descending jump, without blocking heads from below.
		select_route(Route.AIR)
	if player.can_act() and drop_requested and player.is_on_floor() and (support>=0 or route==Route.LOWER or route==Route.UPPER):
		select_route(Route.DROP)
		player.velocity.y = maxf(player.velocity.y,60)
		player.jump_buffer_remaining = 0
		player.coyote_remaining = 0
		player.previous_jump = Input.is_action_pressed("jump")

func prompt() -> String:
	if not world.player.can_act(): return ""
	if at_entrance(): return world.tr("STAIRS_ENTER")
	if route==Route.LOWER or route==Route.UPPER: return world.tr("STAIRS_WALK")
	return ""

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(world): return
	draw_stairs(world.current_layer==1)

func quad(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),color)

func stair_surface(points: PackedVector2Array, memory: bool) -> void:
	var face := Color("919b9e") if memory else Color("354047")
	draw_colored_polygon(points,face)
	var bounds := Rect2(points[0],Vector2.ZERO)
	for point in points: bounds = bounds.expand(point)
	var source := Rect2(170 if memory else 938,200,420,210)
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	for point in points:
		uvs.append((source.position+(point-bounds.position)/bounds.size*source.size)/MATERIALS.get_size())
		colors.append(Color(face,0.22))
	draw_polygon(points,colors,uvs,MATERIALS)

func draw_stairs(memory: bool) -> void:
	var face := Color("919b9e") if memory else Color("354047")
	var edge := Color("c8cdca") if memory else Color("899796")
	var shadow := Color("43535a") if memory else Color("1b262c")
	var rail := Color("a4997e") if memory else Color("625e51")
	var rail_edge := Color("c1b79d") if memory else Color("88806b")
	# These eleven-pixel stringers follow the same endpoints as the support bodies.
	for run: Vector4 in Layout.STAIR_RUNS:
		var a := Vector2(run.x,run.y)
		var b := Vector2(run.z,run.w)
		# The offset shadow is decorative; tread points and support bodies stay shared.
		var offset := Vector2(5,8)
		draw_colored_polygon(PackedVector2Array([a+offset,b+offset,b+offset+Vector2(0,13),a+offset+Vector2(0,13)]),Color(0.018,0.028,0.036,0.18 if memory else 0.42))
		stair_surface(PackedVector2Array([a,b,b+Vector2(0,11),a+Vector2(0,11)]),memory)
		draw_line(a+Vector2(0,10),b+Vector2(0,10),shadow,2,true)
		draw_line(a+Vector2(0,6),b+Vector2(0,6),face.lightened(0.08),0.8,true)
		for i in 14:
			var p := a.lerp(b,float(i)/14)
			var q := a.lerp(b,float(i+1)/14)
			var nose := Vector2(q.x,p.y)
			# Thin horizontal noses and dark risers remain a flat side elevation.
			draw_line(p+Vector2(0,3),nose+Vector2(0,3),shadow,2,true)
			draw_line(p,nose,edge,2,false)
			draw_line(nose,q,face.darkened(0.2),2,true)
			if i%2 == 0:
				draw_rect(Rect2(p-Vector2(3,1),Vector2(6,6)),shadow)
				draw_line(p-Vector2(0,31),p+Vector2(0,3),rail,2.2,true)
				draw_circle(p+Vector2(0,2),0.8,edge.darkened(0.2))
		var top_a := a-Vector2(0,32)
		var top_b := b-Vector2(0,32)
		draw_line(top_a+Vector2(0,2),top_b+Vector2(0,2),shadow,3,true)
		draw_line(top_a,top_b,rail,2.4,true)
		draw_line(top_a-Vector2(0,0.6),top_b-Vector2(0,0.6),rail_edge,0.7,true)
	# Short brackets attach each landing to the back wall without suggesting a new route.
	for landing: Rect2 in Layout.STAIR_LANDINGS:
		for x in [landing.position.x+15,landing.end.x-15]:
			var top := Vector2(x,landing.end.y)
			draw_rect(Rect2(top-Vector2(5,0),Vector2(10,48)),shadow)
			draw_line(top+Vector2(0,42),top+Vector2(-25,3),face.darkened(0.12),4,true)
			draw_line(top+Vector2(1,40),top+Vector2(-23,4),edge.darkened(0.3),0.8,true)
			for y in [7,40]: draw_circle(top+Vector2(0,y),1,edge.darkened(0.25))
		stair_surface(PackedVector2Array([landing.position,Vector2(landing.end.x,landing.position.y),landing.end,Vector2(landing.position.x,landing.end.y)]),memory)
		draw_line(landing.position,Vector2(landing.end.x,landing.position.y),edge,2,true)
		draw_line(Vector2(landing.position.x,landing.end.y-1),landing.end,shadow,2,true)
		for x in [landing.position.x+5,landing.end.x-5]:
			draw_rect(Rect2(x,landing.position.y+3,3,4),edge.darkened(0.25))
	var turn: Rect2 = Layout.STAIR_LANDINGS[0]
	var corner := Vector2(turn.end.x,turn.position.y)
	draw_line(Vector2(turn.position.x,turn.position.y-32),corner-Vector2(0,32),rail,2.4,true)
	draw_line(corner-Vector2(0,32),corner+Vector2(0,7),rail,2.4,true)
	draw_rect(Rect2(corner-Vector2(4,0),Vector2(8,8)),shadow)
	draw_circle(corner+Vector2(0,4),1,edge)
	if not memory:
		# Restrained wear is attached to construction joints, never scattered over the treads.
		for run: Vector4 in Layout.STAIR_RUNS:
			var joint := Vector2(run.x,run.y).lerp(Vector2(run.z,run.w),0.57)+Vector2(0,6)
			draw_line(joint,joint+Vector2(12,-5),Color("7b7667"),1,true)
