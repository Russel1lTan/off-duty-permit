extends Node2D
@export var interaction_id: String = ""
@export var display_name: String = ""
@export var enabled: bool = true
@export var radius: float = 100.0
var highlighted: bool = false:
	set(value):
		highlighted = value
		queue_redraw()
func _ready() -> void:
	add_to_group("interactables")
func _draw() -> void:
	if highlighted:
		draw_line(Vector2(-27, 9), Vector2(27, 9), Color("242424"), 3, true)
		draw_polyline(PackedVector2Array([Vector2(-7, 18), Vector2(0, 12), Vector2(7, 18)]), Color("242424"), 2, true)
