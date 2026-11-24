class_name HatchTrap
extends Node2D
## Service floor hatch H-01 (level doc C3, solution B). In the Present the
## hatch is floor until the wall lever is pulled; it then drops open for
## [member open_seconds] over a pipe pit, dropping whatever stands on it (the
## Bulwark, or a careless Elias). The Memory floor here is always intact.

signal opened

@export var width := 226.0
@export var open_seconds := 3.0
## Kit pieces for the closed/open hatch (Present).
@export var closed_piece := "floor_hatch_closed_a.png"
@export var open_piece := "floor_hatch_open_a.png"

var world: Node
var lid: StaticBody2D
var is_open := false
var _open_time := 0.0
var _closed_art: Sprite2D
var _open_art: Sprite2D


func setup(owner_world: Node, kit: Callable) -> void:
	world = owner_world
	lid = world.add_solid(Rect2(global_position, Vector2(width, 40)), 1)
	lid.set_meta("hatch", true)
	_closed_art = kit.call(closed_piece)
	_open_art = kit.call(open_piece)
	for art in [_closed_art, _open_art]:
		if art:
			art.position = Vector2.ZERO
			add_child(art)
	_refresh()


func open() -> void:
	if is_open:
		return
	is_open = true
	_open_time = open_seconds
	lid.collision_layer = 0
	world.shake(0.25)
	opened.emit()
	_refresh()


func close() -> void:
	is_open = false
	lid.collision_layer = 1
	_refresh()


func _physics_process(delta: float) -> void:
	if not is_open:
		return
	_open_time -= delta
	# Never close on a body still in the opening.
	if _open_time <= 0.0 and not Rect2(global_position, Vector2(width, 40)).intersects(world.player.hurt_rect()):
		close()


func _refresh() -> void:
	if _closed_art: _closed_art.visible = not is_open
	if _open_art: _open_art.visible = is_open
