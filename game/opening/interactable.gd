class_name OpeningInteractable
extends Area2D
var interaction_id: StringName
var layer_id := 0
var prompt_key: StringName
var world: Node2D

func available() -> bool:
	if world.current_layer != layer_id:
		return false
	match interaction_id:
		&"anchor": return not world.progress.anchor_acquired
		&"log": return not world.progress.log_read
		&"circuit": return not world.progress.local_power_restored
		&"exit": return not world.progress.exit_opened
	return false

func interact(player: CharacterBody2D) -> bool:
	if not available() or position.distance_squared_to(player.position) > 72 * 72:
		return false
	return world.activate_item(interaction_id)
