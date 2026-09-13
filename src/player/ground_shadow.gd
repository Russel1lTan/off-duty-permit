@tool
extends Node2D
func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.27))
	draw_circle(Vector2.ZERO,22,Color(0.15,0.14,0.12,0.13))
