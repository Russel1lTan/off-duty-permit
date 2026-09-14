class_name GameStateModel
extends RefCounted
signal changed
const Status = preload("res://src/rpg/status_service.gd")
const Effects = preload("res://src/rpg/effect_resolver.gd")
const STATUS_SOURCE = "source:status_supplies:v1"
var statuses: RefCounted = Status.new()
var battle_serial: int = 0

func get_status_view() -> Array:
	return statuses.view(registry.statuses)

func grant_status_supplies() -> Dictionary:
	var rolled: Dictionary = rewards.calculate(registry.rewards[STATUS_SOURCE],registry.items,run_seed,STATUS_SOURCE)
	if not rolled.ok:
		return command_result("INVALID_DATA",rolled.error)
	return apply_reward_once(STATUS_SOURCE,rolled.receipt)

const Checks = preload("res://src/rpg/check_service.gd")
const Objectives = preload("res://src/rpg/objective_service.gd")
var objective_resolutions: Dictionary = {}
var objective_locked := false
const Progression = preload("res://src/rpg/progression_service.gd")
const HANDBOOK_SOURCE = "objective:read_handbook:v1"
const ORGANIZE_SOURCE = "objective:organize_supplies:v1"
const GATE_SOURCE = "milestone:gate_resolved:v1"
var allocated_attributes := {"body":0,"wits":0,"will":0}
var skills := {"reasoned_appeal":1}
var content_flags: Dictionary = {}
var progression_notice := ""
var _committing := false
const Stats = preload("res://src/rpg/stat_calculator.gd")
const SLOTS = ["weapon","outfit","trinket"]
const KIT_SOURCE = "source:work_kit:v1"
const COAT_SOURCE = "source:padded_coat:v1"
var base_attributes := {"body":2,"wits":2,"will":2}
var equipment := {"weapon":"","outfit":"","trinket":""}
var equipment_locked: bool = false
const Registry = preload("res://src/rpg/content_registry.gd")
const Rewards = preload("res://src/rpg/reward_service.gd")
const Fighter = preload("res://src/battle/combatant.gd")
const BattleData = preload("res://src/battle/battle_data.gd")
const ENCOUNTER_SOURCE = "encounter:office_urge_cabinet:v1"
const SUPPLIES_SOURCE = "source:barkeep_supplies:v1"
var registry: RefCounted = Registry.new()
var rewards: RefCounted = Rewards.new()
var player: RefCounted = Fighter.new(BattleData.PLAYER)
var xp_total: int = 0
var run_seed: int = 1
var reward_ledger: Dictionary = {}
var _commands: Dictionary = {}
var _battle: RefCounted
var _battle_token: RefCounted
var _receipt: Dictionary = {}
var battle_results: Dictionary = {}
var inventory: Dictionary = {}
var applied_effect_ids: Dictionary = {}
var cabinet_open: bool = false
var cabinet_loot_taken: bool = false
var cabinet_method: String = ""
var scene_id: String = "tavern"
var spawn_id: String = "default"
var clerk_briefed: bool = false
var gate_resolved: bool = false
var gate_method: String = ""
var quest_completed: bool = false

func preview_check(id: String) -> Dictionary:
	return Checks.preview(self,id)

func preview_objective(id: String, method: String) -> Dictionary:
	return Objectives.preview(self,id,method)

func try_resolve_check(id: String, command_id: String) -> Dictionary:
	var d: Dictionary = registry.checks.get(id,{})
	if d.is_empty():
		return command_result("UNKNOWN_ID","未知判定。")
	return try_resolve_objective(d.objective_id,d.method_id,command_id)

func try_resolve_objective(id: String, method: String, command_id: String) -> Dictionary:
	return Objectives.execute(self,id,method,command_id)

func available_count(id: String) -> int:
	return get_item_count(id) - equipment.values().count(id)

func reset() -> void:
	statuses = Status.new()
	objective_resolutions = {}
	objective_locked = false
	allocated_attributes = {"body":0,"wits":0,"will":0}
	skills = {"reasoned_appeal":1}
	content_flags = {}
	progression_notice = ""
	base_attributes = {"body":2,"wits":2,"will":2}
	equipment = {"weapon":"","outfit":"","trinket":""}
	equipment_locked = false
	refresh_stats()
	player.hp = player.max_hp
	xp_total = 0
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	run_seed = rng.randi()
	reward_ledger.clear()
	_commands.clear()
	_battle = null
	_battle_token = null
	_receipt.clear()
	battle_results.clear()
	gate_resolved = false
	gate_method = ""
	quest_completed = false
	scene_id = "tavern"
	spawn_id = "default"
	clerk_briefed = false
	inventory.clear()
	applied_effect_ids.clear()
	cabinet_open = false
	cabinet_loot_taken = false
	cabinet_method = ""
	emit_change()

func get_progression_view() -> Dictionary:
	return Progression.view(xp_total,allocated_attributes,skills,registry.skills,registry.progression.get("thresholds",[0,12,32,62,102]))

func progression_locked() -> bool:
	return _committing or _battle != null or equipment_locked or quest_completed

func remember_command(command_id: String) -> void:
	_commands[command_id] = true
	if _commands.size() > 128:
		_commands.erase(_commands.keys()[0])

func allocate_attribute(id: String, command_id: String) -> Dictionary:
	if command_id.is_empty() or _commands.has(command_id):
		return command_result("ALREADY_APPLIED","此确认已处理。")
	if progression_locked():
		return command_result("WRONG_PHASE","当前阶段仅可查看，不能加点。")
	if id not in Stats.ATTRIBUTES:
		return command_result("UNKNOWN_ID","未知属性。")
	if get_progression_view().attribute_points < 1:
		return command_result("INSUFFICIENT_POINTS","没有可用属性点。")
	allocated_attributes[id] += 1
	refresh_stats()
	remember_command(command_id)
	var result := command_result("OK","已分配 1 点。生命上限提高不会恢复当前 HP。",true)
	result.changed = true
	emit_change()
	return result

