extends PanelContainer
signal dismissed
signal use_requested(id: String)
const Icons = preload("res://src/ui/item_picker.gd")
const Growth = preload("res://src/rpg/progression_service.gd")
var model: RefCounted
var battle_state: RefCounted
var heading: Label
var progress: ProgressBar
var list: VBoxContainer
var scroll: ScrollContainer
var description: RichTextLabel
var action_button: Button
var close_button: Button
var selected_id := ""
var pending := false
var command_id := ""
var serial := 0
var notice := ""
var consumed_confirmation := false

func _ready() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation",8)
	add_child(root)
	heading = Label.new()
	root.add_child(heading)
	progress = ProgressBar.new()
	progress.custom_minimum_size.y = 12
	progress.show_percentage = false
	root.add_child(progress)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation",18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size.x = 380
	scroll.follow_focus = true
	body.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	description = RichTextLabel.new()
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description.focus_mode = Control.FOCUS_ALL
	description.add_theme_color_override("default_color",Color("242424"))
	description.add_theme_font_size_override("normal_font_size",19)
	body.add_child(description)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(footer)
	action_button = Button.new()
	action_button.custom_minimum_size = Vector2(320,42)
	action_button.pressed.connect(confirm)
	footer.add_child(action_button)
	close_button = Button.new()
	close_button.custom_minimum_size = Vector2(200,42)
	close_button.text = "返回 / Esc"
	close_button.pressed.connect(close)
	footer.add_child(close_button)
	hide()

func open(owner_model: RefCounted, state: RefCounted = null) -> void:
	model = owner_model
	battle_state = state
	pending = false
	consumed_confirmation = false
	notice = ""
	position = Vector2(24,500) if state != null else Vector2(110,110)
	size = Vector2(1232,210) if state != null else Vector2(1060,520)
	progress.visible = state == null
	show()
	rebuild()
	close_button.grab_focus()

func rebuild() -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var ids: Array = []
	for id in model.registry.skills:
		var definition: Dictionary = model.registry.skill(id)
		if battle_state == null or (definition.kind == "active" and model.skills.has(id)):
			ids.append(id)
			var button := Button.new()
			button.text = "%s · %s" % [definition.name,("等级 %d" % model.skills[id]) if model.skills.has(id) else "未学习"]
			button.icon = Icons.ICONS[definition.icon_id]
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width",30)
			button.custom_minimum_size = Vector2(355,44)
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.set_meta("skill_id",id)
			button.pressed.connect(select_skill.bind(id))
			button.focus_entered.connect(select_skill.bind(id))
			list.add_child(button)
			button.focus_neighbor_right = button.get_path_to(action_button)
	if selected_id not in ids:
		selected_id = str(ids[0]) if not ids.is_empty() else ""
	if ids.is_empty():
		var label := Label.new()
		label.text = "没有已学主动技能。"
		list.add_child(label)
	select_skill(selected_id)
	refresh_heading()

func refresh_heading() -> void:
	var view: Dictionary = model.get_progression_view()
	heading.text = "%s · 等级 %d · XP %d · 属性点 %d / 技能点 %d" % ["战斗技能" if battle_state != null else "技能学习",view.level,model.xp_total,view.attribute_points,view.skill_points]
	heading.text += " · 已达等级上限" if view.at_cap else " · 下级还需%d XP" % view.remaining_xp
	progress.value = view.progress*100
	progress.tooltip_text = "当前等级上限" if view.at_cap else "距离下一级还需 %d XP" % view.remaining_xp

func effect_text(id: String, rank: int) -> String:
	if rank == 0:
		return "尚未学习"
	var definition: Dictionary = model.registry.skill(id)
	if definition.kind == "passive":
		return "机敏 +%d（持续生效，不占战斗行动）" % definition.rank_offsets[rank-1]
	var raw := Growth.skill_raw(definition,rank,model.player)
	var damage: int = maxi(1,raw-(battle_state.enemy.defense if battle_state != null else 0))
	return "伤害 %d%s · 每场一次" % [damage,"（对当前敌人）" if battle_state != null else "（目标防御为0）"]

func select_skill(id: String) -> void:
	selected_id = id
	pending = false
	consumed_confirmation = false
	serial += 1
	command_id = "skill:%d:%d" % [get_instance_id(),serial]
	if id.is_empty():
		description.text = "可返回选择普通攻击或道具。"
		action_button.disabled = true
		return
	var definition: Dictionary = model.registry.skill(id)
	var rank: int = model.skills.get(id,0)
	var next := mini(3,rank+1)
	var reason := ""
	var valid := false
	if battle_state != null:
		valid = battle_state.can_use_skill(id)
		reason = "确认有效技能才消耗一次行动。" if valid else "本场次数已用尽，或尚未轮到你。"
	else:
		var preview: Dictionary = model.preview_skill_purchase(id)
		valid = preview.ok
		reason = preview.message
	description.text = "%s · %s\n当前：%s\n%s\n%s\n%s" % [definition.name,definition.description,effect_text(id,rank),
		("下一级：%s · 需要等级 %d / %d技能点" % [effect_text(id,next),definition.rank_required_levels[next-1],definition.rank_point_costs[next-1]]) if rank < 3 and battle_state == null else "已到最高技能等级" if rank == 3 else "",
		reason,notice]
	action_button.text = "确认使用 / →" if battle_state != null else "学习 / 升级…"
	action_button.disabled = not valid
	for button in list.get_children():
		if button.get_meta("skill_id","") == id:
			action_button.focus_neighbor_left = action_button.get_path_to(button)

func confirm() -> void:
	if action_button.disabled or consumed_confirmation:
		return
	if battle_state != null:
		use_requested.emit(selected_id)
		return
	if not pending:
		pending = true
		description.text += "\n确认花费技能点？此操作不能撤销。"
		action_button.text = "确认花费技能点"
		return
	var result: Dictionary = model.learn_or_upgrade_skill(selected_id,command_id)
	notice = result.message
	rebuild()
	consumed_confirmation = true
	pending = false
	action_button.disabled = true
	close_button.grab_focus()

func close() -> void:
	hide()
	dismissed.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.echo:
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("skills"):
		close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory") or event.is_action_pressed("character") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
