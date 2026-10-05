class_name OpeningInteractable
extends Area2D
var interaction_id: StringName
var layer_id := 0
var prompt_key: StringName
var world: Node2D

func available() -> bool:
	if world.current_layer != layer_id:
		return false
	if world.pressure.CONTROLS.has(interaction_id): return not world.finished
	match interaction_id:
		&"anchor": return not world.progress.anchor_acquired
		&"log": return true
		&"circuit": return not world.progress.local_power_restored
		&"exit": return not world.progress.exit_opened
	return false

func interact(player: CharacterBody2D) -> bool:
	if player != world.player or not world.can_interact_with(self):
		return false
	return world.activate_item(interaction_id)
