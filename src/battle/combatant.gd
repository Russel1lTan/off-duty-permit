extends RefCounted
var id: String
var display_name: String
var max_hp: int
var attack_power: int = 6
var skill_power: int = 8
var defense: int = 0
var hp: int
func _init(data: Dictionary) -> void:
	id = data.id
	display_name = data.name
	max_hp = data.hp
	attack_power = int(data.get("attack_power",6))
	defense = int(data.get("defense",0))
	hp = max_hp
func change_hp(amount: int) -> int:
	var before := hp
	hp = clampi(hp + amount, 0, max_hp)
	return hp - before
