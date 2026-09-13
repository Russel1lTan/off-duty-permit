extends RefCounted
# One owner per service; definitions never hold mutable lifetime fields.
var instances: Array = []
var serial: int = 0
var snapshots: Dictionary = {}
var events: Dictionary = {}
var finished_battles: Dictionary = {}

func copy() -> RefCounted:
	var result = get_script().new()
	result.instances = instances.duplicate(true)
	result.serial = serial
	return result

func apply(definitions: Dictionary, id: String, source: String) -> String:
	if not definitions.has(id) or source.is_empty():
		return "INVALID_DATA"
	var d: Dictionary = definitions[id]
	for instance in instances:
		if not d.exclusive_group.is_empty() and definitions[instance.definition_id].exclusive_group == d.exclusive_group:
			return "MEAL_CONFLICT"
	for instance in instances:
		if instance.definition_id != id:
			continue
		if instance.remaining >= d.duration:
			return "NO_EFFECT"
		instance.remaining = int(d.duration)
		instance.generation += 1
		instance.source_id = source
		return "OK"
	serial += 1
	instances.append({"instance_id":"status_%d" % serial,"definition_id":id,"source_id":source,"remaining":int(d.duration),"generation":1})
	return "OK"

func remove_tag(definitions: Dictionary, tag: String) -> Array:
	var removed: Array = []
	for index in range(instances.size()-1,-1,-1):
		var d: Dictionary = definitions[instances[index].definition_id]
		if tag in d.tags:
			removed.push_front(d.name)
			instances.remove_at(index)
	return removed

func modifiers(definitions: Dictionary) -> Array:
	var result: Array = []
	for instance in instances:
		for modifier in definitions[instance.definition_id].modifiers:
			var entry: Dictionary = modifier.duplicate(true)
			entry.source_id = "status:"+instance.definition_id
			result.append(entry)
	return result

func start_turn(definitions: Dictionary, key: String, fighter: RefCounted) -> int:
	if events.has(key+"/start"):
		return 0
	events[key+"/start"] = true
	var snapshot: Dictionary = {}
	var damage := 0
	for instance in instances:
		snapshot[instance.instance_id] = instance.generation
	snapshots[key] = snapshot
	for instance in instances:
		for effect in definitions[instance.definition_id].periodic_effects:
			if fighter.hp <= 0:
				return damage
			damage -= fighter.change_hp(-int(effect.amount))
	return damage

func end_turn(definitions: Dictionary, key: String) -> void:
	if events.has(key+"/end") or not snapshots.has(key):
		return
	events[key+"/end"] = true
	for index in range(instances.size()-1,-1,-1):
		var instance: Dictionary = instances[index]
		if definitions[instance.definition_id].duration_unit == "owner_turns" and snapshots[key].get(instance.instance_id) == instance.generation:
			instance.remaining -= 1
			if instance.remaining == 0:
				instances.remove_at(index)

func finish(definitions: Dictionary, battle_id: String) -> void:
	if finished_battles.has(battle_id):
		return
	finished_battles[battle_id] = true
	for index in range(instances.size()-1,-1,-1):
		var instance: Dictionary = instances[index]
		if definitions[instance.definition_id].duration_unit == "owner_turns":
			instances.remove_at(index)
		else:
			instance.remaining -= 1
			if instance.remaining == 0:
				instances.remove_at(index)
	snapshots.clear()
	events.clear()
	if finished_battles.size() > 128:
		finished_battles.erase(finished_battles.keys()[0])

func persistent(definitions: Dictionary) -> Array:
	return instances.filter(func(i): return definitions[i.definition_id].duration_unit == "encounters").duplicate(true)

func restore(data: Array) -> void:
	instances = data.duplicate(true)
	serial = 0
	for instance in instances:
		instance.remaining = int(instance.remaining)
		instance.generation = int(instance.generation)
		serial = maxi(serial,int(instance.instance_id.trim_prefix("status_")))
	snapshots.clear()
	events.clear()
	finished_battles.clear()

