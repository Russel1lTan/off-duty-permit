extends PanelContainer
signal dismissed
const Stats = preload("res://src/rpg/stat_calculator.gd")
const Icons = preload("res://src/ui/item_picker.gd")
const NAMES = {"body":"体魄","wits":"机敏","will":"意志","max_hp":"最大 HP","attack_power":"普通攻击","skill_power":"特殊技能","defense":"防御"}
const SLOT_NAMES = {"weapon":"武器","outfit":"衣装","trinket":"饰品"}
var model: RefCounted
var heading: Label
var stats_text: RichTextLabel
var compare_text: RichTextLabel
var list: VBoxContainer
var scroll: ScrollContainer
var confirm_button: Button
var close_button: Button
var selected_id := ""
var selected_slot := "weapon"
var command_id := ""
var serial := 0
var notice := ""
var readonly := false
var allocating := ""
var attribute_buttons: HBoxContainer
var progress: ProgressBar

func _ready() -> void:
	position = Vector2(60,100)
	size = Vector2(1160,540)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation",10)
	add_child(root)
	heading = Label.new()
	root.add_child(heading)
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.custom_minimum_size.y = 10
	root.add_child(progress)
	attribute_buttons = HBoxContainer.new()
	root.add_child(attribute_buttons)
	for id in Stats.ATTRIBUTES:
		var button := Button.new()
		button.text = "分配 " + NAMES[id] + " +1…"
		button.pressed.connect(preview_attribute.bind(id))
		attribute_buttons.add_child(button)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",16)
	root.add_child(body)
	stats_text = text_panel(body,350)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var label := Label.new()
	label.text = "装备槽 / 持有装备 · ↑↓ 选择，→ 确认"
	right.add_child(label)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(350,180)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	right.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	compare_text = text_panel(body,350)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(bottom)
	confirm_button = Button.new()
	confirm_button.text = "确认换装 / →"
	confirm_button.custom_minimum_size = Vector2(240,44)
	confirm_button.pressed.connect(confirm)
	bottom.add_child(confirm_button)
	close_button = Button.new()
	close_button.text = "返回 / Esc"
	close_button.custom_minimum_size = Vector2(210,44)
	close_button.pressed.connect(close)
	bottom.add_child(close_button)
	hide()

func text_panel(parent: Node, width: int) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.custom_minimum_size.x = width
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("default_color",Color("242424"))
	label.add_theme_font_size_override("normal_font_size",19)
	label.focus_mode = Control.FOCUS_ALL
	parent.add_child(label)
	return label

func open(owner_model: RefCounted, in_battle: bool, item_id: String = "") -> void:
	model = owner_model
	readonly = in_battle
	allocating = ""
	notice = ""
	show()
	rebuild()
	if not item_id.is_empty() and model.registry.item(item_id).get("category") == "equipment":
		select_item(item_id,model.registry.item(item_id).equipment.slot)
	else:
		select_item("",selected_slot)

func rebuild() -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	for slot in model.SLOTS:
		var worn: String = model.equipment[slot]
		add_row("%s：%s / 卸下" % [SLOT_NAMES[slot],"空" if worn.is_empty() else model.registry.item(worn).name],"",slot)
		for id in model.registry.items:
			var item: Dictionary = model.registry.item(id)
			if item.category == "equipment" and item.equipment.slot == slot and model.get_item_count(id) > 0:
				add_row(("✓ " if worn == id else "    ") + item.name + " ×" + str(model.get_item_count(id)),id,slot)
	refresh_stats()

func add_row(text: String, id: String, slot: String) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(355,43)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not id.is_empty():
		button.icon = Icons.ICONS[model.registry.item(id).icon_id]
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width",30)
	button.set_meta("item_id",id)
	button.set_meta("slot",slot)
	button.pressed.connect(select_item.bind(id,slot))
	button.focus_entered.connect(select_item.bind(id,slot))
	list.add_child(button)
	button.focus_neighbor_right = button.get_path_to(confirm_button)

