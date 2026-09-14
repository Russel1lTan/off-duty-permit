extends RefCounted
const Status = preload("res://src/rpg/status_service.gd")
var statuses: Dictionary = {}
const MAX_COUNT = 1000000
const MAX_XP = 1000000000
var items: Dictionary = {}
var rewards: Dictionary = {}
var skills: Dictionary = {}
var progression: Dictionary = {}
var checks: Dictionary = {}
var objectives: Dictionary = {}
var encounters: Dictionary = {}
var enemies: Dictionary = {}
var arenas: Dictionary = {}
var dialogue_nodes: Array = []
var error: String = ""
func _init() -> void:
	var enemy_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/enemies.json"))
	if not enemy_data is Dictionary:
		error = "敌人内容表缺失。"
		return
	enemies = enemy_data
	var arena_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/arenas.json"))
	if not arena_data is Dictionary:
		error = "舞台内容表缺失。"
		return
	arenas = arena_data
	var status_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/statuses.json"))
	error = Status.validate_definitions(status_data)
	if not error.is_empty():
		return
	statuses = status_data
	var definitions: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/items.json"))
	var tables: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/rewards.json"))
	error = validate_tables(definitions,tables,statuses)
	if error.is_empty():
		items = definitions
		rewards = tables
		var skill_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/skills.json"))
		var growth: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/progression.json"))
		error = validate_progression(skill_data,growth)
		if error.is_empty():
			skills = skill_data
			progression = growth
			for npc in ["barkeep","clerk","gatekeeper"]:
				var nodes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/dialogues/%s.json" % npc))
				for node in nodes:
					dialogue_nodes.append(npc+":"+node)
			var check_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/checks.json"))
			var objective_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/objectives.json"))
			var encounter_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/encounters.json"))
			if not check_data is Dictionary or not objective_data is Dictionary or not encounter_data is Dictionary:
				error = "判定/目标/遭遇内容表缺失。"
				return
			checks = check_data
			objectives = objective_data
			encounters = encounter_data
			install_encounter_rewards()
			error = validate_objective_content()

func install_encounter_rewards() -> void:
	for encounter in encounters.values():
		if encounter is Dictionary and encounter.get("reward_mode","standalone_once") == "standalone_once" and encounter.get("reward") is Dictionary and encounter.get("reward_source") is String:
			rewards[encounter.reward_source] = encounter.reward.duplicate(true)

