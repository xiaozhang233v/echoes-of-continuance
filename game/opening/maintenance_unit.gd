class_name MaintenanceUnit
extends CharacterBody2D
var health := 5
var layer_id := 0
var home_x := 0.0
var world: Node2D
var direction := -1
var pulse := 0.0
var hurt_time := 0.0
@export var windup_duration := 0.35
@export var strike_duration := 0.12
@export var recovery_duration := 0.65
var phase: StringName = &"patrol"
var phase_remaining := 0.0
var strike_hit := false

func _ready() -> void:
	collision_layer = 1 << layer_id
	collision_mask = 1 << layer_id
	var collision := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(38,42)
	collision.shape = rect
	add_child(collision)

func _physics_process(delta: float) -> void:
	pulse += delta
	hurt_time = maxf(0,hurt_time - delta)
	visible = world.current_layer == layer_id
	if position.y > 820:
		health = 0
		collision_layer = 0
	if health <= 0 or not visible:
		phase = &"patrol"
		phase_remaining = 0
		strike_hit = false
		velocity = Vector2.ZERO
		queue_redraw()
		return
	if phase == &"patrol":
		if absf(position.x - home_x) > 110:
			direction = -1 if position.x > home_x else 1
		if target_in_range(78,false) and is_on_floor():
			direction = 1 if world.player.global_position.x > global_position.x else -1
			if target_in_range(64,false):
				phase = &"windup"
				phase_remaining = windup_duration
				strike_hit = false
	else:
		phase_remaining = maxf(0,phase_remaining - delta)
		if phase_remaining <= 0:
			match phase:
				&"windup":
					phase = &"strike"
					phase_remaining = strike_duration
				&"strike":
					phase = &"recovery"
					phase_remaining = recovery_duration
				&"recovery":
					phase = &"patrol"
	if phase == &"strike" and not strike_hit and target_in_range(64,true):
		strike_hit = true
		world.player.take_damage(1,global_position)
	if phase == &"patrol" and is_on_floor() and not floor_ahead():
		direction *= -1
	if hurt_time > 0:
		velocity.x = move_toward(velocity.x,0,600 * delta)
	else:
		velocity.x = direction * 50 if phase == &"patrol" else 0.0
	velocity.y += delta * 1350
	move_and_slide()
	if is_on_wall() and phase == &"patrol": direction *= -1
	queue_redraw()

func target_in_range(reach: float, directional: bool) -> bool:
	var offset: Vector2 = world.player.global_position - global_position
	return world.player.health > 0 and absf(offset.x) <= reach and absf(offset.y) < 38 and (not directional or offset.x * direction >= 0) and world.has_line_of_sight(global_position)

func floor_ahead() -> bool:
	var origin := global_position + Vector2(direction * 25,16)
	var ray := PhysicsRayQueryParameters2D.create(origin,origin + Vector2(0,24),1 << layer_id)
	var ignored: Array[RID] = [get_rid()]
	for unit in world.units:
		if is_instance_valid(unit) and unit != self: ignored.append(unit.get_rid())
	ray.exclude = ignored
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func action_state() -> StringName:
	if health <= 0: return &"dead"
	if hurt_time > 0: return &"hurt"
	return phase

func take_damage(amount: int) -> void:
	if amount <= 0 or health <= 0: return
	health = maxi(0,health - amount)
	if health == 0: collision_layer = 0
	interrupt_attack(0.15)
	queue_redraw()

func interrupt_attack(duration: float) -> void:
	hurt_time = duration
	phase = &"recovery"
	phase_remaining = recovery_duration
	strike_hit = false
	queue_redraw()

func stagger(hit_from: Vector2) -> void:
	if health <= 0: return
	interrupt_attack(0.3)
	var away := signf(global_position.x - hit_from.x)
	velocity.x = (away if away != 0 else direction) * 240.0
	velocity.y = minf(velocity.y,-65.0)

func reset_unit() -> void:
	health = 5
	collision_layer = 1 << layer_id
	position = Vector2(home_x,586)
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	direction = -1
	hurt_time = 0
	phase = &"patrol"
	phase_remaining = 0
	strike_hit = false

func _draw() -> void:
	if health <= 0:
		draw_rect(Rect2(-22,12,44,10),Color("455153"))
		draw_line(Vector2(-18,8),Vector2(4,20),Color("c89666"),3)
		return
	var body := Color("ffdfb4") if hurt_time > 0 else Color("8c735e")
	draw_circle(Vector2(-12,16),8,Color("293a40"))
	draw_circle(Vector2(12,16),8,Color("293a40"))
	draw_rect(Rect2(-20,-14,40,27),body)
	draw_rect(Rect2(-15,-10,30,10),Color("22343d"))
	draw_circle(Vector2(direction * 8,-5),3,Color("f3a86f"))
	draw_line(Vector2(0,-14),Vector2(5,-25),body,3)
	draw_circle(Vector2(5,-25),2,Color("f3a86f"))
	for i in health:
		draw_rect(Rect2(-18 + i * 8,-35,5,2),Color("f3a86f"))


	# Shape and motion communicate the attack window without requiring audio.
	if phase == &"windup":
		var amount := 1.0 - phase_remaining / maxf(windup_duration,0.001)
		var tip := Vector2(direction * (25 + amount * 14),-5)
		draw_line(Vector2(direction * 12,-5),tip,Color("ffdfb4"),4)
		draw_line(Vector2(-3,-52),Vector2(-3,-43),Color("ffdfb4"),3)
		draw_circle(Vector2(-3,-38),2,Color("ffdfb4"))
	elif phase == &"strike":
		draw_line(Vector2(direction * 12,-5),Vector2(direction * 64,-5),Color("ffdfb4"),6)
		var start_angle := -PI / 2 if direction == 1 else PI / 2
		draw_arc(Vector2(direction * 44,-5),17,start_angle,start_angle + PI,10,Color("ffdfb4"),3)
	elif phase == &"recovery":
		draw_line(Vector2(direction * 12,-5),Vector2(direction * 28,10),Color("8c735e"),4)
