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
	var proof = preload("res://src/content/authoring_catalog.gd").read(context.session_dir+"/logs/result.json")
	var formal_state = preload("res://src/core/game_state_model.gd").new().to_save_dict()
	ok = ok and JSON.stringify(JSON.parse_string(JSON.stringify(formal_state)),"",true) == JSON.stringify(proof.get("formal_state",{}),"",true)
	# Normalize both sides through JSON, because persisted integer-valued JSON numbers are floats.
	ok = ok and JSON.stringify(JSON.parse_string(JSON.stringify(model.to_save_dict())),"",true) == JSON.stringify(proof.get("state",{}),"",true)
	for path in proof.get("hashes",{}):
		var unchanged = preload("res://src/content/content_repository.gd").hash_file(path) == proof.hashes[path]
		print("C_RESTORE_HASH ",path," ",unchanged)
		ok = ok and unchanged
	var before = JSON.stringify(model.to_save_dict(),"",true)
	model.settle_battle()
	ok = ok and before == JSON.stringify(model.to_save_dict(),"",true)
	print("C_CROSS_PROCESS_RESTORE ","PASS" if ok else "FAIL", " XP=",model.xp_total," tea=",model.get_item_count("cool_tea"))
	quit(0 if ok else 1)
