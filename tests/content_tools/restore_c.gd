extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var context = root.get_node("GameState").context
	var service = preload("res://src/content/preview_save_service.gd").new(context)
	var result = service.load_save()
	var model = root.get_node("GameState").model
	var ok = result.ok and model.load_from_dict(result.data) and model.xp_total == 18 and model.get_item_count("cool_tea") == 2
	for id in ["dev_lab_dummy_01","dev_lab_dummy_02"]:
		ok = ok and model.battle_results.get(id) == "victory" and not model.battle_available(id)
	print("C_CROSS_PROCESS_RESTORE ","PASS" if ok else "FAIL", " XP=",model.xp_total," tea=",model.get_item_count("cool_tea"))
	quit(0 if ok else 1)
