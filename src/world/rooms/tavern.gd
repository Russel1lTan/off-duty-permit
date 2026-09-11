extends Node2D
var model: GameStateModel
const INK = Color("292929")
const PAPER = Color("f6f4ed")
func bind_state(state: GameStateModel) -> void:
	model = state
	model.changed.connect(queue_redraw)
	queue_redraw()
func line(a: Vector2, b: Vector2, width: float = 3.0) -> void:
	draw_line(a, b, INK, width, true)
func box(rect: Rect2, filled: bool = false) -> void:
	draw_rect(rect, INK if filled else PAPER, true)
	if not filled:
		draw_rect(rect, INK, false, 3)
func _draw() -> void:
	line(Vector2(40, 150), Vector2(1240, 150))
	line(Vector2(40, 150), Vector2(40, 540))
	line(Vector2(1240, 150), Vector2(1240, 540))
	line(Vector2(40, 540), Vector2(1240, 540))
	line(Vector2(40, 620), Vector2(1240, 620), 2)
	for x in range(100, 1240, 110):
		line(Vector2(x, 542), Vector2(x - 35, 619), 1)
	box(Rect2(92, 214, 126, 154))
	line(Vector2(155, 215), Vector2(155, 367), 2)
	line(Vector2(93, 290), Vector2(217, 290), 2)
	draw_arc(Vector2(182, 251), 15, 0, TAU, 24, INK, 2, true)
	line(Vector2(270, 277), Vector2(446, 277))
	for x in [290, 324, 399, 428]:
		box(Rect2(x, 240, 13, 35))
		box(Rect2(x + 3, 229, 7, 11))
	draw_arc(Vector2(350, 352), 20, 0, TAU, 32, INK, 4, true)
	line(Vector2(350, 372), Vector2(350, 435), 4)
	line(Vector2(350, 390), Vector2(312, 415), 4)
	line(Vector2(350, 390), Vector2(390, 415), 4)
	line(Vector2(336, 361), Vector2(361, 361), 3)
	box(Rect2(266, 431, 185, 80))
	box(Rect2(252, 418, 213, 14))
	line(Vector2(281, 442), Vector2(281, 498), 1)
	line(Vector2(434, 442), Vector2(434, 498), 1)
	box(Rect2(411, 396, 18, 21))
	box(Rect2(554, 464, 92, 47))
	box(Rect2(581, 453, 36, 11))
	if model != null and model.has_item("crowbar"):
		line(Vector2(554, 463), Vector2(536, 435))
	else:
		line(Vector2(565, 482), Vector2(631, 482), 2)
		line(Vector2(577, 447), Vector2(627, 431), 4)
		line(Vector2(627, 431), Vector2(637, 438), 4)
	box(Rect2(805, 302, 140, 210))
	if model != null and model.cabinet_open:
		draw_rect(Rect2(814, 312, 122, 188), Color("dedbd2"), true)
		box(Rect2(945, 307, 42, 203))
		if not model.cabinet_loot_taken:
			box(Rect2(843, 357, 60, 47))
			for y in [368, 379, 390]:
				line(Vector2(852, y), Vector2(894, y), 1)
	else:
		line(Vector2(875, 310), Vector2(875, 502), 2)
		box(Rect2(864, 390, 22, 27))
		draw_circle(Vector2(875, 400), 3, INK)
	box(Rect2(1078, 281, 104, 232))
	box(Rect2(1091, 296, 78, 77))
	draw_circle(Vector2(1158, 414), 4, INK)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(282, 212), "LAST CALL", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, INK)
	draw_string(font, Vector2(831, 281), "FORMS", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
	draw_string(font, Vector2(1101, 341), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, INK)
