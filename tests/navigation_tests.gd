extends "res://tests/scene_tests.gd"

class FaultRouter:
	extends "res://src/core/scene_router.gd"
	var fault_mode: String = "load"
	func _instantiate_room(scene_id: String) -> Node2D:
		if fault_mode == "load":
			return null
		var candidate: Node2D = super._instantiate_room(scene_id)
		if fault_mode == "no_entry":
			candidate.get_node("Entrances").free()
		else:
			for marker in candidate.get_node("Entrances").get_children():
				marker.position = Vector2(752,560) if fault_mode == "occupied" else Vector2(-500, 0)
		return candidate

func arrive(scene_id: String, entry: String) -> void:
	for i in 90:
		if not world.router.transitioning:
			break
		await frames(1)
	var marker: Marker2D = world.room.find_spawn(entry)
	report.call(not world.router.transitioning and world.model.scene_id == scene_id and world.model.spawn_id == entry, "F02-02 scene/entry " + scene_id + "/" + entry)
	report.call(marker != null and world.player.position == marker.position and world.room_container.get_child_count() == 1, "F02-02 safe spawn and single room " + scene_id)
	await frames(6)
	report.call(world.model.scene_id == scene_id and not world.modal.visible and not world.player.input_locked, "F02-02 no automatic return " + scene_id)

func travel(x: float, action: String, scene_id: String, entry: String) -> void:
	await walk_to(x)
	await tap(KEY_E)
	await choose(action)
	await arrive(scene_id,entry)

func round_trip() -> void:
	await travel(1130,"go_street","street","from_tavern")
	await travel(750,"go_office","office","from_street")
	await travel(145,"go_street","street","from_office")
	await travel(145,"go_tavern","tavern","from_street")

func model_contracts() -> void:
	var m = preload("res://src/core/game_state_model.gd").new()
	var changes: Array = []
	m.changed.connect(func(): changes.append(true))
	report.call(m.brief_clerk() and m.clerk_briefed and m.inventory.is_empty(), "F02-08 briefing does not require form")
	report.call(not m.brief_clerk() and changes.size() == 1, "F02-08 repeated briefing no duplicate signal")
	report.call(m.set_location("office","from_street") and m.scene_id == "office", "F02 location commit")
	report.call(not m.set_location("unknown","default") and m.scene_id == "office", "F02 invalid location has no effects")
	m.reset()
	report.call(not m.clerk_briefed and m.scene_id == "tavern" and m.spawn_id == "default", "F02 restart resets navigation and briefing")

func content_contracts() -> void:
	for npc in ["clerk","gatekeeper"]:
		var nodes = JSON.parse_string(FileAccess.get_file_as_string("res://content/dialogues/%s.json" % npc))
		var valid: bool = nodes is Dictionary and nodes.has("start")
		for id in nodes:
			var node: Dictionary = nodes[id]
			valid = valid and not node.speaker.is_empty() and not node.text.is_empty() and not node.options.is_empty()
			for opt in node.options:
				valid = valid and opt.action in ["goto","close","brief_clerk","issue_permit","show_permit","hang_sign","open_bonus_hint"] and not opt.text.is_empty()
				if opt.has("condition"):
					valid = valid and opt.condition in ["has_blank_form","has_stamped_permit","has_closed_sign"]
				if opt.has("next"):
					valid = valid and nodes.has(opt.next)
		report.call(valid,"F02 dialogue content references " + npc)

func failure_contracts() -> void:
	var original_router: Node = world.router
	var before_room: Node2D = world.room
	var before_position: Vector2 = world.player.position
	var before_scene: String = world.model.scene_id
	var before_items: Dictionary = world.model.inventory.duplicate()
	report.call(not original_router.request_transition("missing","default"), "F02-06 unknown scene rejected")
	report.call(world.room == before_room and world.modal.visible and not original_router.transitioning, "F02-06 unknown scene preserves room and explains failure")
	await choose("close")
	for mode in ["load","no_entry","unsafe","occupied"]:
		var fault := FaultRouter.new()
		fault.fault_mode = mode
		tree.root.add_child(fault)
		fault.configure(world)
		world.router = fault
		report.call(fault.request_transition("office","from_street"),"F02 accepts deferred request before resource validation " + mode)
		await frames(6)
		report.call(not fault.transitioning and not fault.last_error.is_empty() and world.room == before_room and world.player.position == before_position and world.model.scene_id == before_scene and world.model.inventory == before_items, "F02-06/07 atomic failure " + mode)
		await choose("close")
		report.call(not world.player.input_locked,"F02-05 failure closes without permanent input lock " + mode)
		world.router = original_router
		fault.queue_free()
		await frames()
	# Normal production loader: a missing named entry falls back to a verified default.
	report.call(original_router.request_transition("street","not_an_entry"),"F02-07 fallback request accepted")
	await arrive("street","default")
	report.call(not original_router.last_warning.is_empty(),"F02-07 fallback recorded")

