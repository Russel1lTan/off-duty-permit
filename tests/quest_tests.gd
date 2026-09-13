extends "res://tests/navigation_tests.gd"

func quest_models() -> void:
	var m = preload("res://src/core/game_state_model.gd").new()
	report.call(not m.issue_permit() and not m.resolve_gate("permit") and not m.resolve_gate("closed_sign") and not m.complete_game() and not m.resolve_gate("invalid") and m.inventory.is_empty(),"F03-05 unmet transactions reject without effects")
	for first in ["permit","closed_sign"]:
		m.reset()
		m.grant_item_once("cabinet_key","barkeep_key")
		m.try_open_cabinet("key")
		m.collect_form()
		var notifications: Array = []
		var observer := func(): notifications.append([m.has_item("blank_form"),m.has_item("stamped_permit")])
		m.changed.connect(observer)
		report.call(m.issue_permit() and m.has_item("stamped_permit") and not m.has_item("blank_form"),"F03-01 atomic permit exchange " + first)
		report.call(notifications == [[false,true]],"F03 exchange emits only committed state " + first)
		m.changed.disconnect(observer)
		report.call(not m.issue_permit() and not m.collect_form(),"F03-06 no reissue or form respawn " + first)
		m.grant_item_once("closed_sign","noticeboard_sign")
		report.call(m.resolve_gate(first) and not m.quest_completed,"F03-04 first resolution does not end game " + first)
		var inventory: Dictionary = m.inventory.duplicate()
		report.call(not m.resolve_gate("permit") and not m.resolve_gate("closed_sign") and m.gate_method == first and m.inventory == inventory,"F03-04 first method immutable both tools " + first)
		report.call(m.has_item("stamped_permit") and m.has_item("closed_sign") == (first == "permit"),"F03-06 permit retained sign consumed only when used " + first)
		report.call(not m.grant_item_once("closed_sign","noticeboard_sign"),"F03-06 sign never respawns " + first)
		report.call(m.complete_game() and not m.complete_game(),"F03-06 ending transaction once " + first)
		m.reset()
		report.call(m.inventory.is_empty() and m.applied_effect_ids.is_empty() and not m.gate_resolved and not m.quest_completed and m.gate_method.is_empty(),"F03-08 reset all quest facts " + first)
	m.grant_item_once("closed_sign","noticeboard_sign")
	report.call(m.resolve_gate("closed_sign") and m.complete_game() and not m.cabinet_open and not m.clerk_briefed,"F03-03 no form or briefing prerequisite")

func pickup_sign() -> void:
	await walk_to(425)
	await tap(KEY_E)
	await choose("take_sign")
	await choose("close")
	report.call(world.model.has_item("closed_sign"),"F03 actual pickup sign")
	await tap(KEY_E)
	report.call(world.modal.options_box.get_child_count() == 1,"F03-06 actual noticeboard sign cannot respawn")
	await choose("close")

func permit_route(method: String, both_items: bool = false) -> void:
	await route(method)
	report.call(world.model.has_item("cabinet_key") == (method == "key"),"F03-02 selected tool only " + method)
	await travel(1130,"go_street","street","from_tavern")
	if both_items:
		await pickup_sign()
	await travel(750,"go_office","office","from_street")
	await walk_to(825)
	await tap(KEY_E)
	await choose("issue_permit")
	report.call(world.model.has_item("stamped_permit") and not world.model.has_item("blank_form") and not world.model.clerk_briefed,"F03-01 actual exchange without extra prerequisite " + method)
	await choose("close")
	await tap(KEY_E)
	report.call(world.modal.options_box.get_child_count() == 2 and world.modal.options_box.get_child(0).get_meta("action") == "close" and world.modal.options_box.get_child(1).get_meta("action") == "open_bonus_hint" and world.modal.body.text.contains("盖好了"),"F03-06 clerk cannot issue again")
	await choose("close")
	await travel(145,"go_street","street","from_office")
	await walk_to(980)
	await tap(KEY_E)
	await choose("show_permit")
	report.call(world.model.gate_method == "permit" and world.model.has_item("stamped_permit") and not world.model.quest_completed,"F03-01 real permit opens gate without ending")
	if both_items:
		report.call(world.model.has_item("closed_sign"),"F03-04 unused sign retained in real permit route")
	await choose("close")
	await tap(KEY_E)
	report.call(world.modal.heading.text == "已经放行" and world.modal.options_box.get_child_count() == 1,"F03-06 no alternative method after first resolution")
	await choose("close")
	await shot("F03-gate-permit-" + method)
	await travel(750,"go_office","office","from_street")
	await travel(145,"go_street","street","from_office")
	report.call(world.model.gate_resolved and world.model.gate_method == "permit","F03-07 resolved gate survives travel")