func preview_skill_purchase(id: String) -> Dictionary:
	var definition: Dictionary = registry.skill(id)
	if definition.is_empty():
		return command_result("UNKNOWN_ID","未知技能。")
	if progression_locked():
		return command_result("WRONG_PHASE","当前仅可查看，战斗中不能学习或升级。")
	var rank: int = skills.get(id,0)
	if rank >= definition.rank_offsets.size():
		return command_result("NO_EFFECT","已达到最高等级。")
	var view := get_progression_view()
	if view.level < definition.rank_required_levels[rank] or (not definition.unlock_flag.is_empty() and not content_flags.get(definition.unlock_flag,false)):
		return command_result("REQUIREMENT_NOT_MET","需要角色等级 %d%s。" % [definition.rank_required_levels[rank],"，且先发现相关内容" if not definition.unlock_flag.is_empty() else ""])
	if view.skill_points < definition.rank_point_costs[rank]:
		return command_result("INSUFFICIENT_POINTS","技能点不足。需要 %d 点。" % definition.rank_point_costs[rank])
	return command_result("OK","花费 %d 技能点，获得第 %d 级；不能撤销。" % [definition.rank_point_costs[rank],rank+1],true)

func learn_or_upgrade_skill(id: String, command_id: String) -> Dictionary:
	if command_id.is_empty() or _commands.has(command_id):
		return command_result("ALREADY_APPLIED","此确认已处理。")
	var result := preview_skill_purchase(id)
	if not result.ok:
		return result
	skills[id] = int(skills.get(id,0))+1
	refresh_stats()
	remember_command(command_id)
	result.changed = true
	result.message = "%s 已达 %d 级。" % [registry.skill(id).name,skills[id]]
	emit_change()
	return result

func set_content_flag(id: String, command_id: String) -> Dictionary:
	if command_id.is_empty() or _commands.has(command_id):
		return command_result("ALREADY_APPLIED","此确认已处理。")
	if progression_locked():
		return command_result("WRONG_PHASE","现在不能登记发现。")
	if id not in registry.progression.content_flags or id in registry.objective_flags():
		return command_result("UNKNOWN_ID","未注册或属于目标事务的内容旗标。")
	if content_flags.has(id):
		return command_result("NO_EFFECT","已记录。")
	content_flags[id] = true
	remember_command(command_id)
	var result := command_result("OK","已记录发现。",true)
	result.changed = true
	emit_change()
	return result

func grant_progression_source(source: String) -> Dictionary:
	if source not in [HANDBOOK_SOURCE,ORGANIZE_SOURCE]:
		return command_result("UNKNOWN_ID","未知成长来源。")
	if reward_ledger.has(source):
		return command_result("ALREADY_APPLIED","这一项已经完成，不会重复获得经验。")
	var rolled: Dictionary = rewards.calculate(registry.rewards[source],registry.items,run_seed,source)
	if not rolled.ok:
		return command_result("INVALID_DATA",rolled.error)
	return apply_reward_once(source,rolled.receipt)

static func equipment_modifiers(slots: Dictionary, definitions: Dictionary) -> Array:
	var result: Array = []
	for slot in SLOTS:
		var id: String = slots.get(slot,"")
		if id.is_empty():
			continue
		for modifier in definitions[id].equipment.modifiers:
			var source: Dictionary = modifier.duplicate(true)
			source.source_id = "equipment:" + id
			result.append(source)
	return result

func get_effective_stats() -> Dictionary:
	return Stats.calculate(base_attributes,allocated_attributes,Progression.passive_modifiers(skills,registry.skills),equipment_modifiers(equipment,registry.items),statuses.modifiers(registry.statuses))

func refresh_stats() -> void:
	var stats: Dictionary = get_effective_stats().derived
	for id in stats:
		player.set(id,stats[id])
	player.hp = clampi(player.hp,0,player.max_hp)

func preview_equip(id: String, slot: String) -> Dictionary:
	if slot not in SLOTS:
		return command_result("SLOT_MISMATCH","未知装备槽位。")
	if not id.is_empty():
		var definition: Dictionary = registry.item(id)
		if definition.is_empty() or definition.category != "equipment":
			return command_result("INVALID_DATA","只有装备可以穿戴。")
		if definition.equipment.slot != slot:
			return command_result("SLOT_MISMATCH","这件装备不适合此槽位。")
		if not Registry.integer(inventory.get(id),1,Registry.MAX_COUNT):
			return command_result("NOT_OWNED","你尚未拥有这件装备。")
	var before := get_effective_stats()
	var proposed := equipment.duplicate()
	proposed[slot] = id
	var after: Dictionary = Stats.calculate(base_attributes,allocated_attributes,Progression.passive_modifiers(skills,registry.skills),equipment_modifiers(proposed,registry.items),statuses.modifiers(registry.statuses))
	var diff: Dictionary = {}
	for field in Stats.STATS:
		var group := "effective" if field in Stats.ATTRIBUTES else "derived"
		diff[field] = after[group][field] - before[group][field]
	var result := command_result("OK","确认后更新装备；持有数量不变，HP 不恢复。",true)
	result.merge({"before":before,"after":after,"diff":diff})
	if _committing or _battle != null or equipment_locked or quest_completed:
		result.ok = false
		result.code = "WRONG_PHASE"
		result.message = "当前仅可查看；战斗、对话、转换或结算中不能换装。"
	elif equipment[slot] == id:
		result.ok = false
		result.code = "NO_EFFECT"
		result.message = "已经穿戴。" if not id.is_empty() else "此槽位已经空着。"
	return result

