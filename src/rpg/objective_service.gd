extends RefCounted
const Checks = preload("res://src/rpg/check_service.gd")
static func preview(model: RefCounted, objective_id: String, method_id: String) -> Dictionary:
	var result: Dictionary = model.command_result("UNKNOWN_ID","未知目标或解法。")
	var objective: Dictionary = model.registry.objectives.get(objective_id,{})
	if objective.is_empty() or not objective.methods.has(method_id):
		return result
	if model.objective_resolutions.has(objective_id):
		return model.command_result("ALREADY_APPLIED",objective.completed_text)
	var method: Dictionary = objective.methods[method_id]
	if not method.check_id.is_empty():
		var check := Checks.preview(model,method.check_id)
		if not check.passed:
			return model.command_result("REQUIREMENT_NOT_MET",check.reason + "\n" + model.registry.checks[method.check_id].failure_text)
	for condition in method.conditions:
		match condition.kind:
			"attribute_min":
				var current: int = model.get_effective_stats().effective[condition.id]
				if current < condition.value:
					return model.command_result("REQUIREMENT_NOT_MET","%s需要%d，当前%d。" % [Checks.NAMES[condition.id],condition.value,current])
			"has_item":
				if model.get_item_count(condition.id) < condition.value:
					return model.command_result("REQUIREMENT_NOT_MET","需要%s ×%d。" % [model.registry.item(condition.id).name,condition.value])
			"known_flag":
				if not model.content_flags.get(condition.id,false):
					return model.command_result("REQUIREMENT_NOT_MET","尚未发现需要的线索。")
	for cost in method.item_costs:
		if model.available_count(cost.item_id) < cost.quantity:
			return model.command_result("NOT_OWNED","需要%s ×%d；未扣除任何物品。" % [model.registry.item(cost.item_id).name,cost.quantity])
	return model.command_result("OK","满足条件，确认后只结算一次。",true)

static func execute(model: RefCounted, objective_id: String, method_id: String, command_id: String, authority: RefCounted = null) -> Dictionary:
	if model._committing or model.quest_completed or model.objective_locked:
		return model.command_result("WRONG_PHASE","当前不能处理此目标。")
	if command_id.is_empty() or model._commands.has(command_id):
		return model.command_result("ALREADY_APPLIED","此确认已经处理。")
	var error: String = model.registry.validate_objective_content()
	if not error.is_empty():
		return model.command_result("INVALID_DATA",error)
	var preview_result := preview(model,objective_id,method_id)
	if not preview_result.ok:
		return preview_result
	var objective: Dictionary = model.registry.objectives[objective_id]
	var method: Dictionary = objective.methods[method_id]
	var combat: bool = method.kind == "combat"
	if combat:
		var battle: RefCounted = model._battle
		if authority == null or authority != model._battle_token or battle == null or battle.practice or battle.phase != "finished" or battle.outcome != "victory" or battle.enemy.hp != 0 or battle.player.hp <= 0 or battle.encounter_id != method.encounter_id or battle.victory_resolution.get("objective_id") != objective_id or battle.victory_resolution.get("method_id") != method_id:
			return model.command_result("WRONG_PHASE","需要对应遭遇的真实胜利结算。")
	elif model._battle != null:
		return model.command_result("WRONG_PHASE","战斗中不能处理探索目标。")
	var source: String = objective.resolution_id
	if model.reward_ledger.has(source):
		return model.command_result("ALREADY_APPLIED","此目标奖励已经结算。")
	var candidate: Dictionary = model.inventory.duplicate()
	for cost in method.item_costs:
		if model.available_count(cost.item_id) < cost.quantity or int(candidate.get(cost.item_id,0)) < cost.quantity:
			return model.command_result("NOT_OWNED","缺少所需物品，未扣除任何成本。")
		candidate[cost.item_id] -= int(cost.quantity)
		if candidate[cost.item_id] == 0:
			candidate.erase(cost.item_id)
	var rolled: Dictionary = model.rewards.calculate(model.registry.rewards[source],model.registry.items,model.run_seed,source)
	if not rolled.ok:
		return model.command_result("INVALID_DATA",rolled.error)
	var prepared: Dictionary = model.rewards.prepare(rolled.receipt,model.registry.items,candidate,model.xp_total)
	if not prepared.ok:
		return model.command_result("INVALID_DATA",prepared.error)
	var world_candidate: Dictionary = model.to_save_dict()
	world_candidate.inventory = prepared.inventory
	var world_error: String = model.validate_world(world_candidate,false)
	if not world_error.is_empty():
		return model.command_result("INVALID_DATA",world_error)
	var flags: Dictionary = model.content_flags.duplicate()
	var events: Array = []
	for effect in method.effects:
		if effect.op == "set_flag":
			flags[effect.id] = true
		elif effect.op == "goto_dialogue":
			events.append({"kind":"goto_dialogue","id":effect.id})
	# All validation finished. Commit every fact before the single notification.
	model.objective_resolutions[objective_id] = {"method":method_id}
	model.content_flags = flags
	if combat:
		model.battle_results[model._battle.encounter_id] = "victory"
	model.remember_command(command_id)
	var result: Dictionary = model.commit_prepared_reward(source,rolled.receipt,prepared)
	result.events = events
	result.message = objective.success_text + "\n" + result.message
	for id in rolled.receipt.items:
		result.message += "\n%s +%d" % [model.registry.item(id).name,rolled.receipt.items[id]]
	return result
