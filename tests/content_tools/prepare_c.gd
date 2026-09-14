extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var authored = "--authored" in OS.get_cmdline_user_args()
	var result = preload("res://src/content/battle_preview.gd").prepare({"mode":"battle","target":"dev_lab_dummy_01","room":"dev_combat_lab" if authored else "tavern","fixture":"new_game","bundle":preload("res://src/content/battle_preview.gd").bundle() if authored else preload("res://tests/content_tools/combat_fixture.gd").bundle()},false)
	DirAccess.make_dir_recursive_absolute("res://artifacts/F12_6C")
	if not result.ok: print(result); quit(1); return
	var file = FileAccess.open("res://artifacts/F12_6C/request.txt",FileAccess.WRITE)
	file.store_string(result.payload.directory+"/request.json"); file.close()
	print(result)
	quit()
