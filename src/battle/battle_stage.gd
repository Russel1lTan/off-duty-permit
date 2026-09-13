extends Control
const INK = Color("272725")
const PAPER = Color("fbfaf6")
const FAINT = Color("b5b2a9")
var state: RefCounted
var event: Dictionary = {}
var elapsed: float = 1.0
const DURATION = 0.55
var player_bar: Rect2 = Rect2(276,439,188,12)
var enemy_bar: Rect2 = Rect2(807,439,188,12)
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(delta: float) -> void:
	if is_visible_in_tree():
		elapsed += delta
		queue_redraw()
func present(value: Dictionary) -> void:
	event = value
	elapsed = 0.0
func line(a: Vector2,b: Vector2,width: float = 2.0,color: Color = INK) -> void:
	draw_line(a,b,color,width,true)
func rect(r: Rect2,fill: Color = PAPER) -> void:
	draw_rect(r,fill)
	draw_rect(r,INK,false,2)
func words(text: String,p: Vector2,font_size: int = 20,color: Color = INK) -> void:
	draw_string(get_theme_default_font(),p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),PAPER)
	# Original bureaucratic backdrop: wallboards, counter, clock and paper litter.
	for x in range(20,1280,76):
		line(Vector2(x,119),Vector2(x+4,277),1,FAINT)
	line(Vector2(0,279),Vector2(1280,277),2)
	line(Vector2(0,285),Vector2(1280,283),1)
	for i in 58:
		var p := Vector2(18+(i*137)%1240,301+(i*47)%204)
		line(p,p+Vector2(3,1),1,FAINT)
	rect(Rect2(70,176,144,84))
	words("下班申请",Vector2(98,207),21)
	words("请勿催办",Vector2(98,238),21)
	line(Vector2(87,240),Vector2(198,220),2)
	rect(Rect2(1070,216,174,63))
	line(Vector2(1056,216),Vector2(1260,216),4)
	for x in [1090,1120,1150]:
		rect(Rect2(x,200,65,13))
	draw_arc(Vector2(1148,157),31,0,TAU,44,INK,2,true)
	line(Vector2(1148,157),Vector2(1148,133),2)
	line(Vector2(1148,157),Vector2(1165,166),2)
	words("下班许可办事处",Vector2(493,154),22,FAINT)
	line(Vector2(474,166),Vector2(793,166),1,FAINT)
	for i in 6:
		var p := Vector2(87+i*216,493-(i%2)*13)
		line(p,p+Vector2(17,-3),1)
		line(p+Vector2(17,-3),p+Vector2(22,4),1)
	var active: bool = elapsed < DURATION
	var pulse: float = sin(clampf(elapsed/DURATION,0,1)*PI)
	var action: String = event.get("action","")
	var px := 370.0
	var ex := 900.0
	if active:
		if action == "attack":
			px += 400*pulse
		elif action == "enemy":
			ex -= 40*pulse
	var shake: float = sin(elapsed*90)*8*pulse if active else 0.0
	if active and not event.get("heal",false):
		if event.get("target") == "player":
			px += shake
		else:
			ex += shake
	draw_ellipse_shadow(Vector2(px,433),62)
	draw_ellipse_shadow(Vector2(ex,433),74)
	worker(Vector2(px,420),action if active else "",pulse)
	cabinet(Vector2(ex,422),action if active else "",pulse)
	if active:
		if action == "skill":
			var bubble := Rect2(px+58,220,166,56)
			rect(bubble)
			words("我有权下班！",bubble.position+Vector2(13,36),22)
			line(Vector2(px+70,276),Vector2(px+40,294),2)
			for i in 3:
				line(Vector2(640+i*17,252-i*9),Vector2(665+i*17,246-i*9),3)
		elif action == "enemy":
			var p := Vector2(lerpf(820,440,elapsed/DURATION),314-50*pulse)
			rect(Rect2(p,Vector2(54,40)))
			words("催",p+Vector2(14,27),23)
			line(p+Vector2(65,12),p+Vector2(95,12),2)
		elif action == "item":
			for i in 3:
				var p := Vector2(px-30+i*28,300-pulse*55)
				line(p-Vector2(6,0),p+Vector2(6,0),3)
				line(p-Vector2(0,6),p+Vector2(0,6),3)
		var impact := Vector2(px+55,285) if event.get("target") == "player" else Vector2(ex-72,280)
		if not event.get("heal",false):
			for i in 8:
				var dir := Vector2.from_angle(i*TAU/8)
				line(impact+dir*16,impact+dir*(26+10*pulse),3)
		var number := ("+" if event.get("heal",false) else "-")+str(event.get("amount",0))
		words(number,impact+Vector2(-14,-42-24*elapsed/DURATION),40)
	if state != null:
		health_bar(player_bar,state.player.hp,state.player.max_hp,"你")
		health_bar(enemy_bar,state.enemy.hp,state.enemy.max_hp,"催办柜")
		if state.outcome.is_empty() and state.phase == "player":
			draw_colored_polygon(PackedVector2Array([Vector2(356,217),Vector2(384,217),Vector2(370,231)]),INK)
		if not state.outcome.is_empty() and not active:
			words("下班权 +1" if state.outcome == "victory" else "拒绝加班",Vector2(530,348),30)
	line(Vector2(0,518),Vector2(1280,520),3)
	line(Vector2(0,524),Vector2(1280,525),1)
	for x in range(0,1280,16):
		line(Vector2(x,519),Vector2(x+7,524),1)
	line(Vector2(590,536),Vector2(592,704),2)
func draw_ellipse_shadow(p: Vector2,radius: float) -> void:
	draw_set_transform(p,0,Vector2(1,0.10))
	draw_circle(Vector2.ZERO,radius,Color("d6d3ca"))
	draw_set_transform(Vector2.ZERO)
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
func health_bar(bar: Rect2,hp: int,maximum: int,title: String) -> void:
	draw_rect(bar,Color("dedbd3"))
	draw_rect(Rect2(bar.position,Vector2(bar.size.x*hp/maximum,bar.size.y)),INK)
	draw_rect(bar,INK,false,2)
	words("%s   %d / %d" % [title,hp,maximum],bar.position+Vector2(12,35),19)
