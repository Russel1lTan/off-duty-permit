extends RefCounted
var world: Node2D
var current_id := ""
var allowed_methods: Array = []
var command_id := ""
var serial := 0
func _init(owner_world: Node2D) -> void:
	world = owner_world
func open(id: String, methods: Array = []) -> void:
	current_id = id
	allowed_methods = methods.duplicate()
	var d: Dictionary = world.model.registry.objectives[id]
	if allowed_methods.is_empty():
		allowed_methods = d.methods.keys()
	serial += 1
	command_id = "objective:%d:%d" % [get_instance_id(),serial]
	var options: Array = []
	var done: bool = world.model.objective_resolutions.has(id)
	for mid in allowed_methods:
		var method: Dictionary = d.methods[mid]
		if method.kind != "interaction":
			continue
		var preview: Dictionary = world.model.preview_objective(id,mid)
		var text: String = method.text
		if not method.check_id.is_empty():
			text += " " + world.model.preview_check(method.check_id).reason.split("]")[0] + "]"
		options.append({"text":text,"action":"objective:"+mid,"disabled":done,"hint":preview.message})
	options.append({"text":"返回探索","action":"close","hint":"此处已完成，可以继续探索。" if done else "可以关闭后换装、加点，再回来尝试；失败不消耗物品。"})
	var body: String = d.completed_text if done else d.description
	if not done and allowed_methods.size() == 1:
		body = d.methods[allowed_methods[0]].get("prompt",body)
	world.show_panel(d.name,body,options,"objective")
func interact(id: String) -> bool:
	match id:
		"supply_drawer": open("office_supply_drawer")
		"noticeboard_back": open("street_firstaid_cache")
		_: return false
	return true
func perform(action: String) -> bool:
	match action:
		"open_bonus_hint":
			open("clerk_bonus_hint",["persuade"])
			return true
		"read_bonus_hint":
			open("clerk_bonus_hint",["read"])
			return true
		"objective_back":
			if world.modal.kind == "objective_result":
				open(current_id,allowed_methods)
			return true
	if not action.begins_with("objective:"):
		return false
	if world.modal.kind != "objective" or current_id.is_empty():
		return true
	var method := action.trim_prefix("objective:")
	if method not in allowed_methods:
		return true
	var result: Dictionary = world.model.try_resolve_objective(current_id,method,command_id)
	var options: Array = [world.option("返回选择","objective_back"),world.option("返回探索","close")]
	for event in result.events:
		if event.kind == "goto_dialogue":
			options.insert(0,{"text":"继续听说明","action":"objective_dialogue","next":event.id})
	world.show_panel("已完成" if result.ok else "暂未完成",result.message,options,"objective_result")
	return true
