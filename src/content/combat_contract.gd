@tool
extends RefCounted
const Catalog = preload("res://src/content/authoring_catalog.gd")
const Registry = preload("res://src/rpg/content_registry.gd")
const DEV = "res://examples/content_authoring/combat/"
const KINDS = ["enemies","encounters","arenas"]

static func catalog_for(path: String, data: Dictionary = {}) -> RefCounted:
	var registry = Registry.new()
	if not path.begins_with("res://content/"):
		for kind in KINDS+["objectives","rewards","checks"]:
			registry.get(kind).merge(Catalog.read(DEV+kind+".json"),true)
	var kind = path.get_file().get_basename()
	if kind in KINDS:
		registry.set(kind,data.duplicate(true) if path.begins_with("res://content/") else merged(registry.get(kind),data))
	registry.install_encounter_rewards()
	return registry

static func merged(base: Dictionary, changes: Dictionary) -> Dictionary:
	var result = base.duplicate(true)
	result.merge(changes,true)
	return result

static func validate(data: Dictionary, path: String) -> Array:
	var issues: Array = []
	var kind = path.get_file().get_basename()
	for id in data:
		if not Catalog.valid_id(id) or not data[id] is Dictionary:
			issues.append(Catalog.issue("INVALID_VALUE",path,id,"id","需要合法ID与对象"))
			continue
		if path.begins_with("res://content/") and id.begins_with("dev_"):
			issues.append(Catalog.issue("PREVIEW_UNSAFE",path,id,"id","正式目录不能注册dev内容"))
		if path.begins_with("res://content/"):
			for field in ["scene","visual_scene"]:
				if str(data[id].get(field,"")).begins_with("res://examples/") or str(data[id].get(field,"")).begins_with("res://.godot/"): issues.append(Catalog.issue("PREVIEW_UNSAFE",path,id,field,"正式定义不能引用制作资源"))
		for field in ["current_hp","inventory","remaining","battle_id","position","reward_claimed"]:
			if data[id].has(field): issues.append(Catalog.issue("INVALID_VALUE",path,id,field,"定义不保存实例状态或空间坐标"))
		if kind == "enemies":
			if not data[id].get("status_actions",[]) is Array:
				issues.append(Catalog.issue("INVALID_VALUE",path,id,"status_actions","需要行动数组"))
				continue
			for rule in data[id].get("status_actions",[]):
				if not rule is Dictionary or not Registry.integer(rule.get("every"),0 if rule.get("mode") == "once" else 1,0 if rule.get("mode") == "once" else 99):
					issues.append(Catalog.issue("INVALID_VALUE",path,id,"status_actions.every","新周期行动间隔至少为1"))
	if not issues.is_empty(): return issues
	var registry = catalog_for(path,data)
	var error = registry.validate_objective_content()
	if not error.is_empty(): issues.append(Catalog.issue("INVALID_VALUE",path,"",kind,error))
	return issues
