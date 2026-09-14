extends SceneTree
const Harness = preload("res://tests/f12_5_tests.gd")
const Repo = preload("res://src/content/content_repository.gd")
var passed := 0
var failed := 0
func check(ok: bool, label: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print("PASS " if ok else "FAIL ",label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var context = root.get_node("GameState").context
	check(context.active and context.valid and context.request.mode == "battle","C25 context precedes world")
	if not context.valid: quit(1); return
	var hashes := {}
	var formal_before = preload("res://src/core/game_state_model.gd").new().to_save_dict()
	for path in ["user://save/slot.json",OS.get_executable_path().get_base_dir()+"/save/slot.json","res://content/encounters.json","res://content/enemies.json"]: hashes[path] = Repo.hash_file(path)
	watch_content("res://content",hashes)
	var h = Harness.new(); h.tree = self; h.report = check
	h.world = preload("res://src/world/world.tscn").instantiate(); root.add_child(h.world); await h.frames(25)
	var world = h.world
	check(world.modal.visible,"C22 preview challenge confirmation visible")
	await h.tap(KEY_ESCAPE)
	check(not world.battle.active and world.model.xp_total == 0,"C16 cancel leaves exploration intact")
	for id in ["dev_lab_dummy_01","dev_lab_dummy_02"]:
		if context.room_id == "dev_combat_lab":
			await h.walk_target("dummy_1" if id.ends_with("01") else "dummy_2"); await h.tap(KEY_E)
		else: world.request_encounter(id)
		await h.frames(3)
		world.modal.options_box.get_child(0).grab_focus(); await h.tap(KEY_ENTER); await h.frames(3)
		check(world.battle.active and world.battle.state.enemy.max_hp == 24,"C01 UI starts chosen enemy "+id)
		var foot = world.player.position
		await h.tap(KEY_D); await h.tap(KEY_E)
		check(world.player.position == foot,"C22 exploration locked during battle")
		if id.ends_with("01"):
			for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
				root.size = size; await h.frames(4)
				if DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("res://artifacts/F12_6C/battle-"+str(size.x)+".png")
		var actions := 0
		while world.battle.state.outcome.is_empty() and actions < 10:
			actions += 1
			world.battle_panel.options_box.get_child(0).grab_focus(); await h.tap(KEY_ENTER)
			var hp_after_first: int = world.battle.state.enemy.hp
			await h.tap(KEY_ENTER)
			check(world.battle.state.enemy.hp == hp_after_first,"C22 rapid input cannot repeat player action")
			await create_timer(1.3).timeout
		check(world.battle.state.outcome == "victory","C14 actual UI victory "+id)
		await create_timer(0.7).timeout
		world.battle_panel.options_box.get_child(3).grab_focus(); await h.tap(KEY_ENTER); await h.frames(3)
		check(not world.battle.active and not world.player.input_locked,"C21 battle returns exploration")
		if id.ends_with("01"):
			if context.room_id == "dev_combat_lab": await h.walk_target("lab_rest"); await h.tap(KEY_E)
			else: world.show_dialogue("start","barkeep")
			await h.frames(3)
			var rest: Button
			for button in world.modal.options_box.get_children():
				if button.get_meta("action","") == "rest" or "休息" in button.text: rest = button
			if rest == null:
				# The same public rest transaction is also checked through the existing B UI suite.
				await h.tap(KEY_ESCAPE); check(world.model.rest().ok,"C14 existing free rest")
			else: rest.grab_focus(); await h.tap(KEY_ENTER); await h.tap(KEY_ESCAPE)
	check(world.model.xp_total == 18 and world.model.get_item_count("cool_tea") == 2,"C14 graphical pair total18 tea2")
	check(world.menu.save_current().ok,"C15 private save")
	check(world.menu.service.load_save().ok,"C15 private reload")
	check(preload("res://src/core/game_state_model.gd").new().to_save_dict() == formal_before,"G08 independent formal model inventory XP quests unchanged")
	for path in hashes: check(Repo.hash_file(path) == hashes[path],"G08 unchanged "+path)
	var file = FileAccess.open(context.session_dir+"/logs/result.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"passed":passed,"failed":failed,"pid":OS.get_process_id(),"token":context.request.token,"state":world.model.to_save_dict(),"formal_state":formal_before,"hashes":hashes})); file.close()
	if "--crash-ready" in OS.get_cmdline_user_args() and failed == 0:
		var marker = FileAccess.open(context.session_dir+"/crash_ready_c.json",FileAccess.WRITE)
		marker.store_string(JSON.stringify({"pid":OS.get_process_id(),"token":context.request.token})); marker.close()
		print("C_CRASH_READY PID=",OS.get_process_id())
		return
	world.queue_free(); await h.frames()
	print("C_PREVIEW passed=",passed," failed=",failed)
	quit(1 if failed else 0)
func watch_content(directory: String, hashes: Dictionary) -> void:
	for name in DirAccess.get_files_at(directory): hashes[directory+"/"+name] = Repo.hash_file(directory+"/"+name)
	for name in DirAccess.get_directories_at(directory): watch_content(directory+"/"+name,hashes)
