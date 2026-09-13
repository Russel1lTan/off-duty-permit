extends SceneTree
func _initialize():
	var model = preload("res://src/core/game_state_model.gd").new()
	var ok = model.has_method("get_effective_stats") and model.has_method("try_equip")
	print("F09 RED contract implemented=",ok)
	quit(0 if ok else 1)
