extends "res://tests/f11_tests.gd"
const Status = preload("res://src/rpg/status_service.gd")
const Effects = preload("res://src/rpg/effect_resolver.gd")

func make_battle(m: RefCounted, practice: bool = false) -> RefCounted:
	var b := BattleState.new()
	b.configure(m,practice)
	report.call(m.begin_battle(b) != null,"F12 real model battle authority")
	return b

func unit_statuses() -> void:
	var m := SaveModel.new()
	var d: Dictionary = m.registry.statuses
	var s := Status.new()
	s.start_turn(d,"p1",m.player)
	report.call(s.apply(d,"fired_up","item:test") == "OK","F12-T01 apply during own turn")
	s.end_turn(d,"p1")
	report.call(s.instances[0].remaining == 2,"F12-T01 P1 retains2")
	for n in [2,3]:
		s.start_turn(d,"p%d" % n,m.player)
		report.call(s.modifiers(d)[0].add == 2,"F12-T01 P%d bonus before action" % n)
		s.end_turn(d,"p%d" % n)
		report.call((s.instances.is_empty() if n == 3 else s.instances[0].remaining == 1),"F12-T01 P%d remaining" % n)
	report.call(s.modifiers(d).is_empty(),"F12-T01 P4 no bonus")
	s.apply(d,"bureaucracy","enemy:test")
	s.start_turn(d,"r1",m.player); s.end_turn(d,"r1")
	report.call(s.instances[0].remaining == 1,"F12-T02 preexisting status decrements first complete turn")
	s.start_turn(d,"r2",m.player)
	s.apply(d,"bureaucracy","enemy:refresh")
	s.end_turn(d,"r2")
	report.call(s.instances[0].remaining == 2 and s.instances[0].generation == 2 and s.modifiers(d).size() == 1,"F12-T03 refresh generation protects snapshot without stacking")
	report.call(s.apply(d,"bureaucracy","enemy:again") == "NO_EFFECT" and s.instances[0].generation == 2,"F12-T04 equal remaining no generation change")
	s = Status.new()
	s.apply(d,"paper_cut","enemy:fixture")
	m.player.defense = 99
	for n in 2:
		for i in 10: s.start_turn(d,"dot%d" % n,m.player)
		for i in 10: s.end_turn(d,"dot%d" % n)
	report.call(m.player.hp == 18 and s.instances.is_empty(),"F12-D01/T05 two DOT ticks total6 ignores defense99 and duplicate10")
	var other := Status.new()
	s.apply(d,"paper_cut","a"); other.apply(d,"paper_cut","b")
	s.start_turn(d,"a1",m.player); s.end_turn(d,"a1")
	report.call(other.instances[0].remaining == 2 and other.instances[0].source_id == "b" and d.paper_cut.duration == 2,"F12-S03 independent instances and immutable definitions")
	m.reset()
	m.grant_equipment(m.KIT_SOURCE); m.try_equip("rubber_stamp","weapon","gear")
	m.grant_progression_source(m.HANDBOOK_SOURCE); m.learn_or_upgrade_skill("careful_review","passive")
	m.statuses.apply(d,"fired_up","item:fixture"); m.refresh_stats()
	report.call(m.player.attack_power == 10 and m.get_effective_stats().effective.wits == 3,"F12-S01 equipment passive status sources combine")
	report.call(m.preview_equip("work_apron","outfit").after.derived.attack_power == 10,"F12-S01 equipment preview includes existing status source")
	m.statuses.finish(d,"source-test"); m.refresh_stats()
	report.call(m.player.attack_power == 8 and m.get_effective_stats().effective.wits == 3,"F12-S01 expiration preserves gear passive")
	m.registry.statuses["hp_fixture"] = d.fired_up.duplicate(true)
	m.registry.statuses.hp_fixture.id = "hp_fixture"
	m.registry.statuses.hp_fixture.modifiers = [{"stat_id":"max_hp","add":8}]
	m.statuses.apply(m.registry.statuses,"hp_fixture","fixture:hp"); m.refresh_stats()
	report.call(m.player.max_hp == 32 and m.player.hp == 24,"F12-S02 max increase no heal")
	m.player.hp = 32
	m.statuses.finish(m.registry.statuses,"hp1"); m.refresh_stats()
	report.call(m.player.hp == 24 and m.player.max_hp == 24,"F12-S02 expiration clamps HP")
	m.statuses.apply(m.registry.statuses,"hp_fixture","fixture:hp"); m.refresh_stats()
	report.call(m.player.hp == 24,"F12-S02 reapply cannot heal")
	for mode in ["player","enemy","both"]:
		m = SaveModel.new()
		var b := make_battle(m)
		if mode == "player":
			m.player.hp = 3
			m.statuses.apply(m.registry.statuses,"paper_cut","fixture:dot")
			b.phase = "waiting"; b.next_turn()
		elif mode == "enemy":
			b.enemy.hp = 3
			b.enemy_statuses.apply(m.registry.statuses,"paper_cut","fixture:dot")
			b.phase = "enemy"; b.enemy_act()
		else:
			m.player.hp = 0; b.enemy.hp = 0; b.detect_death()
		var result := m.settle_battle()
		report.call(result.ok and b.outcome == ("victory" if mode == "enemy" else "defeat") and m.xp_total == (12 if mode == "enemy" else 0),"F12-D02/D03/D04 normal death result "+mode)
		var snapshot := m.to_save_dict()
		for i in 10:
			m.settle_battle(); b.enemy_act(); b.act("attack")
		report.call(m.to_save_dict() == snapshot,"F12-D02/D03/D04 no post death action or duplicate reward "+mode)

