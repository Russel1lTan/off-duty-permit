extends SceneTree
var harness: RefCounted
var armed: bool = false
var waited: int = 0
var failures: int = 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok:
		failures += 1
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[0] not in ["write","read","title_exit"] or args[1] not in ["before","open","form","permit","sign","gate"] or not args[2].begins_with("res://artifacts/F04/cross-"):
		print("FAIL invalid isolated cross-process arguments")
		quit(1)
		return
	harness = preload("res://tests/save_tests.gd").new()
	harness.tree = self
	harness.report = check
	await harness.boot_title(args[2])
	var world: Node2D = harness.world
	if args[0] == "write":
		await harness.choose("menu_new")
		await harness.frames(8)
		if args[1] == "sign":
			await harness.sign_route()
		elif args[1] == "gate":
			await harness.permit_route("key")
		else:
			check(world.router.request_restore(harness.snapshot_for(args[1])),"cross prepare exact checkpoint " + args[1])
			await harness.frames(8)
		await harness.tap(KEY_ESCAPE)
		await harness.choose("menu_save")
		check(world.menu.service.load_save().ok,"cross writer saved " + args[1])
		await harness.choose("menu_title")
		await harness.choose("menu_confirm_title")
		var expected := FileAccess.open(args[2].path_join("expected.json"),FileAccess.WRITE)
		expected.store_string(JSON.stringify(world.model.to_save_dict()))
		expected.close()
	elif args[0] == "read":
		var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[2].path_join("expected.json")))
		var expected_model := GameStateModel.new()
		check(expected_model.load_from_dict(expected), "cross expected fixture valid")
		await harness.choose("menu_continue")
		await harness.frames(8)
		check(world.model.to_save_dict() == expected_model.to_save_dict() and not world.modal.visible,"cross separate process restores exact " + args[1])
		await finish_remaining()
		check(world.model.quest_completed,"cross resumed checkpoint completes " + args[1])
		# Ending Quit exercises a separate native button.
		await focus_quit(world.ending,"quit_game")
		return
	await focus_quit(world.modal,"menu_quit")

func focus_quit(panel: PanelContainer, action: String) -> void:
	var button: Button
	for candidate in panel.options_box.get_children():
		if candidate.get_meta("action") == action:
			button = candidate
	for i in 5:
		if button.has_focus():
			break
		await harness.tap(KEY_DOWN)
	check(button.has_focus(),"cross native quit focused")
	if failures > 0:
		harness.world.queue_free()
		await harness.frames()
		quit(1)
		return
	call_deferred("dispatch_exit")

func finish_remaining() -> void:
	var w: Node2D = harness.world
	if not w.model.gate_resolved:
		if not w.model.has_item("stamped_permit"):
			if not w.model.cabinet_open:
				await harness.route("crowbar")
			elif not w.model.cabinet_loot_taken:
				await harness.walk_to(875)
				await harness.tap(KEY_E)
				await harness.choose("collect_form")
				await harness.choose("close")
			if w.model.scene_id == "tavern":
				await harness.travel(1130,"go_street","street","from_tavern")
			if w.model.scene_id == "street":
				await harness.travel(750,"go_office","office","from_street")
			await harness.walk_to(825)
			await harness.tap(KEY_E)
			await harness.choose("issue_permit")
			await harness.choose("close")
		if w.model.scene_id == "office":
			await harness.travel(145,"go_street","street","from_office")
		await harness.walk_to(980)
		await harness.tap(KEY_E)
		await harness.choose("show_permit")
		await harness.choose("close")
	await harness.finish_route(w.model.gate_method)
	check(not w.menu.save_current().ok,"F04 ending save prohibited")

func dispatch_exit() -> void:
	armed = true
	print("CROSS_EXIT_ARMED")
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = pressed
		Input.parse_input_event(event)
func _process(_delta: float) -> bool:
	if armed:
		waited += 1
		if waited > 120:
			print("FAIL cross-process quit timed out")
			quit(1)
	return false