func refresh_stats() -> void:
	var stats: Dictionary = model.get_effective_stats()
	heading.text = "人物 · 上班族  /  HP %d / %d  /  累计经验 %d%s" % [model.player.hp,model.player.max_hp,model.xp_total,"  /  战斗中仅查看" if readonly else ""]
	var view: Dictionary = model.get_progression_view()
	heading.text = "人物 · 等级%d · HP %d/%d · XP %d%s · 属性点%d / 技能点%d" % [view.level,model.player.hp,model.player.max_hp,model.xp_total,"（上限）" if view.at_cap else "/"+str(view.next_xp),view.attribute_points,view.skill_points] + (" · 战斗中仅查看" if readonly else "")
	progress.value = view.progress*100
	progress.tooltip_text = "当前等级上限" if view.at_cap else "距下一级还需 %d XP" % view.remaining_xp
	for button in attribute_buttons.get_children():
		button.disabled = readonly or view.attribute_points < 1
	var text := "基础属性与来源\n"
	for id in Stats.ATTRIBUTES:
		text += "%s  %d  （基础%d + 分配%d）\n" % [NAMES[id],stats.effective[id],model.base_attributes[id],model.allocated_attributes[id]]
	text += "\n最终数值\n"
	for id in stats.derived:
		text += "%s  %d\n" % [NAMES[id],stats.derived[id]]
	text += "\n装备修正\n"
	var found := false
	for source in stats.sources:
		if source.source_id.begins_with("skill:"):
			text += "%s：%s %+d\n" % [model.registry.skill(source.source_id.trim_prefix("skill:")).name,NAMES[source.stat_id],source.add]
		if source.source_id.begins_with("equipment:"):
			found = true
			text += "%s：%s %+d\n" % [model.registry.item(source.source_id.trim_prefix("equipment:")).name,NAMES[source.stat_id],source.add]
	if not found:
		text += "无装备加成\n"
	text += "\nHP = 16 + 体魄×4 + 装备\n攻击 = 4 + 体魄 + 装备\n技能 = 6 + 意志 + 装备\n防御 = max(0, 机敏÷2取整−1+装备)"
	var status_text := ""
	for entry in model.get_status_view():
		status_text += entry.description+"\n\n"
	if not status_text.is_empty():
		text = status_text+text
	stats_text.text = text

func select_item(id: String, slot: String) -> void:
	allocating = ""
	selected_id = id
	selected_slot = slot
	serial += 1
	command_id = "equipment:%d:%d" % [get_instance_id(),serial]
	var preview: Dictionary = model.preview_equip(id,slot)
	var title: String = "卸下" + SLOT_NAMES[slot] if id.is_empty() else model.registry.item(id).name
	var text := title + "\n"
	if not id.is_empty():
		text += model.registry.item(id).description + "\n"
	text += "\n穿前 → 穿后（差值）\n"
	if preview.has("diff"):
		for field in Stats.STATS:
			var group := "effective" if field in Stats.ATTRIBUTES else "derived"
			text += "%s  %d → %d  (%+d)\n" % [NAMES[field],preview.before[group][field],preview.after[group][field],preview.diff[field]]
	text += "\n" + preview.message + "\n" + notice
	compare_text.text = text
	confirm_button.disabled = readonly or not preview.ok
	confirm_button.text = "战斗中仅查看" if readonly else "确认" + ("卸下" if id.is_empty() else "穿戴") + " / →"
	for button in list.get_children():
		if button.get_meta("item_id") == id and button.get_meta("slot") == slot:
			confirm_button.focus_neighbor_left = confirm_button.get_path_to(button)
	refresh_stats()

func confirm() -> void:
	if readonly or confirm_button.disabled:
		return
	var result: Dictionary = model.allocate_attribute(allocating,command_id) if not allocating.is_empty() else model.try_equip(selected_id,selected_slot,command_id)
	notice = result.message
	rebuild()
	select_item(selected_id,selected_slot)
	# Move focus away from confirm: a held key or double click cannot apply another command.
	confirm_button.disabled = true
	close_button.grab_focus()

func close() -> void:
	hide()
	dismissed.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.echo:
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("character"):
		close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()

func preview_attribute(id: String) -> void:
	allocating = id
	serial += 1
	command_id = "attribute:%d:%d" % [get_instance_id(),serial]
	compare_text.text = "分配 " + NAMES[id] + " +1\n将花费 1 属性点。不能撤销。\n生命上限增加不治疗当前 HP。"
	confirm_button.text = "确认花费 1 属性点"
	confirm_button.disabled = readonly or model.get_progression_view().attribute_points < 1
	confirm_button.grab_focus()
