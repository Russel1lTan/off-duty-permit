extends RefCounted
const World = preload("res://src/world/world.tscn")
const Target = preload("res://src/interaction/interactable.gd")
var tree: SceneTree
var world: Node2D
var report: Callable
var capture: bool = false

func frames(count: int = 3) -> void:
	for i in count:
		await tree.physics_frame
		await tree.process_frame

func key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	await frames(2)

func tap(code: int) -> void:
	await key(code, true)
	await key(code, false)

func activate(button: Button, mouse: bool = false) -> void:
	if button.get_parent() == world.item_picker.list:
		world.item_picker.scroll.ensure_control_visible(button)
		await frames(3)
	if mouse:
		var point: Vector2 = tree.root.get_final_transform() * button.get_global_rect().get_center()
		for pressed in [true,false]:
			var event := InputEventMouseButton.new()
			event.position = point
			event.global_position = point
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = pressed
			Input.parse_input_event(event)
			await frames(2)
	else:
		button.grab_focus()
		await tap(KEY_ENTER)

func choose_item(id: String, mouse: bool = false) -> void:
	for button in world.item_picker.list.get_children():
		if button.get_meta("item_id","") == id:
			await activate(button,mouse)
			await activate(world.item_picker.use_button,mouse)
			return
	report.call(false,"item picker contains " + id)

func choose(action: String, mouse: bool = false) -> void:
	if action == "skill" and world.battle_active():
		await activate(world.battle_panel.options_box.get_node("skill"),mouse)
		for button in world.skills_panel.list.get_children():
			if button.get_meta("skill_id","") == "reasoned_appeal":
				await activate(button,mouse)
				await activate(world.skills_panel.action_button,mouse)
				return
		report.call(false,"default learned skill available")
		return
	if world.inventory_active():
		if action in ["close","confirm_reset"]:
			await activate(world.item_picker.close_button if action == "close" else world.item_picker.reset_button,mouse)
			return
	var panel: PanelContainer = world.battle_panel if world.battle_active() else (world.ending if world.ending.visible else world.modal)
	var found: Button = null
	for button in panel.options_box.get_children():
		if button.get_meta("action") == action:
			found = button
	if found == null:
		report.call(false, "visible option exists: " + action)
		return
	if mouse:
		var point: Vector2 = tree.root.get_final_transform() * found.get_global_rect().get_center()
		for pressed in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = point
			event.global_position = point
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = pressed
			Input.parse_input_event(event)
			await frames(2)
	else:
		# Navigate the real focused native Buttons using the default InputMap.
		for i in panel.options_box.get_child_count() + 1:
			if found.has_focus():
				break
			await tap(KEY_DOWN)
		report.call(found.has_focus(), "keyboard focus: " + action)
		await tap(KEY_ENTER)

func walk_point(point: Vector2) -> void:
	report.call(await preload("res://tests/ground_walk.gd").walk(self,point),"physical ground route to " + str(point))
func walk_target(id: String) -> void:
	var target: Node2D = world.room.target_by_id(id)
	if target == null:
		report.call(false,"ground target exists " + id)
		return
	await walk_point(target.get_access_points()[0])
	world.update_target()
	report.call(world.selector.target == target,"2D target reached " + id)
func walk_to(x: float) -> void:
	# Preserve F01–F12 business scripts; translate only their retired horizontal landmarks.
	var landmarks := {
		"tavern":{350:"barkeep",600:"toolbox",615:"toolbox",875:"cabinet",1130:"exit"},
		"street":{145:"to_tavern",425:"noticeboard",550:"noticeboard_back",750:"to_office",980:"gatekeeper",1150:"town_exit"},
		"office":{145:"to_street",455:"office_rules",825:"clerk",1145:"deadline_cabinet",610:"old_clothes_chest",320:"supply_drawer",990:"status_supplies"}}
	var id: String = landmarks[world.model.scene_id].get(int(x),"")
	if id.is_empty():
		report.call(false,"unmapped legacy landmark " + str(x))
		return
	await walk_target(id)