func try_equip(id: String, slot: String, command_id: String) -> Dictionary:
	if _committing or command_id.is_empty() or _commands.has(command_id):
		return command_result("ALREADY_APPLIED","此命令已经处理。")
	var result := preview_equip(id,slot)
	if not result.ok:
		return result
	equipment[slot] = id
	refresh_stats()
	_commands[command_id] = true
	if _commands.size() > 128:
		_commands.erase(_commands.keys()[0])
	result.changed = true
	result.events = [{"type":"equipment_changed","slot":slot,"item_id":id}]
	result.message = "装备已更新。HP 不会因换装恢复。"
	emit_change()
	return result

func try_unequip(slot: String, command_id: String) -> Dictionary:
	return try_equip("",slot,command_id)

func grant_equipment(source: String) -> Dictionary:
	if source not in [KIT_SOURCE,COAT_SOURCE]:
		return command_result("INVALID_DATA","未知装备来源。")
	if reward_ledger.has(source):
		return command_result("ALREADY_APPLIED","这份装备已经领走了。")
	var receipt: Dictionary = rewards.calculate(registry.rewards[source],registry.items,run_seed,source)
	return apply_reward_once(source,receipt.receipt) if receipt.ok else command_result("INVALID_DATA",receipt.error)

func get_item_count(id: String) -> int:
	return int(inventory.get(id,0))

func command_result(code: String, message: String, success: bool = false) -> Dictionary:
	return {"ok":success,"code":code,"message":message,"changed":false,"consumes_turn":false,"events":[]}

func add_item(id: String, quantity: Variant) -> Dictionary:
	var definition: Dictionary = registry.item(id)
	if definition.is_empty() or not Registry.integer(quantity,1,Registry.MAX_COUNT):
		return command_result("INVALID_DATA","无效物品或数量。")
	var cap: int = 1 if definition.unique else Registry.MAX_COUNT
	if get_item_count(id) + quantity > cap:
		return command_result("INVALID_DATA","物品总量超出范围。")
	inventory[id] = get_item_count(id) + int(quantity)
	emit_change()
	var result := command_result("OK","物品已放入背包。",true)
	result.changed = true
	return result

func preview_item_use(id: String, context: String) -> Dictionary:
	var definition: Dictionary = registry.item(id)
	if definition.is_empty():
		return command_result("INVALID_DATA","未知物品。")
	if context not in ["exploration","battle"]:
		return command_result("WRONG_CONTEXT","使用位置无效。")
	if quest_completed or (context == "exploration" and _battle != null) or (context == "battle" and (_battle == null or _battle.phase != "player" or not _battle.outcome.is_empty())):
		return command_result("WRONG_PHASE","当前阶段不能使用道具。")
	if context not in definition.usable_contexts:
		return command_result("WRONG_CONTEXT","需要坐下来吃，仅可在探索中使用。" if definition.category == "food" else "此物品不能直接使用，请按物品说明处理。")
	if not Registry.integer(inventory.get(id,0),0,Registry.MAX_COUNT):
		return command_result("INVALID_DATA","库存数量无效。")
	if get_item_count(id) <= 0:
		return command_result("NOT_OWNED","背包里没有这件物品。")
	var candidate: Dictionary = Effects.preview(definition.effects,player.hp,player.max_hp,statuses,registry.statuses,"item:"+id,context)
	var messages := {"NO_EFFECT":"HP 已满或状态无需延长 / 解除，本次不消耗物品。","MEAL_CONFLICT":"已有同组食品效果，请在期限结束后使用。","INVALID_DATA":"道具效果或状态引用无效。"}
	return command_result(candidate.code,"确认使用："+candidate.get("message","")+"；消耗 1 件。" if candidate.code == "OK" else messages.get(candidate.code,"道具不可用。"),candidate.code == "OK")

func try_use_item(id: String, context: String, command_id: String, authority: RefCounted = null) -> Dictionary:
	if command_id.is_empty() or _commands.has(command_id):
		return command_result("ALREADY_APPLIED","此命令已经处理。")
	if context == "battle" and (authority == null or authority != _battle_token):
		return command_result("WRONG_PHASE","战斗命令须由控制器确认。")
	var preview := preview_item_use(id,context)
	if not preview.ok:
		return preview
	var definition: Dictionary = registry.item(id)
	var candidate: Dictionary = Effects.preview(definition.effects,player.hp,player.max_hp,statuses,registry.statuses,"item:"+id,context)
	if candidate.code != "OK":
		return command_result(candidate.code,"道具预演未通过。")
	var next_hp: int = candidate.hp
	var healed: int = candidate.healed
	statuses.instances = candidate.statuses
	statuses.serial = candidate.serial
	inventory[id] = get_item_count(id) - 1
	if inventory[id] == 0:
		inventory.erase(id)
	player.hp = next_hp
	refresh_stats()
	_commands[command_id] = true
	if _commands.size() > 128:
		_commands.erase(_commands.keys()[0])
	var result := command_result("OK","%s：%s。" % [definition.name,candidate.message],true)
	result.changed = true
	result.consumes_turn = context == "battle"
	result["healed"] = healed
	result.events.append({"kind":"item_used","item_id":id,"healed":healed})
	emit_change()
	return result

func rest() -> Dictionary:
	if _battle != null or quest_completed:
		return command_result("WRONG_PHASE","现在不能休息。")
	if player.hp == player.max_hp:
		return command_result("NO_EFFECT","你已经精神饱满。")
	player.hp = player.max_hp
	emit_change()
	var result := command_result("OK","歇了一会儿，HP 已恢复至 %d。" % player.max_hp,true)
	result.changed = true
	return result