func unit_effects() -> void:
	var m := SaveModel.new()
	m.add_item("cool_tea",1); m.add_item("mint_tea",2)
	report.call(m.preview_item_use("cool_tea","exploration").code == "NO_EFFECT","F12-I01 full HP pure heal rejected")
	m.registry.items.mint_tea.effects.push_front({"op":"heal_flat","amount":4})
	report.call(m.try_use_item("mint_tea","exploration","mixed").ok and m.get_item_count("mint_tea") == 1 and m.player.hp == 24,"F12-I01 full HP mixed new buff consumes one")
	m.player.hp = 12
	var before := m.to_save_dict()
	report.call(m.try_use_item("mint_tea","exploration","conflict").code == "MEAL_CONFLICT" and m.to_save_dict() == before,"F12-I02 mixed meal conflict rejects healing too")
	for bad in [{"op":"eval"},{"op":"apply_status","status_id":"missing"}]:
		m.registry.items.cool_tea.effects = [{"op":"heal_flat","amount":4},bad]
		report.call(not m.try_use_item("cool_tea","exploration","bad").ok and m.to_save_dict() == before,"F12-I04 unknown mixed operation atomic")
	m = SaveModel.new()
	m.grant_status_supplies()
	var b := make_battle(m)
	report.call(m.preview_item_use("clean_bandage","battle").code == "NO_EFFECT","F12-I03 no harmful bandage no effect")
	for id in ["fired_up","paper_cut","bureaucracy"]: m.statuses.apply(m.registry.statuses,id,"fixture:bandage")
	m.refresh_stats()
	var result := m.try_use_item("clean_bandage","battle","bandage",m._battle_token)
	report.call(result.ok and result.message.contains("纸割伤") and result.message.contains("被流程") and m.get_item_count("clean_bandage") == 1 and m.statuses.instances.size() == 1 and m.statuses.instances[0].definition_id == "fired_up","F12-I03 one bandage clears both harmful preserves benefit")
	before = m.to_save_dict()
	report.call(m.try_use_item("pep_tonic","battle","noextend",m._battle_token).code == "NO_EFFECT" and m.to_save_dict() == before and b.phase == "player","F12-T04 no extension no item or turn")
	m.end_battle()
	m = SaveModel.new(); m.grant_status_supplies()
	m.try_use_item("mint_tea","exploration","tea")
	m.player.hp = 10; m.rest(); m.set_location("street","default")
	var reloaded := SaveModel.new()
	report.call(reloaded.load_from_dict(m.to_save_dict()) and reloaded.statuses.instances[0].remaining == 2,"F12-E01 move rest load preserve2")
	report.call(m.preview_check("street_observation").passed and m.get_effective_stats().effective.wits == 4,"F12-C01 tea passes existing threshold3")
	for index in 2:
		b = make_battle(m,index == 1)
		b.enemy.hp = 0; b.detect_death()
		m.settle_battle()
		before = m.to_save_dict()
		for repeat in 10: m.settle_battle()
		report.call(before == m.to_save_dict(),"F12-E05 duplicate finish protected")
		m.end_battle()
		report.call(m.statuses.instances.is_empty() if index == 1 else m.statuses.instances[0].remaining == 1,"F12-E02 victory/practice 2 to1 to0")
	report.call(m.get_effective_stats().effective.wits == 2 and not m.preview_check("street_observation").passed and m.base_attributes.wits == 2,"F12-C01 expiration restores original check")
	m = SaveModel.new(); m.grant_status_supplies(); b = make_battle(m)
	m.try_use_item("mint_tea","battle","tea",m._battle_token)
	b.player.hp = 0; b.detect_death(); m.settle_battle(); m.end_battle()
	report.call(m.statuses.instances[0].remaining == 1 and m.player.hp == 1,"F12-E03 current battle drink participates and defeat final HP1")

