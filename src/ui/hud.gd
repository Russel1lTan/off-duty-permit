extends Control
var objective: Label
var prompt: Label
var bag: Label
var room_label: Label
func make_label(text: String, pos: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)
	return label
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	make_label("下班许可证", Vector2(48, 26), 32)
	room_label = make_label("", Vector2(49, 70), 16)
	objective = make_label("", Vector2(680, 32), 21)
	bag = make_label("", Vector2(680, 68), 16)
	prompt = make_label("", Vector2(0, 560), 22)
	prompt.size.x = 1280
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	make_label("A D / ← → 走动     E 互动     I 背包", Vector2(48, 665), 18)
	make_label("选项：↑ ↓ + Enter / 鼠标    Esc 关闭", Vector2(770, 665), 16)
func refresh(model: GameStateModel) -> void:
	room_label.text = {"tavern": "第一幕 / 最后一杯酒馆", "street": "第二幕 / 下班大道", "office": "第二幕 / 下班许可办事处"}[model.scene_id]
	if model.clerk_briefed:
		objective.text = "✓ 办事指引已取得 · 本轮目标完成"
	elif model.scene_id != "tavern":
		objective.text = "目标 / 到办事处询问领证规则"
	elif model.cabinet_loot_taken:
		objective.text = "✓ 取表完成 · 去办事处询问下一步"
	elif model.cabinet_open:
		objective.text = "目标 / 从打开的柜子里取走申请表"
	elif model.has_item("cabinet_key") or model.has_item("crowbar"):
		objective.text = "目标 / 用工具打开右侧柜子"
	else:
		objective.text = "目标 / 找老板借钥匙，或搜索工具箱"
	bag.text = "随身物品 %d / 3    ·    按 I 查看用途与重玩" % model.inventory.size()
