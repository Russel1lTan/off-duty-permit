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
	line(Vector2(40,540),Vector2(1240,540))
	line(Vector2(40,620),Vector2(1240,620),2)
	for x in range(60,1240,110):
		line(Vector2(x,579),Vector2(x+32,579),1)
	# Two doorways are buildings; the town gate is a separate blocked exit.
	box(Rect2(50,225,190,290))
	line(Vector2(40,225),Vector2(145,170))
	line(Vector2(145,170),Vector2(250,225))
	box(Rect2(96,336,100,177))
	words("酒馆",Vector2(115,278),25)
	draw_circle(Vector2(177,424),4,INK)
	box(Rect2(650,205,200,310))
	box(Rect2(671,223,157,58))
	words("办事处",Vector2(700,260),25)
	box(Rect2(698,331,104,182))
	draw_circle(Vector2(786,422),4,INK)
	# Noticeboard and the future removable closed sign.
	line(Vector2(397,336),Vector2(397,513))
	line(Vector2(451,336),Vector2(451,513))
	box(Rect2(351,299,147,127))
	words("小镇告示",Vector2(367,328),21)
	line(Vector2(369,344),Vector2(479,344),1)
	if model == null or not model.applied_effect_ids.has("noticeboard_sign"):
		words("今日停业",Vector2(371,380),22)
	else:
		words("已取走",Vector2(383,380),22)
	words("备用牌",Vector2(396,409),15)
	box(Rect2(518,429,67,66))
	line(Vector2(550,440),Vector2(550,465),3)
	line(Vector2(538,452),Vector2(562,452),3)
	words("已取走" if model != null and model.objective_resolutions.has("street_firstaid_cache") else "背面",Vector2(525,488),17)
	# Original watchman, fixed at his post.
	if model == null or model.gate_method != "closed_sign":
		draw_arc(Vector2(982,389),18,0,TAU,32,INK,4,true)
		line(Vector2(958,376),Vector2(1007,376),4)
		box(Rect2(969,357,25,19))
		line(Vector2(982,407),Vector2(982,463),4)
		line(Vector2(982,463),Vector2(963,513),4)
		line(Vector2(982,463),Vector2(1001,513),4)
		line(Vector2(982,421),Vector2(955,448),4)
		line(Vector2(982,421),Vector2(1009,448),4)
		words("守门人",Vector2(949,338),19)
	else:
		box(Rect2(934,330,104,61))
		words("今日停业",Vector2(944,366),20)
		line(Vector2(985,391),Vector2(985,514))
		words("守门人已下班",Vector2(924,307),18)
	box(Rect2(1101,270,105,245))
	words("镇外",Vector2(1126,309),23)
	for x in ([] if model != null and model.gate_resolved else [1114,1138,1162,1186]):
		line(Vector2(x,333),Vector2(x,514),3)
	if model != null and model.gate_resolved:
		words("通路开放",Vector2(1111,355),20)
	else:
		line(Vector2(1091,407),Vector2(1216,407),5)
	words("下班请出示许可证",Vector2(894,235),19)
	draw_arc(Vector2(543,226),28,0,TAU,40,INK,2,true)

func bind_state(state: GameStateModel) -> void:
	super.bind_state(state)
	state.changed.connect(refresh_labels)
	refresh_labels()

func refresh_labels() -> void:
	get_node("gatekeeper").display_name = "停业牌 · 已下班岗位" if model.gate_method == "closed_sign" else "守门人 · 老关"
	get_node("town_exit").display_name = "小镇出口 · 已开放" if model.gate_resolved else "小镇出口"
