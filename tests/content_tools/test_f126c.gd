extends SceneTree
const Model = preload("res://src/core/game_state_model.gd")
const Battle = preload("res://src/battle/battle_state.gd")
var passed := 0
var failed := 0
func check(ok: bool, label: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print("PASS " if ok else "FAIL ", label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var model = Model.new()
	var definition = {"id":"dev_dummy","name":"纸包","hp":24,"attack_power":4,"defense":0,"visual_id":"paper_dummy","reward":{"legacy_xp":999}}
	# Exercise the existing entry point; no parallel battle implementation.
	if model.registry.get("enemies") != null:
		model.registry.enemies[definition.id] = definition.duplicate(true)
	model.registry.encounters.dev_one = {"id":"dev_one","enemy_id":"dev_dummy","arena_id":"office","reward_source":"encounter:dev_one:v1","victory_resolution":{},"status_actions":[]}
	var first = Battle.new()
	var second = Battle.new()
	first.configure(model,false,"dev_one")
	second.configure(model,false,"dev_one")
	check(first.enemy.id == "dev_dummy" and first.enemy.max_hp == 24 and first.enemy.attack_power == 4,"C03 selected enemy parameters reach battle")
	first.enemy.change_hp(-5)
	check(first.enemy.hp == 19 and second.enemy.hp == 24,"C03 independent runtime HP")
	check(definition.hp == 24,"C03 definition unchanged")
	var source = "encounter:dev_one:v1"
	model.registry.rewards[source] = {"xp":7,"drops":[{"item_id":"cool_tea","min_qty":1,"max_qty":1,"chance_bp":10000}]}
	var battle = Battle.new()
	battle.configure(model,false,"dev_one")
	check(model.begin_battle(battle) != null,"C14 begin independent encounter")
	battle.enemy.change_hp(-battle.enemy.hp)
	battle.detect_death()
	var result = model.settle_battle()
	check(result.ok and model.xp_total == 7 and model.get_item_count("cool_tea") == 1 and model.reward_ledger.has(source),"C14 reward belongs to active encounter")
	check(model.settle_battle().code == "ALREADY_APPLIED" and model.xp_total == 7,"C15 repeated settlement is idempotent")
	model.end_battle()
	model.registry.encounters.dev_two = model.registry.encounters.dev_one.duplicate(true)
	model.registry.encounters.dev_two.id = "dev_two"
	model.registry.encounters.dev_two.reward_source = "encounter:dev_two:v1"
	model.registry.rewards["encounter:dev_two:v1"] = {"xp":11,"drops":[{"item_id":"cool_tea","min_qty":1,"max_qty":1,"chance_bp":10000}]}
	model.rest()
	var next_battle = Battle.new()
	next_battle.configure(model,false,"dev_two")
	check(model.begin_battle(next_battle) != null,"C14 second encounter same enemy")
	next_battle.enemy.change_hp(-24)
	next_battle.detect_death()
	check(model.settle_battle().ok and model.xp_total == 18 and model.get_item_count("cool_tea") == 2,"C14 two independent sources total18 tea2")
	model.end_battle()
	var normalized = Model.normalize_save(model.to_save_dict(),model.registry)
	check(normalized.ok,"C15 injected catalog validates saved encounters")
	check(not Model.normalize_save(model.to_save_dict()).ok,"C29 production rejects dev save")
	var invalid = Model.new()
	invalid.registry.enemies.deadline_cabinet.hp = 0
	check(not invalid.registry.validate_objective_content().is_empty(),"C06 reject zero HP")
	invalid.registry.enemies.deadline_cabinet.hp = 3.8
	check(not invalid.registry.validate_objective_content().is_empty(),"C06 reject fractional HP")
	invalid.registry.enemies.deadline_cabinet.hp = 30
	invalid.registry.encounters.office_deadline.enemy_id = "missing"
	check(not invalid.registry.validate_objective_content().is_empty(),"C12 reject missing enemy")
	var repo = preload("res://src/content/content_repository.gd").new()
	check(repo.validate_document({"path":"res://content/enemies.json","data":Model.new().registry.enemies}).is_empty(),"C01 authoritative enemy document accepted by protected repository")
	check(ResourceLoader.exists("res://src/battle/presentation/battle_actor_view.tscn"),"C07 actor anchor wrapper available")
	var doc = preload("res://addons/project_content_tools/combat/document.gd").new()
	var path = "res://.godot/content_tools/tests/c_"+str(Time.get_ticks_usec())+"/enemies.json"
	check(doc.open(path).ok and doc.create("dev_edit",definition).ok,"C01 create authoring draft")
	check(doc.save().ok,"C24 protected enemy save")
	var hash = Repo_hash(path)
	var edited = doc.data.duplicate(true)
	edited.dev_edit.name = "修改中文名字"
	edited.dev_edit.unknown = {"legacy_reward":12}
	doc.edit(edited,"name")
	check(Repo_hash(path) == hash and doc.state() == "DIRTY","C24 draft leaves disk intact")
	doc.undo.undo()
	check(doc.state() == "CLEAN","C24 undo restores saved state")
	doc.undo.redo()
	check(doc.save().ok and doc.data.dev_edit.unknown.legacy_reward == 12,"C04 unknown metadata survives save")
	var other = doc.data.duplicate(true); other.dev_edit.name = "外部修改"
	repo._write(path,JSON.stringify(other))
	check(doc.save().code == "EXTERNAL_CONFLICT","C24 hash conflict refuses overwrite")
	doc.dispose()
	var io_doc = preload("res://addons/project_content_tools/combat/document.gd").new(); io_doc.open(path)
	check(io_doc.data.dev_edit.reward.legacy_xp == 999,"C04 legacy enemy reward metadata preserved without awarding it")
	var io_data = io_doc.data.duplicate(true); io_data.dev_edit.name = "写入失败草稿"
	io_doc.edit(io_data,"I/O test")
	var io_hash = Repo_hash(path)
	for fault in ["write","replace"]:
		io_doc.repo.fault = fault
		check(not io_doc.save().ok and Repo_hash(path) == io_hash and io_doc.state() == "DIRTY","C24 "+fault+" failure preserves source and draft")
	io_doc.repo.fault = ""; io_doc.dispose()
	var malformed = path.get_base_dir()+"/bad/enemies.json"
	DirAccess.make_dir_recursive_absolute(malformed.get_base_dir())
	repo._write(malformed,JSON.stringify({"bad":{"id":"bad","status_actions":"not array"}}))
	var malformed_doc = preload("res://addons/project_content_tools/combat/document.gd").new()
	check(not malformed_doc.open(malformed).ok,"C24 malformed document safely refused")
	malformed_doc.dispose()
	var fixture = preload("res://tests/content_tools/combat_fixture.gd").bundle()
	var preview = preload("res://src/content/battle_preview.gd")
	var pair = Model.new()
	check(preview.configure(pair,fixture).is_empty(),"C12 full combat fixture validates")
	fight(pair,"dev_lab_dummy_01")
	pair.rest()
	fight(pair,"dev_lab_dummy_02")
	check(pair.xp_total == 18 and pair.get_item_count("cool_tea") == 2,"C14 actual action turns yield18 tea2")
	check(Model.normalize_save(pair.to_save_dict(),pair.registry).ok,"C15 complete two-battle save validates")
	for first_method in ["persuade","combat"]:
		var objective = Model.new(); preview.configure(objective,fixture)
		check(not objective.try_resolve_objective("dev_gate_objective","combat","forged").ok,"C17 forged combat cannot award")
		if first_method == "combat": fight(objective,"dev_gate_battle")
		else: check(objective.try_resolve_objective("dev_gate_objective","persuade","legitimate").ok,"C17 persuasion resolves objective")
		check(not objective.battle_available("dev_gate_battle") and not objective.try_resolve_objective("dev_gate_objective","persuade","again").ok,"C17 second method cannot duplicate objective")
		check(objective.xp_total == 5 and objective.get_item_count("admin_staples") == 1,"C17 only shared5XP/staples1")
		check(Model.normalize_save(objective.to_save_dict(),objective.registry).ok,"C17 objective save validates")
	var retry = Model.new(); preview.configure(retry,fixture)
	var lost = Battle.new(); lost.configure(retry,false,"dev_lab_dummy_01"); retry.begin_battle(lost)
	lost.player.change_hp(-lost.player.hp); lost.detect_death()
	check(retry.settle_battle().ok and retry.xp_total == 0 and retry.reward_ledger.is_empty(),"C16 defeat has no reward or completion")
	retry.end_battle()
	check(retry.battle_available("dev_lab_dummy_01"),"C16 failed encounter retry available")
	var practice_model = Model.new(); preview.configure(practice_model,fixture)
	practice_model.grant_supplies()
	practice_model.grant_status_supplies()
	check(practice_model.try_use_item("mint_tea","exploration","practice_tea").ok,"C18 existing encounter buff before practice")
	var practice = Battle.new(); practice.configure(practice_model,true,"dev_practice")
	var authority = practice_model.begin_battle(practice)
	check(authority != null,"C18 no-reward practice starts on first attempt")
	practice.player.change_hp(-8)
	var tea_before = practice_model.get_item_count("cool_tea")
	check(practice_model.try_use_item("cool_tea","battle","practice_item",authority).ok and practice_model.get_item_count("cool_tea") == tea_before-1,"C18 practice consumes real inventory")
	practice.enemy.change_hp(-24); practice.detect_death()
	check(practice_model.settle_battle().ok and practice_model.xp_total == 0 and practice_model.battle_results.is_empty(),"C18 practice creates no completion or XP")
	var persistent = practice_model.statuses.persistent(practice_model.registry.statuses)
	check(persistent.size() == 1 and persistent[0].remaining == 1,"C18 practice consumes participating buff encounter")
	var preview_model = Model.new(); preview_model.player.attack_power = 8
	var preview_state = Battle.new(); preview_state.configure(preview_model,false)
	var battle_ui = preload("res://src/battle/battle_ui.gd").new(); root.add_child(battle_ui)
	battle_ui.refresh(preview_state,false); battle_ui.show_details("attack")
	print("DAMAGE_PREVIEW text=",JSON.stringify(battle_ui.details.text)," row1=",JSON.stringify(battle_ui.detail_rows[1].text))
	check(battle_ui.detail_rows[1].text.contains("伤害 8"),"C28 damage remains on visible second row")
	battle_ui.stage.set_arena("res://src/battle/presentation/battle_arena.tscn","worker")
	var actor = battle_ui.stage.enemy_actor
	var impact: Vector2 = actor.get_node("ImpactAnchor").position
	actor.facing_left = true
	check(actor.get_node("Visual").scale.x == -1 and actor.get_node("ImpactAnchor").position == impact,"C07 flip affects visual only")
	var ticket: int = actor.play_feedback("missing_animation")
	actor.feedback_finished.emit(ticket); actor.feedback_finished.emit(ticket)
	actor.cancel(); actor.feedback_finished.emit(ticket)
	check(preview_state.turn == 1 and preview_model.xp_total == 0,"C08 duplicate/stale visual completion never advances logic")
	check(not preload("res://src/battle/presentation/arena_contract.gd").validate("res://src/world/world.tscn").is_empty(),"C10 reject exploration tree as arena")
	battle_ui.free()
	await additional_checks()
	print("F126C_TESTS passed=%d failed=%d" % [passed,failed])
	quit(1 if failed else 0)
func Repo_hash(path: String) -> String:
	return FileAccess.get_sha256(path)
func fight(model: RefCounted, id: String) -> void:
	var state = Battle.new(); state.configure(model,false,id)
	check(model.begin_battle(state) != null,"begin "+id)
	var iterations = 0
	while state.outcome.is_empty() and iterations < 20:
		iterations += 1
		state.act("skill" if state.can_act("skill") else "attack")
		if not state.outcome.is_empty(): break
		state.enemy_act()
		state.next_turn()
	check(state.outcome == "victory" and model.settle_battle().ok,"settle real turns "+id)
	model.end_battle()
func additional_checks() -> void:
	const Preview = preload("res://src/content/battle_preview.gd")
	const Repo = preload("res://src/content/content_repository.gd")
	var data = preload("res://tests/content_tools/combat_fixture.gd").bundle()
	for mutation in ["infinite_hp","zero_every","missing_arena","missing_item","missing_objective"]:
		var invalid = data.duplicate(true)
		match mutation:
			"infinite_hp": invalid.enemies.dev_paper_dummy.hp = INF
			"zero_every": invalid.enemies.dev_paper_dummy.status_actions = [{"op":"apply_status","status_id":"bureaucracy","first":1,"every":0,"practice_only":false}]
			"missing_arena": invalid.encounters.dev_lab_dummy_01.arena_id = "missing"
			"missing_item": invalid.encounters.dev_lab_dummy_01.reward.drops[0].item_id = "missing"
			"missing_objective": invalid.encounters.dev_gate_battle.victory_resolution.objective_id = "missing"
		check(not Preview.configure(Model.new(),invalid).is_empty(),"C06/C12 reject "+mutation)
	var doc = preload("res://addons/project_content_tools/combat/document.gd").new()
	doc.open("res://.godot/content_tools/tests/c_copy_%d/encounters.json"%Time.get_ticks_usec())
	check(doc.create("dev_copy_one",data.encounters.dev_lab_dummy_01).ok and doc.create("dev_copy_two",data.encounters.dev_lab_dummy_01).ok,"C13 copy encounters")
	check(doc.data.dev_copy_one.reward_source != doc.data.dev_copy_two.reward_source,"C13 independent sources")
	check(not doc.create("dev_copy_two",data.encounters.dev_lab_dummy_01).ok,"C02 duplicate copy refuses")
	doc.dispose()
	var request = {"mode":"battle","target":"dev_lab_dummy_01","room":"tavern","fixture":"new_game","bundle":data}
	var frozen = Preview.prepare(request,false)
	check(frozen.ok,"C25 prepare first snapshot")
	data.enemies.dev_paper_dummy.hp = 35
	var newer = Preview.prepare(request,false)
	check(newer.ok and newer.payload.directory != frozen.payload.directory,"G08 independent sessions")
	var older_data = Repo.Catalog.read(frozen.payload.directory+"/overlay/battle.json")
	var newer_data = Repo.Catalog.read(newer.payload.directory+"/overlay/battle.json")
	check(older_data.enemies.dev_paper_dummy.hp == 24 and newer_data.enemies.dev_paper_dummy.hp == 35,"C25 frozen catalog stable while new preview takes edits")
	var ui = preload("res://src/battle/battle_ui.gd").new(); root.add_child(ui)
	var model = Model.new(); var state = Battle.new(); state.configure(model,false)
	ui.refresh(state,false)
	for arena_path in ["res://src/battle/presentation/battle_arena.tscn","res://examples/content_authoring/combat/dev_indoor_arena.tscn","res://src/battle/presentation/battle_arena.tscn"]:
		ui.stage.set_arena(arena_path,"worker")
		await process_frame
		check(ui.stage.get_child_count() == 1,"C11 previous arena removed "+arena_path)
	var actor = ui.stage.enemy_actor
	ui.show()
	actor.get_node("Visual").free()
	ui.stage.present({"action":"attack","target":"enemy","amount":4})
	await create_timer(0.7).timeout
	print("C09_DIAGNOSTIC actor_remaining=",actor.remaining," stage_elapsed=",ui.stage.elapsed," visible=",ui.stage.is_visible_in_tree())
	check(actor.remaining <= 0 and ui.stage.elapsed > ui.stage.DURATION,"C09 removed visual and absent animation finish without model dependency")
	ui.free()
	# Two physical entries must explicitly opt into the same completion identity.
	var room = load("res://examples/content_authoring/dev_combat_lab.tscn").instantiate()
	room.get_node("dummy_2").encounter_id = "dev_lab_dummy_01"
	var scope = "res://.godot/content_tools/tests/c_shared_%d"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(scope)
	var packed = PackedScene.new(); packed.pack(room); ResourceSaver.save(packed,scope+"/room.tscn")
	var rooms = {"dev_combat_lab":scope+"/room.tscn"}
	check(not Repo.new().validate_rooms(rooms,Repo.DEV+"rooms.json").is_empty(),"C20 duplicate trigger requires shared")
	room.get_node("dummy_1").shared_encounter = true; room.get_node("dummy_2").shared_encounter = true
	packed.pack(room); ResourceSaver.save(packed,scope+"/room.tscn"); room.free()
	check(Repo.new().validate_rooms(rooms,Repo.DEV+"rooms.json").is_empty(),"C20 explicit shared entries accepted")
	var custom = Node2D.new(); var shape = Polygon2D.new()
	shape.polygon = PackedVector2Array([Vector2(-35,0),Vector2(35,0),Vector2(0,-110)])
	custom.add_child(shape); shape.owner = custom
	packed = PackedScene.new(); packed.pack(custom); ResourceSaver.save(packed,scope+"/visual.tscn"); custom.free()
	check(preload("res://src/battle/presentation/arena_contract.gd").validate_visual(scope+"/visual.tscn").is_empty(),"C07 nonhumanoid visual scene contract")
	var view = preload("res://src/battle/presentation/battle_actor_view.tscn").instantiate(); root.add_child(view)
	var anchors = []
	for name in ["FootAnchor","ImpactAnchor","FloatingTextAnchor","StatusAnchor"]: anchors.append(view.get_node(name).position)
	view.visual_scene = scope+"/visual.tscn"; view.facing_left = true; view.play_feedback("hurt")
	check(view.get_node_or_null("Visual/Custom") != null and view.get_node("Visual").scale.x == -1,"C07 custom visual loads and flips")
	var index = 0
	for name in ["FootAnchor","ImpactAnchor","FloatingTextAnchor","StatusAnchor"]:
		check(view.get_node(name).position == anchors[index],"C07 stable "+name); index += 1
	view.free()
