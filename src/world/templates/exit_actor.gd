@tool
extends "res://src/world/templates/prop_actor.gd"
@export var target_room_id := ""
@export var target_spawn_id := "default_safe"
@export_enum("always","gate_resolved") var entry_condition := "always"
func open_interaction(world: Node2D) -> void:
 if not preload("res://src/content/authoring_catalog.gd").condition(entry_condition,world.model):
  world.show_panel(display_name,"暂时不能通行。",[world.option("返回探索","close")]);return
 world.pending_exit = {"target":target_room_id,"spawn":target_spawn_id,"condition":entry_condition}
 world.show_panel(display_name,"前往："+target_room_id,[world.option("通过门口","authoring_travel"),world.option("留在原地","close")])
