extends PanelContainer
signal use_requested(id: String)
signal dismissed
signal character_requested(id: String)
var character_button: Button
signal reset_requested
const ICONS = {
	"document":preload("res://assets/items/document.svg"),
	"cup":preload("res://assets/items/cup.svg"),
	"tonic":preload("res://assets/items/tonic.svg"),
	"sandwich":preload("res://assets/items/sandwich.svg"),
	"stamp":preload("res://assets/items/stamp.svg"),
	"apron":preload("res://assets/items/apron.svg"),
	"glasses":preload("res://assets/items/glasses.svg"),
	"coat":preload("res://assets/items/coat.svg"),
	"staples":preload("res://assets/items/staples.svg")
}
var model: RefCounted
var context: String = "exploration"
var selected_id: String = ""
var category: String = "all"
var heading: Label
var description: RichTextLabel
var list: VBoxContainer
var scroll: ScrollContainer
var use_button: Button
var close_button: Button
var reset_button: Button
var tabs: HBoxContainer
var status_label: Label
var notice: String = ""
var serial: int = 0

func _ready() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation",8)
	add_child(root)
	heading = Label.new()
	root.add_child(heading)
	tabs = HBoxContainer.new()
	root.add_child(tabs)
	for pair in [["all","全部"],["food","食品"],["consumable","药水"],["quest","任务"],["material","材料"],["equipment","装备"]]:
		var button := Button.new()
		button.text = pair[1]
		button.set_meta("category",pair[0])
		button.pressed.connect(filter_by.bind(pair[0]))
		tabs.add_child(button)
	character_button = Button.new()
	character_button.text = "人物 / C"
	character_button.pressed.connect(func(): character_requested.emit(""))
	tabs.add_child(character_button)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",20)
	root.add_child(body)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size.x = 420
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	body.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	description = RichTextLabel.new()
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description.scroll_active = true
	description.add_theme_color_override("default_color",Color("242424"))
	description.focus_mode = Control.FOCUS_ALL
	description.add_theme_font_size_override("normal_font_size",19)
	body.add_child(description)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(buttons)
	status_label = Label.new()
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size",17)
	buttons.add_child(status_label)
	use_button = Button.new()
	use_button.text = "确认使用 1 件 / →"
	use_button.custom_minimum_size.x = 210
	use_button.pressed.connect(request_selected)
	buttons.add_child(use_button)
	reset_button = Button.new()
	reset_button.text = "从酒馆重新开始…"
	reset_button.pressed.connect(func(): close(); reset_requested.emit())
	buttons.add_child(reset_button)
	close_button = Button.new()
	close_button.text = "返回探索 / Esc"
	close_button.custom_minimum_size.x = 230
	close_button.pressed.connect(close)
	buttons.add_child(close_button)
	hide()

func open(owner_model: RefCounted, use_context: String) -> void:
	model = owner_model
	context = use_context
	notice = ""
	category = "all"
	position = Vector2(24,500) if context == "battle" else Vector2(110,110)
	size = Vector2(1232,210) if context == "battle" else Vector2(1060,520)
	character_button.visible = context == "exploration"
	reset_button.visible = context == "exploration"
	close_button.text = "取消 / Esc" if context == "battle" else "返回探索 / Esc"
	show()
	rebuild()

func filter_by(value: String) -> void:
	category = value
	notice = ""
	rebuild()

func rebuild() -> void:
	var old_index := 0
	for i in list.get_child_count():
		if list.get_child(i).get_meta("item_id","") == selected_id:
			old_index = i
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var ids: Array[String] = []
	for id in model.registry.items:
		var definition: Dictionary = model.registry.item(id)
		if model.get_item_count(id) > 0 and (category == "all" or category == definition.category):
			ids.append(id)
	ids.sort_custom(func(a: String,b: String): return (model.registry.item(a).category + ":" + a) < (model.registry.item(b).category + ":" + b))
	if selected_id not in ids:
		selected_id = ids[mini(old_index,ids.size()-1)] if not ids.is_empty() else ""
	for id in ids:
		var definition: Dictionary = model.registry.item(id)
		var button := Button.new()
		button.text = "%s%s ×%d" % ["✓ " if id in model.equipment.values() else "",definition.name,model.get_item_count(id)]
		button.icon = ICONS[definition.icon_id]
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width",32)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(395,45)
		button.set_meta("item_id",id)
		button.pressed.connect(select_item.bind(id))
		button.focus_entered.connect(select_item.bind(id))
		list.add_child(button)
		button.focus_neighbor_right = button.get_path_to(use_button)
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "这个分类暂时没有物品。"
		list.add_child(empty)
		close_button.grab_focus()
	else:
		for button in list.get_children():
			if button.get_meta("item_id","") == selected_id:
				button.grab_focus()
	select_item(selected_id)

func select_item(id: String) -> void:
	if selected_id != id:
		notice = ""
	selected_id = id
	heading.text = "%s  ·  HP %d / %d  ·  累计经验 %d" % ["战斗道具" if context == "battle" else "随身物品",model.player.hp,model.player.max_hp,model.xp_total]
	use_button.visible = false
	status_label.text = notice
	if id.is_empty():
		description.text = "向酒馆老板领取一次外出补给。休息可免费恢复 HP。" + ("\n" + notice if not notice.is_empty() else "")
		return
	var definition: Dictionary = model.registry.item(id)
	var preview: Dictionary = model.preview_item_use(id,context)
	status_label.text = notice if not notice.is_empty() else preview.message
	var effect_text := ""
	for effect in definition.effects:
		match effect.op:
			"heal_flat": effect_text += "恢复 %d HP。 " % effect.amount
			"apply_status": effect_text += "施加：%s。 " % model.registry.statuses[effect.status_id].name
			"remove_status_by_tag": effect_text += "解除全部减益。 "
	var contexts := "探索 / 战斗" if definition.usable_contexts.size() == 2 else ("仅探索" if "exploration" in definition.usable_contexts else ("仅战斗" if "battle" in definition.usable_contexts else "不可直接使用"))
	description.text = "%s ×%d\n%s\n%s%s\n%s%s" % [definition.name,model.get_item_count(id),definition.description,effect_text,contexts,preview.message,("\n" + notice) if not notice.is_empty() else ""]
	for button in list.get_children():
		if button.get_meta("item_id","") == selected_id:
			use_button.focus_neighbor_left = use_button.get_path_to(button)
	use_button.visible = not definition.usable_contexts.is_empty()
	use_button.disabled = not preview.ok
	use_button.text = "确认使用 1 件 / →"
	if definition.category == "equipment":
		use_button.visible = context == "exploration"
		use_button.disabled = false
		use_button.text = "比较 / 穿戴 →"
		status_label.text = "前往人物页比较装备。"
	use_button.tooltip_text = preview.message

func show_result(result: Dictionary) -> void:
	notice = result.message
	rebuild()

func close() -> void:
	hide()
	dismissed.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.echo:
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") or (context == "exploration" and event.is_action_pressed("inventory")):
		close()
		get_viewport().set_input_as_handled()

func request_selected() -> void:
	if model.registry.item(selected_id).get("category") == "equipment":
		character_requested.emit(selected_id)
	else:
		use_requested.emit(selected_id)
