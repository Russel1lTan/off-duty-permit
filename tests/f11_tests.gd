extends "res://tests/f10_tests.gd"
func fixture_combat(m: RefCounted) -> void:
	var methods: Dictionary = m.registry.objectives.street_firstaid_cache.methods
	methods["combat"] = {"id":"combat","text":"测试战斗解法","kind":"combat","check_id":"","conditions":[],"item_costs":[],"effects":[],"encounter_id":"office_deadline"}
	m.registry.encounters.office_deadline = {"id":"office_deadline","reward_source":"","victory_resolution":{"kind":"objective","objective_id":"street_firstaid_cache","method_id":"combat"}}
	report.call(m.registry.validate_objective_content().is_empty(),"F11 fixture valid single objective reward binding")

func unit_checks() -> void:
	var m := SaveModel.new()
	report.call(m.registry.error.is_empty(),"F11-C03 production check/objective references")
	for value in [2,3,4]:
		m.base_attributes.body = value
		m.refresh_stats()
		var before := m.to_save_dict()
		var p := m.preview_check("office_box_force")
		report.call(p.current == value and p.required == 3 and p.passed == (value >= 3) and p.reason.contains("还差1" if value == 2 else "满足"),"F11-C01/C02 inclusive boundary "+str(value))
		for i in 100:
			m.preview_check("office_box_force")
			m.preview_objective("office_supply_drawer","force")
		report.call(m.to_save_dict() == before and m.rewards.roll_calls == 0,"F11-C04 preview100 no state or RNG "+str(value))
	m.reset()
	report.call(not m.set_content_flag("clerk_hint_known","bypass").ok,"F11 objective-owned flag cannot bypass transaction")
	var before := m.to_save_dict()
	var result := m.try_resolve_check("office_box_force","fail")
	report.call(not result.ok and not result.changed and not result.consumes_turn and result.message.contains("掰弯") and m.to_save_dict() == before,"F11-C01 failure explains no cost or permanent lock")
	for mode in ["attribute","threshold","fraction","condition","item","flag","effect","dialogue","check_ref","source"]:
		var registry := SaveModel.new().registry
		match mode:
			"attribute": registry.checks.office_box_force.attribute = "missing"
			"threshold": registry.checks.office_box_force.threshold = -1
			"fraction": registry.checks.office_box_force.threshold = 2.5
			"condition": registry.objectives.office_supply_drawer.methods.force.conditions = [{"kind":"eval","id":"body"}]
			"item": registry.objectives.office_supply_drawer.methods.pry.conditions[0].id = "missing"
			"flag": registry.objectives.office_supply_drawer.methods.force.conditions = [{"kind":"known_flag","id":"missing"}]
			"effect": registry.objectives.office_supply_drawer.methods.force.effects = [{"op":"eval","id":"missing"}]
			"dialogue": registry.objectives.office_supply_drawer.methods.force.effects = [{"op":"goto_dialogue","id":"clerk:missing"}]
			"check_ref": registry.checks.office_box_force.method_id = "missing"
			"source": registry.objectives.street_firstaid_cache.resolution_id = registry.objectives.office_supply_drawer.resolution_id
		report.call(not registry.validate_objective_content().is_empty(),"F11-C03 content rejects "+mode)
	m.grant_equipment(m.KIT_SOURCE)
	m.try_equip("reading_glasses","trinket","wear")
	report.call(m.preview_check("street_observation").passed,"F11-C06 glasses alter same effective stat")
	m.try_unequip("trinket","remove")
	before = m.to_save_dict()
	report.call(not m.try_resolve_check("street_observation","stale").ok and before == m.to_save_dict(),"F11-C05 execute revalidates after equipment changes")
	m.reset()
	m.grant_progression_source(m.HANDBOOK_SOURCE)
	m.allocate_attribute("body","body")
	m.learn_or_upgrade_skill("careful_review","passive")
	report.call(m.preview_check("office_box_force").passed and m.preview_check("street_observation").passed,"F11-C07 allocation and passive use same attributes")
	for first in ["force","pry"]:
		m.reset()
		m.grant_item_once("crowbar","toolbox_crowbar")
		m.grant_progression_source(m.HANDBOOK_SOURCE)
		m.allocate_attribute("body","body")
		result = m.try_resolve_objective("office_supply_drawer",first,"first")
		before = m.to_save_dict()
		var second := "pry" if first == "force" else "force"
		report.call(result.ok and result.changed and not result.consumes_turn and m.get_item_count("cool_tea") == 1,"F11-O01/O02 first reward "+first)
		report.call(not m.try_resolve_objective("office_supply_drawer",second,"second").changed and m.to_save_dict() == before and m.has_item("crowbar") and m.objective_resolutions.office_supply_drawer.method == first,"F11-O01/O02 shared once first method immutable "+first)
	m.reset()
	m.grant_item_once("crowbar","toolbox_crowbar")
	var method: Dictionary = m.registry.objectives.office_supply_drawer.methods.pry
	method.item_costs = [{"item_id":"crowbar","quantity":1},{"item_id":"closed_sign","quantity":1}]
	before = m.to_save_dict()
	report.call(not m.try_resolve_objective("office_supply_drawer","pry","costs").ok and before == m.to_save_dict(),"F11-O03 all costs checked before any deduction")
	method.item_costs = []
	m.inventory.cool_tea = m.registry.MAX_COUNT
	before = m.to_save_dict()
	report.call(not m.try_resolve_objective("office_supply_drawer","pry","cap").ok and before == m.to_save_dict(),"F11-O04 reward overflow preserves unresolved and items")
	m.inventory.erase("cool_tea")
	var source: String = m.registry.objectives.office_supply_drawer.resolution_id
	var reward: Dictionary = m.registry.rewards[source].duplicate(true)
	m.registry.rewards[source].drops[0].item_id = "missing"
	before = m.to_save_dict()
	report.call(not m.try_resolve_objective("office_supply_drawer","pry","badreward").ok and before == m.to_save_dict(),"F11-O04 invalid reward no partial target")
	m.registry.rewards[source] = reward
	var reentry: Array = []
	var weak: WeakRef = weakref(m)
	var callback := func():
		var current = weak.get_ref()
		reentry.append(current.try_resolve_objective("clerk_bonus_hint","read","callback").code)
	m.changed.connect(callback)
	result = m.try_resolve_objective("office_supply_drawer","pry","outer")
	m.changed.disconnect(callback)
	report.call(result.ok and reentry == ["WRONG_PHASE"] and not m.objective_resolutions.has("clerk_bonus_hint"),"F11-O05 synchronous notification cannot reenter target")
	before = m.to_save_dict()
	report.call(not m.try_resolve_objective("street_firstaid_cache","search","outer").changed and before == m.to_save_dict(),"F11-O05 same command cannot resolve another target")
	report.call(not m.apply_reward_once(source,{"status":"granted","items":{"cool_tea":1},"xp":0}).ok,"F11 objective reward cannot bypass transaction")
	m.reset()
	fixture_combat(m)
	before = m.to_save_dict()
	report.call(not m.try_resolve_objective("street_firstaid_cache","combat","fake").ok and before == m.to_save_dict(),"F11-O07 UI cannot invent victory")
	var state := BattleState.new()
	state.configure(m,false)
	report.call(m.begin_battle(state) != null,"F11-O06 start matching real BattleState")
	report.call(not m.try_resolve_objective("street_firstaid_cache","combat","ongoing").ok,"F11-O07 ongoing battle cannot claim")
	# Actual action sequence; fixture increases player HP only to avoid unrelated balance.
	state.player.hp = state.player.max_hp
	for i in 10:
		state.act("attack")
		if not state.outcome.is_empty(): break
		state.enemy_act()
		if state.player.hp == 0: break
		state.player.hp = state.player.max_hp
		state.next_turn()
	report.call(state.outcome == "victory","F11-O06 resolved through actual damage actions")
	before = m.to_save_dict()
	report.call(not m.try_resolve_objective("street_firstaid_cache","combat","ui-finished").ok and before == m.to_save_dict(),"F11-O07 public UI rejects even finishing victory without authority")
	report.call(not m.apply_reward_once(m.ENCOUNTER_SOURCE,{"status":"granted","items":{},"xp":12},{"encounter":"office_deadline"}).ok,"F11 bound victory blocks direct default reward path")
	result = m.settle_battle()
	report.call(result.ok and m.get_item_count("healing_tonic") == 1 and m.xp_total == 0 and not m.reward_ledger.has(m.ENCOUNTER_SOURCE),"F11-O06 target reward suppresses default encounter reward")
	var repeated: Dictionary = m.settle_battle()
	report.call(repeated.code == "ALREADY_APPLIED" and repeated.receipt.items.healing_tonic == 1,"F11 repeated bound settlement returns committed receipt")
	m.end_battle()
	before = m.to_save_dict()
	report.call(not m.try_resolve_objective("street_firstaid_cache","search","peace-after").changed and before == m.to_save_dict(),"F11-O06 peace after combat cannot reward twice")
	report.call(m.load_from_dict(before),"F11 bound fixture save validates its registered catalog")
	m.registry.encounters.office_deadline.reward_source = m.ENCOUNTER_SOURCE
	report.call(not m.registry.validate_objective_content().is_empty(),"F11-C03 dual objective and encounter rewards rejected")
	m = SaveModel.new()
	var method_effect: Dictionary = m.registry.objectives.clerk_bonus_hint.methods.read
	method_effect.effects.append({"op":"goto_dialogue","id":"clerk:reminder"})
	result = m.try_resolve_objective("clerk_bonus_hint","read","effect")
	report.call(result.ok and m.content_flags.clerk_hint_known and result.events == [{"kind":"goto_dialogue","id":"clerk:reminder"}],"F11 explicit registered flag and dialogue operations")

