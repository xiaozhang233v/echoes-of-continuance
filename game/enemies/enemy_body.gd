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
	var hit := KinematicCollision2D.new()
	if not body.test_move(body.global_transform.translated(Vector2(0, -1)), Vector2(direction * gap, 0), hit):
		return false
	var other := hit.get_collider() as Node
	return other != null and other.is_in_group(GROUP)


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
	body.add_collision_exception_with(player)
	player.add_collision_exception_with(body)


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
