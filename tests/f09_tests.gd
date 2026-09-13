extends "res://tests/battle_tests.gd"
const Stats = preload("res://src/rpg/stat_calculator.gd")
func unit_cases() -> void:
	var m := SaveModel.new()
	var stats: Dictionary = m.get_effective_stats()
	report.call(stats.derived == {"max_hp":24,"attack_power":6,"skill_power":8,"defense":0} and stats.effective == {"body":2,"wits":2,"will":2},"F09-S01 default stats")
	var before := m.to_save_dict()
	report.call(m.try_equip("rubber_stamp","weapon","absent").code == "NOT_OWNED" and before == m.to_save_dict(),"F09-E01 not owned atomic")
	report.call(m.grant_equipment(m.KIT_SOURCE).ok and not m.grant_equipment(m.KIT_SOURCE).ok,"F09 kit source once")
	report.call(m.grant_equipment(m.COAT_SOURCE).ok and not m.grant_equipment(m.COAT_SOURCE).ok,"F09 coat source once")
	before = m.to_save_dict()
	report.call(m.try_equip("rubber_stamp","outfit","wrong").code == "SLOT_MISMATCH" and before == m.to_save_dict(),"F09-E02 wrong slot atomic")
	for pair in [["rubber_stamp","weapon"],["work_apron","outfit"],["reading_glasses","trinket"]]:
		report.call(m.try_equip(pair[0],pair[1],pair[0]).ok,"F09 equip " + pair[0])
	for i in 10:
		stats = m.get_effective_stats()
		report.call(stats.derived.attack_power == 8 and stats.derived.defense == 1 and stats.effective.wits == 3,"F09-S02 repeated stats do not accumulate")
		report.call(not m.try_equip("rubber_stamp","weapon","repeat"+str(i)).changed and m.get_item_count("rubber_stamp") == 1,"F09-E04 repeated same gear")
	report.call(m.try_unequip("weapon","remove").ok and m.get_item_count("rubber_stamp") == 1 and m.player.attack_power == 6,"F09-E04 unequip count unchanged")
	report.call(not m.try_equip("rubber_stamp","weapon","remove").ok and m.player.attack_power == 6,"F09 duplicate command ID")
	m.player.hp = 18
	before = m.to_save_dict()
	var preview := m.preview_equip("padded_coat","outfit")
	report.call(preview.diff.max_hp == 4 and preview.diff.defense == -1 and m.to_save_dict() == before,"F09-U01 read only comparison")
	m.try_equip("padded_coat","outfit","coat")
	report.call(m.player.hp == 18 and m.player.max_hp == 28 and m.player.defense == 0 and m.get_item_count("work_apron") == 1 and m.get_item_count("padded_coat") == 1,"F09-S05/E03 replacement no heal or duplication")
	m.try_unequip("outfit","off")
	report.call(m.player.hp == 18 and m.player.max_hp == 24,"F09-S05 remove no heal")
	m.try_equip("padded_coat","outfit","on2")
	m.player.hp = 28
	m.try_unequip("outfit","off2")
	m.try_equip("padded_coat","outfit","on3")
	report.call(m.player.hp == 24 and m.player.max_hp == 28,"F09-S06 cannot heal by swapping")
	for id in m.SAVE_SOURCES.values():
		before = m.to_save_dict()
		report.call(not m.try_equip(id,"weapon","quest"+id).ok and before == m.to_save_dict(),"F09-E05 quest item rejected " + id)
	for locked in [true,false]:
		m.equipment_locked = locked
		before = m.to_save_dict()
		var result := m.try_equip("work_apron","outfit","lock"+str(locked))
		report.call((not result.ok and before == m.to_save_dict()) if locked else result.ok,"F09 business stable phase " + str(locked))
	m.try_equip("rubber_stamp","weapon","combatweapon")
	var battle := BattleState.new()
	battle.player = m.player
	m.begin_battle(battle)
	before = m.to_save_dict()
	report.call(m.try_equip("padded_coat","outfit","inbattle").code == "WRONG_PHASE" and before == m.to_save_dict(),"F09-E06 business battle lock")
	battle.act("attack")
	var hp: int = m.player.hp
	report.call(battle.enemy_act().amount == 6 and m.player.hp == hp-6,"F09-S03 enemy damage uses defense")
	report.call(Stats.resolve_damage(1,99) == 1 and Stats.resolve_damage(-5,-10) == 1,"F09-S04 damage floor")
	m.end_battle()
	for path in DirAccess.get_files_at("res://tests/fixtures/f08"):
		if not path.ends_with(".json") or path == "PROVENANCE.json":
			continue
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/f08/"+path))
		var loaded := SaveModel.new()
		report.call(loaded.load_from_dict(raw),"F09-M01 actual F08 fixture " + path)
		for id in raw.inventory:
			raw.inventory[id] = int(raw.inventory[id])
		if raw.gate_resolved:
			raw.rpg.reward_ledger[loaded.GATE_SOURCE] = {"status":"legacy_settled","items":{},"xp":0}
		for receipt in raw.rpg.reward_ledger.values():
			receipt.xp = int(receipt.xp)
			for id in receipt.items:
				receipt.items[id] = int(receipt.items[id])
		report.call(loaded.inventory == raw.inventory and loaded.player.hp == raw.rpg.player.hp and loaded.xp_total == raw.rpg.player.xp_total and loaded.reward_ledger == raw.rpg.reward_ledger and loaded.run_seed == raw.rpg.run_seed and loaded.equipment == {"weapon":"","outfit":"","trinket":""},"F09-M01 preserved quantities HP XP ledger seed empty slots " + path)
	before = m.to_save_dict()
	for mode in ["absent","wrong","unknown","fraction","future","slot"]:
		var bad: Dictionary = before.duplicate(true)
		match mode:
			"absent": bad.inventory.erase("rubber_stamp")
			"wrong": bad.rpg.equipment.weapon = "work_apron"
			"unknown": bad.rpg.equipment.weapon = "fake"
			"fraction": bad.rpg.player.base_attributes.body = 2.5
			"future": bad.version = 5
			"slot": bad.rpg.equipment["hat"] = ""
		report.call(not m.load_from_dict(bad) and m.to_save_dict() == before,"F09-M03 atomic invalid " + mode)
	m.try_equip("padded_coat","outfit","restcoat")
	m.player.hp = 10
	report.call(m.rest().message.contains("28") and m.player.hp == 28,"F09 rest uses equipped maximum in result text")
	var inputs := [{"body":99,"wits":0,"will":1},{"body":2},[{"source_id":"test","stat_id":"will","add":2}],[],[]]
	var original: Array = inputs.duplicate(true)
	var calculated := Stats.calculate(inputs[0],inputs[1],inputs[2],inputs[3],inputs[4])
	report.call(inputs == original and calculated.effective.body == 99 and calculated.derived.skill_power == 9,"F09 pure inputs unchanged and attribute cap")
	m.reset()
	report.call(m.player.max_hp == 24 and m.player.hp == 24 and m.equipment.weapon == "" and m.inventory.is_empty(),"F09 reset clears equipment before HP reset")

