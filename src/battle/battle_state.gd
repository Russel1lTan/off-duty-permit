extends RefCounted
const Data = preload("res://src/battle/battle_data.gd")
const Fighter = preload("res://src/battle/combatant.gd")
const Resolver = preload("res://src/battle/action_resolver.gd")
var player: RefCounted = Fighter.new(Data.PLAYER)
var enemy: RefCounted = Fighter.new(Data.ENEMY)
var turn: int = 1
var phase: String = "player"
var outcome: String = ""
var skill_used: bool = false
var item_used: bool = false
func can_act(action: String) -> bool:
	return phase == "player" and outcome.is_empty() and Data.ACTIONS.has(action) and not (action == "skill" and skill_used) and not (action == "item" and (item_used or player.hp == player.max_hp))
func act(action: String) -> Dictionary:
	if not can_act(action):
		return {}
	# Consume the phase before resolving: even synchronous repeated calls cannot act twice.
	phase = "enemy"
	skill_used = skill_used or action == "skill"
	item_used = item_used or action == "item"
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
