extends SceneTree
func _initialize():
	var model = preload("res://src/core/game_state_model.gd").new()
	var ready = model.has_method("get_progression_view") and model.has_method("learn_or_upgrade_skill")
	print("F10 RED implemented=",ready)
	quit(0 if ready else 1)
