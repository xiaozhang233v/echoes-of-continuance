class_name EchoPlayer
extends CharacterBody2D
signal health_changed(value: int)
signal died
@export var speed := 250.0
@export var jump_speed := 470.0
@export var gravity := 1350.0
@export var coyote_time := 0.10
@export var jump_buffer_time := 0.12
@export var jump_release_factor := 0.45
@export var hurt_duration := 0.18
@export var dodge_speed := 520.0
@export var dodge_duration := 0.22
@export var dodge_protection := 0.12
@export var dodge_cooldown := 0.8
@export var push_duration := 0.32
@export var push_cooldown := 0.9
var dodge_remaining := 0.0
var dodge_guard_remaining := 0.0
var dodge_cooldown_remaining := 0.0
var push_remaining := 0.0
var push_cooldown_remaining := 0.0
var coyote_remaining := 0.0
var jump_buffer_remaining := 0.0
var hurt_remaining := 0.0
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
var discard_platform_motion := false
var hurt_flash := 0.0
const MAX_HEALTH := 5
const BODY_SIZE := Vector2(24, 48)

func _ready() -> void:
	floor_snap_length = 8.0
	floor_constant_speed = true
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
	dodge_cooldown_remaining = maxf(0,dodge_cooldown_remaining - delta)
	push_cooldown_remaining = maxf(0,push_cooldown_remaining - delta)
	push_remaining = maxf(0,push_remaining - delta)
	dodge_guard_remaining = maxf(0,dodge_guard_remaining - delta)
	if dodge_remaining > 0:
		dodge_remaining = maxf(0,dodge_remaining - delta)
		if dodge_remaining == 0: cancel_dodge()
	invulnerability = maxf(0, invulnerability - delta)
	hurt_flash = maxf(0, hurt_flash - delta)
	hurt_remaining = maxf(0, hurt_remaining - delta)
	jump_buffer_remaining = maxf(0, jump_buffer_remaining - delta)
	var jumping := Input.is_action_pressed("jump")
	if health <= 0:
		previous_jump = jumping
		queue_redraw()
		return
	if is_on_floor() and velocity.y >= 0:
		coyote_remaining = coyote_time
	else:
		coyote_remaining = maxf(0,coyote_remaining - delta)
	var axis := Input.get_axis("move_left", "move_right") if can_act() else 0.0
	if dodge_remaining > 0:
		velocity.x = facing * dodge_speed
		coyote_remaining = 0
	elif hurt_remaining > 0:
		velocity.x = move_toward(velocity.x,0,delta * 450)
	else:
		var attack_scale := 0.65 if combo_step > 0 and is_on_floor() else 1.0
		velocity.x = move_toward(velocity.x,axis * speed * attack_scale,delta * 1900)
	if axis != 0 and combo_step == 0:
		facing = 1 if axis > 0 else -1
	if can_act() and jumping and not previous_jump:
		jump_buffer_remaining = jump_buffer_time
	if can_act() and jump_buffer_remaining > 0 and coyote_remaining > 0:
		velocity.y = -jump_speed * (1.0 if jumping else jump_release_factor)
		jump_buffer_remaining = 0
		coyote_remaining = 0
	if previous_jump and not jumping and velocity.y < -jump_speed * jump_release_factor:
		velocity.y = -jump_speed * jump_release_factor
	previous_jump = jumping
	if not is_on_floor():
		velocity.y += gravity * delta
	# A checkpoint teleports to fixed ground; discard only the previous platform's cached motion.
	# Ordinary jumps and Q transitions keep their normal platform inertia.
	var previous_platform_layers := platform_floor_layers
	if discard_platform_motion: platform_floor_layers = 0
	move_and_slide()
	platform_floor_layers = previous_platform_layers
	discard_platform_motion = false
	if dodge_remaining > 0 and is_on_wall(): cancel_dodge()
	advance_attack(delta)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump") and can_act():
		jump_buffer_remaining = jump_buffer_time
		get_viewport().set_input_as_handled()

func can_act() -> bool:
	return controls_enabled and health > 0 and hurt_remaining <= 0 and dodge_remaining <= 0 and push_remaining <= 0 and not get_tree().paused

func action_state() -> StringName:
	if health <= 0: return &"dead"
	if hurt_remaining > 0: return &"hurt"
	if dodge_remaining > 0: return &"dodge"
	if push_remaining > 0: return &"push"
	if combo_step > 0: return StringName("attack_%d" % combo_step)
	if not is_on_floor(): return &"rising" if velocity.y < 0 else &"falling"
	return &"running" if absf(velocity.x) > 10 else &"idle"