func migration_checks() -> void:
	for file in DirAccess.get_files_at("res://tests/fixtures/f10"):
		if not file.ends_with(".json") or file == "PROVENANCE.json": continue
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/f10/"+file))
		var expected_skills: Dictionary = {}
		var expected_allocated: Dictionary = {}
		for id in raw.rpg.player.skills: expected_skills[id] = int(raw.rpg.player.skills[id])
		for id in raw.rpg.player.allocated_attributes: expected_allocated[id] = int(raw.rpg.player.allocated_attributes[id])
		var m := SaveModel.new()
		report.call(m.load_from_dict(raw),"F11-M02 real F10 migration "+file)
		report.call(m.objective_resolutions.is_empty() and m.player.hp == raw.rpg.player.hp and m.xp_total == raw.rpg.player.xp_total and m.skills == expected_skills and m.allocated_attributes == expected_allocated and m.equipment == raw.rpg.equipment,"F11-M02 existing growth HP equipment preserved "+file)
		var before := m.to_save_dict()
		for i in 3:
			report.call(m.load_from_dict(before) and before == m.to_save_dict(),"F11-M02 no migration drift "+file)
	var m := SaveModel.new()
	m.try_resolve_objective("street_firstaid_cache","search","search")
	m.try_resolve_objective("clerk_bonus_hint","read","read")
	var before := m.to_save_dict()
	for mode in ["unknown","method","receipt","xp","flag","missing","legacy","future"]:
		var bad: Dictionary = before.duplicate(true)
		match mode:
			"unknown": bad.rpg.objective_resolutions["unknown"] = {"method":"search"}
			"method": bad.rpg.objective_resolutions.street_firstaid_cache.method = "force"
			"receipt": bad.rpg.reward_ledger.erase("objective:street_firstaid_cache:v1")
			"xp": bad.rpg.reward_ledger["objective:clerk_bonus_hint:v1"].xp = 4.5
			"flag": bad.rpg.content_flags.erase("clerk_hint_known")
			"missing": bad.rpg.erase("objective_resolutions")
			"legacy": bad.version = 4; bad.rpg_schema_version = 3
			"future": bad.version = 6; bad.rpg_schema_version = 5
		report.call(not m.load_from_dict(bad) and before == m.to_save_dict(),"F11-M02 atomic invalid snapshot "+mode)

