class_name Opening
extends Node2D
var testing := false
var player: CharacterBody2D
var bodies: Array[StaticBody2D] = []

func _ready() -> void:
	configure_input()
	create_floor(Rect2(0,610,3800,90),1)
	create_floor(Rect2(-40,0,40,720),3)
	player = load("res://player/player.tscn").instantiate()
	player.position = Vector2(160,575)
	add_child(player)
	var camera := Camera2D.new()
	camera.position = Vector2(0,-160)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 3800
	camera.limit_bottom = 720
	camera.position_smoothing_enabled = not testing
	player.add_child(camera)

func configure_input() -> void:
	var bindings := {"move_left": [KEY_A,KEY_LEFT], "move_right": [KEY_D,KEY_RIGHT], "jump": [KEY_SPACE], "interact": [KEY_E], "switch_layer": [KEY_Q], "attack": [KEY_J], "pause": [KEY_ESCAPE]}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action,event)

func create_floor(rect: Rect2, layer: int) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.position
	body.collision_layer = layer
	body.collision_mask = 4
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.size / 2
	body.add_child(shape)
	add_child(body)
	bodies.append(body)
	return body

func _draw() -> void:
	draw_rect(Rect2(0,610,3800,110),Color("263c45"))
	draw_line(Vector2(0,610),Vector2(3800,610),Color("82dfdb"),2)
