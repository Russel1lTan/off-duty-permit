@tool
extends Node2D
@export var interaction_id: String = ""
@export var display_name: String = ""
@export var enabled := true
@export var radius := 64.0
var highlighted := false:
	set(value):
		highlighted = value
		queue_redraw()
func _ready() -> void:
	add_to_group("interactables")
func get_access_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for child in get_children():
		if child is Marker2D:
			points.append(child.global_position)
	if points.is_empty():
		points.append(global_position)
	return points
func _draw() -> void:
	if highlighted:
		for point in get_access_points():
			var p := to_local(point)
			draw_arc(p,18,0,TAU,32,Color("292929"),2,true)
			draw_line(p+Vector2(-7,-24),p+Vector2(0,-18),Color.BLACK,2,true)
			draw_line(p+Vector2(0,-18),p+Vector2(7,-24),Color.BLACK,2,true)
