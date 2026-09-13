extends "res://tests/save_tests.gd"
const BattleState = preload("res://src/battle/battle_state.gd")
func logic_tests() -> void:
	var model = GameStateModel.new()
	var battle = BattleState.new()
	battle.player = model.player
	var token = model.begin_battle(battle)
	model.add_item("healing_tonic",1)
	report.call(not model.preview_item_use("healing_tonic","battle").ok and battle.act("unknown").is_empty(), "F06 invalid/full HP item rejected without turn")
	report.call(battle.act("attack").amount == 6 and battle.enemy.hp == 24, "F06 normal attack damage")
	report.call(battle.act("skill").is_empty(), "F06 repeated action cannot consume another turn")
	report.call(battle.enemy_act().amount == 7 and battle.player.hp == 17 and battle.enemy_act().is_empty(), "F06 deterministic single enemy action")
	battle.next_turn()
	battle.act("skill")
	report.call(battle.enemy.hp == 16 and battle.skill_used, "F09 baseline skill deals 8 once")
	battle.enemy_act()
	battle.next_turn()
	var used = model.try_use_item("healing_tonic","battle","logic-1",token)
	battle.phase = "enemy"
	report.call(used.ok and battle.player.hp == 22 and model.get_item_count("healing_tonic") == 0, "F08 replaces F06 free heal: tonic restores 12 and consumes inventory")
	battle.enemy_act()
	battle.next_turn()
	report.call(not model.preview_item_use("healing_tonic","battle").ok and not battle.can_act("skill") and battle.act("item").is_empty(), "F08 spent inventory and skill reject; no free item path")
	battle.player.change_hp(999)
	battle.enemy.change_hp(-999)
	report.call(battle.player.hp == 24 and battle.enemy.hp == 0, "F06 HP clamps to valid bounds")
	model.end_battle()
	var legacy: Dictionary = model.to_save_dict()
	legacy.erase("battle_results")
	report.call(model.load_from_dict(legacy) and model.battle_results.is_empty(), "F06 legacy F04/F05 v1 snapshot loads")
	battle = BattleState.new()
	battle.player = model.player
	model.begin_battle(battle)
	battle.enemy.hp = 0
	battle.phase = "finished"
	battle.outcome = "victory"
	report.call(model.settle_battle().ok and model.settle_battle().code == "ALREADY_APPLIED", "F08 battle result and rewards idempotent")
	model.end_battle()
	var current: Dictionary = model.to_save_dict()
	for bad in [null,[],{"unknown":"victory"},{"office_deadline":"unfinished"},{"office_deadline":true}]:
		var invalid: Dictionary = current.duplicate(true)
		invalid.battle_results = bad
		report.call(not model.load_from_dict(invalid) and model.to_save_dict() == current, "F06 invalid result rejected atomically " + str(bad))
	model.reset()
	report.call(model.battle_results.is_empty(), "F06 new game clears encounter")
func enter_encounter() -> void:
	await walk_to(350)
	await tap(KEY_E)
	await choose("supplies")
	await choose("close")
	await travel(1130,"go_street","street","from_tavern")
	await travel(750,"go_office","office","from_street")
	await walk_to(1145)
	await tap(KEY_E)
	await choose("close")
	report.call(not world.battle.active and world.model.battle_results.is_empty(), "F06 optional encounter can be declined")
	await tap(KEY_E)
	await choose("start_battle")
	report.call(world.battle.active and world.battle_panel.visible and world.player.input_locked, "F06 real exploration enters battle")
	await shot("F06-start")
	if capture:
		for resolution in [Vector2i(960,540),Vector2i(1920,1080)]:
			DisplayServer.window_set_size(resolution)
			await shot("F06-start-%dx%d" % [resolution.x,resolution.y])
		DisplayServer.window_set_size(Vector2i(1280,720))
		await frames()
func settle() -> void:
	for i in 180:
		if not world.battle.busy:
			break
		await frames(1)
	report.call(not world.battle.busy, "F06 action feedback completes")
func play_battle(outcome: String) -> void:
	if outcome == "victory":
		for action in ["attack","skill","item","attack","attack","attack"]:
			await choose(action)
			if action == "item":
				await choose_item("healing_tonic")
			await shot("F06-feedback-" + action)
			await settle()
			await shot("F06-" + action + "-turn-" + str(world.battle.state.turn))
	else:
		for i in 4:
			await choose("attack")
			await settle()
	report.call(world.battle.state.outcome == outcome and world.model.battle_results.get("office_deadline") == outcome, "F06 actual " + outcome + " committed to GameState")
	report.call(world.battle.state.player.hp >= 0 and world.battle.state.enemy.hp >= 0, "F06 terminal HP valid")
	await shot("F06-" + outcome)
	await choose("return")
	report.call(not world.battle.active and not world.player.input_locked and not world.battle_panel.visible, "F06 " + outcome + " returns exploration")
func run(owner_tree: SceneTree, check: Callable) -> void:
	tree = owner_tree
	report = check
	capture = "--capture" in OS.get_cmdline_user_args()
	logic_tests()
	for outcome in ["victory","defeat"]:
		await start()
		world.menu.service = SaveService.new("res://artifacts/F06/scene-save-" + outcome + "-" + str(Time.get_ticks_usec()))
		await enter_encounter()
		var position: Vector2 = world.player.position
		await key(KEY_A,true)
		await tap(KEY_E)
		await tap(KEY_I)
		await tap(KEY_ESCAPE)
		await key(KEY_A,false)
		world.interact("clerk")
		world.on_action("brief_clerk","")
		world.menu.open_pause()
		report.call(world.player.position == position and not world.modal.visible and world.menu.mode == "" and not world.model.clerk_briefed, "F06 exploration movement interactions menus locked")
		report.call(not world.router.request_transition("street","from_office") and not world.router.request_restart() and not world.router.request_restore(world.model.to_save_dict()) and not world.menu.save_current().ok, "F06 battle blocks travel restart restore save")
		await play_battle(outcome)
		var stored: Dictionary = world.model.to_save_dict()
		report.call(world.menu.save_current().ok, "F06 completed encounter saved")
		var loaded: Dictionary = world.menu.service.load_save()
		report.call(loaded.ok and loaded.data == stored, "F06 saved battle roundtrip")
		await travel(145,"go_street","street","from_office")
		await travel(750,"go_office","office","from_street")
		await walk_to(1145)
		await tap(KEY_E)
		report.call(world.modal.heading.text.contains("已结束") and world.modal.options_box.get_child_count() == 2 and not world.battle.start(), "F10 room reentry offers only no-reward practice, not repeat reward encounter")
		await choose("close")
		report.call(world.router.request_restore(loaded.data), "F06 restore saved result into scene")
		await frames(5)
		report.call(world.model.battle_results.get("office_deadline") == outcome and not world.player.input_locked, "F06 restore preserves result and exploration")
		await stop()
	# Burst requests exercise the controller while feedback is pending.
	await start()
	await enter_encounter()
	report.call(world.battle.request_action("attack"), "F06 first burst action accepted")
	var rejected := true
	for i in 100:
		rejected = not world.battle.request_action("attack") and rejected
	report.call(rejected and world.battle.state.enemy.hp == 24, "F06 100 rapid duplicate inputs rejected")
	await settle()
	report.call(world.battle.state.player.hp == 17 and world.battle.state.turn == 2, "F06 burst produces exactly one enemy turn")
	await stop()