func run(owner_tree: SceneTree, check: Callable) -> void:
	tree = owner_tree
	report = check
	capture = "--capture" in OS.get_cmdline_user_args()
	model_contracts()
	content_contracts()
	await start()
	# F02-01/03: a complete real-input round trip with no prior quest state.
	await round_trip()
	report.call(world.model.inventory.is_empty() and not world.model.cabinet_open,"F02-03 locked cabinet survives round trip")
	await walk_to(350)
	await tap(KEY_E)
	await choose("borrow_key")
	await choose("close")
	await walk_to(875)
	await tap(KEY_E)
	await choose("open_key")
	await choose("close")
	await round_trip()
	report.call(world.model.cabinet_open and not world.model.cabinet_loot_taken and world.model.cabinet_method == "key" and world.model.has_item("cabinet_key"),"F02-03 open unlooted cabinet survives round trip")
	await walk_to(875)
	await tap(KEY_E)
	await choose("collect_form")
	await choose("close")
	await round_trip()
	report.call(world.model.inventory.get("blank_form") == 1 and world.model.cabinet_loot_taken and world.model.cabinet_method == "key", "F02-03 collected reward survives round trip")
	await walk_to(875)
	await tap(KEY_E)
	report.call(world.modal.heading.text == "空柜子" and world.modal.options_box.get_child_count() == 1,"F02 returned cabinet cannot award again")
	await choose("close")
	await travel(1130,"go_street","street","from_tavern")
	await shot("F02-street")
	await walk_to(425)
	await tap(KEY_E)
	report.call(world.modal.body.text.contains("今日停业") and world.modal.options_box.get_child(0).get_meta("action") == "take_sign" and not world.model.has_item("closed_sign"),"F02-09 noticeboard clue and explicit F03 pickup choice")
	await choose("close")
	await walk_to(980)
	await tap(KEY_E)
	report.call(world.modal.heading.text.contains("守门人"),"F02-08 real gatekeeper dialogue")
	await choose("goto")
	report.call(world.modal.body.text.contains("今日停业"),"F02 gatekeeper alternative route clue")
	await choose("close")
	await walk_to(1150)
	await tap(KEY_E)
	report.call(world.modal.heading.text.contains("尚未放行") and world.model.scene_id == "street", "F02-09 town exit remains safely blocked")
	await choose("close")
	await travel(750,"go_office","office","from_street")
	await shot("F02-office")
	await walk_to(455)
	await tap(KEY_E)
	report.call(world.modal.body.text.contains("盖章"),"F02 office rules readable")
	await choose("close")
	await walk_to(825)
	await tap(KEY_E)
	await choose("brief_clerk")
	report.call(world.model.clerk_briefed and world.hud.objective.text.contains("指引完成") and world.model.has_item("blank_form"),"F02-08 real briefing complete without consuming form")
	await shot("F02-briefing")
	var pos: Vector2 = world.player.position
	report.call(not world.router.request_transition("street","from_office"),"F02-05 dialogue blocks direct travel")
	await key(KEY_D,true)
	await tap(KEY_E)
	await key(KEY_D,false)
	report.call(world.player.position == pos and world.model.scene_id == "office", "F02-05 dialogue blocks physical movement and E")
	await choose("close")
	await tap(KEY_E)
	report.call(world.modal.body.text.contains("已经记下"),"F02-08 NPC reflects briefing state")
	await choose("brief_clerk")
	report.call(world.model.clerk_briefed and world.model.inventory.get("blank_form") == 1,"F02-08 repeated real briefing idempotent")
	await choose("close")
	await tap(KEY_I)
	report.call(not world.router.request_transition("street","from_office"),"F02-05 inventory blocks travel")
	await choose("close")
	# Deferred router lock cannot be bypassed by repeated world events or API calls.
	report.call(world.router.request_transition("street","from_office"),"F02-04 first transition accepted")
	report.call(not world.router.request_transition("tavern","default") and world.player.input_locked,"F02-04 second transition rejected synchronously")
	await tap(KEY_E)
	await arrive("street","from_office")
	report.call(world.room_container.get_child_count() == 1 and world.get_node("Player") == world.player,"F02-04 one room and original player after spam")
	await failure_contracts()
	# Restart from a non-tavern room through the same verified router transaction.
	await travel(750,"go_office","office","from_street")
	await tap(KEY_I)
	await choose("confirm_reset")
	await choose("reset")
	await arrive("tavern","default")
	report.call(world.model.inventory.is_empty() and not world.model.clerk_briefed and not world.model.cabinet_open,"F02 restart from office clears all progress")
	# No application form is required to finish this branch's exploration goal.
	await travel(1130,"go_street","street","from_tavern")
	await travel(750,"go_office","office","from_street")
	await walk_to(825)
	await tap(KEY_E)
	await choose("brief_clerk")
	report.call(world.model.clerk_briefed and world.model.inventory.is_empty(),"F02 complete briefing from new game without form")
	if capture:
		for res in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			DisplayServer.window_set_size(res)
			await shot("F02-briefing-%dx%d" % [res.x,res.y])
		DisplayServer.window_set_size(Vector2i(1280,720))
		await frames()
	await choose("close")
	await travel(145,"go_street","street","from_office")
	await travel(145,"go_tavern","tavern","from_street")
	report.call(world.model.clerk_briefed and world.hud.objective.text.contains("指引完成"),"F02 briefing persists after return to tavern")
	await shot("F02-returned-tavern")
	await stop()
