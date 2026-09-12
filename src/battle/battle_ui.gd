extends PanelContainer
signal action_selected(action: String)
var heading: Label
var hp_label: Label
var log_label: Label
var options_box: VBoxContainer
var feedback: Dictionary = {}
var flash: float = 0.0
var state: RefCounted
func _ready() -> void:
	position = Vector2(130,125)
	size = Vector2(1020,550)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",10)
	add_child(column)
	heading = Label.new()
	column.add_child(heading)
	hp_label = Label.new()
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hp_label)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(970,185)
	stage.draw.connect(draw_fighters.bind(stage))
	column.add_child(stage)
	log_label = Label.new()
	log_label.custom_minimum_size.y = 64
	log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(log_label)
	options_box = VBoxContainer.new()
	options_box.add_theme_constant_override("separation",5)
	column.add_child(options_box)
	for action in ["attack","skill","item","return"]:
		var button := Button.new()
		button.custom_minimum_size.y = 42
		button.set_meta("action",action)
		button.pressed.connect(func(): action_selected.emit(action))
		options_box.add_child(button)
	hide()
func _process(delta: float) -> void:
	if visible:
		flash = maxf(0,flash-delta)
		get_child(0).get_child(2).queue_redraw()
func draw_fighters(stage: Control) -> void:
	var ink := Color("292929")
	var shift := sin(flash*90)*9 if flash > 0 else 0.0
	var px := 250.0 + (shift if feedback.get("target") == "player" else 0.0)
	var ex := 735.0 + (shift if feedback.get("target") == "enemy" else 0.0)
	stage.draw_arc(Vector2(px,42),22,0,TAU,32,ink,4,true)
	for pair in [[Vector2(px,64),Vector2(px,118)],[Vector2(px,80),Vector2(px-35,106)],[Vector2(px,80),Vector2(px+35,99)],[Vector2(px,118),Vector2(px-25,163)],[Vector2(px,118),Vector2(px+25,163)]]:
		stage.draw_line(pair[0],pair[1],ink,4,true)
	stage.draw_rect(Rect2(ex-47,15,94,148),ink,false,4)
	for y in [61,108]:
		stage.draw_line(Vector2(ex-47,y),Vector2(ex+47,y),ink,3)
	for y in [40,86,134]:
		stage.draw_line(Vector2(ex-12,y),Vector2(ex+12,y),ink,4)
	if flash > 0:
		var point := Vector2(px+45,60) if feedback.get("target") == "player" else Vector2(ex+55,60)
		stage.draw_string(get_theme_default_font(),point,("+" if feedback.get("heal",false) else "-")+str(feedback.get("amount",0)),HORIZONTAL_ALIGNMENT_LEFT,-1,32,ink)
func show_event(event: Dictionary) -> void:
	feedback = event
	flash = 0.4
	log_label.text = event.text + "\n" + log_label.text.get_slice("\n",0)
func refresh(battle: RefCounted, busy: bool) -> void:
	state = battle
	heading.text = "可选遭遇 · 催办柜     /     第 %d 回合 · %s" % [battle.turn, "行动结算中" if busy else "请选择行动"]
	hp_label.text = "你的 HP  %d / %d                       催办柜 HP  %d / %d" % [battle.player.hp,battle.player.max_hp,battle.enemy.hp,battle.enemy.max_hp]
	var labels := ["普通攻击 · 敲柜门  [伤害 6]","据理力争  [伤害 12 · 每场一次]","半杯凉茶  [恢复 10 HP · 每场一份]","返回探索"]
	for i in 4:
		var button: Button = options_box.get_child(i)
		var action: String = button.get_meta("action")
		button.text = labels[i]
		button.visible = (i == 3) == (not battle.outcome.is_empty() and not busy)
		button.disabled = busy or (i < 3 and not battle.can_act(action))
	if not battle.outcome.is_empty() and not busy:
		heading.text = "胜利 · 催办柜获准安静" if battle.outcome == "victory" else "败退 · 你拒绝继续加班"
		log_label.text = ("催办柜停止催办。" if battle.outcome == "victory" else "你退后一步，决定把精力留给下班。") + "
遭遇已结束。主线物品不受影响，返回后可保存。"
	if not busy:
		for button in options_box.get_children():
			if button.visible and not button.disabled:
				button.grab_focus()
				break

func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.echo:
		get_viewport().set_input_as_handled()
