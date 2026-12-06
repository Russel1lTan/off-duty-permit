@tool
extends Node2D
@export var wall_title := "下班许可办事处":
	set(value): wall_title = value; queue_redraw()
@export var wall_color := Color("fbfaf6"):
	set(value): wall_color = value; queue_redraw()
@export var ground_color := Color("fbfaf6"):
	set(value): ground_color = value; queue_redraw()
func _draw() -> void:
	if not Engine.is_editor_hint(): return
	draw_rect(Rect2(0,128,1280,151),wall_color)
	draw_rect(Rect2(0,279,1280,239),ground_color)
	draw_line(Vector2(0,279),Vector2(1280,279),Color("272725"),2)
	draw_string(preload("res://assets/fonts/GameFont.tres"),Vector2(493,154),tr(wall_title),HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("777777"))
