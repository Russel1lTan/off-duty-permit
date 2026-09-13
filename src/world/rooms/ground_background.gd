@tool
extends Node2D
@export_enum("tavern","street","office","template") var room_style := "tavern"
const INK := Color("292929")
func _draw() -> void:
	draw_rect(Rect2(24,162,1232,486),Color("f6f4ed"))
	draw_rect(Rect2(24,162,1232,486),INK,false,3)
	if room_style != "street":
		for x in range(50,1250,82):
			draw_line(Vector2(x,165),Vector2(x+4,425),Color("b8b4ac"),1,true)
		var r := Rect2(68,219,131,139)
		draw_rect(r,Color("edeae3"))
		draw_rect(r,INK,false,2)
		draw_line(Vector2(133,220),Vector2(133,357),INK,2)
		draw_line(Vector2(68,289),Vector2(199,289),INK,2)
	draw_arc(Vector2(655,250),29,0,TAU,40,INK,2,true)
	draw_line(Vector2(655,250),Vector2(655,230),INK,2,true)
	draw_line(Vector2(655,250),Vector2(672,254),INK,2,true)
