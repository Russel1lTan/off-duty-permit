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
	if args.size() != 3 or args[0] not in ["write","read"] or args[1] not in ["victory","defeat"] or not args[2].begins_with("res://artifacts/F06/cross-"):
		quit(1)
		return
	harness = preload("res://tests/battle_tests.gd").new()
	harness.tree = self
	harness.report = check
	await harness.boot_title(args[2])
	var world: Node2D = harness.world
	if args[0] == "write":
		await harness.choose("menu_new")
		await harness.frames(8)
		await harness.enter_encounter()
		await harness.play_battle(args[1])
		await harness.tap(KEY_ESCAPE)
		await harness.choose("menu_save")
		check(world.menu.service.load_save().ok, "F06 cross saved " + args[1])
	else:
		await harness.choose("menu_continue")
		await harness.frames(8)
		check(world.model.battle_results.get("office_deadline") == args[1] and world.model.scene_id == "office", "F06 cross restarted restores " + args[1])
		await harness.walk_to(1145)
		await harness.tap(KEY_E)
		check(world.modal.heading.text.contains("已结束") and not world.battle.start(), "F06 cross completed encounter not repeated")
		await harness.choose("close")
		await harness.travel(145,"go_street","street","from_office")
		if args[1] == "victory":
			await harness.travel(145,"go_tavern","tavern","from_street")
			await harness.permit_route("key")
		else:
			await harness.pickup_sign()
			await harness.walk_to(980)
			await harness.tap(KEY_E)
			await harness.choose("hang_sign")
			await harness.choose("close")
		await harness.finish_route(world.model.gate_method)
		check(world.model.quest_completed and world.model.battle_results.get("office_deadline") == args[1], "F06 resumed battle result survives full noncombat ending")
		await focus_quit(world.ending,"quit_game")
		return
	await harness.choose("menu_title")
	await harness.choose("menu_confirm_title")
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