func run_unit(callback: Callable) -> void:
	report = callback
	unit_checks()
	migration_checks()

func check_route() -> void:
	await walk_to(350)
	await tap(KEY_E)
	await choose("work_kit")
	await choose("close")
	await walk_to(615)
	await tap(KEY_E)
	await choose("take_crowbar")
	await choose("close")
	await travel(1130,"go_street","street","from_tavern")
	await walk_to(550)
	await tap(KEY_E)
	report.call(world.modal.heading.text.contains("背面") and world.modal.body.text.contains("还差1"),"F11-C06 visible unmet observation before glasses")
	var before: Dictionary = world.model.to_save_dict()
	var position: Vector2 = world.player.position
	await key(KEY_D,true)
	await frames(6)
	await key(KEY_D,false)
	await tap(KEY_C)
	await tap(KEY_K)
	await tap(KEY_I)
	await tap(KEY_E)
	report.call(world.player.position == position and not world.character_active() and not world.skills_active() and not world.inventory_active() and world.model.to_save_dict() == before,"F11 modal blocks movement equipment growth and exploration")
	await choose("objective:observe")
	report.call(world.modal.body.text.contains("另一张告示") and before == world.model.to_save_dict(),"F11-C01 real visible failure no state mutation")
	await shot("F11-observation-failed")
	await choose("close")
	await tap(KEY_C)
	await equip_ui("reading_glasses")
	await tap(KEY_ESCAPE)
	await tap(KEY_E)
	report.call(world.modal.options_box.get_child(0).text.contains("当前3，满足"),"F11-C06 reopen uses newly equipped value")
	await shot("F11-observation-satisfied")
	await choose("objective:observe",true)
	report.call(world.model.get_item_count("healing_tonic") == 1 and world.model.objective_resolutions.street_firstaid_cache.method == "observe","F11 real mouse attribute success")
	await choose("close")
	await tap(KEY_E)
	report.call(world.modal.options_box.get_child(0).disabled and world.modal.options_box.get_child(1).disabled and world.modal.body.text.contains("已取走"),"F11 completed target has visible disabled methods")
	await shot("F11-observation-completed")
	await choose("close")
	await travel(750,"go_office","office","from_street")
	await walk_to(320)
	await tap(KEY_E)
	await choose("objective:force")
	report.call(world.modal.body.text.contains("掰弯"),"F11 real drawer body failure explanation")
	await choose("objective_back")
	await choose("objective:pry")
	report.call(world.model.get_item_count("cool_tea") == 1 and world.model.has_item("crowbar"),"F11 real drawer crowbar alternative no tool consumed")
	await choose("close")
	await walk_to(825)
	await tap(KEY_E)
	await choose("open_bonus_hint")
	await choose("objective:persuade")
	report.call(world.modal.body.text.contains("编号"),"F11 real clerk will failure explains board alternative")
	await choose("close")
	await walk_to(455)
	await tap(KEY_E)
	await choose("read_bonus_hint")
	report.call(world.modal.body.text.contains("备用"),"F11 real board displays meaningful shared hint")
	await choose("objective:read")
	report.call(world.model.xp_total == 4 and world.model.content_flags.clerk_hint_known and world.model.objective_resolutions.clerk_bonus_hint.method == "read","F11-W02 board alternative gives shared hint XP4")
	await choose("close")
	await walk_to(825)
	await tap(KEY_E)
	await choose("open_bonus_hint")
	report.call(world.modal.options_box.get_child(0).disabled and world.model.xp_total == 4,"F11-W02 persuasion after board no repeated XP")
	await choose("close")

