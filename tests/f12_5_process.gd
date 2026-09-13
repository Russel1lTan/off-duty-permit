extends "res://tests/save_process.gd"
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[0] not in ["write","read"] or args[1] not in ["tavern","street","office"] or not args[2].begins_with("res://artifacts/F12_5/cross-"):
		quit(1)
		return
	harness = preload("res://tests/f12_5_tests.gd").new()
	harness.tree = self; harness.report = check
	if args[0] == "write":
		DirAccess.make_dir_recursive_absolute(args[2])
		var file := FileAccess.open(args[2].path_join("slot.json"),FileAccess.WRITE)
		file.store_string(FileAccess.get_file_as_string("res://tests/fixtures/f12/f12-statuses.json"))
		file.close()
	await harness.boot_title(args[2])
	await harness.choose("menu_continue"); await harness.frames(8)
	var world: Node2D = harness.world
	if args[0] == "write":
		var before: Dictionary = world.model.to_save_dict()
		if args[1] != world.model.scene_id:
			check(world.router.request_transition(args[1],"default"),"F125-S02 travel to save room")
			await harness.arrive(args[1],"default")
		var after: Dictionary = world.model.to_save_dict()
		after.scene_id = before.scene_id; after.spawn_id = before.spawn_id
		check(after == before,"F125-S03 migrated F12 all RPG fields unchanged on travel")
		check(world.model.statuses.instances[0].remaining == 1,"F125-S04 F12 tea remaining1")
		await harness.tap(KEY_ESCAPE); await harness.choose("menu_save")
		check(world.menu.service.load_save().ok,"F125-S02 actual save "+args[1])
		var file := FileAccess.open(args[2].path_join("expected.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(world.model.to_save_dict())); file.close()
	else:
		var expected := GameStateModel.new()
		expected.load_from_dict(JSON.parse_string(FileAccess.get_file_as_string(args[2].path_join("expected.json"))))
		check(world.model.to_save_dict() == expected.to_save_dict(),"F125-S02/S03 separate process exact restore "+args[1])
		check(world.player.position == world.room.find_spawn(world.model.spawn_id).position and world.room.is_safe_foot_position(world.player.position),"F125-S02 legal Marker after restart")
		check(world.model.statuses.instances[0].remaining == 1 and world.model.get_effective_stats().effective.wits == 4,"F125-S04 remaining1 effective after restart")
		await harness.tap(KEY_ESCAPE)
	await harness.choose("menu_title"); await harness.choose("menu_confirm_title")
	await focus_quit(world.modal,"menu_quit")
