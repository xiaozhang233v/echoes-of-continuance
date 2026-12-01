class_name EnemyBody
extends RefCounted
## Body rules every enemy shares (design/quick-specs/enemy-solid-bodies-and-
## room-chase-2026-10-28.md, B and C3): enemies are solid to Elias and to each
## other in their own layer, nobody pushes anybody, nobody stands on a head,
## and the hound's pin is the one allowed overlap. Static helpers; each enemy
## calls them from its physics step.

## Group every enemy body joins (Elias's head and slide checks read it).
const GROUP := &"enemy_body"
## Elias's collision layer value (player.gd).
const PLAYER_LAYER := 4
## Bit of layer 0's enemy bodies; layer n uses FIRST_BIT + n.
const FIRST_BIT := 4


## Collision layer value of live enemy bodies in [param layer_id].
static func layer_bit(layer_id: int) -> int:
	return 1 << (FIRST_BIT + layer_id)


## Makes [param body] a live enemy body in [param layer_id]: it meets the
## world and other enemies; Elias is added per step by [method sync_mask].
static func make_solid(body: CharacterBody2D, layer_id: int) -> void:
	for other in body.get_collision_exceptions():
		if is_instance_valid(other) and other.is_in_group(GROUP): unghost(body,other)
	body.set_meta("pack_recovering",false)
	body.set_meta("pack_clear_ticks",{})
	if body.has_meta("pack_separation_direction"): body.remove_meta("pack_separation_direction")
	body.collision_layer = layer_bit(layer_id)
	body.collision_mask = (1 << layer_id) | layer_bit(layer_id)
	# A kinematic body's move reaches the physics space only next tick, so
	# two bodies moving in one tick see each other a tick late. Enemies move
	# after Elias: he always meets them where they are, and they fix the
	# rest themselves (after_move).
	body.process_physics_priority = 1
	if not body.is_in_group(GROUP):
		body.add_to_group(GROUP)


## Per physics step. A live body also stops at Elias while he is in its
## layer; a passable one (collision_layer 0: dead, falling) meets only the
## world, so nothing is blocked by it.
static func sync_mask(body: CharacterBody2D, layer_id: int, player_here: bool) -> void:
	if body.collision_layer == 0:
		body.collision_mask = 1 << layer_id
	else:
		body.collision_mask = (1 << layer_id) | layer_bit(layer_id) | (PLAYER_LAYER if player_here else 0)


## The room x range [param world] gives for an enemy spawned at [param home],
## or [param override] when it is set (C3: enemies never leave their room).
static func room(world: Node, home: Vector2, override: Vector2) -> Vector2:
	if override != Vector2.ZERO:
		return override
	if world.has_method("chase_span"):
		return world.chase_span(home)
	return Vector2(-INF, INF)


## Holds [param body]'s centre inside [param span] (the room shrunk by half
## its width).
static func keep_in(body: CharacterBody2D, span: Vector2) -> void:
	if body.global_position.x < span.x:
		body.global_position.x = span.x
		body.velocity.x = maxf(body.velocity.x, 0.0)
	elif body.global_position.x > span.y:
		body.global_position.x = span.y
		body.velocity.x = minf(body.velocity.x, 0.0)


## True for bodies that are heads nobody may stand on: enemies and Elias.
static func is_body(other: Object) -> bool:
	return other is Node and ((other as Node).is_in_group(GROUP) or other is EchoPlayer)


## Side (-1 or 1) [param body] slides to when its last move_and_slide left it
## standing on a head, else 0 (B4). It slides to the side its centre leans
## to, or the other side when a wall or body is right there.
static func head_side(body: CharacterBody2D) -> int:
	if not body.is_on_floor():
		return 0
	for i in body.get_slide_collision_count():
		var hit := body.get_slide_collision(i)
		var other := hit.get_collider() as Node2D
		if other == null or hit.get_normal().y > -0.5 or not is_body(other):
			continue
		var side := 1 if body.global_position.x >= other.global_position.x else -1
		if body.test_move(body.global_transform.translated(Vector2(0, -2)), Vector2(side * 6.0, 0)):
			side = -side
		return side
	return 0


## True when [param body]'s last move_and_slide pushed sideways into an
## enemy body (Elias's slide stops there, B5).
static func ran_into_enemy(body: CharacterBody2D) -> bool:
	for i in body.get_slide_collision_count():
		var hit := body.get_slide_collision(i)
		var other := hit.get_collider() as Node
		if other != null and other.is_in_group(GROUP) and absf(hit.get_normal().x) > 0.5:
			return true
	return false


