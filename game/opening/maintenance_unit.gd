class_name MaintenanceUnit
extends CharacterBody2D
var health := 5
var layer_id := 0
var home_x := 0.0
var world: Node2D
var direction := -1
var pulse := 0.0
var hurt_time := 0.0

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
	if health <= 0 or not visible:
		queue_redraw()
		return
	if absf(position.x - home_x) > 110:
		direction = -1 if position.x > home_x else 1
	velocity.x = direction * 50 if hurt_time <= 0 else 0.0
	velocity.y += delta * 1350
	move_and_slide()
	if is_on_wall(): direction *= -1
	if world.player.position.distance_to(position) < 38:
		world.player.take_damage(1,global_position)
	queue_redraw()

func take_damage(amount: int) -> void:
	health = maxi(0,health - amount)
	if health == 0: collision_layer = 0
	hurt_time = 0.15
	queue_redraw()

func reset_unit() -> void:
	health = 5
	collision_layer = 1 << layer_id
	position = Vector2(home_x,586)
	velocity = Vector2.ZERO
	hurt_time = 0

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

