@tool
extends Node2D
func _draw() -> void:
 var ink = Color("292929")
 draw_rect(Rect2(-28,-78,56,72),Color("f6f4ed"))
 draw_rect(Rect2(-28,-78,56,72),ink,false,3)
 for y in [-55,-35]: draw_line(Vector2(-20,y),Vector2(20,y),ink,2)
 for x in [-16,16]: draw_line(Vector2(x,-6),Vector2(x,0),ink,3)
 draw_circle(Vector2(-9,-64),3,ink);draw_circle(Vector2(9,-64),3,ink)
