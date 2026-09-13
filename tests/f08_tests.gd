extends "res://tests/battle_tests.gd"
const Registry = preload("res://src/rpg/content_registry.gd")
const Rewards = preload("res://src/rpg/reward_service.gd")
func unit_cases() -> void:
	var m := SaveModel.new()
	report.call(m.registry.error.is_empty() and m.registry.items.size() == 16,"F08 definitions validated before play")
	for field in ["item_id","min_qty","max_qty","chance_bp"]:
		var bad_tables: Dictionary = m.registry.rewards.duplicate(true)
		bad_tables[m.ENCOUNTER_SOURCE].drops[0][field] = "unknown" if field == "item_id" else -1
		report.call(not Registry.validate_tables(m.registry.items,bad_tables).is_empty(),"F08 early content validation " + field)
	var copy: Dictionary = m.registry.item("cool_tea")
	copy.effects[0].amount = 999
	report.call(m.registry.item("cool_tea").effects[0].amount == 8,"F08 definition lookup owns independent data")
	for bad in [-1,2.5,true,"2",null]:
		var before := m.to_save_dict()
		report.call(not m.add_item("cool_tea",bad).ok and m.to_save_dict() == before,"F08-I05 quantity rejected " + str(bad))
	report.call(not m.add_item("unknown",1).ok,"F08-I05 unknown rejected")
	report.call(m.add_item("cool_tea",2.0).ok and typeof(m.inventory.cool_tea) == TYPE_INT,"F08-I05 integer-valued JSON quantity normalized")
	m.reset()
	report.call(m.grant_supplies().ok and not m.grant_supplies().ok and m.inventory == {"cool_tea":2,"healing_tonic":1,"sandwich":1},"F08-I02 supplies once")
	var before := m.to_save_dict()
	report.call(m.try_use_item("cool_tea","exploration","full").code == "NO_EFFECT" and m.to_save_dict() == before,"F08-I04 full HP no consumption")
	m.player.hp = 10
	report.call(not m.preview_item_use("cool_tea","exploration").changed and m.player.hp == 10,"F08 preview is read only")
	var use := m.try_use_item("cool_tea","exploration","tea")
	report.call(use.ok and not use.consumes_turn and m.player.hp == 18 and m.get_item_count("cool_tea") == 1,"F08-I03 exploration tea heals 8")
	report.call(m.try_use_item("cool_tea","exploration","tea").code == "ALREADY_APPLIED" and m.player.hp == 18,"F08 input command idempotence")
	m.grant_item_once("cabinet_key","barkeep_key")
	before = m.to_save_dict()
	report.call(not m.try_use_item("cabinet_key","exploration","quest").ok and m.to_save_dict() == before,"F08-I07 quest cannot use generally")
	m.inventory.erase("cool_tea")
	report.call(m.try_use_item("cool_tea","exploration","zero").code == "NOT_OWNED","F08-I05 zero quantity rejected")
	m.player.hp = 10
	m.add_item("healing_tonic",1)
	var battle = BattleState.new()
	battle.player = m.player
	var token = m.begin_battle(battle)
	report.call(battle.player.hp == 10,"F08 entering battle preserves HP")
	before = m.to_save_dict()
	report.call(m.try_use_item("sandwich","battle","sandwich",token).code == "WRONG_CONTEXT" and m.to_save_dict() == before,"F08-B04 exploration-only food rejected")
	report.call(m.try_use_item("healing_tonic","battle","forged").code == "WRONG_PHASE","F08-B06 no unauthorized battle use")
	use = m.try_use_item("healing_tonic","battle","tonic",token)
	report.call(use.ok and use.consumes_turn and m.player.hp == 22 and m.get_item_count("healing_tonic") == 1,"F08-B01 tonic heals 12 and consumes exactly one")
	battle.phase = "enemy"
	battle.enemy_act()
	report.call(m.player.hp == 15,"F08-B01 exactly one enemy attack after tonic")
	before = m.to_save_dict()
	report.call(not m.try_use_item("healing_tonic","battle","wrongphase",token).ok and not m.try_use_item("healing_tonic","exploration","bypass").ok and m.to_save_dict() == before,"F08-B03 cannot bypass battle phase via exploration")
	report.call(battle.act("item").is_empty(),"F08-B06 old free tea removed")
	battle.outcome = "defeat"
	battle.phase = "finished"
	m.player.hp = 0
	report.call(m.settle_battle().changed,"F08 defeat result reports its committed state change")
	m.end_battle()
	report.call(m.player.hp == 1 and m.xp_total == 0 and m.get_item_count("healing_tonic") == 1 and not m.has_item("admin_staples"),"F08-B05 defeat HP1 no refund reward XP")
	report.call(m.rest().ok and m.player.hp == 24 and not m.grant_supplies().ok,"F08 free rest independent from supplies")
	m.reset()
	battle = BattleState.new()
	battle.player = m.player
	m.begin_battle(battle)
	battle.enemy.hp = 0
	battle.phase = "finished"
	battle.outcome = "victory"
	var notifications: Array = []
	var observed: WeakRef = weakref(m)
	m.changed.connect(func(): notifications.append(observed.get_ref().to_save_dict()))
	var invalid := {"status":"granted","items":{"cool_tea":1,"unknown":1},"xp":12}
	before = m.to_save_dict()
	report.call(not m.apply_reward_once(m.ENCOUNTER_SOURCE,invalid,{"encounter":"office_deadline"}).ok and m.to_save_dict() == before and notifications.is_empty(),"F08-R05 invalid item rolls back all state")
	m.inventory.admin_staples = Registry.MAX_COUNT
	before = m.to_save_dict()
	report.call(not m.settle_battle().ok and m.to_save_dict() == before and notifications.is_empty(),"F08-R05 overflow leaves reward and encounter uncommitted")
	m.inventory.erase("admin_staples")
	var result := m.settle_battle()
	report.call(result.ok and notifications.size() == 1 and m.get_item_count("admin_staples") == 2 and m.get_item_count("cool_tea") == 1 and m.xp_total == 12 and notifications[0].battle_results.office_deadline == "victory","F08-R01 reward XP inventory completion one signal commit")
	var calls: int = m.rewards.roll_calls
	before = m.to_save_dict()
	for i in 10:
		report.call(m.settle_battle().code == "ALREADY_APPLIED" and m.to_save_dict() == before and m.rewards.roll_calls == calls,"F08-R04 repeat settlement no RNG " + str(i))
	m.end_battle()
	var r := Rewards.new()
	for vector in [["",2166136261],["a",3826002220],["hello",1335831723]]:
		report.call(r.stable_seed(vector[0]) == vector[1],"F08-R06 FNV vector " + vector[0])
	var definition: Dictionary = m.registry.rewards[m.ENCOUNTER_SOURCE]
	for roll in [2499,2500]:
		var receipt: Dictionary = r.calculate(definition,m.registry.items,1,m.ENCOUNTER_SOURCE,[roll]).receipt
		report.call(receipt.items.has("sandwich") == (roll == 2499),"F08-R02 exact 25 percent boundary " + str(roll))
	for qty in [2,5]:
		var table := {"xp":0,"drops":[{"item_id":"cool_tea","min_qty":2,"max_qty":5,"chance_bp":10000},{"item_id":"sandwich","min_qty":1,"max_qty":1,"chance_bp":0}]}
		var receipt: Dictionary = r.calculate(table,m.registry.items,1,"boundary",[],[qty]).receipt
		report.call(receipt.items == {"cool_tea":qty},"F08-R03 zero certainty inclusive quantity " + str(qty))
	var expected: Dictionary = r.calculate(definition,m.registry.items,73,m.ENCOUNTER_SOURCE).receipt
	for i in 20:
		randi()
	report.call(r.calculate(definition,m.registry.items,73,m.ENCOUNTER_SOURCE).receipt == expected,"F08-R06 global RNG interference independent")
	for name in ["before","open","form","permit","sign","gate","victory","defeat"]:
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/f07/%s.json" % name))
		var normalized: Dictionary = m.normalize_save(old)
		report.call(normalized.ok and m.load_from_dict(old) and m.player.hp == 24 and m.xp_total == 0 and m.inventory == normalized.data.inventory,"F08-S01 actual F07 fixture migration " + name)
		if name in ["victory","defeat"]:
			report.call(m.reward_ledger[m.ENCOUNTER_SOURCE].status == "legacy_settled" and m.battle_results == old.battle_results and m.settle_battle().code == "ALREADY_APPLIED","F08-S01 old completion never re-awarded " + name)
		report.call(m.normalize_save(old).data == normalized.data and m.load_from_dict(JSON.parse_string(JSON.stringify(m.to_save_dict()))),"F08-S01 stable migration and canonical roundtrip " + name)
	m.reset()
	before = m.to_save_dict()
	for field in ["run_seed","player","reward_ledger"]:
		var bad := before.duplicate(true)
		bad.rpg.erase(field)
		report.call(not m.load_from_dict(bad) and m.to_save_dict() == before,"F08-S04 missing RPG field rejected " + field)
	for field in ["version","rpg_schema_version"]:
		var bad := before.duplicate(true)
		bad[field] = 99
		report.call(not m.load_from_dict(bad) and m.to_save_dict() == before,"F08-S04 future schema atomic " + field)
	for bad_qty in [-1,2.5,true]:
		var bad := before.duplicate(true)
		bad.inventory.cool_tea = bad_qty
		report.call(not m.load_from_dict(bad) and m.to_save_dict() == before,"F08-I05 bad saved count " + str(bad_qty))
	var good := before.duplicate(true)
	good.inventory.cool_tea = 2.0
	report.call(m.load_from_dict(good) and m.get_item_count("cool_tea") == 2 and typeof(m.inventory.cool_tea) == TYPE_INT,"F08-I05 JSON float2 load normalized")
	good.inventory.cool_tea = 0
	report.call(m.load_from_dict(good) and not m.inventory.has("cool_tea"),"F08 zero entries removed")
	var service := SaveService.new("res://artifacts/F08/legacy-backup-" + str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(service.directory)
	var raw := FileAccess.get_file_as_string("res://tests/fixtures/f07/victory.json")
	service._write(service.directory.path_join("slot.json"),raw)
	var loaded: Dictionary = service.load_save()
	report.call(loaded.ok and service.save_snapshot(loaded.data).ok and FileAccess.get_file_as_string(service.directory.path_join("slot.f07.original.json")) == raw,"F08-S01 immutable original F07 backup before upgrade")
	service.save_snapshot(m.to_save_dict())
	report.call(FileAccess.get_file_as_string(service.directory.path_join("slot.f07.original.json")) == raw,"F08-S01 subsequent saves preserve legacy original")
	var user_service := SaveService.new("user://tests/F08-" + str(Time.get_ticks_usec()))
	report.call(user_service.save_snapshot(m.to_save_dict()).ok and user_service.load_save().data == m.to_save_dict(),"F08 normal user storage isolated namespace roundtrip")

func ui_cases() -> void:
	await start()
	await walk_to(350)
	await tap(KEY_E)
	await choose("supplies",true)
	await choose("close")
	await tap(KEY_E)
	await choose("supplies")
	report.call(world.modal.body.text.contains("已经领过"),"F08-I02 real UI supplies duplicate explained")
	await choose("close")
	await tap(KEY_I)
	report.call(world.inventory_active() and world.player.input_locked and not world.menu.save_current().ok,"F08-I06 actual inventory locks exploration and save")
	await activate(world.item_picker.tabs.get_child(4),true)
	report.call(world.item_picker.selected_id == "" and not world.item_picker.use_button.visible and world.item_picker.list.get_child(0).text.contains("没有物品"),"F08-I06 material empty state visible")
	await activate(world.item_picker.tabs.get_child(1),true)
	report.call(world.item_picker.use_button.disabled and world.item_picker.description.text.contains("HP 已满"),"F08-I04 visible full HP reason")
	await choose("close")
	await enter_encounter()
	await capture_battle_panels(false)
	var snapshot: Dictionary = world.model.to_save_dict()
	var turn: int = world.battle.state.turn
	for i in 3:
		await choose("item")
		await tap(KEY_ESCAPE)
	report.call(world.model.to_save_dict() == snapshot and world.battle.state.turn == turn and not world.battle.busy,"F08-B02 real picker cancel 3 unchanged")
	await choose("attack")
	await settle()
	await choose("skill")
	await settle()
	await choose("item")
	await activate(world.item_picker.list.get_child(2),true)
	report.call(world.item_picker.status_label.text.contains("需要坐下来吃") and world.item_picker.status_label.is_visible_in_tree() and world.item_picker.use_button.disabled,"F08-B04 actual picker battle food reason")
	await choose_item("healing_tonic")
	report.call(world.model.player.hp == 22 and world.model.get_item_count("healing_tonic") == 0,"F08-B01 actual UI tonic commits before enemy")
	for i in 20:
		for code in [KEY_I,KEY_ENTER]:
			for pressed in [true,false]:
				var event := InputEventKey.new()
				event.keycode = code
				event.physical_keycode = code
				event.pressed = pressed
				Input.parse_input_event(event)
		for pressed in [true,false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.position = tree.root.get_final_transform() * world.battle_panel.options_box.get_child(2).get_global_rect().get_center()
			click.global_position = click.position
			Input.parse_input_event(click)
		world.battle.request_action("item")
		world.battle.request_item("cool_tea")
		world.show_inventory()
	report.call(world.model.get_item_count("cool_tea") == 2 and world.battle.state.turn == 3,"F08-B03 busy 20 attempts no extra use or turns")
	await settle()
	report.call(world.model.player.hp == 15 and world.battle.state.turn == 4,"F08-B01 UI one enemy reply")
	await choose("attack")
	await settle()
	await choose("attack")
	await settle()
	await choose("attack")
	await settle()
	report.call(world.model.xp_total == 12 and world.model.get_item_count("admin_staples") == 2 and world.battle_panel.log_label.text.contains("经验 +12"),"F08-R01 actual reward summary matches model")
	report.call(not world.menu.save_current().ok,"F08-S03 reward UI save blocked")
	await capture_battle_panels(true)
	var receipt: Dictionary = world.model.to_save_dict()
	var rng_calls: int = world.model.rewards.roll_calls
	for i in 10:
		world.battle.finish()
	report.call(world.model.to_save_dict() == receipt and world.model.rewards.roll_calls == rng_calls,"F08-R04 result refresh read only")
	await choose("return")
	report.call(world.model.player.hp == 1 and not world.player.input_locked,"F08 persistent victory HP after return")
	world.menu.service = SaveService.new("res://artifacts/F08/ui-save-" + str(Time.get_ticks_usec()))
	report.call(world.menu.save_current().ok,"F08-R07 actual post reward save")
	var saved: Dictionary = world.menu.service.load_save().data
	await travel(145,"go_street","street","from_office")
	await travel(750,"go_office","office","from_street")
	await walk_to(1145)
	await tap(KEY_E)
	report.call(world.modal.heading.text.contains("已结束") and world.model.to_save_dict().rpg == saved.rpg,"F08-R07 reentry preserves reward")
	await choose("close")
	report.call(world.router.request_restore(saved),"F08-R07 restore after reward accepted")
	await frames()
	report.call(world.model.to_save_dict() == saved and not world.battle.start(),"F08-R07 restored reward cannot repeat")
	var previous := SaveModel.new()
	report.call(world.router.request_restore(previous.to_save_dict()),"F08-R07 restore before reward accepted")
	await frames()
	report.call(world.model.reward_ledger.is_empty() and world.model.xp_total == 0 and world.model.battle_results.is_empty(),"F08-R07 pre-reward timeline rollback")
	await visual_cases()
	await stop()

func capture_battle_panels(finished: bool) -> void:
	if not capture:
		return
	for resolution in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
		DisplayServer.window_set_size(resolution)
		await frames(5)
		if not finished:
			await choose("item")
			report.call(world.item_picker.position.y > world.battle_panel.stage.player_bar.end.y + 35,"F08-E01 picker leaves both spatial HP bars visible")
			report.call(world.item_picker.description.get_theme_color("default_color") == Color("242424"),"F08-E01 visible description uses dark ink")
		await shot("F08-%s-%dx%d" % ["reward" if finished else "battle-picker",resolution.x,resolution.y])
		if not finished:
			await tap(KEY_ESCAPE)
	DisplayServer.window_set_size(Vector2i(1280,720))
	await frames(5)

func visual_cases() -> void:
	# UI-only stress fixture: use valid production transactions, then restore content.
	world.model.grant_supplies()
	world.model.grant_item_once("cabinet_key","barkeep_key")
	world.model.grant_item_once("crowbar","toolbox_crowbar")
	world.model.try_open_cabinet("key")
	world.model.collect_form()
	world.model.grant_item_once("closed_sign","noticeboard_sign")
	world.model.add_item("admin_staples",2)
	report.call(SaveModel.validate_save(world.model.to_save_dict()).is_empty(),"F08-E01 UI stress fixture has valid save state")
	for resolution in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
		if capture:
			DisplayServer.window_set_size(resolution)
			await frames(5)
		await tap(KEY_I)
		await activate(world.item_picker.tabs.get_child(1))
		report.call(world.item_picker.description.is_visible_in_tree() and world.item_picker.description.get_global_rect().end.x <= 1170 and world.item_picker.description.text.contains("HP 已满"),"F08-E01 real visible selected disabled detail " + str(resolution))
		await shot("F08-inventory-selected-disabled-%dx%d" % [resolution.x,resolution.y])
		await activate(world.item_picker.tabs.get_child(2))
		var original_name: String = world.model.registry.items.healing_tonic.name
		var original_description: String = world.model.registry.items.healing_tonic.description
		world.model.registry.items.healing_tonic.name = "名称换行测试：" + original_name.repeat(12)
		world.model.registry.items.healing_tonic.description = original_description.repeat(20)
		world.item_picker.rebuild()
		await frames(5)
		await shot("F08-inventory-long-%dx%d" % [resolution.x,resolution.y])
		await activate(world.item_picker.tabs.get_child(0))
		await activate(world.item_picker.list.get_child(world.item_picker.list.get_child_count()-1))
		await frames(5)
		report.call(world.item_picker.scroll.scroll_vertical > 0,"F08-I06 list follows last item focus " + str(resolution))
		await shot("F08-inventory-scroll-%dx%d" % [resolution.x,resolution.y])
		world.model.registry.items.healing_tonic.name = original_name
		world.model.registry.items.healing_tonic.description = original_description
		await choose("close")
		world.model.player.hp = 10
		await tap(KEY_I)
		await activate(world.item_picker.tabs.get_child(2))
		await choose_item("healing_tonic")
		report.call(world.model.get_item_count("healing_tonic") == 0 and world.item_picker.selected_id == "" and world.item_picker.close_button.has_focus(),"F08-I06 last category item consumed focus safe " + str(resolution))
		await shot("F08-inventory-empty-after-use-%dx%d" % [resolution.x,resolution.y])
		await choose("close")
		world.model.add_item("healing_tonic",1)
		world.model.rest()
	if capture:
		DisplayServer.window_set_size(Vector2i(1280,720))
		await frames(5)

func run(owner_tree: SceneTree, check: Callable) -> void:
	tree = owner_tree
	report = check
	capture = "--capture" in OS.get_cmdline_user_args()
	unit_cases()
	await ui_cases()



