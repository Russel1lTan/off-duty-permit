extends "res://tests/save_process.gd"
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[0] not in ["write","read"] or args[1] not in ["equipment","f08"] or not args[2].begins_with("res://artifacts/F09/cross-"):
		quit(1)
		return
	harness = preload("res://tests/f09_tests.gd").new()
	harness.tree = self
	harness.report = check
	if args[0] == "write" and args[1] == "f08":
		DirAccess.make_dir_recursive_absolute(args[2])
		var raw := FileAccess.get_file_as_string("res://tests/fixtures/f08/victory.json")
		var file := FileAccess.open(args[2].path_join("slot.json"),FileAccess.WRITE)
		file.store_string(raw)
		file.close()
	await harness.boot_title(args[2])
	var world: Node2D = harness.world
	if args[0] == "write":
		if args[1] == "equipment":
			await harness.choose("menu_new")
			await harness.frames(8)
			await harness.walk_to(350)
			await harness.tap(KEY_E)
			await harness.choose("work_kit")
			await harness.choose("close")
			await harness.tap(KEY_C)
			for id in ["rubber_stamp","work_apron","reading_glasses"]:
				await harness.equip_ui(id)
			await harness.tap(KEY_ESCAPE)
		else:
			await harness.choose("menu_continue")
			await harness.frames(8)
			check(world.model.player.hp == 8 and world.model.xp_total == 12 and world.model.equipment.weapon == "","F09 real F08 migration no heal or equipment gift")
		await harness.tap(KEY_ESCAPE)
		await harness.choose("menu_save")
		check(world.menu.service.load_save().ok,"F09 cross save")
		if args[1] == "f08":
			check(FileAccess.get_file_as_string(args[2].path_join("slot.f08.original.json")) == FileAccess.get_file_as_string("res://tests/fixtures/f08/victory.json"),"F09 original F08 raw backup preserved")
		var file := FileAccess.open(args[2].path_join("expected.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(world.model.to_save_dict()))
		file.close()
		await harness.choose("menu_title")
		await harness.choose("menu_confirm_title")
	else:
		await harness.choose("menu_continue")
		await harness.frames(8)
		var expected := GameStateModel.new()
		expected.load_from_dict(JSON.parse_string(FileAccess.get_file_as_string(args[2].path_join("expected.json"))))
		check(world.model.to_save_dict() == expected.to_save_dict(),"F09 separate process snapshot exact")
		await harness.tap(KEY_C)
		check(world.character_active() and world.character_panel.heading.text.contains(str(expected.player.hp)),"F09 restored visible HP")
		if args[1] == "equipment":
			check(world.model.player.attack_power == 8 and world.model.player.defense == 1 and world.model.equipment.trinket == "reading_glasses","F09 separate process recomputes worn kit")
		await harness.tap(KEY_ESCAPE)
		await harness.tap(KEY_ESCAPE)
		await harness.choose("menu_title")
		await harness.choose("menu_confirm_title")
	await focus_quit(world.modal,"menu_quit")
