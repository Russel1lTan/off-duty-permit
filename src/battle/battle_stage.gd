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
var arena: Node2D
var player_actor: Node2D
var enemy_actor: Node2D
func set_arena(path: String, enemy_visual: String, custom_visual: String = "") -> void:
	if is_instance_valid(arena):
		remove_child(arena)
		arena.queue_free()
	arena = load(path).instantiate()
	add_child(arena)
	player_actor = arena.get_node("PlayerActor")
	enemy_actor = arena.get_node("EnemyActor")
	enemy_actor.visual_id = enemy_visual
	enemy_actor.visual_scene = custom_visual
	player_bar.position = arena.get_node("PlayerFoot").position+Vector2(-94,19)
	enemy_bar.position = arena.get_node("EnemyFoot").position+Vector2(-93,17)
	for actor in [player_actor,enemy_actor]:
		if actor.get_node("Visual").get_script() == preload("res://src/battle/presentation/actor_visual.gd"): actor.get_node("Visual").font = get_theme_default_font()
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(delta: float) -> void:
	if is_visible_in_tree():
		elapsed += delta
		queue_redraw()
func present(value: Dictionary) -> void:
	event = value
	elapsed = 0.0
	if is_instance_valid(player_actor): player_actor.play_feedback("attack" if value.get("target") == "enemy" else "hurt")
	if is_instance_valid(enemy_actor): enemy_actor.play_feedback("hurt" if value.get("target") == "enemy" else "attack")
func line(a: Vector2,b: Vector2,width: float = 2.0,color: Color = INK) -> void:
	draw_line(a,b,color,width,true)
func rect(r: Rect2,fill: Color = PAPER) -> void:
	draw_rect(r,fill)
	draw_rect(r,INK,false,2)
func words(text: String,p: Vector2,font_size: int = 20,color: Color = INK) -> void:
	draw_string(get_theme_default_font(),p,tr(text),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),PAPER)
	if is_instance_valid(arena):
		draw_rect(Rect2(0,128,1280,151),arena.wall_color)
		draw_rect(Rect2(0,279,1280,239),arena.ground_color)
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
	words(arena.wall_title if is_instance_valid(arena) else "下班许可办事处",Vector2(493,154),22,FAINT)
	line(Vector2(474,166),Vector2(793,166),1,FAINT)
	for i in 6:
		var p := Vector2(87+i*216,493-(i%2)*13)
		line(p,p+Vector2(17,-3),1)
		line(p+Vector2(17,-3),p+Vector2(22,4),1)
	var active: bool = elapsed < DURATION
	var pulse: float = sin(clampf(elapsed/DURATION,0,1)*PI)
	var action: String = event.get("action","")
	var player_foot: Vector2 = arena.get_node("PlayerFoot").position if is_instance_valid(arena) else Vector2(370,420)
	var enemy_foot: Vector2 = arena.get_node("EnemyFoot").position if is_instance_valid(arena) else Vector2(900,422)
	var px: float = player_foot.x
	var ex: float = enemy_foot.x
	if active:
		if action == "attack":
			px += maxf(0,enemy_foot.x-player_foot.x-130)*pulse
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
	if is_instance_valid(arena):
		if is_instance_valid(player_actor): player_actor.position = Vector2(px,player_foot.y)
		if is_instance_valid(enemy_actor): enemy_actor.position = Vector2(ex,enemy_foot.y)
		for actor in [player_actor,enemy_actor]:
			if not is_instance_valid(actor): continue
			var visual = actor.get_node_or_null("Visual")
			if visual == null:
				rect(Rect2(actor.position+Vector2(-25,-90),Vector2(50,90)))
				continue
			if visual.get_script() == preload("res://src/battle/presentation/actor_visual.gd"):
				visual.state = state; visual.elapsed = elapsed; visual.action = action if active else ""; visual.pulse = pulse; visual.queue_redraw()
			visual.modulate.a = 0.55 if not actor.visual_scene.is_empty() and state != null and ((actor == enemy_actor and state.outcome == "victory") or (actor == player_actor and state.outcome == "defeat")) else 1.0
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
		var target_actor = player_actor if event.get("target") == "player" else enemy_actor
		var impact: Vector2 = target_actor.position+target_actor.get_node("ImpactAnchor").position if is_instance_valid(target_actor) else Vector2(ex-72,280)
		if not event.get("heal",false):
			for i in 8:
				var dir := Vector2.from_angle(i*TAU/8)
				line(impact+dir*16,impact+dir*(26+10*pulse),3)
		var number := ("+" if event.get("heal",false) else "-")+str(event.get("amount",0))
		var number_position: Vector2 = target_actor.position+target_actor.get_node("FloatingTextAnchor").position if is_instance_valid(target_actor) else impact+Vector2(-14,-42)
		words(number,number_position-Vector2(0,24*elapsed/DURATION),40)
	if state != null:
		health_bar(player_bar,state.player.hp,state.player.max_hp,"你")
		health_bar(enemy_bar,state.enemy.hp,state.enemy.max_hp,state.enemy.display_name.split(" · ")[0])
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
func health_bar(bar: Rect2,hp: int,maximum: int,title: String) -> void:
	draw_rect(bar,Color("dedbd3"))
	draw_rect(Rect2(bar.position,Vector2(bar.size.x*hp/maximum,bar.size.y)),INK)
	draw_rect(bar,INK,false,2)
	words("%s   %d / %d" % [title,hp,maximum],bar.position+Vector2(12,35),19)
