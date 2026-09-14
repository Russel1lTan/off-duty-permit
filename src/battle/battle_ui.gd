extends PanelContainer
signal action_selected(action: String)
const Stage = preload("res://src/battle/battle_stage.gd")
const ActionButton = preload("res://src/battle/battle_action_button.gd")
var heading: Label
var hp_label: Label
var log_label: Label
var options_box: Control
var details: Label
var detail_rows: Array[Label] = []
var turn_label: Label
var hint: Label
var stage: Control
var result_lines: Array[String] = []
var feedback: Dictionary = {}
var state: RefCounted
var busy: bool = false
var status_rows: Array[HBoxContainer] = []
var status_popup: PanelContainer
var status_description: RichTextLabel
var selected: String = "attack"
var hovered: String = ""
var mouse_active: bool = false
func label_at(parent: Control,text: String,pos: Vector2,font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size",font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280,720)
	var empty := StyleBoxEmpty.new()
	add_theme_stylebox_override("panel",empty)
	var surface := Control.new()
	add_child(surface)
	stage = Stage.new()
	stage.size = size
	surface.add_child(stage)
	for x in [175,705]:
		var row := HBoxContainer.new()
		row.position = Vector2(x,480)
		row.size = Vector2(450,28)
		surface.add_child(row)
		status_rows.append(row)
	status_popup = PanelContainer.new()
	status_popup.position = Vector2(340,146)
	status_popup.size = Vector2(600,280)
	var popup_box := VBoxContainer.new()
	status_popup.add_child(popup_box)
	status_description = RichTextLabel.new()
	status_description.custom_minimum_size = Vector2(570,220)
	status_description.add_theme_color_override("default_color",Color("242424"))
	status_description.add_theme_font_size_override("normal_font_size",20)
	status_description.focus_mode = Control.FOCUS_ALL
	popup_box.add_child(status_description)
	var close_status := Button.new()
	close_status.text = "关闭状态说明 / Esc"
	close_status.pressed.connect(close_status_details)
	popup_box.add_child(close_status)
	surface.add_child(status_popup)
	status_popup.hide()
	heading = label_at(surface,"可选遭遇 / 催办柜",Vector2(40,19),28)
	turn_label = label_at(surface,"",Vector2(924,25),20)
	log_label = label_at(surface,"",Vector2(68,74),21)
	log_label.size = Vector2(1144,55)
	log_label.max_lines_visible = 2
	var log_box := StyleBoxFlat.new()
	log_box.bg_color = Color("fbfaf6")
	log_box.border_color = Color("272725")
	log_box.set_border_width_all(2)
	log_box.content_margin_left = 14
	log_box.content_margin_top = 5
	log_label.add_theme_stylebox_override("normal",log_box)
	# Textual HP snapshot retained for diagnostic checks.
	hp_label = label_at(surface,"",Vector2(0,0),18)
	hp_label.hide()
	label_at(surface,"行动",Vector2(45,533),19)
	hint = label_at(surface,"方向键选择 · Enter 确认 · C 人物",Vector2(115,536),16)
	options_box = Control.new()
	options_box.position = Vector2(43,566)
	options_box.size = Vector2(524,130)
	surface.add_child(options_box)
	for i in 4:
		var action: String = ["attack","skill","item","return"][i]
		var button: Button = ActionButton.new() if i < 3 else Button.new()
		button.name = action
		if i < 3:
			button.action = action
		button.position = Vector2(i*176,0) if i < 3 else Vector2(0,16)
		button.size = Vector2(158,105) if i < 3 else Vector2(490,78)
		button.add_theme_font_size_override("font_size",19)
		button.set_meta("action",action)
		button.pressed.connect(func(): action_selected.emit(action))
		button.focus_entered.connect(show_details.bind(action))
		button.mouse_entered.connect(hover_action.bind(action))
		button.mouse_exited.connect(func(): hovered = "")
		options_box.add_child(button)
	for i in 3:
		var button: Button = options_box.get_child(i)
		for direction in ["focus_neighbor_bottom","focus_neighbor_right"]:
			button.set(direction,button.get_path_to(options_box.get_child((i+1)%3)))
		for direction in ["focus_neighbor_top","focus_neighbor_left"]:
			button.set(direction,button.get_path_to(options_box.get_child((i+2)%3)))
	details = label_at(surface,"",Vector2(620,551),22)
	details.size = Vector2(618,113)
	details.hide()
	for i in 3:
		detail_rows.append(label_at(surface,"",Vector2(620,550+i*40),20))
	label_at(surface,"战斗结束后可返回探索并保存",Vector2(622,682),16)
	hide()
func hover_action(action: String) -> void:
	hovered = action
	mouse_active = true
	show_details(action)

func show_event(event: Dictionary) -> void:
	feedback = event
	stage.present(event)
	log_label.text = event.text
func availability(action: String) -> String:
	if busy:
		return "正在结算 · 请等待"
	if state == null:
		return ""
	if action == "skill" and not state.can_act("skill"):
		return "已用尽 · 本场不能再次使用"
	if action == "item":
		return "打开背包选择 · 取消不耗回合"
	return "可使用"
func show_details(action: String) -> void:
	selected = action
	if details == null or state == null:
		return
	if action == "return" and not result_lines.is_empty():
		for i in 3:
			detail_rows[i].text = result_lines[i] if i < result_lines.size() else ""
		return
	var descriptions := {
		"attack":"普通攻击
目标：%s · 伤害 %d · 不限次数" % [state.enemy.display_name.split(" · ")[0],maxi(1,state.player.attack_power-state.enemy.defense)],
		"skill":"技能 / 选择已学主动技能
默认据理力争 · 伤害 %d · 每技能每场一次" % maxi(1,preload("res://src/rpg/progression_service.gd").skill_raw(state.definitions.reasoned_appeal,int(state.learned.get("reasoned_appeal",1)),state.player)-state.enemy.defense),
		"item":"道具 / 共用背包
目标：自己 · 确认使用才消耗数量和回合",
		"return":"遭遇已结束
主线物品不受影响。返回后可手动保存。"
	}
	details.text = descriptions[action]
	if action != "return":
		details.text += "\n" + availability(action)
	var lines := details.text.replace("\r\n","\n").split("\n")
	for i in 3:
		detail_rows[i].text = lines[i] if i < lines.size() else ""

func refresh(battle: RefCounted,is_busy: bool) -> void:
	state = battle
	busy = is_busy
	stage.state = battle
	heading.text = "演练 / 无奖励" if battle.practice else "可选遭遇 / "+battle.enemy.display_name
	turn_label.text = "第 %02d 回合 · %s" % [battle.turn,"行动结算中" if busy else "轮到你行动"]
	hp_label.text = "你 %d / %d · %s %d / %d" % [battle.player.hp,battle.player.max_hp,battle.enemy.display_name,battle.enemy.hp,battle.enemy.max_hp]
	var names := ["

敲柜门","

技能","

道具","返回探索"]
	var finished: bool = not battle.outcome.is_empty() and not busy
	if battle.enemy.id != "deadline_cabinet": names[0] = "\n\n攻击"
	for i in 4:
		var button: Button = options_box.get_child(i)
		var action: String = button.get_meta("action")
		button.text = names[i]
		button.visible = (i == 3) == finished
		button.disabled = busy or (i < 3 and not battle.can_act(action))
		button.tooltip_text = availability(action) if i < 3 else "返回探索后按 Esc 保存"
		button.queue_redraw()
	if finished:
		heading.text = "胜利 / "+battle.enemy.display_name if battle.outcome == "victory" else "败退 / 你拒绝继续加班"
		turn_label.text = "遭遇结束"
		log_label.text = "对手停止行动。你保住了下班的权利。" if battle.outcome == "victory" else "你退后一步，决定把精力留给下班。"
		hint.text = "Enter 返回 / 鼠标点击"
	else:
		hint.text = "结算中，请等待" if busy else "方向键选择 · Enter 确认 · C 人物"
	if not busy:
		for button in options_box.get_children():
			if button.visible and not button.disabled:
				button.grab_focus()
				break
	show_details("return" if finished else (hovered if mouse_active and not hovered.is_empty() else selected))
	refresh_statuses()
	stage.queue_redraw()
func _input(event: InputEvent) -> void:
	if visible and status_popup.visible and event.is_action_pressed("ui_cancel"):
		close_status_details()
		get_viewport().set_input_as_handled()
		return
	if visible:
		if event is InputEventMouseButton or event is InputEventMouseMotion:
			mouse_active = true
		elif event is InputEventKey and event.pressed and not event.echo:
			mouse_active = false
	if visible and event is InputEventKey and event.echo:
		get_viewport().set_input_as_handled()

func close_status_details() -> void:
	status_popup.hide()
	if not busy:
		options_box.get_child(3 if not state.outcome.is_empty() else 0).grab_focus()

func refresh_statuses() -> void:
	if state.model_ref == null:
		return
	var model: RefCounted = state.model_ref.get_ref()
	var views: Array = [model.get_status_view(),state.enemy_statuses.view(model.registry.statuses)]
	for index in 2:
		var row := status_rows[index]
		for child in row.get_children():
			row.remove_child(child)
			child.queue_free()
		for n in mini(views[index].size(),4):
			var entry: Dictionary = views[index][n]
			var button := Button.new()
			button.custom_minimum_size = Vector2(106,28)
			button.add_theme_font_size_override("font_size",16)
			button.text = "%s%s %d%s" % ["＋" if entry.polarity == "beneficial" else "−",entry.name.left(3),entry.remaining,"回" if entry.short_unit == "回合" else "场"]
			button.tooltip_text = entry.description
			button.focus_entered.connect(func(): log_label.text = entry.description.replace("\n"," · "))
			button.pressed.connect(func():
				status_description.text = entry.description
				status_popup.show()
				status_description.grab_focus())
			row.add_child(button)
			button.focus_neighbor_bottom = button.get_path_to(options_box.get_child(0))
		if views[index].size() > 4:
			var more := Button.new()
			more.text = "+%d" % (views[index].size()-4)
			more.pressed.connect(func():
				var descriptions: Array[String] = []
				for entry in views[index]: descriptions.append(entry.description)
				status_description.text = "\n\n".join(descriptions)
				status_popup.show()
				status_description.grab_focus())
			row.add_child(more)
		if row.get_child_count() > 0:
			options_box.get_child(0).focus_neighbor_top = options_box.get_child(0).get_path_to(row.get_child(0))
