extends SceneTree
const Harness = preload("res://tests/f12_5_tests.gd")
var passed := 0
var failed := 0
func check(ok: bool, label: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print("PASS " if ok else "FAIL ",label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var context = root.get_node("GameState").context
	if not context.active or not context.valid: quit(1); return
	var h = Harness.new(); h.tree = self; h.report = check
	h.world = preload("res://src/world/world.tscn").instantiate(); root.add_child(h.world); await h.frames(25)
	var world = h.world
	await h.tap(KEY_ESCAPE)
	# Isolated test dialogue enters the same production option handler, not a direct controller call.
	world.dialogues.dev_combat_option = {"start":{"speaker":"演练","text":"选择一场可选挑战。","options":[{"id":"fight","text":"挑战","action":"encounter","encounter_id":"dev_lab_dummy_01"}]}}
	world.show_dialogue("start","dev_combat_option")
	world.modal.options_box.get_child(0).grab_focus(); await h.tap(KEY_ENTER)
	check(not world.battle.active and world.modal.visible,"C22 dialogue opens confirmation only")
	await h.tap(KEY_ESCAPE)
	check(not world.player.input_locked and world.model.xp_total == 0,"C22 cancel restores exploration without reward")
	for encounter in ["dev_lab_dummy_01","dev_lab_dummy_02"]:
		world.model.rest()
		world.model.registry.encounters[encounter].followup_dialogue = "barkeep:start"
		world.request_encounter(encounter); await h.frames(3)
		world.modal.options_box.get_child(0).grab_focus(); await h.tap(KEY_ENTER)
		var instance = world.battle.state
		await h.tap(KEY_ENTER)
		check(world.battle.state == instance,"C22 fast confirmation keeps single instance")
		var foot = world.player.get_foot_position()
		if encounter.ends_with("01"):
			world.battle_panel.stage.enemy_actor.get_node("Visual").free()
		var count = 0
		while world.battle.state.outcome.is_empty() and count < 12:
			count += 1
			await create_timer(1.3).timeout
			if world.battle.state.outcome.is_empty():
				world.battle_panel.options_box.get_child(0).grab_focus(); await h.tap(KEY_ENTER)
		await create_timer(1.3).timeout
		check(world.battle.state.outcome == "victory","C09 missing visual cannot lock battle "+encounter)
		world.battle_panel.options_box.get_child(3).grab_focus(); await h.tap(KEY_ENTER); await h.frames(3)
		check(not world.battle.active and world.player.get_foot_position().distance_to(foot) < 1,"C21 return preserves safe foot")
		check(world.modal.visible and world.player.input_locked,"C21 followup dialogue keeps modal input lock")
		await h.tap(KEY_ESCAPE)
		check(not world.player.input_locked,"C21 followup close unlocks exploration")
	check(world.model.xp_total == 18 and world.model.get_item_count("cool_tea") == 2,"C15 no extra reward from repeated signals/input")
	world.queue_free(); await h.frames()
	print("C_UI_EDGE passed=",passed," failed=",failed)
	quit(1 if failed else 0)