func begin_battle(state: RefCounted) -> RefCounted:
	if not registry.encounters.has(state.encounter_id) or state.phase != "player" or not state.outcome.is_empty() or state.enemy.hp <= 0:
		return null
	var binding: Dictionary = registry.encounters[state.encounter_id].victory_resolution
	if state.victory_resolution != binding or (not state.practice and not binding.is_empty() and objective_resolutions.has(binding.objective_id)):
		return null
	if _battle != null or quest_completed or not battle_available(state.encounter_id,state.practice) or state.player != player:
		return null
	_battle = state
	_battle_token = RefCounted.new()
	_receipt.clear()
	battle_serial += 1
	state.begin_status_clock(self,"battle_%d" % battle_serial)
	return _battle_token

func battle_available(encounter_id: String, practice: bool = false) -> bool:
	if not registry.encounters.has(encounter_id): return false
	var d: Dictionary = registry.encounters[encounter_id]
	if not preload("res://src/content/authoring_catalog.gd").condition(d.get("condition","always"),self): return false
	if not d.victory_resolution.is_empty() and objective_resolutions.has(d.victory_resolution.objective_id): return false
	if d.get("reward_mode","") == "practice": return practice
	return battle_results.has(encounter_id) == practice

func end_battle() -> void:
	if _battle != null and _battle.outcome == "defeat":
		player.hp = 1
	_battle = null
	_battle_token = null
	emit_change()

func apply_reward_once(source: String, receipt: Dictionary, resolution: Dictionary = {}) -> Dictionary:
	if _committing or registry.objective_source(source):
		return command_result("WRONG_PHASE","目标奖励须由目标事务结算。")
	if reward_ledger.has(source):
		return command_result("ALREADY_APPLIED","此来源已经结算。")
	if source == GATE_SOURCE and not gate_resolved:
		return command_result("WRONG_PHASE","尚未放行，不能领取放行经验。")
	if not registry.rewards.has(source):
		return command_result("INVALID_DATA","未知奖励来源。")
	var encounter_id := ""
	for id in registry.encounters:
		if registry.encounters[id].reward_source == source:
			encounter_id = id
			break
	if not encounter_id.is_empty():
		if _battle == null or _battle.encounter_id != encounter_id or _battle.practice or not _battle.victory_resolution.is_empty() or _battle.phase != "finished" or _battle.outcome != "victory" or _battle.enemy.hp != 0 or resolution.get("encounter") != encounter_id:
			return command_result("WRONG_PHASE","尚未取得战斗胜利。")
	elif _battle != null or quest_completed:
		return command_result("WRONG_PHASE","现在不能领取补给。")
	var prepared: Dictionary = rewards.prepare(receipt,registry.items,inventory,xp_total)
	if not prepared.ok:
		return command_result("INVALID_DATA",prepared.error)
	if not encounter_id.is_empty():
		battle_results[encounter_id] = "victory"
	return commit_prepared_reward(source,receipt,prepared)

func commit_prepared_reward(source: String, receipt: Dictionary, prepared: Dictionary) -> Dictionary:
	var old_level: int = get_progression_view().level
	inventory = prepared.inventory
	xp_total = prepared.xp_total
	refresh_stats()
	var new_level: int = get_progression_view().level
	progression_notice = "升级：%d → %d级，获得 %d 属性点和 %d 技能点。" % [old_level,new_level,new_level-old_level,new_level-old_level] if new_level > old_level else ""
	reward_ledger[source] = receipt.duplicate(true)
	emit_change()
	var result := command_result("OK","奖励已到账。经验 +%d。%s" % [receipt.xp,progression_notice],true)
	result.changed = true
	result["receipt"] = receipt.duplicate(true)
	return result

func grant_supplies() -> Dictionary:
	if reward_ledger.has(SUPPLIES_SOURCE):
		return command_result("ALREADY_APPLIED","外出补给已经领过了。休息仍然免费。")
	var rolled: Dictionary = rewards.calculate(registry.rewards[SUPPLIES_SOURCE],registry.items,run_seed,SUPPLIES_SOURCE)
	if not rolled.ok:
		return command_result("INVALID_DATA",rolled.error)
	return apply_reward_once(SUPPLIES_SOURCE,rolled.receipt)

func settle_battle() -> Dictionary:
	if _committing:
		return command_result("WRONG_PHASE","正在提交结果。")
	if _battle == null and reward_ledger.has(ENCOUNTER_SOURCE):
		return command_result("ALREADY_APPLIED","遭遇已经结算。")
	if _battle != null and _battle.phase == "finished" and not _battle.statuses_settled:
		_battle.statuses_settled = true
		statuses.finish(registry.statuses,_battle.battle_id)
		_battle.enemy_statuses.finish(registry.statuses,_battle.battle_id)
		refresh_stats()
		if _battle.outcome == "defeat":
			player.hp = 1
	if _battle != null and not _battle.practice and not _battle.victory_resolution.is_empty():
		if _battle.phase != "finished":
			return command_result("WRONG_PHASE","战斗尚未结束。")
		if _battle.outcome == "defeat":
			return command_result("OK","败退：目标尚未解决，可选择其他办法。",true)
		var binding: Dictionary = _battle.victory_resolution
		var result: Dictionary = Objectives.execute(self,binding.objective_id,binding.method_id,"victory:"+_battle.encounter_id,_battle_token)
		if result.code == "ALREADY_APPLIED" and objective_resolutions.get(binding.objective_id,{}).get("method") == binding.method_id:
			result["receipt"] = reward_ledger[registry.objectives[binding.objective_id].resolution_id].duplicate(true)
		return result
	if _battle != null and _battle.practice:
		if _battle.phase != "finished":
			return command_result("WRONG_PHASE","演练尚未结束。")
		return command_result("OK","演练结束，无战利品与经验；消耗品不返还。",true)
	if _battle == null or _battle.phase != "finished":
		return command_result("WRONG_PHASE","战斗尚未结束。")
	var source: String = registry.encounters[_battle.encounter_id].reward_source
	if reward_ledger.has(source):
		return command_result("ALREADY_APPLIED","遭遇已经结算。")
	if _battle.outcome == "defeat":
		# Preserve the released cabinet's defeat/paid-practice save contract.
		# New encounters remain unresolved after defeat and can be retried.
		if source == ENCOUNTER_SOURCE:
			reward_ledger[source] = {"status":"defeat","items":{},"xp":0}
			battle_results[_battle.encounter_id] = "defeat"
		emit_change()
		var result := command_result("OK","败退：没有奖励，返回探索时保留 1 HP。",true)
		result.changed = true
		return result
	if _receipt.is_empty():
		var rolled: Dictionary = rewards.calculate(registry.rewards[source],registry.items,run_seed,source)
		if not rolled.ok:
			return command_result("INVALID_DATA",rolled.error)
		_receipt = rolled.receipt
	return apply_reward_once(source,_receipt,{"encounter":_battle.encounter_id})

