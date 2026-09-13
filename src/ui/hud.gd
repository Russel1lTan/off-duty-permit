extends Control
signal skills_requested
var objective: Label
var prompt: Label
var bag: Label
var room_label: Label
var save_status: Label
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
	save_status = make_label("", Vector2(680, 98), 16)
	prompt = make_label("", Vector2(0, 651), 20)
	var hint_background := StyleBoxFlat.new()
	hint_background.bg_color = Color("f6f4ed")
	prompt.add_theme_stylebox_override("normal", hint_background)
	prompt.size.x = 1280
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	make_label("WASD / 方向键 走动     E 互动     I 背包     C 人物     K 技能     Esc 暂停", Vector2(40, 686), 16)
	var skills_button := Button.new()
	skills_button.text = "技能 / K"
	skills_button.position = Vector2(1100,92)
	skills_button.custom_minimum_size = Vector2(125,36)
	skills_button.pressed.connect(func(): skills_requested.emit())
	add_child(skills_button)
	make_label("选项：↑ ↓ + Enter / 鼠标    Esc 关闭", Vector2(820, 686), 16)
func refresh(model: GameStateModel) -> void:
	room_label.text = {"tavern": "第一幕 / 最后一杯酒馆", "street": "第二幕 / 下班大道", "office": "第二幕 / 下班许可办事处"}[model.scene_id]
	if model.quest_completed:
		objective.text = "✓ 已离开小镇 · 下班了"
	elif model.gate_resolved:
		objective.text = "目标 / 通路已开放，前往小镇出口"
	elif model.has_item("stamped_permit"):
		objective.text = "目标 / 向街道守门人出示许可证"
	elif model.has_item("closed_sign"):
		objective.text = "目标 / 在守门人旁挂上停业牌"
	elif model.clerk_briefed:
		objective.text = "指引完成 / 取表办证，或从告示牌取牌"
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
	bag.text = "HP %d / %d · 物品 %d 种 · XP %d · 等级 %d" % [model.player.hp,model.player.max_hp,model.inventory.size(),model.xp_total,model.get_progression_view().level]
