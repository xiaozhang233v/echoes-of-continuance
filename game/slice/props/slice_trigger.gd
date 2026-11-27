class_name SliceTrigger
extends Node2D
## A world-space rectangle that fires [signal entered] when Elias's body
## overlaps it on an allowed layer. SliceWorld tests every trigger once per
## physics tick, so no physics Area is involved.

signal entered(trigger: SliceTrigger)

@export var id: StringName = &""
## Rectangle in this node's local space.
@export var rect := Rect2(0, 0, 64, 128)
## 1 Present, 2 Memory, 3 both.
@export var layers := 3
@export var once := true
## Room ownership uses the body's centre so adjacent rooms cannot both be
## entered while the body straddles their shared edge. Other triggers retain
## overlap activation (hazards, checkpoints and encounter zones).
@export var use_body_center := false
var fired := false
var inside := false


func world_rect() -> Rect2:
	return Rect2(global_position + rect.position, rect.size)


## Called by the world each tick with Elias's body rectangle and layer.
func test(body: Rect2, layer: int) -> void:
	var area := world_rect()
	var overlaps := area.has_point(body.get_center()) if use_body_center else area.intersects(body)
	var now := (layers & (1 << layer)) != 0 and overlaps
	if now and not inside and not (once and fired):
		fired = true
		entered.emit(self)
	inside = now


func rearm() -> void:
	fired = false
	inside = false