func shot(name: String) -> void:
	if not capture:
		return
	await frames(4)
	await RenderingServer.frame_post_draw
	var img: Image = tree.root.get_texture().get_image()
	var feature := "F01" if "--feature=F01" in OS.get_cmdline_user_args() else ("F02" if "--feature=F02" in OS.get_cmdline_user_args() else "F03")
	if "--feature=F04" in OS.get_cmdline_user_args():
		feature = "F04"
	if "--feature=F05" in OS.get_cmdline_user_args():
		feature = "F05"
	if "--feature=F06" in OS.get_cmdline_user_args():
		feature = "F06"
	if "--feature=F07" in OS.get_cmdline_user_args():
		feature = "F07"
	if "--feature=F08" in OS.get_cmdline_user_args():
		feature = "F08"
	if "--feature=F09" in OS.get_cmdline_user_args():
		feature = "F09"
	if "--feature=F10" in OS.get_cmdline_user_args():
		feature = "F10"
	if "--feature=F11" in OS.get_cmdline_user_args():
		feature = "F11"
	if "--feature=F12" in OS.get_cmdline_user_args():
		feature = "F12"
	if "--feature=F12.5" in OS.get_cmdline_user_args():
		feature = "F12_5"
	var directory: String = "res://artifacts/" + feature + "/visual"
	DirAccess.make_dir_recursive_absolute(directory)
	var result := img.save_png(directory + "/" + name + ".png")
	report.call(result == OK and not img.is_empty(), "viewport capture " + name)

func start() -> void:
	tree.root.get_node("GameState").model.reset()
	world = World.instantiate()
	world.start_with_title = false
	world.save_directory = "res://artifacts/unused-regression-save"
	tree.root.add_child(world)
	await frames()
	report.call(world.room.model == world.model and world.player.position == Vector2(110, 588), "actual world instantiation and shared state")

func stop() -> void:
	for code in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_E,KEY_I,KEY_ENTER,KEY_ESCAPE]:
		await key(code, false)
	world.queue_free()
	await frames()
	tree.root.get_node("GameState").model.reset()

func modal_block() -> void:
	var position: Vector2 = world.player.position
	var panel_id: int = world.modal.get_instance_id()
	var title: String = world.modal.heading.text
	await key(KEY_D, true)
	await frames(15)
	await tap(KEY_E)
	await tap(KEY_I)
	await key(KEY_D, false)
	report.call(world.player.position == position and world.player.velocity == Vector2.ZERO and world.modal.get_instance_id() == panel_id and world.modal.heading.text == title and not world.model.cabinet_open, "F01-06 dialogue blocks movement E and inventory replacement")
	await tap(KEY_ESCAPE)
	await key(KEY_D, true)
	await frames(6)
	await key(KEY_D, false)
	report.call(world.player.position.x > position.x and not world.modal.visible, "F01-07 close restores movement")

func route(method: String) -> void:
	await walk_to(350 if method == "key" else 600)
	await tap(KEY_E)
	report.call(world.modal.visible, "F01-09 proximity E opens interaction " + method)
	await choose("borrow_key" if method == "key" else "take_crowbar")
	await choose("close")
	await walk_to(875)
	await tap(KEY_E)
	await choose("open_" + method)
	report.call(world.model.cabinet_open and world.model.cabinet_method == method and not world.model.has_item("blank_form"), "F01-09 real route opened before collection " + method)
	await shot("F01-open-" + method)
	await choose("close")
	await shot("F01-cabinet-visible-" + method)
	await tap(KEY_E)
	await choose("collect_form")
	report.call(world.model.inventory.get("blank_form") == 1 and world.hud.objective.text.contains("完成"), "F01-09 complete actual route " + method)
	await choose("close")
	await tap(KEY_E)
	report.call(world.modal.options_box.get_child_count() == 1 and world.modal.heading.text == "空柜子", "F01-04 actual repeated cabinet has no reward option")
	await choose("close")