static func integer(value: Variant, minimum: int, maximum: int) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and floor(float(value)) == float(value) and value >= minimum and value <= maximum
static func validate_tables(definitions: Variant,tables: Variant, status_definitions: Dictionary = {}) -> String:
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
			if not effect is Dictionary:
				return "未知或无效效果。"
			match effect.get("op"):
				"heal_flat":
					if not integer(effect.get("amount"),1,MAX_COUNT):
						return "治疗数值无效。"
				"apply_status":
					var known: Dictionary = status_definitions
					if known.is_empty():
						known = JSON.parse_string(FileAccess.get_file_as_string("res://content/statuses.json"))
					if not known.has(effect.get("status_id")) or ("exploration" in d.usable_contexts and known[effect.status_id].duration_unit == "owner_turns"):
						return "状态引用或上下文无效。"
				"remove_status_by_tag":
					if effect.get("tag") != "harmful" or d.usable_contexts != ["battle"]:
						return "解除标签或上下文无效。"
				_:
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
func validate_objective_content() -> String:
	for id in enemies:
		var enemy: Variant = enemies[id]
		if not preload("res://src/content/authoring_catalog.gd").valid_id(id) or not enemy is Dictionary or enemy.get("id") != id or not enemy.get("name") is String or enemy.name.is_empty():
			return "enemies[%s]：身份或名字无效。" % id
		for field in ["hp","attack_power","defense"]:
			if not integer(enemy.get(field),0 if field == "defense" else 1,1000000):
				return "enemies[%s].%s：需要范围内有限整数。" % [id,field]
		if enemy.get("visual_id") not in ["deadline_cabinet","worker","paper_dummy"]:
			return "enemies[%s].visual_id：未知外观。" % id
		if not enemy.get("visual_scene","") is String: return "enemies[%s].visual_scene：需要场景路径。" % id
		if not enemy.get("visual_scene","").is_empty():
			var visual_error = preload("res://src/battle/presentation/arena_contract.gd").validate_visual(enemy.visual_scene)
			if not visual_error.is_empty(): return "enemies[%s].visual_scene："%id+visual_error
		if enemy.has("actions") or enemy.has("script") or enemy.get("attack_kind","physical") != "physical": return "enemies[%s]：未知行动机制。"%id
		if not enemy.get("status_actions",[]) is Array:
			return "enemies[%s].status_actions：需要数组。" % id
		for rule in enemy.get("status_actions",[]):
			if not rule is Dictionary or rule.get("op","apply_status") != "apply_status" or rule.get("mode","periodic") not in ["periodic","once"] or not integer(rule.get("first"),1,99) or not integer(rule.get("every"),0 if rule.get("mode") == "once" else 1,0 if rule.get("mode") == "once" else 99) or not rule.get("practice_only") is bool or not statuses.has(rule.get("status_id")):
				return "enemies[%s].status_actions：周期或状态引用无效。" % id
	for id in arenas:
		var arena: Variant = arenas[id]
		if not preload("res://src/content/authoring_catalog.gd").valid_id(id) or not arena is Dictionary or arena.get("id") != id or not arena.get("scene") is String or not ResourceLoader.exists(arena.scene,"PackedScene"):
			return "arenas[%s]：舞台场景无效。" % id
		var arena_error = preload("res://src/battle/presentation/arena_contract.gd").validate(arena.scene)
		if not arena_error.is_empty(): return "arenas[%s]：" % id+arena_error
	var sources: Array = []
	for id in objectives:
		var d: Variant = objectives[id]
		var where := "objectives[%s]" % id
		if not d is Dictionary or d.get("id") != id or not d.get("methods") is Dictionary or d.methods.is_empty():
			return where + "：目标或解法结构无效。"
		for field in ["name","description","success_text","completed_text","resolution_id"]:
			if not d.get(field) is String or d[field].is_empty():
				return where + "：缺失 " + field
		if not rewards.has(d.resolution_id) or d.resolution_id in sources:
			return where + "：奖励来源缺失或重复。"
		sources.append(d.resolution_id)
		var reward_error := validate_reward(rewards[d.resolution_id],items)
		if not reward_error.is_empty():
			return where + ": " + reward_error
		for mid in d.methods:
			var m: Variant = d.methods[mid]
			var at := where + ".methods[" + str(mid) + "]"
			if not m is Dictionary or m.get("id") != mid or not m.get("text") is String or m.get("kind") not in ["interaction","combat"] or not m.get("check_id") is String or not m.get("conditions") is Array or not m.get("item_costs") is Array or not m.get("effects") is Array:
				return at + "：解法结构无效。"
			if m.has("prompt") and not m.prompt is String:
				return at + "：阅读说明必须为文本。"
			if not m.check_id.is_empty() and (not checks.has(m.check_id) or not checks[m.check_id] is Dictionary or checks[m.check_id].get("objective_id") != id or checks[m.check_id].get("method_id") != mid):
				return at + "：判定引用不匹配。"
			if m.kind == "combat" and (not m.get("encounter_id") is String or not encounters.has(m.encounter_id)):
				return at + "：战斗来源未注册。"
			for c in m.conditions:
				if not c is Dictionary or not c.get("id") is String:
					return at + "：条件结构无效。"
				match c.get("kind"):
					"attribute_min":
						if c.id not in ["body","wits","will"] or not integer(c.get("value"),0,99):
							return at + "：属性条件无效。"
					"has_item":
						if not items.has(c.id) or not integer(c.get("value"),1,MAX_COUNT):
							return at + "：物品条件无效。"
					"known_flag":
						if c.id not in progression.content_flags:
							return at + "：旗标未注册。"
					_:
						return at + "：未知条件类型。"
			var cost_ids: Array = []
			for cost in m.item_costs:
				if not cost is Dictionary or not items.has(cost.get("item_id")) or items[cost.item_id].category == "equipment" or not integer(cost.get("quantity"),1,MAX_COUNT) or cost.item_id in cost_ids:
					return at + "：成本无效或重复。"
				cost_ids.append(cost.item_id)
			for effect in m.effects:
				if not effect is Dictionary or not effect.get("id") is String:
					return at + "：效果结构无效。"
				match effect.get("op"):
					"set_flag":
						if effect.id not in progression.content_flags:
							return at + "：效果旗标未注册。"
					"goto_dialogue":
						if effect.id not in dialogue_nodes:
							return at + "：对话节点未注册。"
					_:
						return at + "：未知效果操作。"
	for id in checks:
		var c: Variant = checks[id]
		var at := "checks[%s]" % id
		if not c is Dictionary or c.get("id") != id or c.get("attribute") not in ["body","wits","will"] or not integer(c.get("threshold"),0,99) or not objectives.has(c.get("objective_id")):
			return at + "：属性、阈值或目标无效。"
		var d: Dictionary = objectives[c.objective_id]
		if not d.methods.has(c.get("method_id")) or d.methods[c.method_id].check_id != id or c.get("resolution_id") != d.resolution_id or not c.get("success_text") is String or not c.get("failure_text") is String:
			return at + "：解法、来源或说明无效。"
	for id in encounters:
		var d: Variant = encounters[id]
		var at := "encounters[%s]" % id
		if not preload("res://src/content/authoring_catalog.gd").valid_id(id) or not d is Dictionary or d.get("id") != id or not d.get("reward_source") is String or not d.get("victory_resolution") is Dictionary:
			return at + "：遭遇结构无效。"
		if not enemies.has(d.get("enemy_id","deadline_cabinet")):
			return at + ".enemy_id：敌人未注册。"
		if not arenas.has(d.get("arena_id","office")):
			return at + ".arena_id：舞台未注册。"
		if d.get("reward_mode","standalone_once") not in ["standalone_once","objective","practice"]:
			return at + ".reward_mode：未知模式。"
		if d.has("reward") and (d.get("reward_mode","standalone_once") != "standalone_once" or not validate_reward(d.reward,items).is_empty()):
			return at + ".reward：奖励无效或模式冲突。"
		if d.get("condition","always") not in preload("res://src/content/authoring_catalog.gd").CONDITIONS:
			return at + ".condition：未知条件。"
		if not d.get("followup_dialogue","") is String or (not d.get("followup_dialogue","").is_empty() and d.followup_dialogue not in dialogue_nodes):
			return at + ".followup_dialogue：对白未注册。"
		if not d.get("status_actions",[]) is Array:
			return at + "：状态行动列表无效。"
		for rule in d.get("status_actions",[]):
			if not rule is Dictionary or not integer(rule.get("first"),1,99) or not integer(rule.get("every"),0,99) or not rule.get("practice_only") is bool or not statuses.has(rule.get("status_id")):
				return at + "：状态行动引用无效。"
		var binding: Dictionary = d.victory_resolution
		if d.get("reward_mode","") == "practice":
			if not binding.is_empty() or not d.reward_source.is_empty(): return at + "：练习不能带奖励或目标。"
			continue
		if binding.is_empty():
			if d.get("reward_mode","") == "objective" or not d.reward_source.begins_with("encounter:") or not rewards.has(d.reward_source) or d.reward_source in sources:
				return at + "：独立奖励来源无效。"
			sources.append(d.reward_source)
		else:
			if d.get("reward_mode","objective") != "objective": return at + "：目标与奖励模式冲突。"
			if not d.reward_source.is_empty() or binding.get("kind") != "objective" or not objectives.has(binding.get("objective_id")):
				return at + "：目标绑定无效或同时配置独立奖励。"
			var methods: Dictionary = objectives[binding.objective_id].methods
			if not methods.has(binding.get("method_id")) or methods[binding.method_id].kind != "combat" or methods[binding.method_id].get("encounter_id") != id:
				return at + "：战斗解法不匹配。"
	return ""

func objective_source(source: String) -> bool:
	for d in objectives.values():
		if d.resolution_id == source:
			return true
	return false

func encounter_source(source: String) -> bool:
	if source.is_empty(): return false
	for encounter in encounters.values():
		if encounter.reward_source == source: return true
	return false

func objective_flags() -> Array:
	var flags: Array = []
	for objective in objectives.values():
		for method in objective.methods.values():
			for effect in method.effects:
				if effect.op == "set_flag" and effect.id not in flags:
					flags.append(effect.id)
	return flags