func synchronize_input() -> void:
	var jumping := Input.is_action_pressed("jump")
	# Reconcile a release during pause without replaying a buffered press.
	if previous_jump and not jumping and velocity.y < -jump_speed * jump_release_factor:
		velocity.y = -jump_speed * jump_release_factor
	previous_jump = jumping
	jump_buffer_remaining = 0
	attack_queued = false

func take_damage(amount: int, hit_from: Vector2 = Vector2.INF) -> void:
	if amount <= 0 or health <= 0 or invulnerability > 0 or dodge_guard_remaining > 0:
		return
	health = maxi(0, health - amount)
	invulnerability = 0.8
	hurt_flash = 0.2
	hurt_remaining = hurt_duration
	jump_buffer_remaining = 0
	cancel_dodge()
	cancel_push()
	cancel_attack()
	if hit_from.is_finite():
		var away := signf(global_position.x - hit_from.x)
		velocity.x = (away if away != 0 else -facing) * 180.0
		velocity.y = minf(velocity.y,-100.0)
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
	if dodge_remaining > 0:
		for i in 3:
			draw_line(Vector2(-facing * (18 + i * 7),-9 + i * 8),Vector2(-facing * (42 + i * 7),-9 + i * 8),Color(cyan,0.6),2)
	if push_remaining > 0:
		var reach := 24.0 + 42.0 * clampf((push_duration - push_remaining) / 0.12,0,1)
		var start_angle := -PI / 2 if facing == 1 else PI / 2
		draw_line(Vector2(facing * 8,-6),Vector2(facing * reach,-6),cyan,5)
		draw_arc(Vector2(facing * reach,-6),16,start_angle,start_angle + PI,10,Color(cyan,0.9 if push_active() else 0.35),3)
	if combo_step > 0:
		var swing := clampf(attack_time / 0.24,0,1)
		var center := Vector2(facing * 18,-4)
		var start_angle := -1.6 + swing * 1.5 if facing == 1 else PI - 1.6 + swing * 1.5
		var reach := 48.0 if combo_step < 3 else 62.0
		draw_arc(center,reach,start_angle,start_angle + 1.6,14,Color(cyan,0.7 if attack_active() else 0.22),3.0 + combo_step)
		draw_line(Vector2(facing * 10,-6),center + Vector2.from_angle(start_angle + 0.5) * 36,cyan,4)

func request_attack(input_direction: float = 0.0) -> void:
	if not can_act(): return
	if combo_step == 0:
		var axis := input_direction if input_direction != 0 else Input.get_axis("move_left","move_right")
		if axis != 0: facing = 1 if axis > 0 else -1
		combo_step = 1
		attack_time = 0
		hit_targets.clear()
	elif attack_time >= 0.10 and combo_step < 3:
		attack_queued = true

func advance_attack(delta: float) -> void:
	if combo_step == 0: return
	attack_time += delta
	if attack_time >= 0.4:
		if attack_queued and combo_step < 3:
			combo_step += 1
			var axis := Input.get_axis("move_left","move_right")
			if axis != 0: facing = 1 if axis > 0 else -1
			attack_time = 0
			attack_queued = false
			hit_targets.clear()
		else:
			cancel_attack()

func attack_active() -> bool:
	return combo_step > 0 and attack_time >= 0.09 and attack_time < 0.20

func cancel_attack() -> void:
	combo_step = 0
	attack_time = 0
	attack_queued = false
	hit_targets.clear()

func request_dodge(input_direction: float = 0.0) -> void:
	if not can_act() or not is_on_floor() or dodge_cooldown_remaining > 0: return
	if combo_step > 0 and attack_time < 0.20: return
	var axis := input_direction if input_direction != 0 else Input.get_axis("move_left","move_right")
	if axis != 0: facing = 1 if axis > 0 else -1
	cancel_attack()
	jump_buffer_remaining = 0
	dodge_remaining = dodge_duration
	dodge_guard_remaining = minf(dodge_protection,dodge_duration)
	dodge_cooldown_remaining = dodge_cooldown
	velocity.x = facing * dodge_speed

func cancel_dodge() -> void:
	dodge_remaining = 0
	dodge_guard_remaining = 0
	velocity.x = clampf(velocity.x,-speed,speed)

func request_push(input_direction: float = 0.0) -> void:
	if not can_act() or combo_step > 0 or push_cooldown_remaining > 0: return
	var axis := input_direction if input_direction != 0 else Input.get_axis("move_left","move_right")
	if axis != 0: facing = 1 if axis > 0 else -1
	push_remaining = push_duration
	push_cooldown_remaining = push_cooldown
	jump_buffer_remaining = 0
	hit_targets.clear()

func push_active() -> bool:
	var elapsed := push_duration - push_remaining
	return push_remaining > 0 and elapsed >= 0.10 and elapsed < 0.18

func cancel_push() -> void:
	push_remaining = 0
	hit_targets.clear()
