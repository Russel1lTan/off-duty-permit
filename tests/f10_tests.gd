extends "res://tests/f09_tests.gd"
const Growth = preload("res://src/rpg/progression_service.gd")
func award_fixture(m: RefCounted, xp: int) -> void:
	# Explicit synthetic reward fixture for thresholds unreachable in F10's finite content.
	var state := BattleState.new()
	state.configure(m,false)
	m.begin_battle(state)
	state.enemy.hp = 0
	state.phase = "finished"
	state.outcome = "victory"
	var result: Dictionary = m.apply_reward_once(m.ENCOUNTER_SOURCE,{"status":"granted","items":{},"xp":xp},{"encounter":"office_deadline"})
	report.call(result.ok,"F10 synthetic threshold reward fixture "+str(xp))
	m.end_battle()

func unit_growth() -> void:
	var m := SaveModel.new()
	for pair in [[0,1],[11,1],[12,2],[31,2],[32,3],[61,3],[62,4],[101,4],[102,5],[1000,5]]:
		report.call(Growth.level_for_xp(pair[0]) == pair[1],"F10-P01 threshold "+str(pair[0]))
	report.call(m.skills == {"reasoned_appeal":1} and m.get_progression_view().skill_points == 0,"F10-K01 default free rank")
	report.call(m.learn_or_upgrade_skill("heavy_stamp","early").code == "REQUIREMENT_NOT_MET","F10-K02 level requirement")
	report.call(m.allocate_attribute("body","none").code == "INSUFFICIENT_POINTS","F10-P04 no attribute points")
	award_fixture(m,62)
	report.call(m.get_progression_view().level == 4 and m.get_progression_view().attribute_points == 3 and m.get_progression_view().skill_points == 3 and m.progression_notice.contains("获得 3"),"F10-P02 multi level points once")
	var reentrant_results: Array = []
	var weak: WeakRef = weakref(m)
	var callback := func():
		var current = weak.get_ref()
		reentrant_results.append(current.allocate_attribute("body","reentrant").code)
	m.changed.connect(callback)
	m.allocate_attribute("will","outer")
	m.changed.disconnect(callback)
	report.call(reentrant_results == ["WRONG_PHASE"] and m.allocated_attributes.body == 0,"F10 transaction notification rejects reentrant spend")
	# Restore the three unspent points fixture for the repeated migration check below.
	m.allocated_attributes.will = 0
	m.refresh_stats()
	var before := m.to_save_dict()
	report.call(not m.apply_reward_once(m.ENCOUNTER_SOURCE,{"status":"granted","items":{},"xp":62}).changed and before == m.to_save_dict(),"F10-P02 repeated source no points")
	for i in 10:
		report.call(m.load_from_dict(before) and m.get_progression_view().attribute_points == 3,"F10-P02 repeated load no level awards")
	m.reset()
	award_fixture(m,32)
	m.player.hp = 18
	report.call(m.allocate_attribute("body","body1").ok and m.player.hp == 18 and m.player.max_hp == 28 and m.get_progression_view().attribute_points == 1,"F10-P03 attribute no heal")
	before = m.to_save_dict()
	report.call(not m.allocate_attribute("body","body1").ok and before == m.to_save_dict(),"F10-P03 same command once")
	report.call(m.learn_or_upgrade_skill("heavy_stamp","heavy1").ok and m.learn_or_upgrade_skill("heavy_stamp","heavy2").ok and m.skills.heavy_stamp == 2 and m.get_progression_view().skill_points == 0,"F10-K03 learn then upgrade")
	before = m.to_save_dict()
	report.call(not m.learn_or_upgrade_skill("heavy_stamp","heavy2").ok and before == m.to_save_dict(),"F10-K03 duplicate no purchase")
	report.call(m.preview_skill_purchase("careful_review").code == "INSUFFICIENT_POINTS","F10 skill points not XP currency")
	m.reset()
	award_fixture(m,102)
	report.call(m.get_progression_view().at_cap and m.get_progression_view().progress == 1.0 and m.get_progression_view().remaining_xp == 0,"F10-P05 cap no division")
	m.grant_progression_source(m.HANDBOOK_SOURCE)
	report.call(m.xp_total == 114 and m.get_progression_view().level == 5,"F10-P05 extra XP retained")
	for i in 3:
		m.learn_or_upgrade_skill("heavy_stamp","rank"+str(i))
	report.call(m.preview_skill_purchase("heavy_stamp").code == "NO_EFFECT","F10-K04 maximum rank")
	m.reset()
	award_fixture(m,32)
	m.learn_or_upgrade_skill("careful_review","passive1")
	m.learn_or_upgrade_skill("careful_review","passive2")
	before = m.to_save_dict()
	for i in 10:
		report.call(m.load_from_dict(before) and m.get_effective_stats().effective.wits == 4 and m.player.defense == 1 and m.base_attributes.wits == 2,"F10-K05 passive no accumulation")
	m.reset()
	award_fixture(m,32)
	m.grant_equipment(m.KIT_SOURCE)
	m.try_equip("rubber_stamp","weapon","weapon")
	m.learn_or_upgrade_skill("heavy_stamp","first")
	var state := BattleState.new()
	state.configure(m,true)
	state.enemy.defense = 1
	m.begin_battle(state)
	report.call(state.use_skill("heavy_stamp").amount == 11 and state.used_skills.has("heavy_stamp"),"F10-K06 rank1 raw12 minus defense1")
	state.enemy_act()
	state.next_turn()
	report.call(not state.can_use_skill("heavy_stamp") and state.can_use_skill("reasoned_appeal") and state.use_skill("careful_review").is_empty(),"F10-K07/K08 independent uses passive excluded")
	before = m.to_save_dict()
	report.call(m.learn_or_upgrade_skill("heavy_stamp","inbattle").code == "WRONG_PHASE" and before == m.to_save_dict(),"F10-K08 business battle purchase lock")
	m.end_battle()
	m.learn_or_upgrade_skill("heavy_stamp","second")
	state = BattleState.new()
	state.configure(m,true)
	state.enemy.defense = 1
	m.begin_battle(state)
	report.call(state.use_skill("heavy_stamp").amount == 13,"F10-K06 rank2 raw14 minus defense1")
	m.end_battle()
	m.reset()
	award_fixture(m,32)
	m.registry.skills.heavy_stamp.unlock_flag = "appendix_read"
	before = m.to_save_dict()
	report.call(m.learn_or_upgrade_skill("heavy_stamp","flagmissing").code == "REQUIREMENT_NOT_MET" and m.to_save_dict() == before,"F10-K09 registered flag missing atomic")
	report.call(not m.set_content_flag("unregistered","bad").ok and m.set_content_flag("appendix_read","found").ok and not m.set_content_flag("appendix_read","found").changed,"F10-K09 flag restricted and once")
	report.call(m.learn_or_upgrade_skill("heavy_stamp","flagpresent").ok,"F10-K09 learned after discovery")
	m.registry.skills.heavy_stamp.unlock_flag = ""
	for path in DirAccess.get_files_at("res://tests/fixtures/f09"):
		if not path.ends_with(".json") or path == "PROVENANCE.json":
			continue
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/f09/"+path))
		var loaded := SaveModel.new()
		report.call(loaded.load_from_dict(raw),"F10-M01 real F09 migration "+path)
		report.call(loaded.player.hp == raw.rpg.player.hp and loaded.xp_total == raw.rpg.player.xp_total and loaded.equipment == raw.rpg.equipment and loaded.skills == {"reasoned_appeal":1} and loaded.get_progression_view().skill_points == Growth.level_for_xp(loaded.xp_total)-1,"F10-M01 preserve HP XP equipment and one budget "+path)
		if raw.gate_resolved:
			report.call(loaded.reward_ledger[loaded.GATE_SOURCE].status == "legacy_settled","F10 old gate no retroactive XP")
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/f09/victory.json"))
	legacy.rpg.player.xp_total = 32
	legacy.rpg.reward_ledger[m.ENCOUNTER_SOURCE].xp = 32
	for i in 10:
		report.call(m.load_from_dict(legacy) and m.get_progression_view().level == 3 and m.get_progression_view().skill_points == 2,"F10-M01 synthetic F09 XP32 budget once")
		legacy = m.to_save_dict()
	before = m.to_save_dict()
	for mode in ["overspend","rank","unknown","flag","future","fraction"]:
		var bad: Dictionary = before.duplicate(true)
		match mode:
			"overspend": bad.rpg.player.allocated_attributes.body = 4
			"rank": bad.rpg.player.skills.reasoned_appeal = 4
			"unknown": bad.rpg.player.skills["unknown"] = 1
			"flag": bad.rpg.content_flags["unknown"] = true
			"future": bad.version = 7
			"fraction": bad.rpg.player.skills.reasoned_appeal = 1.5
		report.call(not m.load_from_dict(bad) and m.to_save_dict() == before,"F10-M03 atomic "+mode)
	var defs: Dictionary = m.registry.skills.duplicate(true)
	defs.heavy_stamp.rank_offsets = [1]
	report.call(not m.registry.validate_progression(defs,m.registry.progression).is_empty(),"F10 early rank array content validation")

