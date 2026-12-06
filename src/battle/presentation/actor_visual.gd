@tool
extends Node2D
const INK = Color("272725")
const PAPER = Color("fbfaf6")
const DURATION = 0.55
var state: RefCounted
var elapsed := 1.0
var kind := "worker"
var action := ""
var pulse := 0.0
var font: Font
var rendered := true
func get_theme_default_font() -> Font:
	return font if font != null else ThemeDB.fallback_font
func _draw() -> void:
	if not rendered: return
	if kind == "worker": worker(Vector2.ZERO,action,pulse)
	elif kind == "deadline_cabinet": cabinet(Vector2.ZERO,action,pulse)
	else:
		var lean := 0.16 if state != null and state.outcome == "victory" else 0.0
		draw_set_transform(Vector2.ZERO,lean)
		rect(Rect2(-48,-130,96,118))
		line(Vector2(-48,-130),Vector2(20,-150))
		line(Vector2(20,-150),Vector2(48,-130))
		for y in [-112,-86,-60]: line(Vector2(-28,y),Vector2(29,y+2),2)
		draw_circle(Vector2(-15,-99),3,INK)
		draw_circle(Vector2(16,-99),3,INK)
		line(Vector2(-30,-12),Vector2(-39,0),3)
		line(Vector2(30,-12),Vector2(39,0),3)
		draw_set_transform(Vector2.ZERO)
func line(a: Vector2,b: Vector2,width: float = 2.0,color: Color = INK) -> void:
	draw_line(a,b,color,width,true)
func rect(r: Rect2,fill: Color = PAPER) -> void:
	draw_rect(r,fill)
	draw_rect(r,INK,false,2)
func words(text: String,p: Vector2,font_size: int = 20,color: Color = INK) -> void:
	draw_string(get_theme_default_font(),p,tr(text),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
func worker(p: Vector2,action: String,pulse: float) -> void:
	draw_set_transform(p)
	var defeated: bool = state != null and state.outcome == "defeat"
	var lean := 16.0 if defeated else 0.0
	draw_arc(Vector2(lean,-148),24,0,TAU,40,INK,3,true)
	# Eyebrows, hair tuft, nose, loose office tie and briefcase.
	line(Vector2(-21+lean,-160),Vector2(13+lean,-175),3)
	line(Vector2(2+lean,-173),Vector2(-7+lean,-184),2)
	line(Vector2(7+lean,-155),Vector2(15+lean,-156),2)
	draw_circle(Vector2(13+lean,-149),2,INK)
	line(Vector2(22+lean,-146),Vector2(28+lean,-142),2)
	line(Vector2(9+lean,-134),Vector2(18+lean,-134),2)
	line(Vector2(lean,-123),Vector2(0,-58),4)
	line(Vector2(-1,-113),Vector2(12,-100),2)
	line(Vector2(12,-100),Vector2(5,-79),3)
	line(Vector2(0,-58),Vector2(-32,0),4)
	line(Vector2(0,-58),Vector2(36,0),4)
	line(Vector2(-33,0),Vector2(-48,0),4)
	line(Vector2(34,0),Vector2(49,0),4)
	var hand := Vector2(65,-110) if action == "attack" else Vector2(40,-69)
	if action == "item":
		hand = Vector2(40,-136)
	line(Vector2(0,-107),Vector2(28,-90),4)
	line(Vector2(28,-90),hand,4)
	draw_circle(hand,6,INK,false,3,true)
	line(Vector2(-1,-105),Vector2(-33,-79),4)
	line(Vector2(-33,-79),Vector2(-39,-39),3)
	rect(Rect2(-58,-37,42,30))
	draw_arc(Vector2(-37,-36),9,PI,TAU,16,INK,2,true)
	if action == "item":
		rect(Rect2(hand+Vector2(0,-8),Vector2(22,23)))
		draw_arc(hand+Vector2(23,2),8,-PI/2,PI/2,16,INK,2,true)
	if action == "attack":
		line(hand+Vector2(18,-12),hand+Vector2(37,-17),3)
		line(hand+Vector2(20,8),hand+Vector2(37,13),3)
	draw_set_transform(Vector2.ZERO)
func cabinet(p: Vector2,action: String,pulse: float) -> void:
	var collapsed: bool = state != null and state.outcome == "victory" and elapsed >= DURATION
	draw_set_transform(p,0.13 if collapsed else -0.03*pulse)
	rect(Rect2(-61,-179,122,161))
	for y in [-126,-74]:
		line(Vector2(-61,y),Vector2(61,y),3)
	for y in [-151,-99,-47]:
		rect(Rect2(-19,y-6,38,13))
		line(Vector2(-9,y),Vector2(9,y),2)
	if collapsed:
		for x in [-32,32]:
			line(Vector2(x-6,-164),Vector2(x+6,-153),2)
			line(Vector2(x+6,-164),Vector2(x-6,-153),2)
	else:
		line(Vector2(-40,-170),Vector2(-17,-164),3)
		line(Vector2(17,-164),Vector2(40,-170),3)
		draw_circle(Vector2(-28,-159),3,INK)
		draw_circle(Vector2(28,-159),3,INK)
	line(Vector2(-43,-18),Vector2(-55,0),4)
	line(Vector2(43,-18),Vector2(55,0),4)
	var hand := Vector2(-94,-110) if action == "enemy" else Vector2(-89,-65)
	line(Vector2(-61,-110),Vector2(-88,-92),3)
	line(Vector2(-88,-92),hand,3)
	rect(Rect2(hand+Vector2(-17,-9),Vector2(28,14)))
	line(hand+Vector2(-4,-9),hand+Vector2(-4,-23),4)
	line(Vector2(61,-111),Vector2(85,-90),3)
	line(Vector2(85,-90),Vector2(91,-62),3)
	words("催",Vector2(-12,-190),26)
	draw_set_transform(Vector2.ZERO)
