extends Node2D
var walking: bool = false
var back_facing := false
var front_facing := false
var phase: float = 0.0
const INK = Color("242424")
func _process(delta: float) -> void:
	phase = phase + delta * 12.0 if walking else 0.0
	queue_redraw()
func _draw() -> void:
	var stride: float = sin(phase) * 14.0
	var bob: float = absf(sin(phase)) * 3.0
	draw_circle(Vector2(0, -94 - bob), 17, Color("f6f4ed"))
	draw_arc(Vector2(0, -94 - bob), 17, 0, TAU, 32, INK, 4, true)
	draw_line(Vector2(0, -76 - bob), Vector2(0, -36), INK, 4, true)
	draw_line(Vector2(0, -36), Vector2(-15 - stride, -2), INK, 4, true)
	draw_line(Vector2(0, -36), Vector2(15 + stride, -2), INK, 4, true)
	draw_line(Vector2(0, -66), Vector2(-20 + stride, -42), INK, 4, true)
	draw_line(Vector2(0, -66), Vector2(21 - stride, -46), INK, 4, true)
	draw_line(Vector2(-23, -105 - bob), Vector2(24, -105 - bob), INK, 4, true)
	draw_rect(Rect2(-12, -120 - bob, 24, 14), INK, false, 3)
	if not back_facing:
		draw_circle(Vector2(7, -95 - bob), 2, INK)
		if front_facing:
			draw_circle(Vector2(-7, -95 - bob), 2, INK)