## True when [param body]'s last move_and_slide touched [param other].
static func touched(body: CharacterBody2D, other: Object) -> bool:
	for i in body.get_slide_collision_count():
		if body.get_slide_collision(i).get_collider() == other:
			return true
	return false


## True when another enemy's body is within [param gap] px ahead of
## [param body] in [param direction]: a queued enemy stops instead of
## running in place against it (B8).
static func enemy_ahead(body: CharacterBody2D, direction: int, gap: float) -> bool:
	# Read this tick's scene poses as well as the physics snapshot. A follower
	# otherwise sees a moving neighbour one tick late and presses into it.
	var rect: Rect2=body.hurtbox()
	for other in body.get_tree().get_nodes_in_group(GROUP):
		if not _peer(body,other): continue
		var his: Rect2=other.hurtbox()
		if overlap(rect,his).y<=1 or (his.get_center().x-rect.get_center().x)*direction<=0: continue
		var distance: float=his.position.x-rect.end.x if direction>0 else rect.position.x-his.end.x
		if distance<=gap: return true
	var hit := KinematicCollision2D.new()
	if not body.test_move(body.global_transform.translated(Vector2(0, -1)), Vector2(direction * gap, 0), hit):
		return false
	var other := hit.get_collider() as Node
	return other != null and other.is_in_group(GROUP) and _peer(body,other)


static func _peer(body: CharacterBody2D,other: Node) -> bool:
	return body.collision_layer!=0 and other!=body and is_instance_valid(other) and other is CharacterBody2D and other.collision_layer!=0 and other.get("world")==body.get("world") and other.get("layer_id")==body.get("layer_id")


## Recover an existing same-floor penetration without the physics solver
## ejecting bodies vertically. Only the separating pair is temporarily
## passable; terrain and Elias remain solid. A stable priority/direction
## makes the rear bodies step out at <=240px/s instead of swapping sides.
## NAN means normal AI movement; finite values are this tick's recovery.
static func separation_speed(body: CharacterBody2D,delta: float) -> float:
	var rect: Rect2=body.hurtbox()
	var anchor: CharacterBody2D
	var crowded:=false
	var clear_ticks: Dictionary=body.get_meta("pack_clear_ticks",{})
	var tick:=Engine.get_physics_frames()
	for other in body.get_tree().get_nodes_in_group(GROUP):
		if other==body or not is_instance_valid(other): continue
		var his: Rect2=other.hurtbox()
		var o:=overlap(rect,his)
		var id:=other.get_instance_id()
		if body.get_collision_exceptions().has(other):
			if not _peer(body,other):
				unghost(body,other)
				clear_ticks.erase(id)
			elif o.x<=0.25 or o.y<=0.25:
				# The scene is already clear, but the physics snapshot may still
				# contain last tick's overlap. Re-enable after two syncs.
				if not clear_ticks.has(id): clear_ticks[id]=tick+2
				elif tick>=clear_ticks[id]:
					unghost(body,other)
					clear_ticks.erase(id)
			else: clear_ticks.erase(id)
		if not _peer(body,other) or o.x<=0.75 or o.y<minf(rect.size.y,his.size.y)*0.5 or absf(rect.end.y-his.end.y)>8: continue
		crowded=true
		clear_ticks.erase(id)
		ghost(body,other)
		var fixed: bool=other.action_state() in [&"pin",&"dormant"]
		if fixed or other.get_instance_id()>body.get_instance_id():
			if anchor==null or fixed or other.get_instance_id()>anchor.get_instance_id(): anchor=other
	body.set_meta("pack_recovering",crowded)
	body.set_meta("pack_clear_ticks",clear_ticks)
	if not crowded:
		if body.has_meta("pack_separation_direction"): body.remove_meta("pack_separation_direction")
		return NAN
	if anchor==null or body.action_state() in [&"pin",&"dormant",&"dead",&"gone",&"falling"]: return 0.0
	var his: Rect2=anchor.hurtbox()
	var direction:=signf(rect.get_center().x-his.get_center().x)
	if is_zero_approx(direction): direction=-1
	var span: Vector2=body.get("room_span")
	var left_space: float=rect.position.x-span.x if span!=Vector2.ZERO else INF
	var right_space: float=span.y-rect.end.x if span!=Vector2.ZERO else INF
	var needed_left: float=rect.end.x-his.position.x+1
	var needed_right: float=his.end.x-rect.position.x+1
	if body.has_meta("pack_separation_direction"):
		direction=body.get_meta("pack_separation_direction")
	else:
		if direction<0 and left_space<needed_left and right_space>=needed_right: direction=1
		elif direction>0 and right_space<needed_right and left_space>=needed_left: direction=-1
		if body.test_move(body.global_transform,Vector2(direction*4,0)) and not body.test_move(body.global_transform,Vector2(-direction*4,0)): direction=-direction
		body.set_meta("pack_separation_direction",direction)
	var needed: float=his.end.x-rect.position.x+1 if direction>0 else rect.end.x-his.position.x+1
	var available: float=right_space if direction>0 else left_space
	return direction*minf(240,minf(maxf(0,needed),maxf(0,available))/maxf(delta,0.001))


