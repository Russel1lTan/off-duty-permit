extends "res://tests/quest_tests.gd"
const SaveService = preload("res://src/core/save_service.gd")
const SaveModel = preload("res://src/core/game_state_model.gd")
var save_scope: String

class FaultSave:
	extends "res://src/core/save_service.gd"
	var fault: String = ""
	func _write(path: String, text: String) -> Error:
		if fault == "write" or (fault == "backup_write" and path.ends_with("backup.tmp")):
			return ERR_FILE_NO_PERMISSION
		if fault == "verify" and path.ends_with("slot.tmp"):
			return super._write(path,"broken")
		return super._write(path,text)
	func _replace(from: String, to: String) -> Error:
		if fault == "replace" or (fault == "backup_replace" and to.ends_with("slot.bak")):
			return ERR_FILE_NO_PERMISSION
		return super._replace(from,to)

func snapshot_for(stage: String) -> Dictionary:
	var m := SaveModel.new()
	if stage in ["open","form","permit","gate"]:
		m.grant_item_once("crowbar","toolbox_crowbar")
		m.try_open_cabinet("crowbar")
	if stage in ["form","permit","gate"]:
		m.collect_form()
	if stage in ["permit","gate"]:
		m.issue_permit()
		m.set_location("office","from_street")
	if stage == "gate":
		m.resolve_gate("permit")
		m.set_location("street","from_office")
	if stage == "sign":
		m.grant_item_once("closed_sign","noticeboard_sign")
		m.resolve_gate("closed_sign")
		m.set_location("street","from_tavern")
	return m.to_save_dict()

func contracts() -> void:
	var m := SaveModel.new()
	var notes: Array = []
	m.changed.connect(func(): notes.append(true))
	for stage in ["before","open","form","permit","sign","gate"]:
		var source := snapshot_for(stage)
		var parsed: Dictionary = JSON.parse_string(JSON.stringify(source))
		var previous_count: int = notes.size()
		report.call(m.load_from_dict(parsed) and m.to_save_dict() == source and notes.size() == previous_count + 1,"F04-03 atomic JSON snapshot " + stage)
		parsed.inventory.clear()
		report.call(m.to_save_dict() == source,"F04 snapshot owns independent data " + stage)
	var invalid: Array = [null,[],{},{"version":99}]
	for field in ["cabinet_open","cabinet_loot_taken","clerk_briefed","gate_resolved","quest_completed"]:
		var wrong := snapshot_for("before")
		wrong[field] = "false"
		invalid.append(wrong)
	for field in ["version","scene_id","spawn_id","cabinet_method","gate_method","inventory","applied_effect_ids"]:
		var wrong := snapshot_for("before")
		wrong[field] = "invalid"
		invalid.append(wrong)
	for entry in [{"inventory":{"unknown":1}},{"inventory":{"crowbar":true}},{"inventory":{"crowbar":2}},{"applied_effect_ids":{"unknown":true}},{"cabinet_open":true},{"gate_resolved":true},{"quest_completed":true},{"cabinet_loot_taken":true},{"inventory":{"stamped_permit":1}},{"gate_method":"closed_sign","gate_resolved":true}]:
		var wrong := snapshot_for("before")
		wrong.merge(entry,true)
		invalid.append(wrong)
	var before := m.to_save_dict()
	var count: int = notes.size()
	for i in invalid.size():
		report.call(not m.load_from_dict(invalid[i]) and m.to_save_dict() == before and notes.size() == count,"F04-05 reject invalid snapshot without notification " + str(i))
	var service := FaultSave.new(save_scope.path_join("files"))
	report.call(not service.load_save().ok,"F04-01 no save is unavailable")
	report.call(service.save_snapshot(snapshot_for("form")).ok,"F04 initial save")
	for fault in ["write","verify","backup_write","backup_replace","replace"]:
		service.fault = fault
		report.call(not service.save_snapshot(snapshot_for("permit")).ok and service.load_save().data == snapshot_for("form"),"F04-06 preserve previous file on " + fault)
	service.fault = ""
	report.call(service.save_snapshot(snapshot_for("permit")).ok and service.load_save().data == snapshot_for("permit"),"F04 successful replacement")
	var slot: String = service.directory.path_join("slot.json")
	service._write(slot,"{broken")
	var backup: Dictionary = service.load_save()
	report.call(backup.ok and backup.backup and backup.data == snapshot_for("form") and FileAccess.get_file_as_string(slot) == "{broken","F04-07 explicit backup recovery preserves damaged primary")
	service._write(service.directory.path_join("slot.bak"),"broken")
	report.call(not service.load_save().ok,"F04 both damaged unavailable")
	service._write(slot,JSON.stringify({"version":99}))
	report.call(not service.load_save().ok and service.load_save().error.contains("版本"),"F04 unknown version clear error")
	var blocker := save_scope.path_join("file-instead-of-directory")
	service._write(ProjectSettings.globalize_path(blocker),"owned fixture")
	var blocked := SaveService.new(blocker.path_join("child"))
	report.call(not blocked.save_snapshot(snapshot_for("form")).ok,"F04 actual invalid filesystem destination rejected")
	var ended := snapshot_for("gate")
	ended.quest_completed = true
	report.call(not service.save_snapshot(ended).ok,"F04 ending snapshot not saved")

