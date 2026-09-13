extends "res://tests/save_process.gd"
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[0] not in ["write","read"] or args[1] not in ["checks","f10"] or not args[2].begins_with("res://artifacts/F11/cross-"):
		quit(1)
		return
	harness = preload("res://tests/f11_tests.gd").new()
	harness.tree = self
	harness.report = check
	if args[0] == "write" and args[1] == "f10":
		DirAccess.make_dir_recursive_absolute(args[2])
		var file := FileAccess.open(args[2].path_join("slot.json"),FileAccess.WRITE)
		file.store_string(FileAccess.get_file_as_string("res://tests/fixtures/f10/native-victory.json"))
		file.close()
	await harness.boot_title(args[2])
	var world: Node2D = harness.world
	if args[0] == "write":
		if args[1] == "checks":
			await harness.choose("menu_new")
			await harness.frames(8)
			await harness.check_route()
		else:
			await harness.choose("menu_continue")
			await harness.frames(8)
			check(world.model.player.hp == 12 and world.model.player.max_hp == 28 and world.model.skills.heavy_stamp == 2 and world.model.xp_total == 44 and world.model.objective_resolutions.is_empty(),"F11 real F10 growth migration no added rewards")
		await harness.tap(KEY_ESCAPE)
		await harness.choose("menu_save")
		check(world.menu.service.load_save().ok,"F11 cross writer saved")
		if args[1] == "f10":
			check(FileAccess.get_file_as_string(args[2].path_join("slot.f10.original.json")) == FileAccess.get_file_as_string("res://tests/fixtures/f10/native-victory.json"),"F11 F10 original bytes retained")
		var file := FileAccess.open(args[2].path_join("expected.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(world.model.to_save_dict()))
		file.close()
	else:
		await harness.choose("menu_continue")
		await harness.frames(8)
		var expected := GameStateModel.new()
		expected.load_from_dict(JSON.parse_string(FileAccess.get_file_as_string(args[2].path_join("expected.json"))))
		check(world.model.to_save_dict() == expected.to_save_dict(),"F11-M01 separate process exact snapshot")
		if args[1] == "checks":
			await harness.walk_to(455)
			await harness.tap(KEY_E)
			await harness.choose("read_bonus_hint")
			check(world.modal.options_box.get_child(0).disabled and world.model.xp_total == 4 and world.model.objective_resolutions.size() == 3,"F11-M01 restarted completed target no reward")
			await harness.choose("close")
		await harness.tap(KEY_ESCAPE)
	await harness.choose("menu_title")
	await harness.choose("menu_confirm_title")
	await focus_quit(world.modal,"menu_quit")