## Close only the free distance to the next body, rather than alternating
## full-speed steps and physics recovery against a slower moving leader.
static func follow_speed(body: CharacterBody2D,wanted: float,delta: float,gap := 10.0) -> float:
	if is_zero_approx(wanted) or delta<=0: return wanted
	var direction:=signf(wanted)
	var rect: Rect2=body.hurtbox()
	var available:=INF
	for other in body.get_tree().get_nodes_in_group(GROUP):
		if not _peer(body,other): continue
		var his: Rect2=other.hurtbox()
		if overlap(rect,his).y<=1 or (his.get_center().x-rect.get_center().x)*direction<=0: continue
		var distance: float=his.position.x-rect.end.x if direction>0 else rect.position.x-his.end.x
		available=minf(available,maxf(0,distance-gap))
	return direction*minf(absf(wanted),available/delta)


## A grounded pounce must not be launched through another live pack member.
static func enemy_between(body: CharacterBody2D,target: Node2D) -> bool:
	if body.get_meta("pack_recovering",false): return true
	var rect: Rect2=body.hurtbox()
	var direction:=signf(target.global_position.x-body.global_position.x)
	for other in body.get_tree().get_nodes_in_group(GROUP):
		if not _peer(body,other): continue
		var his: Rect2=other.hurtbox()
		var ahead: float=(his.get_center().x-body.global_position.x)*direction
		if ahead>0 and ahead<absf(target.global_position.x-body.global_position.x) and overlap(rect,his).y>1: return true
	return false


## One hound may vault a stationary gunner only into a free supported slot.
static func vault_landing_clear(body: CharacterBody2D,gunner: CharacterBody2D,direction: int) -> bool:
	if body.get_meta("pack_recovering",false): return false
	var gun: Rect2=gunner.hurtbox()
	var landing_x: float=gun.end.x+body.body_size.x/2+12 if direction>0 else gun.position.x-body.body_size.x/2-12
	var landing:=Rect2(Vector2(landing_x-body.body_size.x/2,gun.end.y-body.body_size.y),body.body_size)
	for other in body.get_tree().get_nodes_in_group(GROUP):
		if not _peer(body,other): continue
		if other is PatrolHound and other._pack_vault_target==gunner and other._step_hop_left>0: return false
		if other!=gunner and landing.grow(3).intersects(other.hurtbox()): return false
	var query:=PhysicsShapeQueryParameters2D.new()
	var box:=RectangleShape2D.new()
	box.size=landing.size-Vector2(0,2)
	query.shape=box
	query.transform=Transform2D(0,landing.get_center()-Vector2(0,1))
	query.collision_mask=(1<<body.layer_id)|PLAYER_LAYER
	query.exclude=[body.get_rid(),gunner.get_rid()]
	if not body.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty(): return false
	var ray:=PhysicsRayQueryParameters2D.create(Vector2(landing_x,gun.end.y-8),Vector2(landing_x,gun.end.y+30),1<<body.layer_id)
	return not body.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


static func wall_ahead(body: CharacterBody2D, direction: int) -> bool:
	var hit := KinematicCollision2D.new()
	return body.test_move(body.global_transform.translated(Vector2(0,-2)),Vector2(direction*5,0),hit) and absf(hit.get_normal().x)>0.5 and not is_body(hit.get_collider())


static func stationary_gunner_ahead(body: CharacterBody2D, direction: int) -> CharacterBody2D:
	var hit := KinematicCollision2D.new()
	if not body.test_move(body.global_transform.translated(Vector2(0,-1)),Vector2(direction*16,0),hit): return null
	var other := hit.get_collider() as HoundVariant
	if other and other.kind==HoundVariant.Kind.GUN and absf(other.get_real_velocity().x)<5: return other
	return null


## A pack shares detection, not an attack slot. A hurt front hound must not
## make the remaining room enemies forget an already discovered player.
static func pack_alerted(body: CharacterBody2D) -> bool:
	for other in body.get_tree().get_nodes_in_group(GROUP):
		if other==body or not is_instance_valid(other) or other.get("world")!=body.get("world") or other.get("encounter")!=body.get("encounter") or other.get("layer_id")!=body.get("layer_id"):
			continue
		if other.has_method("action_state") and other.action_state() in [&"chase",&"wait",&"tell",&"attack",&"hurt",&"stagger",&"recover"]:
			return true
	return false