func migration_statuses() -> void:
	for file in DirAccess.get_files_at("res://tests/fixtures/f11"):
		if not file.ends_with(".json") or file == "PROVENANCE.json": continue
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/f11/"+file))
		var m := SaveModel.new()
		report.call(m.load_from_dict(raw) and m.statuses.instances.is_empty() and m.player.hp == int(raw.rpg.player.hp) and m.xp_total == int(raw.rpg.player.xp_total) and m.equipment == raw.rpg.equipment,"F12-M02 real F11 migration "+file)
		var next := m.to_save_dict()
		report.call(next.version == 6 and next.rpg_schema_version == 5 and m.load_from_dict(next) and m.to_save_dict() == next,"F12-M02 repeat normalization "+file)
	var m := SaveModel.new(); m.grant_status_supplies(); m.try_use_item("mint_tea","exploration","tea")
	m.statuses.instances[0].remaining = 1
	var before := m.to_save_dict()
	for mode in ["unknown","negative","fraction","unit","duplicate","generation","future","legacy"]:
		var bad: Dictionary = before.duplicate(true)
		match mode:
			"unknown": bad.rpg.persistent_statuses[0].definition_id = "missing"
			"negative": bad.rpg.persistent_statuses[0].remaining = -1
			"fraction": bad.rpg.persistent_statuses[0].remaining = 1.5
			"unit": bad.rpg.persistent_statuses[0].definition_id = "paper_cut"
			"duplicate": bad.rpg.persistent_statuses.append(bad.rpg.persistent_statuses[0].duplicate())
			"generation": bad.rpg.persistent_statuses[0].generation = true
			"future": bad.version = 7
			"legacy": bad.version = 5; bad.rpg_schema_version = 4
		report.call(not m.load_from_dict(bad) and m.to_save_dict() == before,"F12-M03 invalid atomic "+mode)
	var next := SaveModel.new()
	report.call(next.load_from_dict(before) and next.statuses.instances[0].remaining == 1 and next.statuses.serial >= 1,"F12-M01 remaining1 and generator restored")

func status_route() -> void:
	await walk_to(350); await tap(KEY_E); await choose("supplies"); await choose("close")
	await tap(KEY_E); await choose("work_kit"); await choose("close")
	await tap(KEY_C); await equip_ui("rubber_stamp"); await equip_ui("work_apron"); await tap(KEY_ESCAPE)
	await travel(1130,"go_street","street","from_tavern")
	await travel(750,"go_office","office","from_street")
	await walk_to(990); await tap(KEY_E); await choose("take_status_supplies"); await choose("close")
	report.call(world.model.get_item_count("mint_tea") == 2,"F12 actual rack grants2")
	await tap(KEY_E); await choose("take_status_supplies"); await choose("close")
	report.call(world.model.get_item_count("mint_tea") == 2,"F12 rack once")
	await tap(KEY_I); await choose_item("mint_tea"); await tap(KEY_ESCAPE)
	await tap(KEY_C)
	report.call(world.character_panel.stats_text.text.contains("头脑清醒") and world.character_panel.stats_text.text.contains("次遭遇"),"F12 character persistent source and unit visible")
	await shot("F12-tea-character")
	await tap(KEY_ESCAPE)
	await travel(145,"go_street","street","from_office")
	await walk_to(550); await tap(KEY_E)
	report.call(world.model.preview_check("street_observation").passed,"F12-C01 real tea enables check")
	await shot("F12-tea-check")
	await choose("objective:observe"); await choose("close")
	await travel(750,"go_office","office","from_street")
	await walk_to(1145); await tap(KEY_E); await choose("close")
	report.call(world.model.statuses.instances[0].remaining == 2,"F12-E04 cancelled battle no decrement")
	await tap(KEY_E); await choose("start_battle")
	var before: Array = world.model.statuses.instances.duplicate(true)
	for repeat in 3:
		await tap(KEY_C); await tap(KEY_ESCAPE)
		await choose("item"); await tap(KEY_ESCAPE)
	report.call(world.model.statuses.instances == before and world.battle.state.turn == 1,"F12-T06 menus no clocks")
	await choose("item"); await choose_item("pep_tonic"); await settle()
	report.call(world.model.player.attack_power == 10,"F12 real potion attack10 gear+buff")
	await choose("attack"); await settle()
	report.call(world.model.get_status_view().size() == 3 and world.model.player.skill_power == 7,"F12 real enemy second action bureaucracy")
	await shot("F12-three-statuses")
	await choose("item"); await choose_item("clean_bandage"); await settle()
	report.call(not world.model.get_status_view().any(func(e): return e.id == "bureaucracy"),"F12 real bandage cleanses")
	await choose("item"); await choose_item("healing_tonic"); await settle()
	await use_skill_ui("reasoned_appeal"); await settle()
	for i in 3:
		if not world.battle.state.outcome.is_empty(): break
		await choose("attack"); await settle()
	report.call(world.battle.state.outcome == "victory" and world.model.statuses.instances.size() == 1 and world.model.statuses.instances[0].remaining == 1,"F12 actual victory persistent1 only")
	await shot("F12-victory-remaining1")
	await choose("return")
	report.call(not world.player.input_locked,"F12 exploration input restored")

