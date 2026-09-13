extends "res://tests/save_process.gd"
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[0] not in ["write","read"] or args[1] not in ["statuses","f11"] or not args[2].begins_with("res://artifacts/F12/cross-"):
		quit(1)
		return
	harness = preload("res://tests/f12_tests.gd").new()
	harness.tree = self
	harness.report = check
	if args[0] == "write" and args[1] == "f11":
		DirAccess.make_dir_recursive_absolute(args[2])
		var file := FileAccess.open(args[2].path_join("slot.json"),FileAccess.WRITE)
		file.store_string(FileAccess.get_file_as_string("res://tests/fixtures/f11/native-checks.json"))
		file.close()
	await harness.boot_title(args[2])
	var world: Node2D = harness.world
	if args[0] == "write":
		if args[1] == "statuses":
			await harness.choose("menu_new")
			await harness.frames(8)
			await harness.status_route()
		else:
			await harness.choose("menu_continue")
			await harness.frames(8)
			check(world.model.player.hp == 24 and world.model.xp_total == 4 and world.model.objective_resolutions.size() == 3 and world.model.statuses.instances.is_empty(),"F12 real F11 migration no states or added rewards")
		await harness.tap(KEY_ESCAPE)
		await harness.choose("menu_save")
		check(world.menu.service.load_save().ok,"F12 cross writer saved")
		if args[1] == "f11":
			check(FileAccess.get_file_as_string(args[2].path_join("slot.f11.original.json")) == FileAccess.get_file_as_string("res://tests/fixtures/f11/native-checks.json"),"F12 F10 original bytes retained")
		var file := FileAccess.open(args[2].path_join("expected.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(world.model.to_save_dict()))
		file.close()
	else:
		await harness.choose("menu_continue")
		await harness.frames(8)
		var expected := GameStateModel.new()
		expected.load_from_dict(JSON.parse_string(FileAccess.get_file_as_string(args[2].path_join("expected.json"))))
		check(world.model.to_save_dict() == expected.to_save_dict(),"F12-M01 separate process exact snapshot")
		if args[1] == "statuses":
			check(world.model.statuses.instances.size() == 1 and world.model.statuses.instances[0].remaining == 1 and world.model.get_effective_stats().effective.wits == 4,"F12-M01 restarted persistent remaining1 effective source")
			await harness.walk_to(990); await harness.tap(KEY_E); await harness.choose("take_status_supplies"); await harness.choose("close")
			check(world.model.get_item_count("mint_tea") == 1,"F12 restart rack cannot restock")
		await harness.tap(KEY_ESCAPE)
	await harness.choose("menu_title")
	await harness.choose("menu_confirm_title")
	await focus_quit(world.modal,"menu_quit")