func boot_title(path: String) -> void:
	tree.root.get_node("GameState").model.reset()
	world = World.instantiate()
	world.save_directory = path
	tree.root.add_child(world)
	await frames()
	report.call(world.modal.kind == "title" and world.player.input_locked,"F04 actual title starts locked")
	
func menus() -> void:
	await boot_title(save_scope.path_join("ui"))
	report.call(world.modal.options_box.get_child(1).disabled,"F04 no slot disables Continue")
	await shot("F04-title-empty")
	var at: Vector2 = world.player.position
	await key(KEY_D,true)
	await tap(KEY_E)
	await tap(KEY_I)
	await tap(KEY_ESCAPE)
	await key(KEY_D,false)
	report.call(world.player.position == at and world.modal.kind == "title","F04 title blocks world and Esc")
	await choose("menu_new")
	await arrive("tavern","default")
	await key(KEY_D,true)
	await frames(5)
	await key(KEY_D,false)
	report.call(world.player.position.x > at.x,"F04 new game movement available")
	await tap(KEY_ESCAPE)
	at = world.player.position
	await key(KEY_D,true)
	await tap(KEY_E)
	await tap(KEY_I)
	await key(KEY_D,false)
	report.call(world.player.position == at and world.modal.kind == "pause","F04 pause locks movement interaction inventory")
	await choose("menu_save")
	report.call(world.modal.body.text.contains("已保存") and world.menu.service.load_save().ok,"F04 actual pause save")
	await shot("F04-pause-saved")
	if capture:
		for resolution in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			tree.root.size = resolution
			await shot("F04-pause-" + str(resolution.x) + "x" + str(resolution.y))
		tree.root.size = Vector2i(1280,720)
	await choose("menu_resume")
	await walk_to(350)
	await tap(KEY_E)
	report.call(not world.menu.save_current().ok,"F04 dialogue save prohibited")
	await choose("close")
	for stage in ["before","open","form","permit","sign","gate"]:
		var snapshot := snapshot_for(stage)
		report.call(world.router.request_restore(snapshot),"F04 restore prepare " + stage)
		report.call(not world.menu.save_current().ok,"F04 transition save prohibited " + stage)
		await frames(8)
		var reference = world.model
		await tap(KEY_ESCAPE)
		await choose("menu_save")
		report.call(world.menu.service.load_save().data == snapshot,"F04 save full stage " + stage)
		await choose("menu_title")
		report.call(world.modal.kind == "return_title","F04 unsaved return confirmation")
		await choose("menu_confirm_title")
		await choose("menu_new")
		await frames(8)
		report.call(world.model.inventory.is_empty() and not world.model.cabinet_open and world.menu.service.load_save().data == snapshot,"F04 new game resets but retains old slot " + stage)
		await tap(KEY_ESCAPE)
		await choose("menu_title")
		await choose("menu_confirm_title")
		await choose("menu_continue")
		await frames(8)
		report.call(world.model == reference and world.model.to_save_dict() == snapshot and world.player.position == world.room.find_spawn(snapshot.spawn_id).position and not world.player.input_locked,"F04 full scene resume same model safe spawn " + stage)
		await shot("F04-resume-" + stage)
	await failure_ui()
	await stop()