static func integer(value: Variant, minimum: int, maximum: int) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and floor(float(value)) == float(value) and value >= minimum and value <= maximum

static func validate_definitions(data: Variant) -> String:
	if not data is Dictionary or data.is_empty():
		return "状态表缺失。"
	for id in data:
		var d: Variant = data[id]
		if not d is Dictionary or d.get("id") != id or not d.get("name") is String or d.name.is_empty() or d.get("polarity") not in ["beneficial","harmful"] or d.get("duration_unit") not in ["owner_turns","encounters"] or not integer(d.get("duration"),1,99) or d.get("stack_policy") != "refresh_max" or d.get("exclusive_group") not in ["","meal"]:
			return "状态标识或期限无效："+str(id)
		if not d.get("modifiers") is Array or not d.get("periodic_effects") is Array or not d.get("tags") is Array or d.polarity not in d.tags:
			return "状态效果或标签无效："+str(id)
		for tag in d.tags:
			if tag not in ["harmful","beneficial","food"]:
				return "未知状态标签。"
		for m in d.modifiers:
			if not m is Dictionary or m.get("stat_id") not in ["body","wits","will","max_hp","attack_power","skill_power","defense"] or not integer(m.get("add"),-99,99):
				return "状态修正无效。"
		for e in d.periodic_effects:
			if not e is Dictionary or e.get("at") != "owner_turn_start" or e.get("op") != "damage_flat" or not integer(e.get("amount"),1,1000000) or e.get("ignores_defense") != true or d.duration_unit != "owner_turns":
				return "周期效果无效。"
	return ""

static func validate_persistent(data: Variant, definitions: Dictionary) -> bool:
	if not data is Array or data.size() > definitions.size():
		return false
	var ids: Array = []
	var kinds: Array = []
	var groups: Array = []
	for i in data:
		if not i is Dictionary or i.size() != 5 or not i.get("instance_id") is String or not i.instance_id.begins_with("status_") or not i.instance_id.trim_prefix("status_").is_valid_int() or int(i.instance_id.trim_prefix("status_")) < 1 or not i.get("source_id") is String or i.source_id.is_empty() or i.source_id.length() > 200 or not definitions.has(i.get("definition_id")):
			return false
		var d: Dictionary = definitions[i.definition_id]
		var number := int(i.instance_id.trim_prefix("status_"))
		if number > 1000000000 or i.instance_id != "status_%d" % number:
			return false
		if d.duration_unit != "encounters" or not integer(i.get("remaining"),1,int(d.duration)) or not integer(i.get("generation"),1,1000000) or i.instance_id in ids or i.definition_id in kinds or (not d.exclusive_group.is_empty() and d.exclusive_group in groups):
			return false
		ids.append(i.instance_id)
		kinds.append(i.definition_id)
		groups.append(d.exclusive_group)
	return true

func view(definitions: Dictionary) -> Array:
	var result: Array = []
	var names := {"body":"体魄","wits":"机敏","will":"意志","max_hp":"HP上限","attack_power":"普攻","skill_power":"技能","defense":"防御"}
	for instance in instances:
		var d: Dictionary = definitions[instance.definition_id]
		var parts: Array[String] = []
		for m in d.modifiers:
			parts.append("%s %+d" % [names[m.stat_id],m.add])
		for e in d.periodic_effects:
			parts.append("自身回合开始 HP -%d（无视防御）" % e.amount)
		var unit := "个自身完整回合" if d.duration_unit == "owner_turns" else "次遭遇"
		result.append({"id":d.id,"name":d.name,"polarity":d.polarity,"remaining":instance.remaining,"short_unit":"回合" if d.duration_unit == "owner_turns" else "场","description":"%s · %s\n%s\n剩余 %d %s\n来源：%s" % [d.name,"增益" if d.polarity == "beneficial" else "减益","；".join(parts),instance.remaining,unit,instance.source_id]})
	return result
