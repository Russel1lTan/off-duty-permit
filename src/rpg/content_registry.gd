extends RefCounted
const MAX_COUNT = 1000000
const MAX_XP = 1000000000
var items: Dictionary = {}
var rewards: Dictionary = {}
var skills: Dictionary = {}
var progression: Dictionary = {}
var error: String = ""
func _init() -> void:
	var definitions: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/items.json"))
	var tables: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/rewards.json"))
	error = validate_tables(definitions,tables)
	if error.is_empty():
		items = definitions
		rewards = tables
		var skill_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/skills.json"))
		var growth: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/progression.json"))
		error = validate_progression(skill_data,growth)
		if error.is_empty():
			skills = skill_data
			progression = growth
static func integer(value: Variant, minimum: int, maximum: int) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and floor(float(value)) == float(value) and value >= minimum and value <= maximum
static func validate_tables(definitions: Variant,tables: Variant) -> String:
	if not definitions is Dictionary or definitions.is_empty() or not tables is Dictionary:
		return "内容表缺失。"
	for id in definitions:
		var d: Variant = definitions[id]
		if not d is Dictionary:
			return "物品定义不是对象。"
		for field in ["id","name","description","use","category","icon_id","target"]:
			if not d.get(field) is String or d[field].is_empty():
				return "物品字段缺失：" + field
		if d.id != id or d.category not in ["food","consumable","quest","material","equipment"] or d.icon_id not in ["document","cup","tonic","sandwich","staples","stamp","apron","glasses","coat"] or d.target != "self":
			return "物品标识或类型无效。"
		if not d.get("unique") is bool or not d.get("consume_on_success") is bool or not d.get("effects") is Array or not d.get("usable_contexts") is Array:
			return "物品效果或上下文结构无效。"
		for context in d.usable_contexts:
			if context not in ["exploration","battle"]:
				return "未知使用上下文。"
		if d.category in ["quest","material","equipment"] and (not d.effects.is_empty() or not d.usable_contexts.is_empty() or d.consume_on_success):
			return "任务与材料不能通用使用。"
		if d.category == "quest" and not d.unique:
			return "任务物品必须唯一。"
		if d.category in ["food","consumable"] and (d.effects.is_empty() or d.usable_contexts.is_empty() or not d.consume_on_success):
			return "用品缺失效果。"
		if d.category == "equipment":
			var gear: Variant = d.get("equipment")
			if not gear is Dictionary or gear.get("slot") not in ["weapon","outfit","trinket"] or not gear.get("modifiers") is Array or gear.modifiers.is_empty():
				return "装备槽位或修正缺失。"
			for modifier in gear.modifiers:
				if not modifier is Dictionary or modifier.get("stat_id") not in ["body","wits","will","max_hp","attack_power","skill_power","defense"] or not integer(modifier.get("add"),-99,99):
					return "装备修正无效。"
		elif d.has("equipment"):
			return "非装备不能带装备定义。"
		for effect in d.effects:
			if not effect is Dictionary or effect.get("op") != "heal_flat" or not integer(effect.get("amount"),1,MAX_COUNT):
				return "未知或无效效果。"
	for source in tables:
		var reason := validate_reward(tables[source],definitions)
		if not reason.is_empty():
			return "rewards[" + str(source) + "]: " + reason
	return ""
static func validate_reward(definition: Variant,definitions: Dictionary) -> String:
	if not definition is Dictionary or not integer(definition.get("xp"),0,MAX_XP) or not definition.get("drops") is Array:
		return "奖励结构无效。"
	for row in definition.drops:
		if not row is Dictionary or not definitions.has(row.get("item_id")) or not integer(row.get("min_qty"),1,MAX_COUNT) or not integer(row.get("max_qty"),1,MAX_COUNT) or row.min_qty > row.max_qty or not integer(row.get("chance_bp"),0,10000):
			return "掉落行无效。"
	return ""
func item(id: String) -> Dictionary:
	return items.get(id,{}).duplicate(true)


static func validate_progression(definitions: Variant, growth: Variant) -> String:
	if not definitions is Dictionary or not growth is Dictionary or not growth.get("thresholds") is Array or growth.thresholds.size() != 5 or not growth.get("content_flags") is Array:
		return "成长定义缺失。"
	var previous := -1
	for threshold in growth.thresholds:
		if not integer(threshold,0,MAX_XP) or threshold <= previous:
			return "等级门槛须为递增整数。"
		previous = int(threshold)
	if growth.thresholds[0] != 0:
		return "初始等级门槛必须为零。"
	for flag in growth.content_flags:
		if not flag is String or flag.is_empty() or growth.content_flags.count(flag) != 1:
			return "内容旗标无效。"
	if not definitions.has("reasoned_appeal"):
		return "缺少默认技能。"
	for id in definitions:
		var d: Variant = definitions[id]
		if not d is Dictionary or d.get("id") != id or not d.get("name") is String or not d.get("description") is String or d.get("kind") not in ["active","passive"]:
			return "技能定义无效。"
		if d.get("icon_id") not in ["document","stamp","glasses"] or not d.get("unlock_flag") is String or (not d.unlock_flag.is_empty() and d.unlock_flag not in growth.content_flags):
			return "技能图标或解锁旗标未注册。"
		if (d.kind == "active" and (d.get("scale_stat") not in ["attack_power","skill_power"] or d.get("target") != "enemy" or not integer(d.get("uses_per_battle"),1,1))) or (d.kind == "passive" and (d.get("scale_stat") not in ["body","wits","will"] or d.get("target") != "self" or not integer(d.get("uses_per_battle"),0,0))):
			return "技能动作与数值类型不匹配。"
		for key in ["rank_offsets","rank_required_levels","rank_point_costs"]:
			if not d.get(key) is Array or d[key].size() != 3:
				return "技能等级数组长度不匹配。"
		previous = 0
		for rank in 3:
			if not integer(d.rank_offsets[rank],0,99) or not integer(d.rank_required_levels[rank],1,5) or d.rank_required_levels[rank] <= previous or not integer(d.rank_point_costs[rank],0 if id == "reasoned_appeal" and rank == 0 else 1,1):
				return "技能等级参数无效。"
			previous = int(d.rank_required_levels[rank])
		if id == "reasoned_appeal" and (d.kind != "active" or d.rank_point_costs[0] != 0 or d.rank_required_levels[0] != 1 or not d.unlock_flag.is_empty()):
			return "默认技能一级必须免费且可用。"
	return ""

func skill(id: String) -> Dictionary:
	return skills.get(id,{}).duplicate(true)
