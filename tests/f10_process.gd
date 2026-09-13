extends "res://tests/save_process.gd"
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[0] not in ["write","read"] or args[1] not in ["growth","f09"] or not args[2].begins_with("res://artifacts/F10/cross-"):
		quit(1)
		return
	harness = preload("res://tests/f10_tests.gd").new()
	harness.tree = self
	harness.report = check
	if args[0] == "write" and args[1] == "f09":
		DirAccess.make_dir_recursive_absolute(args[2])
		var file := FileAccess.open(args[2].path_join("slot.json"),FileAccess.WRITE)
		file.store_string(FileAccess.get_file_as_string("res://tests/fixtures/f09/padded_coat.json"))
		file.close()
	await harness.boot_title(args[2])
	var world: Node2D = harness.world
	if args[0] == "write":
		if args[1] == "growth":
			await harness.choose("menu_new")
			await harness.frames(8)
			await harness.growth_route()
		else:
			await harness.choose("menu_continue")
			await harness.frames(8)
			check(world.model.player.hp == 12 and world.model.player.max_hp == 28 and world.model.equipment.outfit == "padded_coat" and world.model.get_progression_view().skill_points == 1,"F10 actual F09 coat migration preserves HP and grants one derived point")
		await harness.tap(KEY_ESCAPE)
		await harness.choose("menu_save")
		check(world.menu.service.load_save().ok,"F10 cross writer saved")
		if args[1] == "f09":
			check(FileAccess.get_file_as_string(args[2].path_join("slot.f09.original.json")) == FileAccess.get_file_as_string("res://tests/fixtures/f09/padded_coat.json"),"F10 original F09 bytes retained")
		var file := FileAccess.open(args[2].path_join("expected.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(world.model.to_save_dict()))
		file.close()
	else:
		await harness.choose("menu_continue")
		await harness.frames(8)
		var expected := GameStateModel.new()
		expected.load_from_dict(JSON.parse_string(FileAccess.get_file_as_string(args[2].path_join("expected.json"))))
		check(world.model.to_save_dict() == expected.to_save_dict(),"F10 separate process exact grown snapshot")
		await harness.tap(KEY_K)
		check(world.skills_active() and world.skills_panel.heading.text.contains("等级"),"F10 restored skills visible")
		if args[1] == "growth":
			check(world.model.skills.heavy_stamp == 2 and world.model.allocated_attributes.body == 1 and world.model.get_progression_view().skill_points == 0,"F10 separate process ranks and spent budget")
		await harness.tap(KEY_ESCAPE)
		await harness.tap(KEY_ESCAPE)
	await harness.choose("menu_title")
	await harness.choose("menu_confirm_title")
	await focus_quit(world.modal,"menu_quit")
