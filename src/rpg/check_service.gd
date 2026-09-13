extends RefCounted
const NAMES = {"body":"体魄","wits":"机敏","will":"意志"}
static func preview(model: RefCounted, id: String) -> Dictionary:
	var d: Dictionary = model.registry.checks.get(id,{})
	var result := {"attribute":"","current":0,"required":0,"passed":false,"reason":"未知判定。","resolved":false}
	if d.is_empty():
		return result
	var current: int = model.get_effective_stats().effective[d.attribute]
	var required: int = int(d.threshold)
	var resolved: bool = model.objective_resolutions.has(d.objective_id)
	result.merge({"attribute":d.attribute,"current":current,"required":required,"passed":current >= required,"resolved":resolved},true)
	result.reason = "[%s%d｜当前%d，%s]" % [NAMES[d.attribute],required,current,"满足" if current >= required else "还差%d" % (required-current)]
	if resolved:
		result.reason += " " + model.registry.objectives[d.objective_id].completed_text
	return result
