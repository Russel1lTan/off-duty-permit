extends RefCounted
var id: String
var display_name: String
var max_hp: int
var hp: int
func _init(data: Dictionary) -> void:
	id = data.id
	display_name = data.name
	max_hp = data.hp
	hp = max_hp
func change_hp(amount: int) -> int:
	var before := hp
	hp = clampi(hp + amount, 0, max_hp)
	return hp - before