func has_item(item_id: String) -> bool:
	return get_item_count(item_id) > 0

func grant_item_once(item_id: String, source_id: String) -> bool:
	var sources: Dictionary = {"barkeep_key": "cabinet_key", "toolbox_crowbar": "crowbar", "noticeboard_sign": "closed_sign"}
	if sources.get(source_id, "") != item_id or item_id.is_empty():
		return false
	if applied_effect_ids.has(source_id) or has_item(item_id):
		return false
	inventory[item_id] = 1
	applied_effect_ids[source_id] = true
	emit_change()
	return true

func try_open_cabinet(method: String) -> bool:
	var required: Dictionary = {"key": "cabinet_key", "crowbar": "crowbar"}
	if cabinet_open or not required.has(method) or not has_item(required[method]):
		return false
	cabinet_open = true
	cabinet_method = method
	emit_change()
	return true

func collect_form() -> bool:
	if not cabinet_open or cabinet_loot_taken:
		return false
	inventory["blank_form"] = 1
	cabinet_loot_taken = true
	applied_effect_ids["cabinet_form"] = true
	emit_change()
	return true

func brief_clerk() -> bool:
	if clerk_briefed:
		return false
	clerk_briefed = true
	emit_change()
	return true

func set_location(new_scene_id: String, new_spawn_id: String) -> bool:
	if not preload("res://src/content/authoring_catalog.gd").read("res://content/rooms.json").has(new_scene_id) or new_spawn_id.is_empty():
		return false
	scene_id = new_scene_id
	spawn_id = new_spawn_id
	emit_change()
	return true

func issue_permit() -> bool:
	if quest_completed or not has_item("blank_form") or has_item("stamped_permit"):
		return false
	inventory.erase("blank_form")
	inventory["stamped_permit"] = 1
	applied_effect_ids["clerk_permit"] = true
	emit_change()
	return true

func resolve_gate(method: String) -> bool:
	var required: Dictionary = {"permit": "stamped_permit", "closed_sign": "closed_sign"}
	if quest_completed or gate_resolved or not required.has(method) or not has_item(required[method]):
		return false
	var old_inventory := inventory.duplicate()
	if method == "closed_sign":
		inventory.erase("closed_sign")
	gate_method = method
	gate_resolved = true
	var rolled: Dictionary = rewards.calculate(registry.rewards[GATE_SOURCE],registry.items,run_seed,GATE_SOURCE)
	var result: Dictionary = apply_reward_once(GATE_SOURCE,rolled.receipt) if rolled.ok else command_result("INVALID_DATA",rolled.error)
	if not result.ok:
		inventory = old_inventory
		gate_method = ""
		gate_resolved = false
		return false
	return true

func complete_game() -> bool:
	if not gate_resolved or quest_completed:
		return false
	quest_completed = true
	emit_change()
	return true

const SAVE_FIELDS = ["cabinet_open", "cabinet_loot_taken", "clerk_briefed", "gate_resolved", "quest_completed"]
static func _registered_spawn(room_id: String,entry_id: String) -> bool:
	var catalog = preload("res://src/content/authoring_catalog.gd").read("res://content/rooms.json")
	if not catalog.has(room_id): return false
	var packed = ResourceLoader.load(catalog[room_id],"PackedScene") as PackedScene
	if packed == null: return false
	var state = packed.get_state()
	for i in state.get_node_count():
		if str(state.get_node_path(i)).trim_prefix("./") == "Entrances/"+entry_id and state.get_node_type(i) == &"Marker2D": return true
	return false

const SAVE_SPAWNS = {"tavern":["default","from_street"], "street":["default","from_tavern","from_office"], "office":["default","from_street"]}
const SAVE_SOURCES = {"barkeep_key":"cabinet_key","toolbox_crowbar":"crowbar","cabinet_form":"blank_form","clerk_permit":"stamped_permit","noticeboard_sign":"closed_sign"}

func to_save_dict() -> Dictionary:
	var result := {"version":6, "rpg_schema_version":5, "rpg":{"persistent_statuses":statuses.persistent(registry.statuses),"run_seed":run_seed,"player":{"hp":player.hp,"xp_total":xp_total,"base_attributes":base_attributes.duplicate(),"allocated_attributes":allocated_attributes.duplicate(),"skills":skills.duplicate()}, "equipment":equipment.duplicate(),"content_flags":content_flags.duplicate(),"objective_resolutions":objective_resolutions.duplicate(true),"reward_ledger":reward_ledger.duplicate(true)}, "battle_results":battle_results.duplicate(), "inventory":inventory.duplicate(true), "applied_effect_ids":applied_effect_ids.duplicate(true),
		"scene_id":scene_id, "spawn_id":spawn_id, "cabinet_method":cabinet_method, "gate_method":gate_method}
	for field in SAVE_FIELDS:
		result[field] = get(field)
	return result

