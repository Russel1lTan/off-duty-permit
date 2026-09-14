@tool
extends "res://src/world/rooms/ground_prop.gd"
@export var placement_id := ""
func _draw() -> void:
 super._draw()
 if Engine.is_editor_hint():
  if solid_enabled: draw_rect(Rect2(ground_rect().position-position,ground_rect().size),Color(0.9,0.3,0.15,0.7),false,2)
  draw_circle(Vector2.ZERO,4,Color("219a87"))
  if not interaction_id.is_empty():
   for p in get_access_points(): draw_arc(to_local(p),radius,0,TAU,32,Color(0.2,0.5,0.9,0.4),1)
