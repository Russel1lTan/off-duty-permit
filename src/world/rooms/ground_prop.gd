@tool
extends "res://src/interaction/interactable.gd"
@export_enum("table","cabinet","toolbox","bar","clerk","notice","cache","gatekeeper","door","drawer","coat","supplies","rules","deadline","barrels","counter","grass") var kind := "table"
@export var footprint := Rect2(-60,-32,120,32)
@export var solid_enabled := true
@export var caption := ""
var model: GameStateModel
const INK := Color("292929")
const PAPER := Color("f6f4ed")
func _ready() -> void:
	if not interaction_id.is_empty():
		super._ready()
func ground_rect() -> Rect2:
	var shape_node = get_node_or_null("Base/CollisionShape2D")
	if shape_node != null and shape_node.shape is RectangleShape2D:
		return Rect2(position + shape_node.position - shape_node.shape.size/2,shape_node.shape.size)
	return Rect2(position + footprint.position,footprint.size)
func bind_state(state: GameStateModel) -> void:
	model = state
	if kind == "gatekeeper":
		solid_enabled = model.gate_method != "closed_sign"
		get_node("Base/CollisionShape2D").set_deferred("disabled",not solid_enabled)
		display_name = "停业牌 · 已下班岗位" if not solid_enabled else "守门人 · 老关"
	if interaction_id == "town_exit":
		display_name = "小镇出口 · 已开放" if model.gate_resolved else "小镇出口"
	queue_redraw()
func line(a: Vector2,b: Vector2,w: float = 3.0) -> void:
	draw_line(a,b,INK,w,true)
func box(rect: Rect2,fill: Color = PAPER) -> void:
	draw_rect(rect,fill,true)
	draw_rect(rect,INK,false,2.5)
func words(text: String,p: Vector2,size: int = 18) -> void:
	draw_string(preload("res://assets/fonts/GameFont.tres"),p,tr(text),HORIZONTAL_ALIGNMENT_CENTER, -1,size,INK)
func person(origin: Vector2,glasses: bool = false) -> void:
	draw_circle(origin+Vector2(0,-100),18,PAPER)
	draw_arc(origin+Vector2(0,-100),18,0,TAU,32,INK,3,true)
	line(origin+Vector2(0,-81),origin+Vector2(0,-36),4)
	for side in [-1,1]:
		line(origin+Vector2(0,-36),origin+Vector2(side*17,-2),4)
		line(origin+Vector2(0,-65),origin+Vector2(side*26,-40),4)
		if glasses:
			draw_arc(origin+Vector2(side*8,-100),7,0,TAU,20,INK,2,true)
	line(origin+Vector2(-22,-114),origin+Vector2(23,-114))
func _draw() -> void:
	var w := footprint.size.x
	match kind:
		"bar", "clerk", "counter":
			if kind != "counter":person(Vector2(0,-45),kind == "clerk")
			box(Rect2(-w/2,-64,w,64))
			box(Rect2(-w/2-8,-78,w+16,14))
			for x in [-w/2+15,w/2-15]:
				line(Vector2(x,-55),Vector2(x,-10),1)
			box(Rect2(w/2-40,-98,20,20))
			words(caption,Vector2(-w/2+18,-22),20)
		"grass":
			for x in [-35,-14,10,31]:
				line(Vector2(x,0),Vector2(x-7,-18),2)
				line(Vector2(x,0),Vector2(x+6,-23),2)
		"table":
			box(Rect2(-w/2+9,-35,12,35))
			box(Rect2(w/2-21,-35,12,35))
			box(Rect2(-w/2,-65,w,42))
			box(Rect2(-w/2,-23,w,9))
			box(Rect2(-24,-61,43,25))
			for y in [-55,-49,-43]:
				line(Vector2(-18,y),Vector2(12,y),1)
		"cabinet", "deadline":
			box(Rect2(-w/2,-190,w,190))
			var opened: bool = kind == "cabinet" and model != null and model.cabinet_open
			if opened:
				box(Rect2(-w/2+8,-180,w-16,171),Color("dedbd2"))
				box(Rect2(w/2,-181,24,180))
				if not model.cabinet_loot_taken:
					box(Rect2(-25,-126,50,38))
			else:
				for y in [-140,-85,-30]:
					line(Vector2(-w/2+4,y),Vector2(w/2-4,y),2)
					line(Vector2(-10,y-22),Vector2(10,y-22),3)
			words(caption,Vector2(-w/2,-208),20)
			if kind == "deadline":
				words("已结束" if model != null and model.battle_results.has("office_deadline") else "可选挑战",Vector2(-w/2,-192),15)
		"notice", "rules":
			line(Vector2(-w/3,-10),Vector2(-w/3,-90),4)
			line(Vector2(w/3,-10),Vector2(w/3,-90),4)
			box(Rect2(-w/2,-160,w,136))
			words(caption,Vector2(-w/2+10,-132),20)
			var text := "一人一表" if kind == "rules" else ("已取走" if model != null and model.applied_effect_ids.has("noticeboard_sign") else "今日停业")
			words(text,Vector2(-w/2+14,-95),18)
			words("按 E 查看",Vector2(-w/2+10,-50),16)
		"gatekeeper":
			if solid_enabled:
				person(Vector2.ZERO)
				words("守门人",Vector2(-29,-137),18)
			else:
				line(Vector2(0,-90),Vector2(0,0))
				box(Rect2(-42,-120,84,49))
				words("今日停业",Vector2(-38,-88),18)
		"door":
			box(Rect2(-47,-198,94,198))
			box(Rect2(-34,-179,68,51))
			words(caption,Vector2(-29,-146),20)
			draw_circle(Vector2(28,-81),4,INK)
			if interaction_id == "town_exit" and (model == null or not model.gate_resolved):
				for x in [-28,-10,10,28]:
					line(Vector2(x,-122),Vector2(x,-7))
		"barrels":
			for x in [-23,23]:
				box(Rect2(x-21,-69,42,69))
				for y in [-53,-16]:
					line(Vector2(x-21,y),Vector2(x+21,y),4)
		_:
			var h := 102.0 if kind == "supplies" else 50.0
			box(Rect2(-w/2,-h,w,h))
			line(Vector2(-w/2,-h+17),Vector2(w/2,-h+17))
			words(caption,Vector2(-w/2,-h-48 if kind == "toolbox" else -h-12),18)
			if kind == "toolbox":
				box(Rect2(-16,-h-12,32,12))
				if model == null or not model.has_item("crowbar"):
					line(Vector2(-25,-h-19),Vector2(20,-h-36),4)
			elif kind == "supplies" or kind == "cache":
				line(Vector2(0,-h+28),Vector2(0,-15),3)
				line(Vector2(-12,-h+40),Vector2(12,-h+40),3)
			var taken := false
			if model != null:
				taken = (kind == "supplies" and model.reward_ledger.has(model.STATUS_SOURCE)) or (kind == "cache" and model.objective_resolutions.has("street_firstaid_cache")) or (kind == "drawer" and model.objective_resolutions.has("office_supply_drawer")) or (kind == "coat" and model.reward_ledger.has(model.COAT_SOURCE))
			if taken:
				words("已取走",Vector2(-w/2+3,-8),15)
	super._draw()
