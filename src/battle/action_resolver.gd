extends RefCounted
const Stats = preload("res://src/rpg/stat_calculator.gd")
const Data = preload("res://src/battle/battle_data.gd")
static func player_action(player: RefCounted, enemy: RefCounted, action: String) -> Dictionary:
	if not Data.ACTIONS.has(action):
		return {}
	var data: Dictionary = Data.ACTIONS[action]
	if action == "item":
		return {}
	var damage: int = -enemy.change_hp(-Stats.resolve_damage(player.attack_power if action == "attack" else player.skill_power,enemy.defense))
	return {"target":"enemy", "heal":false, "amount":damage, "text":"%s：%s HP -%d。" % [data.name,enemy.display_name,damage]}
static func enemy_action(player: RefCounted, raw: int = Data.ENEMY_DAMAGE, enemy_name: String = "催办柜") -> Dictionary:
	var damage: int = -player.change_hp(-Stats.resolve_damage(raw,player.defense))
	return {"target":"player", "heal":false, "amount":damage, "text":"%s发起攻击：你的 HP -%d。" % [enemy_name,damage]}
