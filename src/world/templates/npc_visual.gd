@tool
extends Node2D
var parts := {}
const INK = Color("292929")
const PAPER = Color("f6f4ed")
func configure(value: Dictionary) -> void:
 parts = value.duplicate(true)
 queue_redraw()
func line(a: Vector2,b: Vector2,w: float = 3.0) -> void: draw_line(a,b,INK,w,true)
func _draw() -> void:
 draw_circle(Vector2(0,-100),18,PAPER)
 draw_arc(Vector2(0,-100),18,0,TAU,32,INK,3,true)
 line(Vector2(0,-82),Vector2(0,-36),4)
 for side in [-1,1]:
  line(Vector2(0,-36),Vector2(side*17,0),4)
  line(Vector2(0,-65),Vector2(side*25,-44),4)
  if parts.get("glasses",false): draw_arc(Vector2(side*8,-100),7,0,TAU,20,INK,2,true)
 if parts.get("head","round") == "hair":
  for x in [-14,-7,0,7,14]: line(Vector2(x,-115),Vector2(x-5,-128),2)
 if parts.get("hat","none") == "cap":
  draw_rect(Rect2(-17,-132,34,15),PAPER);draw_rect(Rect2(-17,-132,34,15),INK,false,2)
  line(Vector2(-25,-117),Vector2(25,-117))
 match parts.get("held","none"):
  "paper":
   draw_rect(Rect2(18,-64,22,27),PAPER);draw_rect(Rect2(18,-64,22,27),INK,false,2)
   line(Vector2(22,-55),Vector2(35,-55),1)
  "cup":
   draw_rect(Rect2(20,-62,16,19),PAPER);draw_rect(Rect2(20,-62,16,19),INK,false,2)
   draw_arc(Vector2(39,-54),5,-PI/2,PI/2,12,INK,2,true)
