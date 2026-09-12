extends Button
var action: String = ""
func _draw() -> void:
	var ink := Color("929087") if disabled else Color("272725")
	var p := Vector2(size.x/2,31)
	if action == "attack":
		var points := PackedVector2Array([p+Vector2(-25,15),p+Vector2(-25,-5),p+Vector2(-15,-7),p+Vector2(-15,-16),p+Vector2(-6,-16),p+Vector2(-3,-10),p+Vector2(4,-18),p+Vector2(13,-16),p+Vector2(13,-9),p+Vector2(22,-11),p+Vector2(28,-3),p+Vector2(20,14),p+Vector2(4,23),p+Vector2(-25,15)])
		draw_polyline(points,ink,3,true)
		draw_line(p+Vector2(-27,19),p+Vector2(-9,28),ink,3,true)
	elif action == "skill":
		draw_rect(Rect2(p+Vector2(-19,-23),Vector2(38,47)),ink,false,3)
		for y in [-12,-3,6]:
			draw_line(p+Vector2(-11,y),p+Vector2(10,y),ink,2,true)
		draw_arc(p+Vector2(11,18),9,0,TAU,24,ink,2,true)
	else:
		draw_polyline(PackedVector2Array([p+Vector2(-23,-9),p+Vector2(-18,19),p+Vector2(15,19),p+Vector2(20,-9),p+Vector2(-23,-9)]),ink,3,true)
		draw_arc(p+Vector2(21,3),11,-PI/2,PI/2,24,ink,3,true)
		for x in [-12,0,12]:
			draw_line(p+Vector2(x,-17),p+Vector2(x+4,-29),ink,2,true)
	if has_focus():
		draw_line(Vector2(17,size.y-9),Vector2(size.x-17,size.y-9),ink,3,true)