func sign_route() -> void:
	await travel(1130,"go_street","street","from_tavern")
	await pickup_sign()
	await walk_to(980)
	await tap(KEY_E)
	await choose("hang_sign")
	report.call(world.model.gate_method == "closed_sign" and not world.model.has_item("closed_sign") and not world.model.has_item("blank_form") and not world.model.clerk_briefed and not world.model.quest_completed,"F03-03 actual sign route without form briefing or auto-ending")
	await choose("close")
	report.call(world.room.get_node("gatekeeper").display_name.contains("停业牌"),"F03 departed guard prompt matches sign")
	await shot("F03-gate-closed-sign")
	await travel(750,"go_office","office","from_street")
	await travel(145,"go_street","street","from_office")
	report.call(world.model.gate_method == "closed_sign" and world.model.inventory.is_empty(),"F03-07 sign consumed and gate state persists across rooms")

func finish_route(method: String) -> void:
	await walk_to(1150)
	await tap(KEY_E)
	report.call(world.modal.heading.text.contains("已开放") and not world.model.quest_completed,"F03 exit still requires active leave choice")
	await choose("leave_town")
	report.call(world.ending.visible and world.model.quest_completed and world.ending.heading.text == ("结尾 / 依法下班" if method == "permit" else "结尾 / 全镇停业"),"F03 real ending " + method)
	var original: Vector2 = world.player.position
	var panel_id: int = world.ending.get_instance_id()
	await key(KEY_D,true)
	await tap(KEY_E)
	await tap(KEY_I)
	await tap(KEY_ESCAPE)
	await key(KEY_D,false)
	report.call(world.player.position == original and world.ending.visible and world.ending.get_instance_id() == panel_id and not world.modal.visible,"F03-08 ending blocks movement E inventory and Escape")
	report.call(not world.router.request_transition("office","default"),"F03 ending blocks direct travel")
	await shot("F03-ending-" + method)

func run(owner_tree: SceneTree, check: Callable) -> void:
	tree = owner_tree
	report = check
	capture = "--capture" in OS.get_cmdline_user_args()
	quest_models()
	await start()
	await permit_route("key",true)
	await finish_route("permit")
	await ending_failure_recovery()
	await choose("restart_ending")
	await arrive("tavern","default")
	report.call(not world.ending.visible and world.model.inventory.is_empty() and not world.model.gate_resolved and not world.model.quest_completed,"F03-08 ending restart clears same model and scene")
	await sign_route()
	await finish_route("closed_sign")
	if capture:
		for res in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			DisplayServer.window_set_size(res)
			await shot("F03-ending-sign-%dx%d" % [res.x,res.y])
		DisplayServer.window_set_size(Vector2i(1280,720))
		await frames()
	await stop()
	await start()
	await permit_route("crowbar")
	await finish_route("permit")
	await stop()

func run_exit(owner_tree: SceneTree, check: Callable) -> void:
	tree = owner_tree
	report = check
	await start()
	await sign_route()
	await finish_route("closed_sign")
	await tap(KEY_DOWN)
	report.call(world.ending.options_box.get_child(1).has_focus(),"exit button keyboard focused")
	# Return all route coroutines before the engine receives the exit key.
	tree.call_deferred("dispatch_exit")

func ending_failure_recovery() -> void:
	var original_router: Node = world.router
	var original_room: Node2D = world.room
	var fault := FaultRouter.new()
	tree.root.add_child(fault)
	fault.configure(world)
	world.router = fault
	await choose("restart_ending")
	report.call(world.modal.visible and world.model.quest_completed and world.room == original_room,"F03 restart load failure preserves ending progress")
	await choose("close")
	var restored: bool = world.ending.visible and not world.modal.visible and world.ending.options_box.get_child(0).has_focus()
	report.call(restored,"F03 failed restart error closes back to keyboard-usable ending")
	# Only repair the test fixture after a failed assertion so later cases can run.
	if not restored:
		world.modal.close_panel()
		world.ending.show_result(world.model.gate_method)
	world.router = original_router
	fault.queue_free()
	await frames()
