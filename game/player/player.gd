class_name EchoPlayer
extends CharacterBody2D
signal health_changed(value: int)
signal died
@export var speed := 250.0
@export var jump_speed := 470.0
@export var gravity := 1350.0
var health := 5
var facing := 1
var controls_enabled := true
var invulnerability := 0.0
var animation_time := 0.0
var combo_step := 0
var attack_time := 0.0
var attack_queued := false
var hit_targets: Array[int] = []
var current_layer := 0
var previous_jump := false
var hurt_flash := 0.0
const MAX_HEALTH := 5
const BODY_SIZE := Vector2(24, 48)

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var shape := CollisionShape2D.new()
	shape.name = "BodyShape"
	var rectangle := RectangleShape2D.new()
	rectangle.size = BODY_SIZE
	shape.shape = rectangle
	add_child(shape)

func _physics_process(delta: float) -> void:
	animation_time += delta
	invulnerability = maxf(0, invulnerability - delta)
	hurt_flash = maxf(0, hurt_flash - delta)
	if health <= 0:
		queue_redraw()
		return
	var axis := Input.get_axis("move_left", "move_right") if controls_enabled else 0.0
	velocity.x = move_toward(velocity.x, axis * speed, delta * 1900)
	if axis != 0:
		facing = 1 if axis > 0 else -1
	var jumping := Input.is_action_pressed("jump")
	if controls_enabled and jumping and not previous_jump and is_on_floor():
		velocity.y = -jump_speed
	previous_jump = jumping
	if not is_on_floor():
		velocity.y += gravity * delta
	move_and_slide()
	queue_redraw()

func take_damage(amount: int) -> void:
	if amount <= 0 or health <= 0 or invulnerability > 0:
		return
	health = maxi(0, health - amount)
	invulnerability = 0.8
	hurt_flash = 0.2
	health_changed.emit(health)
	if health == 0:
		died.emit()

func _draw() -> void:
	var cyan := Color("82dfdb") if current_layer == 0 else Color("edb7f8")
	var suit := Color("b8c5c4")
	if hurt_flash > 0:
		suit = Color("ff796d")
	var step := sin(animation_time * 14) * 6 if absf(velocity.x) > 20 and is_on_floor() else 0.0
	var breath := sin(animation_time * 2.2) * 0.7
	draw_line(Vector2(-5, 7), Vector2(-6 + step, 23), Color("384d58"), 7)
	draw_line(Vector2(5, 7), Vector2(6 - step, 23), Color("6a7c80"), 7)
	draw_colored_polygon(PackedVector2Array([Vector2(-11,-12),Vector2(10,-12),Vector2(12,12),Vector2(-13,14)]), Color("314a53"))
	draw_rect(Rect2(-8,-13 + breath,16,20), suit)
	draw_line(Vector2(-9,-9),Vector2(-12,7 + step / 2),Color("839595"),5)
	draw_line(Vector2(9,-9),Vector2(12,7 - step / 2),suit,5)
	draw_rect(Rect2(-7,-24 + breath,14,12),Color("d4c4ae"))
	draw_rect(Rect2(-7,-24 + breath,14,4),Color("283c47"))
	draw_line(Vector2(facing * 3,-18 + breath),Vector2(facing * 8,-18 + breath),cyan,2)
	draw_rect(Rect2(-3,-8,6,4),cyan)
	draw_circle(Vector2(facing * 12,6),3,cyan)