func equip_ui(id: String, mouse: bool = false) -> void:
	var panel: PanelContainer = world.character_panel
	for button in panel.list.get_children():
		if button.get_meta("item_id") == id:
			panel.scroll.ensure_control_visible(button)
			await frames()
			await activate(button,mouse)
			await activate(panel.confirm_button,mouse)
			return
	report.call(false,"F09 equipment row exists " + id)

func ui_cases() -> void:
	await start()
	await tap(KEY_C)
	report.call(world.character_active() and world.player.input_locked and world.character_panel.stats_text.text.contains("无装备加成"),"F09 empty character page actual C")
	await shot("F09-character-empty")
	await tap(KEY_ESCAPE)
	await walk_to(350)
	await tap(KEY_E)
	var before: Dictionary = world.model.to_save_dict()
	report.call(not world.model.try_equip("rubber_stamp","weapon","dialogue").ok and before == world.model.to_save_dict(),"F09 dialogue prohibits equipment command")
	await choose("work_kit")
	await choose("close")
	await tap(KEY_I)
	await activate(world.item_picker.tabs.get_child(5))
	report.call(world.item_picker.list.get_child_count() == 3,"F09 I equipment category actual source")
	await choose_item("rubber_stamp")
	report.call(world.character_active() and not world.inventory_active(),"F09 I compare opens same character panel")
	await equip_ui("rubber_stamp")
	await equip_ui("work_apron",true)
	await equip_ui("reading_glasses")
	report.call(world.model.player.attack_power == 8 and world.model.player.defense == 1,"F09 UI equipment affects actual fighter")
	await tap(KEY_ESCAPE)
	report.call(world.inventory_active() and not world.character_active(),"F09 Escape returns only to bag")
	await tap(KEY_ESCAPE)
	for i in 10:
		await tap(KEY_C)
		var pos: Vector2 = world.player.position
		await tap(KEY_E)
		await tap(KEY_D)
		report.call(world.player.position == pos and not world.modal.visible and not world.router.request_transition("street","from_tavern") and not world.menu.save_current().ok,"F09-E07 input and transitions blocked")
		await tap(KEY_ESCAPE)
	report.call(not world.player.input_locked and world.model.player.attack_power == 8,"F09-E07 no accumulating stats/signals")
	await enter_encounter()
	await tap(KEY_C)
	before = world.model.to_save_dict()
	var turn: int = world.battle.state.turn
	report.call(world.character_panel.readonly and world.character_panel.heading.text.contains("仅查看") and not world.battle.request_action("attack"),"F09 battle character view read only")
	await shot("F09-character-battle-readonly")
	await equip_ui("work_apron")
	await tap(KEY_ENTER)
	report.call(world.model.to_save_dict() == before and world.battle.state.turn == turn,"F09 read only input no battle turn")
	await tap(KEY_ESCAPE)
	world.battle_panel.show_details("attack")
	report.call(world.battle_panel.detail_rows[1].text.contains("伤害 8"),"F09-S03 visible damage preview equals actual")
	for action in ["attack","skill","item","attack","attack"]:
		await choose(action)
		if action == "item":
			await choose_item("healing_tonic")
		await settle()
	report.call(world.battle.state.outcome == "victory" and world.model.player.hp == 12,"F09 equipped actual battle victory HP12")
	await choose("return")
	await walk_to(610)
	await tap(KEY_E)
	await choose("padded_coat")
	await choose("close")
	await tap(KEY_C)
	world.character_panel.select_item("padded_coat","outfit")
	report.call(world.character_panel.compare_text.text.contains("(+4)") and world.model.player.max_hp == 24,"F09-U01 actual before confirm comparison")
	if capture:
		for res in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			DisplayServer.window_set_size(res)
			await frames(5)
			var panel: PanelContainer = world.character_panel
			report.call(panel.get_rect().end.x <= 1280 and panel.get_rect().end.y <= 720 and panel.stats_text.is_visible_in_tree() and panel.compare_text.is_visible_in_tree(),"F09-U02 visible stats and comparison layout")
			await shot("F09-character-%dx%d" % [res.x,res.y])
		DisplayServer.window_set_size(Vector2i(1280,720))
	await equip_ui("padded_coat",true)
	report.call(world.model.player.hp == 12 and world.model.player.max_hp == 28 and world.model.player.defense == 0,"F09 UI coat preserves injury")
	await shot("F09-character-confirmed")
	await tap(KEY_ESCAPE)
	world.menu.service = SaveService.new("res://artifacts/F09/equipped-save-"+str(Time.get_ticks_usec()))
	report.call(world.menu.save_current().ok,"F09-M02 equipped stable save")
	var saved: Dictionary = world.menu.service.load_save().data
	report.call(world.router.request_restore(saved),"F09-M02 restore accepted")
	await frames()
	report.call(world.model.equipment.outfit == "padded_coat" and world.model.player.hp == 12 and world.model.player.max_hp == 28 and world.model.player.attack_power == 8,"F09-M02 restore recalculates stats without healing")
	if capture:
		var original: Dictionary = world.model.registry.items.duplicate(true)
		for id in ["rubber_stamp","work_apron","reading_glasses","padded_coat"]:
			world.model.registry.items[id].name += " / 工作单位发放的旧物品".repeat(3)
			world.model.registry.items[id].description += "穿戴前可以比较数值。".repeat(30)
		await tap(KEY_C)
		var panel: PanelContainer = world.character_panel
		for button in panel.list.get_children():
			if button.get_meta("item_id") == "reading_glasses":
				button.grab_focus()
				panel.scroll.ensure_control_visible(button)
		await frames(5)
		report.call(panel.scroll.scroll_vertical > 0 and panel.compare_text.get_line_count() > 10,"F09 long text and equipment list scroll")
		await shot("F09-character-long-scroll")
		await tap(KEY_ESCAPE)
		world.model.registry.items = original
	await stop()

func run(owner_tree: SceneTree, check: Callable) -> void:
	tree = owner_tree
	report = check
	capture = "--capture" in OS.get_cmdline_user_args()
	unit_cases()
	await ui_cases()

