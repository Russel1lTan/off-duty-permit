extends RefCounted
const Data = preload("res://src/battle/battle_data.gd")
static func player_action(player: RefCounted, enemy: RefCounted, action: String) -> Dictionary:
	if not Data.ACTIONS.has(action):
		return {}
	var data: Dictionary = Data.ACTIONS[action]
	if action == "item":
		var healed: int = player.change_hp(data.heal)
		return {"target":"player", "heal":true, "amount":healed, "text":"你喝下凉茶，HP +%d。" % healed}
	var damage: int = -enemy.change_hp(-data.damage)
	return {"target":"enemy", "heal":false, "amount":damage, "text":"%s：催办柜 HP -%d。" % [data.name,damage]}
static func enemy_action(player: RefCounted) -> Dictionary:
	var damage: int = -player.change_hp(-Data.ENEMY_DAMAGE)
	return {"target":"player", "heal":false, "amount":damage, "text":"催办柜发出催办通知：你的 HP -%d。" % damage}