static func validate_world(data: Variant, legacy: bool, catalog: RefCounted = null) -> String:
	if catalog == null: catalog = Registry.new()
	if not data is Dictionary:
		return "存档内容不是对象。"
	if not Registry.integer(data.get("version"),1,6):
		return "不支持的存档版本。"
	var battles: Variant = data.get("battle_results",{})
	if not battles is Dictionary:
		return "战斗记录类型错误。"
	for encounter in battles:
		if not catalog.encounters.has(encounter) or battles[encounter] not in ["victory","defeat"]:
			return "战斗记录无效。"
	for field in SAVE_FIELDS:
		if not data.get(field) is bool:
			return "存档状态类型错误：" + field
	for field in ["scene_id","spawn_id","cabinet_method","gate_method"]:
		if not data.get(field) is String:
			return "存档标识类型错误：" + field
	if not _registered_spawn(data.scene_id,data.spawn_id):
		return "存档地点或入口无效。"
	if not data.get("inventory") is Dictionary or not data.get("applied_effect_ids") is Dictionary:
		return "存档物品或领取记录类型错误。"
	var definitions: Dictionary = Registry.new().items
	var inv: Dictionary = data.inventory
	var effects: Dictionary = data.applied_effect_ids
	for item in inv:
		if not definitions.has(item) or (legacy and item not in SAVE_SOURCES.values()) or not Registry.integer(inv[item],1,1 if definitions[item].unique else Registry.MAX_COUNT):
			return "存档含无效物品或数量。"
	for source in effects:
		if not SAVE_SOURCES.has(source) or not effects[source] is bool or effects[source] != true:
			return "存档含无效领取来源。"
	if data.cabinet_method not in ["","key","crowbar"] or data.gate_method not in ["","permit","closed_sign"]:
		return "存档解法无效。"
	if data.cabinet_open != (data.cabinet_method != "") or (data.cabinet_loot_taken and not data.cabinet_open):
		return "柜子状态矛盾。"
	if data.cabinet_open and not inv.has("cabinet_key" if data.cabinet_method == "key" else "crowbar"):
		return "开柜工具记录缺失。"
	if inv.has("cabinet_key") != effects.has("barkeep_key") or inv.has("crowbar") != effects.has("toolbox_crowbar"):
		return "工具领取记录矛盾。"
	if data.cabinet_loot_taken != effects.has("cabinet_form") or inv.has("stamped_permit") != effects.has("clerk_permit"):
		return "申请表或许可证记录矛盾。"
	if inv.has("blank_form") != (data.cabinet_loot_taken and not effects.has("clerk_permit")) or (effects.has("clerk_permit") and not data.cabinet_loot_taken):
		return "办证消费记录矛盾。"
	if data.gate_resolved != (data.gate_method != "") or (data.quest_completed and not data.gate_resolved):
		return "出口状态矛盾。"
	if data.gate_method == "permit" and not inv.has("stamped_permit"):
		return "放行许可证缺失。"
	if data.gate_method == "closed_sign" and not effects.has("noticeboard_sign"):
		return "挂牌领取记录缺失。"
	if inv.has("closed_sign") != (effects.has("noticeboard_sign") and data.gate_method != "closed_sign"):
		return "停业牌消费记录矛盾。"
	return ""

func load_from_dict(raw: Variant) -> bool:
	var normalized := normalize_save(raw,registry)
	if not normalized.ok:
		return false
	var data: Dictionary = normalized.data
	statuses.restore(data.rpg.persistent_statuses)
	run_seed = int(data.rpg.run_seed)
	player.hp = int(data.rpg.player.hp)
	allocated_attributes = data.rpg.player.allocated_attributes.duplicate()
	skills = data.rpg.player.skills.duplicate()
	content_flags = data.rpg.content_flags.duplicate()
	objective_resolutions = data.rpg.objective_resolutions.duplicate(true)
	objective_locked = false
	progression_notice = ""
	base_attributes = data.rpg.player.base_attributes.duplicate()
	equipment = data.rpg.equipment.duplicate()
	equipment_locked = false
	refresh_stats()
	xp_total = int(data.rpg.player.xp_total)
	reward_ledger = data.rpg.reward_ledger.duplicate(true)
	_commands.clear()
	_battle = null
	_battle_token = null
	_receipt.clear()
	battle_results = data.get("battle_results",{}).duplicate()
	inventory = {}
	for item in data.inventory:
		inventory[item] = int(data.inventory[item])
	applied_effect_ids = data.applied_effect_ids.duplicate(true)
	scene_id = data.scene_id
	spawn_id = data.spawn_id
	cabinet_method = data.cabinet_method
	gate_method = data.gate_method
	for field in SAVE_FIELDS:
		set(field, data[field])
	emit_change()
	return true

static func validate_save(raw: Variant) -> String:
	return normalize_save(raw).error

