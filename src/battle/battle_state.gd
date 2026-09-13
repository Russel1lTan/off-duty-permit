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
var skill_used: bool:
	get: return used_skills.has("reasoned_appeal")

func configure(model: RefCounted, is_practice: bool, encounter: String = Data.ENCOUNTER) -> void:
	encounter_id = encounter
	victory_resolution = model.registry.encounters.get(encounter,{}).get("victory_resolution",{}).duplicate(true)
	player = model.player
	learned = model.skills.duplicate()
	definitions = model.registry.skills.duplicate(true)
	practice = is_practice

func can_use_skill(id: String) -> bool:
	return phase == "player" and outcome.is_empty() and definitions.has(id) and definitions[id].kind == "active" and learned.has(id) and not used_skills.has(id)

func use_skill(id: String) -> Dictionary:
	if not can_use_skill(id):
		return {}
	phase = "enemy"
	used_skills[id] = true
	var raw := Progression.skill_raw(definitions[id],int(learned[id]),player)
	var amount: int = -enemy.change_hp(-preload("res://src/rpg/stat_calculator.gd").resolve_damage(raw,enemy.defense))
	if enemy.hp == 0:
		outcome = "victory"
		phase = "finished"
	return {"target":"enemy","heal":false,"amount":amount,"text":"%s：催办柜 HP -%d。" % [definitions[id].name,amount]}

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
	if enemy.hp == 0:
		outcome = "victory"
		phase = "finished"
	return event
func enemy_act() -> Dictionary:
	if phase != "enemy" or not outcome.is_empty():
		return {}
	var event: Dictionary = Resolver.enemy_action(player)
	phase = "waiting"
	if player.hp == 0:
		outcome = "defeat"
		phase = "finished"
	return event
func next_turn() -> void:
	if phase == "waiting":
		turn += 1
		phase = "player"