func run(owner_tree: SceneTree, check: Callable) -> void:
	tree = owner_tree
	report = check
	capture = "--capture" in OS.get_cmdline_user_args()
	await start()
	await shot("F01-room")
	await walk_to(875)
	await tap(KEY_E)
	report.call(world.modal.body.text.contains("锁住") and world.modal.options_box.get_child_count() == 1 and not world.model.cabinet_open, "F01-01 real locked cabinet")
	await modal_block()
	await tap(KEY_I)
	var pos: Vector2 = world.player.position
	await key(KEY_A, true)
	await tap(KEY_E)
	await frames(12)
	await key(KEY_A, false)
	report.call(world.player.position == pos and world.inventory_active() and world.model.inventory.is_empty(), "F01-06 inventory blocks movement and E")
	await tap(KEY_I)
	report.call(not world.modal.visible and not world.player.input_locked, "F01-07 I closes inventory")
	await stop()
	await start()
	await route("key")
	# Collect the second tool through mouse-driven native UI, after the key route.
	await walk_to(600)
	await tap(KEY_E)
	await choose("take_crowbar", true)
	report.call(world.model.has_item("crowbar") and world.model.cabinet_method == "key", "F01-05 mouse pickup second tool preserves method")
	await choose("close")
	await tap(KEY_E)
	report.call(world.modal.body.text.contains("空了") and world.model.inventory["crowbar"] == 1, "F01-04 real toolbox exhausted")
	await choose("close")
	await walk_to(350)
	await tap(KEY_E)
	await choose("borrow_key")
	report.call(world.model.inventory["cabinet_key"] == 1, "F01-04 real repeated borrowing")
	await choose("close")
	await tap(KEY_I)
	report.call(world.item_picker.list.get_child_count() == 3 and world.item_picker.list.get_child(0).text.contains("空白申请表 ×1") and world.item_picker.list.get_child(1).text.contains("柜子钥匙 ×1") and world.item_picker.list.get_child(2).text.contains("撬棍 ×1"), "inventory displays all names quantities and uses")
	if capture:
		for resolution in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080)]:
			DisplayServer.window_set_size(resolution)
			await shot("F01-inventory-%dx%d" % [resolution.x, resolution.y])
		DisplayServer.window_set_size(Vector2i(1280,720))
		await frames()
	await choose("confirm_reset")
	await choose("reset")
	report.call(world.model.inventory.is_empty() and not world.model.cabinet_open and world.player.position == Vector2(110,588) and not world.modal.visible and world.room.model == world.model, "F01-10 real UI reset restores scene and same model")
	# Both tools before opening: the second option must remain keyboard-selectable.
	await walk_to(350)
	await tap(KEY_E)
	await choose("borrow_key")
	await choose("close")
	await route("crowbar")
	await walk_to(1130)
	await tap(KEY_E)
	report.call(world.modal.heading.text == "前往街道" and world.modal.options_box.get_child(0).get_meta("action") == "go_street" and is_instance_valid(world.room), "F01 door still offers safe interaction; F02 travel is separate")
	await choose("close")
	await key(KEY_D, true)
	await frames(90)
	await key(KEY_D, false)
	report.call(world.player.position.x <= 1244.1 and world.player.position.x >= 1243.0, "F125-P01 right physical boundary")
	await key(KEY_A,true)
	await frames(4)
	await key(KEY_A,false)
	await walk_point(Vector2(1230,620))
	await key(KEY_A, true)
	await frames(330)
	await key(KEY_A, false)
	report.call(world.player.position.x >= 35.9 and world.player.position.x <= 37.0, "F125-P01 left physical boundary")
	await target_tests()
	await stop()

func target_tests() -> void:
	world.selector.current_room = null
	world.selector.target = null
	var a = Target.new()
	var b = Target.new()
	a.interaction_id = "a"
	b.interaction_id = "b"
	a.position = Vector2(400,620)
	b.position = Vector2(420,620)
	world.add_child(a)
	world.add_child(b)
	var origin := Vector2(410,620)
	var selected = world.selector.refresh(origin, [b,a])
	report.call(selected == a and a.highlighted and not b.highlighted, "F01-08 equal distance stable ID unique highlight")
	report.call(world.selector.refresh(Vector2(418,620), [a,b]) == b and not a.highlighted, "F01-08 nearest target wins")
	a.enabled = false
	report.call(world.selector.refresh(origin, [a,b]) == b and not a.highlighted, "F01-08 disabled target")
	b.queue_free()
	report.call(world.selector.refresh(origin, [a,b]) == null, "F01-08 queued deletion excluded")
	await frames()
	report.call(world.selector.refresh(origin, [a,b]) == null, "F01-08 freed reference safe")
	a.enabled = true
	report.call(world.selector.refresh(Vector2(900,620), [a]) == null and not a.highlighted, "F01-08 out of range")
	a.queue_free()
	await frames()
