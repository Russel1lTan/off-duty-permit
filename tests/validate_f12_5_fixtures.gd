extends SceneTree
func _initialize() -> void:
	var passed := 0
	var failed := 0
	for name in DirAccess.get_files_at("res://tests/fixtures/f12_5"):
		if not name.ends_with(".json") or name == "PROVENANCE.json": continue
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/f12_5/"+name))
		var model := GameStateModel.new()
		var ok := model.load_from_dict(data)
		var second := GameStateModel.new()
		ok = ok and second.load_from_dict(model.to_save_dict()) and second.to_save_dict() == model.to_save_dict()
		if ok: passed += 1
		else: failed += 1
		print("PASS " if ok else "FAIL ","F12.5 real end-version fixture ",name)
	print("SUMMARY passed=",passed," failed=",failed)
	quit(1 if failed or not passed else 0)
