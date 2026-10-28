class_name ArgusCamera
extends Node2D
## ARGUS wall camera (level doc R8). In the prologue ARGUS only observes:
## the housing turns slowly to follow Elias and the lens stays unlit. No
## magenta while unlit (art bible section 4: magenta is ARGUS's attention).

@export var track_range := 700.0
@export var turn_speed := 1.2
@export var side_piece: Texture2D
@export var turned_piece: Texture2D
var world: Node
var aim := 0.0
var _art: Sprite2D


func _ready() -> void:
	_art = Sprite2D.new()
	_art.texture = side_piece
	add_child(_art)


func setup(owner_world: Node) -> void:
	world = owner_world


## True once the camera has turned to look at Elias.
func watching() -> bool:
	return aim > 0.85


func _physics_process(delta: float) -> void:
	if world == null:
		return
	var player: Node2D = world.player
	var near := player.global_position.distance_to(global_position) <= track_range
	aim = move_toward(aim, 1.0 if near else 0.0, turn_speed * delta)
	# Two kit drawings: side-on, then turned toward the player.
	_art.texture = turned_piece if aim > 0.5 and turned_piece else side_piece
	_art.flip_h = player.global_position.x < global_position.x
	_art.rotation = lerpf(0.0, 0.18, aim) * (1 if player.global_position.y > global_position.y else -1)