static func step_height(body: CharacterBody2D, direction: int, maximum := 145.0) -> float:
	var feet: Vector2 = body.global_position+Vector2(0,body.body_size.y/2)
	var x: float = feet.x+direction*(body.body_size.x/2+18)
	var ray := PhysicsRayQueryParameters2D.create(Vector2(x,feet.y-maximum),Vector2(x,feet.y-8),1<<body.layer_id)
	ray.exclude=[body.get_rid()]
	var hit := body.get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty(): return 0
	var rise: float = feet.y-hit.position.y
	if body.test_move(body.global_transform,Vector2(0,-rise-12)): return 0
	if body.test_move(body.global_transform.translated(Vector2(0,-rise-12)),Vector2(direction*(body.body_size.x/2+25),0)): return 0
	return rise


## Direction (-1, 1, or 0 to stand) of one prowl step around [param center]
## within [param radius]: keeps [param current] until an end or a blocked
## way ([param can_step] takes a direction), then turns.
static func prowl_direction(x: float, center: float, radius: float, current: int, can_step: Callable) -> int:
	var open := func(dir: int) -> bool: return can_step.call(dir) and (center + dir * radius - x) * dir > 0.0
	if open.call(current):
		return current
	if open.call(-current):
		return -current
	return 0


## Lets [param body] and Elias pass through each other: the pin's overlap,
## or an overlap [method separate] is undoing.
static func ghost(body: PhysicsBody2D, player: PhysicsBody2D) -> void:
	if not body.get_collision_exceptions().has(player): body.add_collision_exception_with(player)
	if not player.get_collision_exceptions().has(body): player.add_collision_exception_with(body)


static func unghost(body: PhysicsBody2D, player: PhysicsBody2D) -> void:
	if body.get_collision_exceptions().has(player):
		body.remove_collision_exception_with(player)
	if player.get_collision_exceptions().has(body):
		player.remove_collision_exception_with(body)


## Overlap (x, y) of two boxes; a side <= 0 means they are apart.
static func overlap(a: Rect2, b: Rect2) -> Vector2:
	return Vector2(minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x), minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y))


## After [param body]'s move (box [param rect]), outside a pin. Ending a
## little inside Elias (he moved this tick too) it steps straight back out
## along the shallower side; still leaving a pin against a wall it keeps
## sliding out sideways through him. Elias is never the one moved (B6, B9).
static func after_move(body: CharacterBody2D, player: EchoPlayer, rect: Rect2) -> void:
	if not is_instance_valid(player):
		return
	var ghosted := body.get_collision_exceptions().has(player)
	var o := overlap(rect, player.hurt_rect())
	var here := body.collision_layer != 0 and (body.collision_mask & PLAYER_LAYER) != 0
	if not here or o.x <= 0.5 or o.y <= 0.5:
		if ghosted:
			unghost(body, player)
		return
	var his := player.hurt_rect()
	var dir_x := 1 if rect.get_center().x >= his.get_center().x else -1
	if ghosted:
		_slide_out(body, dir_x, 8.0)
		return
	ghost(body, player)
	if o.y < o.x:
		body.move_and_collide(Vector2(0, (o.y + 0.1) * (-1 if rect.get_center().y < his.get_center().y else 1)))
	else:
		body.move_and_collide(Vector2(dir_x * (o.x + 0.1), 0))
	unghost(body, player)


## The pin is over: [param body] (box [param rect], ghosted to Elias) steps
## out beside him at once on [param side]. Against a wall it stays ghosted
## and [method after_move] slides it out over the next ticks.
static func unpin(body: CharacterBody2D, player: EchoPlayer, rect: Rect2, side: int) -> void:
	if not is_instance_valid(player):
		return
	var o := overlap(rect, player.hurt_rect())
	if o.x > 0.0 and o.y > 0.0:
		var needed := (player.hurt_rect().end.x - rect.position.x if side > 0 else rect.end.x - player.hurt_rect().position.x) + 0.1
		var hit := body.move_and_collide(Vector2(side * needed, 0))
		if hit != null and hit.get_travel().length() < needed - 0.5:
			return
	unghost(body, player)


static func _slide_out(body: CharacterBody2D, dir: int, step: float) -> void:
	var hit := body.move_and_collide(Vector2(dir * step, 0))
	if hit != null and hit.get_travel().length() < 0.5:
		body.move_and_collide(Vector2(-dir * step, 0))