func purchase_ui(id: String) -> void:
	for button in world.skills_panel.list.get_children():
		if button.get_meta("skill_id","") == id:
			world.skills_panel.scroll.ensure_control_visible(button)
			await frames()
			await activate(button)
			await activate(world.skills_panel.action_button)
			report.call(world.skills_panel.pending and world.skills_panel.description.text.contains("不能撤销"),"F10 real purchase confirmation")
			await activate(world.skills_panel.action_button)
			return
	report.call(false,"F10 skill row "+id)

func use_skill_ui(id: String) -> void:
	await activate(world.battle_panel.options_box.get_node("skill"))
	for button in world.skills_panel.list.get_children():
		if button.get_meta("skill_id","") == id:
			await activate(button)
			await shot("F10-battle-skill-picker-"+id)
			await activate(world.skills_panel.action_button)
			return
	report.call(false,"F10 active learned skill "+id)

func growth_route() -> void:
	await walk_to(350)
	await tap(KEY_E)
	await choose("organize_supplies")
	await choose("finish_organize")
	await choose("close")
	await tap(KEY_E)
	await choose("work_kit")
	await choose("close")
	await tap(KEY_E)
	await choose("supplies")
	await choose("close")
	await tap(KEY_C)
	for id in ["rubber_stamp","work_apron","reading_glasses"]:
		await equip_ui(id)
	await tap(KEY_ESCAPE)
	await travel(1130,"go_street","street","from_tavern")
	await travel(750,"go_office","office","from_street")
	await walk_to(455)
	await tap(KEY_E)
	await choose("read_handbook")
	report.call(world.modal.body.text.contains("无需战斗") if "body" in world.modal else world.modal.visible,"F10 actual handbook visible before XP")
	await choose("finish_handbook")
	report.call(world.modal.visible and world.model.progression_notice.contains("升级"),"F10 visible level notice")
	await choose("close")
	report.call(world.model.xp_total == 20 and world.model.get_progression_view().level == 2,"F10 noncombat first level")
	await tap(KEY_C)
	await activate(world.character_panel.attribute_buttons.get_child(0))
	report.call(world.character_panel.compare_text.text.contains("不能撤销"),"F10 attribute explicit confirmation")
	await activate(world.character_panel.confirm_button)
	await tap(KEY_ESCAPE)
	await tap(KEY_K)
	await purchase_ui("heavy_stamp")
	await tap(KEY_ESCAPE)
	await travel(145,"go_street","street","from_office")
	await walk_to(425)
	await tap(KEY_E)
	await choose("take_sign")
	await choose("close")
	await walk_to(980)
	await tap(KEY_E)
	await choose("hang_sign")
	await choose("close")
	report.call(world.model.xp_total == 32 and world.model.get_progression_view().level == 3 and world.model.battle_results.is_empty(),"F10-X01 noncombat level3")
	await tap(KEY_K)
	await purchase_ui("heavy_stamp")
	await tap(KEY_ESCAPE)

