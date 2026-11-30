class_name HatchTrap
extends Node2D
## Service floor hatch H-01 (level doc C3, solution B). In the Present the
## hatch is floor until the wall lever is pulled; it then drops open for
## [member open_seconds] over a pipe pit, dropping whatever stands on it (the
## Bulwark, or a careless Elias). Both eras have their own operable lid.

signal opened

@export var width := 226.0
@export var open_seconds := 3.0
@export var layer_id := 0
## Kit pieces for the closed/open hatch (Present).
@export var closed_piece := "floor_hatch_closed_a.png"
@export var open_piece := "floor_hatch_open_a.png"

var world: Node
var lid: StaticBody2D
var is_open := false
var _open_time := 0.0
var _closed_art: HatchDeck
var _open_art: HatchDeck
var chute: RefuseChute


func setup(owner_world: Node, _kit: Callable) -> void:
	world = owner_world
	lid = world.add_solid(Rect2(global_position, Vector2(width, 40)), 1 << layer_id)
	lid.set_meta("hatch", true)
	_closed_art = HatchDeck.new()
	_closed_art.width=width
	_open_art = HatchDeck.new()
	_open_art.width=width
	_open_art.opened=true
	chute=RefuseChute.new()
	chute.width=width
	chute.memory=layer_id==1
	chute.z_index=-3
	add_child(chute)
	for art in [_closed_art, _open_art]:
		if art:
			art.position = Vector2.ZERO
			art.memory=layer_id==1
			add_child(art)
	_refresh()


func open() -> void:
	if is_open:
		return
	is_open = true
	_open_time = open_seconds
	lid.collision_layer = 0
	world.shake(0.25,layer_id)
	opened.emit()
	_refresh()


func close() -> void:
	is_open = false
	lid.collision_layer = 1 << layer_id
	_refresh()


func _physics_process(delta: float) -> void:
	if not is_open:
		return
	_open_time -= delta
	# Do not materialize a closing lid under a dog crossing the rim, or
	# through an actor who is still dropping through the throat.
	if _open_time <= 0.0 and not _opening_occupied():
		close()

func _opening_occupied() -> bool:
	var throat:=Rect2(global_position+Vector2(-2,-8),Vector2(width+4,56))
	if world.current_layer==layer_id and throat.intersects(world.player.hurt_rect()): return true
	for actor in world.enemies:
		if is_instance_valid(actor) and actor.get("layer_id")==layer_id and actor.action_state() not in [&"dead",&"gone"] and throat.intersects(actor.hurtbox()): return true
	return false


func _refresh() -> void:
	if _closed_art: _closed_art.visible = not is_open
	if _open_art: _open_art.visible = is_open
