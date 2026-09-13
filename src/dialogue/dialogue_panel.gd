extends PanelContainer
signal action_selected(action: String, next_id: String)
signal closed
var body: RichTextLabel
var heading: Label
var options_box: VBoxContainer
var kind: String = ""
func _ready() -> void:
	position = Vector2(230, 155)
	size = Vector2(820, 400)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	heading = Label.new()
	heading.add_theme_font_size_override("font_size", 25)
	column.add_child(heading)
	body = RichTextLabel.new()
	body.add_theme_color_override("default_color",Color("242424"))
	body.add_theme_font_size_override("normal_font_size",20)
	body.scroll_active = true
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.y = 100
	column.add_child(body)
	options_box = VBoxContainer.new()
	options_box.add_theme_constant_override("separation", 8)
	column.add_child(options_box)
	hide()
func open_panel(title: String, text: String, options: Array, panel_kind: String = "dialogue") -> void:
	kind = panel_kind
	heading.text = title
	body.text = text
	for child in options_box.get_children():
		options_box.remove_child(child)
		child.queue_free()
	for option in options:
		var button := Button.new()
		button.text = option.text
		button.disabled = option.get("disabled", false)
		button.custom_minimum_size.y = 40
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.set_meta("action", option.action)
		if option.has("hint"):
			button.tooltip_text = option.hint
			button.focus_entered.connect(func(): body.text = text + "\n" + option.hint)
			button.mouse_entered.connect(func(): body.text = text + "\n" + option.hint)
		button.pressed.connect(func(): action_selected.emit(option.action, option.get("next", "")))
		options_box.add_child(button)
	show()
	for button in options_box.get_children():
		if not button.disabled:
			button.grab_focus()
			break
func close_panel() -> void:
	hide()
	kind = ""
	closed.emit()