func failure_ui() -> void:
	var before: Dictionary = world.model.to_save_dict()
	var original_router: Node = world.router
	for fault_mode in ["load","no_entry","unsafe"]:
		var fault := FaultRouter.new()
		fault.fault_mode = fault_mode
		tree.root.add_child(fault)
		fault.configure(world)
		world.router = fault
		await tap(KEY_ESCAPE)
		await choose("menu_title")
		await choose("menu_confirm_title")
		await choose("menu_continue")
		await frames(6)
		report.call(world.model.to_save_dict() == before and world.room_container.get_child_count() == 1 and world.modal.visible,"F04 failed restore preserves state and room " + fault_mode)
		await choose("close")
		report.call(world.modal.kind == "title" and world.modal.options_box.get_child(0).has_focus(),"F04 load error returns focused title " + fault_mode)
		world.router = original_router
		fault.queue_free()
		await choose("menu_continue")
		await frames(8)
	await tap(KEY_ESCAPE)
	var real_service: RefCounted = world.menu.service
	var failure := FaultSave.new(save_scope.path_join("ui"))
	failure.fault = "write"
	world.menu.service = failure
	await choose("menu_save")
	report.call(world.modal.body.text.contains("失败") and world.model.to_save_dict() == before,"F04 save error visible preserves game")
	await shot("F04-save-error")
	world.menu.service = real_service
	await choose("menu_save")
	report.call(world.modal.body.text.contains("已保存"),"F04 can save after write failure")
	await choose("menu_title")
	await choose("menu_back")
	report.call(world.modal.kind == "pause","F04 cancel return remains paused")
	await tap(KEY_ESCAPE)
	report.call(not world.modal.visible and not world.player.input_locked,"F04 Esc resumes pause")
	var path: String = real_service.directory.path_join("slot.json")
	# Present and actually load a valid backup through the title button.
	real_service._write(path, "broken")
	var backup_model := SaveModel.new()
	var backup_data: Dictionary = real_service.load_save()
	report.call(backup_data.ok and backup_data.backup and backup_model.load_from_dict(backup_data.data),"F04 backup available for UI recovery")
	await tap(KEY_ESCAPE)
	await choose("menu_title")
	await choose("menu_confirm_title")
	report.call(world.modal.options_box.get_child(1).text.contains("备份") and not world.modal.options_box.get_child(1).disabled,"F04 title explicitly offers valid backup")
	await shot("F04-title-backup")
	await choose("menu_continue")
	await frames(8)
	report.call(world.model.to_save_dict() == backup_model.to_save_dict(),"F04 player continues from valid backup")
	real_service._write(path,"broken")
	real_service._write(real_service.directory.path_join("slot.bak"),"broken")
	await tap(KEY_ESCAPE)
	await choose("menu_title")
	await choose("menu_confirm_title")
	report.call(world.modal.options_box.get_child(1).disabled and world.modal.body.text.contains("损坏"),"F04 damaged save disabled and explained")
	await shot("F04-title-corrupt")
	if capture:
		for resolution in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			tree.root.size = resolution
			await shot("F04-title-" + str(resolution.x) + "x" + str(resolution.y))
		tree.root.size = Vector2i(1280,720)

func run(owner_tree: SceneTree, check: Callable) -> void:
	tree = owner_tree
	report = check
	capture = "--capture" in OS.get_cmdline_user_args()
	save_scope = "res://artifacts/F04/test-saves/" + str(OS.get_process_id()) + "-" + str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(save_scope)
	report.call(ProjectSettings.globalize_path(save_scope).begins_with(ProjectSettings.globalize_path("res://artifacts/F04/test-saves/")),"F04 injected save save_scope isolated from user slot")
	contracts()
	await menus()