func ui_growth() -> void:
	await start()
	await tap(KEY_K)
	report.call(world.skills_active() and world.skills_panel.action_button.disabled,"F10 initial no skill points visible")
	await shot("F10-skills-initial")
	await tap(KEY_ESCAPE)
	await growth_route()
	report.call(world.model.allocated_attributes.body == 1 and world.model.skills.heavy_stamp == 2 and world.model.player.hp == 24 and world.model.player.max_hp == 28,"F10 actual growth no heal rank2")
	var before: Dictionary = world.model.to_save_dict()
	report.call(not world.model.grant_progression_source(world.model.HANDBOOK_SOURCE).changed and not world.model.grant_progression_source(world.model.ORGANIZE_SOURCE).changed and not world.model.resolve_gate("closed_sign") and before == world.model.to_save_dict(),"F10-X02 repeat content no XP")
	await tap(KEY_K)
	for i in 20:
		world.skills_panel.confirm()
	report.call(world.model.to_save_dict() == before,"F10 repeated invalid confirmation no spend")
	if capture:
		for res in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			DisplayServer.window_set_size(res)
			await frames(5)
			report.call(world.skills_panel.description.is_visible_in_tree() and world.skills_panel.heading.text.contains("等级 3"),"F10-U01 visible progression header")
			await shot("F10-skills-%dx%d" % [res.x,res.y])
		DisplayServer.window_set_size(Vector2i(1280,720))
	await tap(KEY_ESCAPE)
	await travel(750,"go_office","office","from_street")
	await walk_to(1145)
	await tap(KEY_E)
	await choose("start_battle")
	await use_skill_ui("heavy_stamp")
	report.call(world.battle.state.enemy.hp == 15,"F10 rank2 equipped body3 actual damage15")
	await shot("F10-heavy-stamp-feedback")
	await settle()
	await activate(world.battle_panel.options_box.get_node("skill"))
	report.call(world.skills_panel.list.get_child_count() == 2,"F10 only learned active skills in battle")
	world.skills_panel.select_skill("heavy_stamp")
	report.call(world.skills_panel.action_button.disabled,"F10-K07 spent skill stays spent")
	await tap(KEY_ESCAPE)
	await use_skill_ui("reasoned_appeal")
	await settle()
	await choose("attack")
	await settle()
	report.call(world.battle.state.outcome == "victory" and world.model.xp_total == 44,"F10 original battle pays once after growth")
	await choose("return")
	var ledger: Dictionary = world.model.reward_ledger.duplicate(true)
	await tap(KEY_E)
	await choose("practice_battle")
	report.call(world.battle.active and world.battle.state.practice,"F10-X03 real optional practice entry")
	await choose("item")
	await choose_item("cool_tea")
	await settle()
	await use_skill_ui("heavy_stamp")
	await settle()
	await choose("item")
	await choose_item("healing_tonic")
	await settle()
	await use_skill_ui("reasoned_appeal")
	await settle()
	await choose("attack")
	await settle()
	await choose("return")
	report.call(world.model.xp_total == 44 and world.model.reward_ledger == ledger and world.model.get_item_count("healing_tonic") == 0,"F10-X03 practice victory no reward actual item consumed")
	await tap(KEY_E)
	await choose("practice_battle")
	for i in 4:
		if not world.battle.state.outcome.is_empty():
			break
		await choose("attack")
		await settle()
	await choose("return")
	report.call(world.model.player.hp == 1 and world.model.xp_total == 44 and world.model.reward_ledger == ledger,"F10-X03 practice defeat HP1 no reward")
	world.menu.service = SaveService.new("res://artifacts/F10/growth-save-"+str(Time.get_ticks_usec()))
	report.call(world.menu.save_current().ok,"F10-M02 grown model stable save")
	var saved: Dictionary = world.menu.service.load_save().data
	report.call(world.router.request_restore(saved),"F10-M02 restore growth")
	await frames()
	report.call(world.model.skills.heavy_stamp == 2 and world.model.allocated_attributes.body == 1 and world.model.player.hp == 1,"F10-M02 rank spent points HP preserve")
	if capture:
		var original: Dictionary = world.model.to_save_dict()
		var definitions: Dictionary = world.model.registry.skills.duplicate(true)
		world.model.reset()
		award_fixture(world.model,102)
		for i in 3:
			world.model.learn_or_upgrade_skill("heavy_stamp","max"+str(i))
		for res in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			DisplayServer.window_set_size(res)
			await tap(KEY_K)
			world.skills_panel.select_skill("heavy_stamp")
			await frames(5)
			report.call(world.skills_panel.action_button.disabled and world.skills_panel.description.text.contains("最高"),"F10-U01 max rank disabled visible")
			await shot("F10-skills-max-%dx%d" % [res.x,res.y])
			await tap(KEY_ESCAPE)
			world.model.registry.skills.heavy_stamp.description = "盖章前请核对材料，确认后才消耗一次行动。".repeat(40)
			await tap(KEY_K)
			world.skills_panel.select_skill("heavy_stamp")
			await frames(5)
			report.call(world.skills_panel.description.get_line_count() > 10,"F10-U01 long description scroll")
			await shot("F10-skills-long-%dx%d" % [res.x,res.y])
			await tap(KEY_ESCAPE)
			world.model.registry.skills = definitions.duplicate(true)
		world.model.skills.clear()
		var empty_state := BattleState.new()
		empty_state.configure(world.model,false)
		world.skills_panel.open(world.model,empty_state)
		await frames(5)
		report.call(world.skills_panel.list.get_child(0) is Label and world.skills_panel.action_button.disabled,"F10-U01 empty active skill list")
		await shot("F10-skills-empty")
		world.skills_panel.close()
		world.model.load_from_dict(original)
		DisplayServer.window_set_size(Vector2i(1280,720))
	await stop()

func run(owner_tree: SceneTree, check: Callable) -> void:
	tree = owner_tree
	report = check
	capture = "--capture" in OS.get_cmdline_user_args()
	unit_growth()
	await ui_growth()

