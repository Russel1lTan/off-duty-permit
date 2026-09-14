extends RefCounted
const Data = preload("res://src/battle/battle_data.gd")
const Fighter = preload("res://src/battle/combatant.gd")
const Resolver = preload("res://src/battle/action_resolver.gd")
var player: RefCounted = Fighter.new(Data.PLAYER)
var enemy: RefCounted = Fighter.new(Data.ENEMY)
var turn: int = 1
var phase: String = "player"
var outcome: String = ""
const Progression = preload("res://src/rpg/progression_service.gd")
const Registry = preload("res://src/rpg/content_registry.gd")
var definitions: Dictionary = Registry.new().skills
var learned := {"reasoned_appeal":1}
var used_skills: Dictionary = {}
var practice := false
var encounter_id: String = Data.ENCOUNTER
var victory_resolution: Dictionary = {}
const Status = preload("res://src/rpg/status_service.gd")
var enemy_statuses: RefCounted = Status.new()
var enemy_base: Dictionary = {}
var model_ref: WeakRef
var battle_id := ""
var statuses_settled := false
var status_actions: Array = []
var pending_event: Dictionary = {}
var skill_used: bool:
	get: return used_skills.has("reasoned_appeal")

func configure(model: RefCounted, is_practice: bool, encounter: String = Data.ENCOUNTER) -> void:
	encounter_id = encounter
	var enemy_id: String = model.registry.encounters[encounter].get("enemy_id",Data.ENEMY.id)
	enemy = Fighter.new(model.registry.enemies[enemy_id].duplicate(true))
	victory_resolution = model.registry.encounters.get(encounter,{}).get("victory_resolution",{}).duplicate(true)
	player = model.player
	learned = model.skills.duplicate()
	definitions = model.registry.skills.duplicate(true)
	practice = is_practice
	status_actions = model.registry.encounters[encounter].get("status_actions",model.registry.enemies[enemy_id].get("status_actions",[])).duplicate(true)

func can_use_skill(id: String) -> bool:
	return phase == "player" and outcome.is_empty() and definitions.has(id) and definitions[id].kind == "active" and learned.has(id) and not used_skills.has(id)

func use_skill(id: String) -> Dictionary:
	if not can_use_skill(id):
		return {}
	phase = "enemy"
	used_skills[id] = true
	var raw := Progression.skill_raw(definitions[id],int(learned[id]),player)
	var amount: int = -enemy.change_hp(-preload("res://src/rpg/stat_calculator.gd").resolve_damage(raw,enemy.defense))
	complete_player_turn()
	return {"target":"enemy","heal":false,"amount":amount,"text":"%s：%s HP -%d。" % [definitions[id].name,enemy.display_name,amount]}

func can_act(action: String) -> bool:
	if action == "skill":
		for id in learned:
			if can_use_skill(id):
				return true
		return false
	return phase == "player" and outcome.is_empty() and Data.ACTIONS.has(action)
func act(action: String) -> Dictionary:
	if action == "skill":
		return use_skill("reasoned_appeal")
	if action == "item" or not can_act(action):
		return {}
	# Consume the phase before resolving: even synchronous repeated calls cannot act twice.
	phase = "enemy"
	var event: Dictionary = Resolver.player_action(player,enemy,action)
	complete_player_turn()
	return event
func enemy_act() -> Dictionary:
	if phase != "enemy" or not outcome.is_empty():
		return {}
	phase = "resolving_enemy"
	var damage := start_actor("enemy")
	if detect_death():
		return {"target":"enemy","heal":false,"amount":damage,"text":"周期状态：敌人 HP -%d。" % damage}
	var event: Dictionary = Resolver.enemy_action(player,enemy.attack_power,enemy.display_name)
	if model_ref != null and player.hp > 0:
		var model: RefCounted = model_ref.get_ref()
		for rule in status_actions:
			if rule.practice_only and not practice:
				continue
			if turn >= rule.first and ((rule.every == 0 and turn == rule.first) or (rule.every > 0 and (turn-int(rule.first)) % int(rule.every) == 0)):
				var code: String = model.statuses.apply(model.registry.statuses,rule.status_id,"enemy:"+encounter_id)
				if code == "OK":
					event.text += " 获得减益："+model.registry.statuses[rule.status_id].name+"。"
		model.refresh_stats()
	end_actor("enemy")
	phase = "waiting"
	detect_death()
	return event

func next_turn() -> void:
	if phase == "waiting":
		turn += 1
		phase = "player"
		var damage := start_actor("player")
		if damage > 0:
			pending_event = {"action":"status","target":"player","heal":false,"amount":damage,"text":"周期状态：你的 HP -%d（无视防御）。" % damage}
		detect_death()

func begin_status_clock(model: RefCounted, id: String) -> void:
	enemy_base = {"max_hp":enemy.max_hp,"attack_power":enemy.attack_power,"skill_power":enemy.skill_power,"defense":enemy.defense}
	model_ref = weakref(model)
	battle_id = id
	start_actor("player")
	detect_death()

func start_actor(actor: String) -> int:
	if model_ref == null:
		return 0
	var model: RefCounted = model_ref.get_ref()
	var service: RefCounted = model.statuses if actor == "player" else enemy_statuses
	refresh_enemy_stats()
	return service.start_turn(model.registry.statuses,battle_id+"/"+actor+"/%d" % turn,player if actor == "player" else enemy)

func end_actor(actor: String) -> void:
	if model_ref == null:
		return
	var model: RefCounted = model_ref.get_ref()
	var service: RefCounted = model.statuses if actor == "player" else enemy_statuses
	service.end_turn(model.registry.statuses,battle_id+"/"+actor+"/%d" % turn)
	model.refresh_stats()
	refresh_enemy_stats()

func complete_player_turn() -> void:
	phase = "enemy"
	end_actor("player")
	detect_death()

func detect_death() -> bool:
	if player.hp <= 0:
		outcome = "defeat"
	elif enemy.hp <= 0:
		outcome = "victory"
	else:
		return false
	phase = "finished"
	return true

func refresh_enemy_stats() -> void:
	if model_ref == null:
		return
	var modifiers: Array = enemy_statuses.modifiers(model_ref.get_ref().registry.statuses)
	var values: Dictionary = enemy_base.duplicate()
	for modifier in modifiers:
		if values.has(modifier.stat_id):
			values[modifier.stat_id] += int(modifier.add)
	for id in values:
		enemy.set(id,maxi(0 if id == "defense" else 1,values[id]))
	enemy.hp = clampi(enemy.hp,0,enemy.max_hp)
