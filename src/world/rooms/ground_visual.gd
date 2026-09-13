@tool
extends Node2D
@export var floor_rect := Rect2(24,428,1232,220)
@export var street_texture := false
func _draw() -> void:
	draw_rect(floor_rect,Color("ebe8df"))
	draw_rect(floor_rect,Color("292929"),false,3)
	for x in range(55,1250,110):
		if street_texture:
			for y in [456,510,570,623]:
				draw_line(Vector2(x,y),Vector2(x+20,y+2),Color("77736b"),1,true)
		else:
			draw_line(Vector2(x,430),Vector2(x-34,646),Color("aaa69e"),1,true)