func ui_statuses() -> void:
	await start(); await status_route()
	await travel(145,"go_street","street","from_office")
	await travel(145,"go_tavern","tavern","from_street")
	await walk_to(350); await tap(KEY_E); await choose("rest"); await choose("close")
	await travel(1130,"go_street","street","from_tavern")
	await travel(750,"go_office","office","from_street")
	await walk_to(1145); await tap(KEY_E); await choose("practice_battle")
	await choose("attack"); await settle()
	report.call(world.model.get_status_view().any(func(e): return e.id == "paper_cut") and world.model.player.hp == 16,"F12 actual practice first hit paper cut ticks3")
	await choose("item"); await choose_item("pep_tonic"); await settle()
	report.call(world.model.get_status_view().size() == 4 and world.model.player.hp == 8,"F12 actual practice four statuses and second DOT3")
	await shot("F12-practice-four-statuses")
	await choose("item"); await choose_item("clean_bandage"); await settle()
	report.call(not world.model.get_status_view().any(func(e): return e.polarity == "harmful"),"F12 actual practice bandage clears two debuffs")
	await choose("item"); await choose_item("healing_tonic"); await settle()
	await use_skill_ui("reasoned_appeal"); await settle()
	for i in 4:
		if not world.battle.state.outcome.is_empty(): break
		await choose("attack"); await settle()
	report.call(not world.battle.state.outcome.is_empty() and world.model.statuses.instances.is_empty() and world.model.xp_total == 12,"F12-E02 actual second encounter expires tea without practice reward")
	await choose("return")
	await stop()
	if capture and DisplayServer.get_name() != "headless":
		await start()
		world.model.grant_status_supplies()
		world.battle.start()
		# Explicit layout fixtures, separate from the real route above.
		for id in world.model.registry.statuses: world.model.statuses.apply(world.model.registry.statuses,id,"fixture:visual")
		world.model.registry.statuses["overflow_fixture"] = world.model.registry.statuses.fired_up.duplicate(true)
		world.model.registry.statuses.overflow_fixture.id = "overflow_fixture"
		world.model.registry.statuses.overflow_fixture.name = "多状态长说明测试".repeat(12)
		world.model.statuses.apply(world.model.registry.statuses,"overflow_fixture","fixture:long-source")
		for resolution in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			DisplayServer.window_set_size(resolution); await frames(6)
			world.battle_panel.refresh(world.battle.state,false); await frames(4)
			var row: HBoxContainer = world.battle_panel.status_rows[0]
			report.call(row.get_child_count() == 5 and row.get_child(4).get_global_rect().end.x < 1280 and row.get_global_rect().end.y < 530,"F12-U01 four visible+overflow bounds "+str(resolution))
			await shot("F12-statuses-%dx%d" % [resolution.x,resolution.y])
			await activate(row.get_child(4))
			report.call(world.battle_panel.status_description.is_visible_in_tree() and world.battle_panel.status_description.text.contains("自身完整回合") and world.battle_panel.status_description.text.contains("次遭遇"),"F12-U01 full list units visible")
			await shot("F12-status-list-%dx%d" % [resolution.x,resolution.y])
			var exploration_foot: Vector2 = world.player.position
			for movement_key in [KEY_W,KEY_A,KEY_S,KEY_D]:
				await key(movement_key,true); await frames(3); await key(movement_key,false)
			report.call(world.player.position == exploration_foot and world.player.velocity == Vector2.ZERO,"F125-M06 actual status details lock all exploration directions")
			world.battle_panel.status_description.scroll_to_line(18); await frames(4)
			await shot("F12-status-list-long-%dx%d" % [resolution.x,resolution.y])
			await tap(KEY_ESCAPE)
			world.battle_panel.status_rows[0].get_child(0).grab_focus(); await frames(4)
			report.call(world.battle_panel.log_label.text.contains("来源"),"F12-U01 keyboard focus status explanation")
		DisplayServer.window_set_size(Vector2i(1280,720))
		await stop()

func run(owner_tree: SceneTree, check: Callable) -> void:
	tree = owner_tree; report = check
	capture = "--capture" in OS.get_cmdline_user_args()
	unit_statuses(); unit_effects(); migration_statuses()
	await ui_statuses()
