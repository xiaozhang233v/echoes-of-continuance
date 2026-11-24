class_name SliceInteractable
extends Node2D
## Something Elias can use with E: a record to read, the Echo Anchor, a
## breaker, a lever. SliceWorld picks the nearest usable one in range and
## line of sight, shows its prompt, and emits [signal used] on E.

signal used(interactable: SliceInteractable)

@export var id: StringName = &""
@export var prompt := "Use"
@export var radius := 110.0
## Layers it can be used from: 1 Present, 2 Memory, 3 both.
@export var layers := 1
@export var enabled := true


## True when Elias (at [param at], on [param layer]) can use it now.
func usable_from(at: Vector2, layer: int) -> bool:
	return enabled and (layers & (1 << layer)) != 0 and at.distance_to(global_position) <= radius
