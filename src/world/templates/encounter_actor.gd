@tool
extends "res://src/world/templates/prop_actor.gd"
@export var encounter_id := "office_deadline"
@export var shared_encounter := false
func open_interaction(world: Node2D) -> void:
	world.request_encounter(encounter_id)