func ui_checks() -> void:
	await start()
	await check_route()
	var snapshot: Dictionary = world.model.to_save_dict()
	var directory := "res://artifacts/F11/check-save-%d" % Time.get_ticks_usec()
	var service := SaveService.new(directory)
	report.call(service.save_snapshot(snapshot).ok,"F11-M01 integrated stable save")
	await travel(145,"go_street","street","from_office")
	await walk_to(550)
	await tap(KEY_E)
	report.call(world.modal.options_box.get_child(0).disabled and world.model.get_item_count("healing_tonic") == 1,"F11 scene reentry preserves resolved cache")
	await choose("close")
	await stop()
	await boot_title(directory)
	await choose("menu_continue")
	await frames(8)
	report.call(world.model.to_save_dict() == snapshot,"F11-M01 continue restores objectives and all shared state")
	await stop()
	await start()
	await travel(1130,"go_street","street","from_tavern")
	await walk_to(550)
	await tap(KEY_E)
	await choose("objective:search")
	report.call(world.model.get_item_count("healing_tonic") == 1 and world.model.get_effective_stats().effective.wits == 2,"F11-W01 no attribute growth needed for search alternative")
	await choose("close")
	await stop()
	if capture and DisplayServer.get_name() != "headless":
		await start()
		# Explicit UI fixture for threshold and long-text states in all three resolutions.
		for resolution in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			DisplayServer.window_set_size(resolution)
			await frames(6)
			for mode in ["unmet","met","resolved","long"]:
				world.model.reset()
				if mode in ["met","resolved"]:
					world.model.grant_progression_source(world.model.HANDBOOK_SOURCE)
					world.model.allocate_attribute("body","visual-body")
				if mode == "resolved": world.model.try_resolve_check("office_box_force","visual-resolve")
				world.objectives.open("office_supply_drawer")
				if mode == "long":
					world.modal.body.text = "每次确认都重新核对当前属性，失败不花任何物品。".repeat(50)
					world.modal.body.scroll_to_line(5)
				await frames(4)
				report.call(world.modal.visible and world.modal.body.is_visible_in_tree() and world.modal.options_box.get_child(2).get_global_rect().end.y <= 720,"F11-U01 visible modal actions "+mode+str(resolution))
				await shot("F11-check-"+mode+"-%dx%d" % [resolution.x,resolution.y])
				await tap(KEY_ESCAPE)
		DisplayServer.window_set_size(Vector2i(1280,720))
		await stop()

func run(owner_tree: SceneTree, check: Callable) -> void:
	tree = owner_tree
	report = check
	capture = "--capture" in OS.get_cmdline_user_args()
	unit_checks()
	migration_checks()
	await ui_checks()