static func normalize_save(raw: Variant, catalog: RefCounted = null) -> Dictionary:
	if catalog == null:
		catalog = Registry.new()
	var failure := {"ok":false,"error":"存档 RPG 数据、版本或账本无效。"}
	if not raw is Dictionary or not Registry.integer(raw.get("version"),1,6):
		return failure
	var data: Dictionary = raw.duplicate(true)
	var legacy: bool = data.version == 1
	var old: bool = data.version < 3
	var pre_growth: bool = data.version < 4
	var pre_objectives: bool = data.version < 5
	var pre_statuses: bool = data.version < 6
	if legacy and (data.has("rpg") or data.has("rpg_schema_version")):
		return failure
	if not legacy and (not Registry.integer(data.get("rpg_schema_version"),int(data.version)-1,int(data.version)-1) or not data.get("rpg") is Dictionary):
		return failure
	var definitions: Dictionary = Registry.new().items
	if not legacy and data.get("inventory") is Dictionary:
		for id in data.inventory.keys():
			if definitions.has(id) and Registry.integer(data.inventory[id],0,0):
				data.inventory.erase(id)
	var reason := validate_world(data,legacy,catalog)
	if not reason.is_empty():
		return {"ok":false,"error":reason}
	if legacy:
		var ledger: Dictionary = {}
		if not data.get("battle_results",{}).is_empty():
			ledger[ENCOUNTER_SOURCE] = {"status":"legacy_settled","items":{},"xp":0}
		data["rpg"] = {"run_seed":Rewards.stable_seed(JSON.stringify(data,"",true)),"player":{"hp":24,"xp_total":0},"reward_ledger":ledger}
		data["rpg_schema_version"] = 1
		data.version = 2
	var rpg: Dictionary = data.rpg
	if old:
		if rpg.has("equipment") or not rpg.get("player") is Dictionary or rpg.player.has("base_attributes"):
			return failure
		for id in data.inventory:
			if definitions[id].category == "equipment":
				return failure
		if not Registry.integer(rpg.player.get("hp"),1,24):
			return failure
		rpg.player.base_attributes = {"body":2,"wits":2,"will":2}
		rpg.equipment = {"weapon":"","outfit":"","trinket":""}
		data.version = 3
		data.rpg_schema_version = 2
	if not Registry.integer(rpg.get("run_seed"),0,4294967295) or not rpg.get("player") is Dictionary or not rpg.get("reward_ledger") is Dictionary:
		return failure
	if not rpg.player.get("base_attributes") is Dictionary or rpg.player.base_attributes.size() != 3 or not rpg.get("equipment") is Dictionary or rpg.equipment.size() != 3:
		return failure
	for id in Stats.ATTRIBUTES:
		if not Registry.integer(rpg.player.base_attributes.get(id),0,99):
			return failure
		rpg.player.base_attributes[id] = int(rpg.player.base_attributes[id])
	for slot in SLOTS:
		if not rpg.equipment.get(slot) is String:
			return failure
		var item_id: String = rpg.equipment[slot]
		if not item_id.is_empty() and (not definitions.has(item_id) or definitions[item_id].category != "equipment" or definitions[item_id].equipment.slot != slot or data.inventory.get(item_id,0) < 1):
			return failure
	if pre_growth:
		for source in rpg.reward_ledger:
			if source in [HANDBOOK_SOURCE,ORGANIZE_SOURCE,GATE_SOURCE] or (old and source in [KIT_SOURCE,COAT_SOURCE]):
				return failure
		if rpg.player.has("allocated_attributes") or rpg.player.has("skills") or rpg.has("content_flags"):
			return failure
		rpg.player.allocated_attributes = {"body":0,"wits":0,"will":0}
		rpg.player.skills = {"reasoned_appeal":1}
		rpg.content_flags = {}
		if data.gate_resolved:
			rpg.reward_ledger[GATE_SOURCE] = {"status":"legacy_settled","items":{},"xp":0}
		data.version = 4
		data.rpg_schema_version = 3
	if not catalog.error.is_empty():
		return failure
	if pre_objectives:
		if not rpg.get("content_flags") is Dictionary or rpg.has("objective_resolutions"):
			return failure
		for flag in catalog.objective_flags():
			if rpg.content_flags.has(flag):
				return failure
		for source in rpg.reward_ledger:
			if catalog.objective_source(source):
				return failure
		rpg.objective_resolutions = {}
		data.version = 5
		data.rpg_schema_version = 4
	if pre_statuses:
		if rpg.has("persistent_statuses") or rpg.reward_ledger.has(STATUS_SOURCE):
			return failure
		rpg.persistent_statuses = []
		data.version = 6
		data.rpg_schema_version = 5
	if not Status.validate_persistent(rpg.get("persistent_statuses"),catalog.statuses):
		return failure
	var restored_statuses: RefCounted = Status.new()
	restored_statuses.restore(rpg.persistent_statuses)
	rpg.persistent_statuses = restored_statuses.instances.duplicate(true)
	if not rpg.get("objective_resolutions") is Dictionary:
		return failure
	if not rpg.player.get("allocated_attributes") is Dictionary or rpg.player.allocated_attributes.size() != 3 or not rpg.player.get("skills") is Dictionary or not rpg.get("content_flags") is Dictionary:
		return failure
	for id in Stats.ATTRIBUTES:
		if not Registry.integer(rpg.player.allocated_attributes.get(id),0,4):
			return failure
		rpg.player.allocated_attributes[id] = int(rpg.player.allocated_attributes[id])
	if not Registry.integer(rpg.player.skills.get("reasoned_appeal"),1,3):
		return failure
	for id in rpg.player.skills:
		if not catalog.skills.has(id) or not Registry.integer(rpg.player.skills[id],1,3):
			return failure
		rpg.player.skills[id] = int(rpg.player.skills[id])
		var rank: int = rpg.player.skills[id]
		if not Registry.integer(rpg.player.get("xp_total"),0,Registry.MAX_XP) or Progression.level_for_xp(int(rpg.player.xp_total),catalog.progression.thresholds) < catalog.skills[id].rank_required_levels[rank-1]:
			return failure
		var flag: String = catalog.skills[id].unlock_flag
		if not flag.is_empty() and not rpg.content_flags.get(flag,false):
			return failure
	for id in rpg.content_flags:
		if id not in catalog.progression.content_flags or not rpg.content_flags[id] is bool or not rpg.content_flags[id]:
			return failure
	var progression := Progression.view(int(rpg.player.xp_total),rpg.player.allocated_attributes,rpg.player.skills,catalog.skills,catalog.progression.thresholds)
	if progression.attribute_points < 0 or progression.skill_points < 0:
		return failure
	var maximum: int = Stats.calculate(rpg.player.base_attributes,rpg.player.allocated_attributes,Progression.passive_modifiers(rpg.player.skills,catalog.skills),equipment_modifiers(rpg.equipment,definitions),restored_statuses.modifiers(catalog.statuses)).derived.max_hp
	if not Registry.integer(rpg.player.get("hp"),1,maximum) or not Registry.integer(rpg.player.get("xp_total"),0,Registry.MAX_XP):
		return failure
	var ledger_xp: int = 0
	for source in rpg.reward_ledger:
		if source not in [SUPPLIES_SOURCE,ENCOUNTER_SOURCE,KIT_SOURCE,COAT_SOURCE,HANDBOOK_SOURCE,ORGANIZE_SOURCE,GATE_SOURCE,STATUS_SOURCE] and not catalog.objective_source(source) and not catalog.encounter_source(source):
			return failure
		var receipt: Variant = rpg.reward_ledger[source]
		if not receipt is Dictionary or receipt.get("status") not in ["granted","legacy_settled","defeat"] or not receipt.get("items") is Dictionary or not Registry.integer(receipt.get("xp"),0,Registry.MAX_XP):
			return failure
		if receipt.status != "granted" and (not receipt.items.is_empty() or receipt.xp != 0):
			return failure
		if source in [SUPPLIES_SOURCE,KIT_SOURCE,COAT_SOURCE,STATUS_SOURCE] and (receipt.status != "granted" or receipt.xp != 0):
			return failure
		for id in receipt.items:
			if not definitions.has(id) or not Registry.integer(receipt.items[id],1,1 if definitions[id].unique else Registry.MAX_COUNT):
				return failure
			receipt.items[id] = int(receipt.items[id])
		receipt.xp = int(receipt.xp)
		ledger_xp += receipt.xp
	if data.gate_resolved != rpg.reward_ledger.has(GATE_SOURCE):
		return failure
	for source in [HANDBOOK_SOURCE,ORGANIZE_SOURCE,GATE_SOURCE]:
		if rpg.reward_ledger.has(source):
			var receipt: Dictionary = rpg.reward_ledger[source]
			if not receipt.items.is_empty() or (receipt.status == "granted" and receipt.xp != catalog.rewards[source].xp) or (receipt.status != "granted" and not (source == GATE_SOURCE and receipt.status == "legacy_settled")):
				return failure
	var battles: Dictionary = data.get("battle_results",{})
	for oid in rpg.objective_resolutions:
		if not catalog.objectives.has(oid):
			return failure
		var d: Dictionary = catalog.objectives[oid]
		var resolved: Variant = rpg.objective_resolutions[oid]
		if not resolved is Dictionary or resolved.size() != 1 or not d.methods.has(resolved.get("method")):
			return failure
		for effect in d.methods[resolved.method].effects:
			if effect.op == "set_flag" and not rpg.content_flags.get(effect.id,false):
				return failure
	for oid in catalog.objectives:
		var d: Dictionary = catalog.objectives[oid]
		if rpg.objective_resolutions.has(oid) != rpg.reward_ledger.has(d.resolution_id):
			return failure
		if rpg.reward_ledger.has(d.resolution_id):
			var actual: Dictionary = rpg.reward_ledger[d.resolution_id]
			var expected: Dictionary = Rewards.new().calculate(catalog.rewards[d.resolution_id],definitions,int(rpg.run_seed),d.resolution_id)
			if not expected.ok or actual != expected.receipt:
				return failure
	for flag in catalog.objective_flags():
		if not rpg.content_flags.has(flag):
			continue
		var owned := false
		for oid in rpg.objective_resolutions:
			var method_id: String = rpg.objective_resolutions[oid].method
			for effect in catalog.objectives[oid].methods[method_id].effects:
				if effect.op == "set_flag" and effect.id == flag:
					owned = true
		if not owned:
			return failure
	for encounter in catalog.encounters:
		var d: Dictionary = catalog.encounters[encounter]
		if d.get("reward_mode","") == "practice":
			if battles.has(encounter): return failure
			continue
		if d.victory_resolution.is_empty():
			if battles.has(encounter) != rpg.reward_ledger.has(d.reward_source):
				return failure
			if battles.has(encounter):
				if d.reward_source != ENCOUNTER_SOURCE:
					var expected: Dictionary = Rewards.new().calculate(catalog.rewards[d.reward_source],definitions,int(rpg.run_seed),d.reward_source)
					if not expected.ok or expected.receipt != rpg.reward_ledger[d.reward_source]:
						return failure
				var status: String = rpg.reward_ledger[d.reward_source].status
				if (status == "granted" and battles[encounter] != "victory") or (status == "defeat" and battles[encounter] != "defeat"):
					return failure
		else:
			var binding: Dictionary = d.victory_resolution
			var method: String = rpg.objective_resolutions.get(binding.objective_id,{}).get("method","")
			if battles.has(encounter) != (method == binding.method_id) or (battles.has(encounter) and battles[encounter] != "victory"):
				return failure
	if ledger_xp != rpg.player.xp_total:
		return failure
	for id in data.inventory:
		data.inventory[id] = int(data.inventory[id])
	rpg.run_seed = int(rpg.run_seed)
	rpg.player.hp = int(rpg.player.hp)
	rpg.player.xp_total = int(rpg.player.xp_total)
	return {"ok":true,"error":"","data":data}


func emit_change() -> void:
	var was_committing := _committing
	_committing = true
	changed.emit()
	_committing = was_committing
