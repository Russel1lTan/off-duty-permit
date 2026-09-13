extends "res://tests/save_process.gd"
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[0] not in ["write","read"] or args[1] not in ["before","victory"] or not args[2].begins_with("res://artifacts/F08/legacy-cross-"):
		quit(1)
		return
	var path: String = args[2]
	var raw := FileAccess.get_file_as_string("res://tests/fixtures/f07/%s.json" % args[1])
	if args[0] == "write":
		DirAccess.make_dir_recursive_absolute(path)
		var writer := FileAccess.open(path.path_join("slot.json"),FileAccess.WRITE)
		writer.store_string(raw)
		writer.close()
	harness = preload("res://tests/battle_tests.gd").new()
	harness.tree = self
	harness.report = check
	await harness.boot_title(path)
	await harness.choose("menu_continue")
	await harness.frames(8)
	var world: Node2D = harness.world
	if args[0] == "write":
		check(world.model.player.hp == 24 and world.model.xp_total == 0,"F08 legacy UI continue defaults HP XP")
		if args[1] == "victory":
			await harness.walk_to(1145)
			await harness.tap(KEY_E)
			check(world.modal.heading.text.contains("已结束") and not world.battle.start(),"F08 legacy UI completed encounter retained")
			await harness.choose("close")
			check(world.model.reward_ledger[world.model.ENCOUNTER_SOURCE].status == "legacy_settled","F08 legacy settled no reward")
		else:
			await harness.enter_encounter()
			await harness.play_battle("victory")
			check(world.model.xp_total == 12 and world.model.get_item_count("admin_staples") == 2,"F08 unfinished legacy can win actual reward")
		await harness.tap(KEY_ESCAPE)
		await harness.choose("menu_save")
		check(world.menu.service.load_save().ok,"F08 migrated UI save")
		check(FileAccess.get_file_as_string(path.path_join("slot.f07.original.json")) == raw,"F08 migration preserves exact original bytes")
		var expected := FileAccess.open(path.path_join("expected.json"),FileAccess.WRITE)
		expected.store_string(JSON.stringify(world.model.to_save_dict()))
		expected.close()
	else:
		var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path.path_join("expected.json")))
		var model := GameStateModel.new()
		check(model.load_from_dict(expected) and model.to_save_dict() == world.model.to_save_dict(),"F08 migrated new process restores all fields")
		check(not world.battle.start(),"F08 migrated new process cannot replay encounter")
		await harness.tap(KEY_ESCAPE)
	await harness.choose("menu_title")
	await harness.choose("menu_confirm_title")
	await focus_quit(world.modal,"menu_quit")
