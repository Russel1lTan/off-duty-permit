extends "res://src/world/rooms/room_base.gd"
const INK = Color("292929")
const PAPER = Color("f6f4ed")
func line(a: Vector2, b: Vector2, width: float = 3.0) -> void:
	draw_line(a,b,INK,width,true)
func box(rect: Rect2) -> void:
	draw_rect(rect,PAPER,true)
	draw_rect(rect,INK,false,3)
func words(text: String, point: Vector2, size: int = 22) -> void:
	draw_string(preload("res://assets/fonts/GameFont.tres"),point,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,INK)
func _draw() -> void:
	box(Rect2(40,150,1200,390))
	line(Vector2(40,620),Vector2(1240,620),2)
	for x in range(100,1240,110):
		line(Vector2(x,541),Vector2(x-25,619),1)
	box(Rect2(91,285,111,229))
	words("街道",Vector2(119,326),24)
	draw_circle(Vector2(181,424),4,INK)
	box(Rect2(344,234,222,159))
	words("办事须知",Vector2(387,274),24)
	words("一人一表",Vector2(397,318),20)
	words("下班也要盖章",Vector2(369,356),20)
	box(Rect2(580,453,65,61))
	line(Vector2(580,468),Vector2(645,468),2)
	words("旧衣箱",Vector2(579,439),20)
	box(Rect2(681,206,352,57))
	words("下班许可 · 受理窗口",Vector2(722,244),25)
	draw_arc(Vector2(826,346),20,0,TAU,32,INK,4,true)
	draw_arc(Vector2(816,344),8,0,TAU,20,INK,2,true)
	draw_arc(Vector2(836,344),8,0,TAU,20,INK,2,true)
	line(Vector2(826,366),Vector2(826,427),4)
	line(Vector2(826,386),Vector2(791,413),4)
	line(Vector2(826,386),Vector2(860,413),4)
	box(Rect2(673,431,368,82))
	box(Rect2(659,418,396,14))
	box(Rect2(906,399,38,18))
	box(Rect2(918,385,13,14))
	words("办事员 · 阿章",Vector2(747,474),22)
	if model != null and (model.clerk_briefed or model.has_item("stamped_permit")):
		box(Rect2(708,389,55,26))
		words("已办证" if model.has_item("stamped_permit") else "已说明",Vector2(711,408),16)
	else:
		box(Rect2(708,402,55,13))
	box(Rect2(1110,288,73,226))
	for y in [334,382,430]:
		line(Vector2(1112,y),Vector2(1181,y),2)
		line(Vector2(1136,y-17),Vector2(1158,y-17),2)

	words("催办柜",Vector2(1100,253),22)
	words("已结束" if model != null and model.battle_results.has("office_deadline") else "可选挑战",Vector2(1100,278),18)
