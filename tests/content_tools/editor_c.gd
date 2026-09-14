@tool
extends EditorPlugin
var errors := 0
var dock: Control
var panel
func _enter_tree() -> void:
	if "--ct-c-ui" in OS.get_cmdline_user_args() or "--ct-c-authoring" in OS.get_cmdline_user_args() or "--ct-c-selector" in OS.get_cmdline_user_args() or "--ct-c-layout" in OS.get_cmdline_user_args() or "--ct-c-reparent" in OS.get_cmdline_user_args() or "--ct-c-safety" in OS.get_cmdline_user_args() or "--ct-c-snapshot" in OS.get_cmdline_user_args(): call_deferred("run")
func frames(count: int = 3) -> void:
	for i in count: await get_tree().process_frame
func key(code: int, unicode: int = 0, ctrl: bool = false) -> void:
	for pressed in [true,false]:
		var event = InputEventKey.new()
		event.keycode = code; event.physical_keycode = code; event.unicode = unicode; event.pressed = pressed; event.ctrl_pressed = ctrl
		dock.get_viewport().push_input(event,true)
		await frames(2)
func reveal(control: Control) -> void:
	var parent = control.get_parent()
	while parent:
		if parent is ScrollContainer: parent.ensure_control_visible(control)
		parent = parent.get_parent()
	await frames()
func type_into(id: String, text: String) -> void:
	var control = find_control(id)
	await reveal(control); control.grab_focus(); await frames(); await key(KEY_A,0,true)
	for ch in text: await key(0,ch.unicode_at(0))
	expect(control.text == text,"input "+id+" expected="+text+" actual="+control.text)
func click(id: String) -> void:
	var control = find_control(id)
	await reveal(control); control.grab_focus(); await frames(); await key(KEY_ENTER); await frames(8)
	print("UI_CLICK ",id," ",panel.message.text if panel != null else dock.find_child("Result",true,false).text)
func find_control(id: String) -> Control:
	return panel.controls[id] if panel != null else dock.find_child(id,true,false)
func tab(index: int) -> void:
	var tabs = dock.get_child(1)
	tabs.current_tab = index
	panel = tabs.get_tab_control(index).get_child(0).get_child(0) if index >= 5 else null
	await frames(5)
func select(id: String, metadata: String) -> void:
	var control = find_control(id) as OptionButton
	var index := -1
	for i in control.item_count:
		if str(control.get_item_metadata(i)) == metadata or control.get_item_text(i) == metadata: index = i
	if index < 0: expect(false,"missing dropdown "+id+" "+metadata); return
	await reveal(control); control.grab_focus(); await frames(); await key(KEY_SPACE)
	print("SELECT_BEFORE ",id," selected=",control.selected," target=",index," visible=",control.is_visible_in_tree()," focus=",control.has_focus()," popup=",control.get_popup().visible)
	control.item_selected.connect(func(i): print("SELECT_SIGNAL ",id," index=",i," metadata=",control.get_item_metadata(i)),CONNECT_ONE_SHOT)
	control.get_popup().set_focused_item(index)
	var output := []
	var code = OS.execute("pwsh",PackedStringArray(["-NoProfile","-File",ProjectSettings.globalize_path("res://tests/content_tools/native_select.ps1"),"-Index","0","-EditorPid",str(OS.get_process_id())]),output,true,false)
	print("SELECT_NATIVE exit=",code," output=",output)
	await frames(8)
	expect(code == 0 and control.selected == index,"native dropdown "+id+" "+metadata)
func expect(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors += 1
func run() -> void:
	await get_tree().create_timer(3).timeout
	dock = get_tree().get_first_node_in_group("content_tools_dock")
	if dock == null: push_error("missing dock"); get_tree().quit(1); return
	var parent = dock.get_parent()
	while parent:
		if parent is TabContainer:
			for i in parent.get_tab_count():
				if parent.get_tab_control(i) == dock or parent.get_tab_control(i).is_ancestor_of(dock): parent.current_tab = i
		parent = parent.get_parent()
	var tabs = dock.get_child(1)
	tabs.current_tab = 5
	panel = tabs.get_tab_control(5).get_child(0).get_child(0)
	get_editor_interface().get_base_control().get_window().size = Vector2i(1920,1080)
	await frames(10)
	if "--ct-c-snapshot" in OS.get_cmdline_user_args():
		await snapshot_checks()
		print("EDITOR_C_SNAPSHOT errors=",errors)
		get_tree().quit(1 if errors else 0); return
	if "--ct-c-safety" in OS.get_cmdline_user_args():
		await safety_checks()
		print("EDITOR_C_SAFETY errors=",errors)
		get_tree().quit(1 if errors else 0); return
	if "--ct-c-reparent" in OS.get_cmdline_user_args():
		expect(is_instance_valid(panel.doc.undo),"history alive before reparent")
		var original_parent = panel.get_parent()
		original_parent.remove_child(panel); original_parent.add_child(panel)
		expect(is_instance_valid(panel.doc.undo),"history alive after reparent")
		var dialogue_panel = tabs.get_tab_control(4).get_child(0).get_child(0)
		expect(is_instance_valid(dialogue_panel.current.undo),"B history alive before reparent")
		var dialogue_parent = dialogue_panel.get_parent()
		dialogue_parent.remove_child(dialogue_panel); dialogue_parent.add_child(dialogue_panel)
		expect(is_instance_valid(dialogue_panel.current.undo),"B history alive after reparent")
		print("C_REPARENT errors=",errors)
		get_tree().quit(1 if errors else 0); return
	if "--ct-c-layout" in OS.get_cmdline_user_args():
		await layout_checks()
		print("EDITOR_C_LAYOUT errors=",errors)
		get_tree().quit(1 if errors else 0); return
	if "--ct-c-selector" in OS.get_cmdline_user_args():
		await tab(6); await select("definitions","dev_lab_dummy_02")
		print("SELECTOR_ONLY errors=",errors)
		get_tree().quit(1 if errors else 0); return
	if "--ct-c-authoring" in OS.get_cmdline_user_args():
		await authoring()
		print("EDITOR_C_AUTHORING errors=",errors)
		get_tree().quit(1 if errors else 0)
		return
	await type_into("new_id","dev_ui_probe")
	await click("new")
	await type_into("name","纸包练习员")
	await type_into("hp","24")
	await click("save")
	var path = "res://examples/content_authoring/combat/enemies.json"
	var data = preload("res://src/content/authoring_catalog.gd").read(path)
	expect(data.has("dev_ui_probe") and data.dev_ui_probe.name == "纸包练习员" and data.dev_ui_probe.hp == 24,"C01 actual UI writes authoritative file")
	await click("reload")
	expect(panel.doc.data == data,"C01 reopens disk document")
	await frames(5)
	get_editor_interface().get_base_control().get_viewport().get_texture().get_image().save_png("res://artifacts/c-editor-enemy.png")
	print("EDITOR_C_PROBE errors=",errors)
	get_tree().quit(1 if errors else 0)
func authoring() -> void:
	await type_into("new_id","dev_paper_dummy"); await click("new")
	await type_into("name","纸包练习员"); await type_into("hp","24"); await type_into("attack_power","4")
	await click("save")
	expect(panel.doc.state() == "CLEAN","C32 enemy UI saved")
	await reveal(find_control("visual_id")); await frames(5)
	get_editor_interface().get_base_control().get_viewport().get_texture().get_image().save_png("res://artifacts/c-authoring-enemy.png")
	await tab(6)
	await type_into("arena_new_id","dev_indoor_arena"); await click("new_arena"); await frames(60)
	await type_into("arena_title","纸包练习室")
	await type_into("player_x","340"); await type_into("enemy_x","930"); await click("apply_arena")
	expect(get_editor_interface().get_edited_scene_root().get_node("PlayerFoot").position.x == 340,"C32 arena UI changes scene anchor")
	for i in [1,2]:
		var id = "dev_lab_dummy_0%d" % i
		await type_into("new_id",id); await click("new")
		await type_into("name","纸包挑战%d" % i)
		await select("enemy_id","dev_paper_dummy"); await select("arena_id","dev_indoor_arena")
		await type_into("xp","7" if i == 1 else "11")
		await select("item_id","cool_tea"); await click("save")
		expect(panel.doc.state() == "CLEAN","C32 encounter UI saved "+id)
	await tab(1)
	await type_into("room_id","dev_combat_lab"); await type_into("room_name","战斗制作练习室")
	await type_into("room_path","res://examples/content_authoring/dev_combat_lab.tscn")
	await click("new_room"); await frames(60)
	expect(get_editor_interface().get_edited_scene_root().get("room_id") == "dev_combat_lab","C32 A room created by UI")
	await tab(6)
	for i in [1,2]:
		await select("definitions","dev_lab_dummy_0%d" % i)
		await type_into("placement_id","dummy_%d" % i)
		await type_into("placement_x","300" if i == 1 else "900")
		await type_into("placement_y","450"); await click("place")
		expect(get_editor_interface().get_edited_scene_root().get_node_or_null("dummy_%d"%i) != null,"C32 encounter node placed")
	await tab(2)
	await select("template","NPC"); await type_into("placement_id","lab_rest")
	await type_into("placement_npc","barkeep")
	# Definition binding uses the existing A scope; set formal scope through its UI first.
	await tab(0); await select("scope","正式定义")
	await tab(2); await click("insert")
	await type_into("foot_x","600"); await type_into("foot_y","450"); await click("position_node")
	await tab(1); await click("candidate"); await click("publish")
	var result = dock.find_child("Result",true,false).get_meta("result",{})
	expect(result.get("ok",false),"C32 room with two encounters published")
	var rooms = preload("res://src/content/authoring_catalog.gd").read("res://examples/content_authoring/rooms.json")
	expect(rooms.has("dev_combat_lab"),"C32 scene registry persists")
	await frames(8)
	get_editor_interface().get_base_control().get_viewport().get_texture().get_image().save_png("res://artifacts/c-authoring-room.png")
func mouse(point: Vector2, down: bool, button: bool = false) -> void:
	var event: InputEvent
	if button: event = InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = down
	else: event = InputEventMouseMotion.new()
	event.position = point; event.global_position = point; event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	dock.get_viewport().push_input(event,true); await frames(4)
func safety_checks() -> void:
	const Repo = preload("res://src/content/content_repository.gd")
	for pair in [[5,"dev_paper_dummy"],[6,"dev_lab_dummy_01"]]:
		await tab(pair[0]); await select("definitions",pair[1])
		var path: String = panel.doc.path
		var original = FileAccess.get_file_as_string(path)
		await type_into("name","未保存安全草稿")
		await click("undo"); expect(panel.doc.data[pair[1]].name != "未保存安全草稿","C24 UI undo")
		await click("redo"); expect(panel.doc.data[pair[1]].name == "未保存安全草稿","C24 UI redo")
		await click("reload"); await click("restore")
		expect(panel.doc.data[pair[1]].name == "未保存安全草稿" and FileAccess.get_file_as_string(path) == original,"C24 UI draft recovery without disk write")
		var external = JSON.parse_string(original); external[pair[1]].name = "外部编辑"
		Repo.new()._write(path,JSON.stringify(external))
		await click("save")
		expect(panel.message.text.contains("CONFLICT") and panel.doc.data[pair[1]].name == "未保存安全草稿","C24 UI conflict retains draft")
		expect(Repo.Catalog.read(path)[pair[1]].name == "外部编辑","C24 external version preserved")
		Repo.new()._write(path,original)
		await click("reload"); await select("definitions",pair[1])
		await type_into("name","失败草稿")
		for fault in ["write","replace"]:
			panel.doc.repo.fault = fault; await click("save")
			expect(panel.message.text.contains("IO_ERROR") and FileAccess.get_file_as_string(path) == original,"C24 UI "+fault+" preserves original")
		panel.doc.repo.fault = ""; await click("reload")
	await tab(5); await select("definitions","dev_paper_dummy")
	await type_into("new_id","dev_copy_probe"); await click("copy")
	expect(panel.doc.data.has("dev_copy_probe"),"C02 UI copy new ID")
	await click("copy"); expect(panel.message.text.contains("DUPLICATE_ID"),"C02 UI duplicate refused")
	await click("reload")
func snapshot_checks() -> void:
	const Catalog = preload("res://src/content/authoring_catalog.gd")
	await tab(5); await select("definitions","dev_paper_dummy")
	var before_hash = FileAccess.get_sha256(panel.doc.path)
	await click("preview")
	var first = panel.plugin.launcher.sessions.values()[-1]
	await get_tree().create_timer(4).timeout
	var first_observed = Catalog.read(first.directory+"/logs/observed.json")
	expect(first_observed.get("active",false) and first_observed.get("max_hp",0) == 24,"C25 first actual preview battle HP24")
	# Return to the observed blank editor toolbar before opening a native popup.
	# Focusing a popup while another process owns the foreground is not a user selection.
	var focus_output := []
	var focus_code = OS.execute("pwsh",PackedStringArray(["-NoProfile","-File",ProjectSettings.globalize_path("res://tests/content_tools/native_drag.ps1"),"-EditorPid",str(OS.get_process_id()),"-FromX","800","-FromY","12","-ToX","800","-ToY","12"]),focus_output,true,false)
	expect(focus_code == 0,"C25 native mouse returns to editor toolbar")
	await frames(5)
	await type_into("hp","35")
	await select("status_id","bureaucracy")
	await type_into("every","2")
	await frames(10)
	var still = Catalog.read(first.directory+"/logs/observed.json")
	expect(still.get("max_hp",0) == 24 and still.get("actions",[]).is_empty(),"C25 live battle snapshot unchanged after UI edits")
	await click("preview")
	var second = panel.plugin.launcher.sessions.values()[-1]
	await get_tree().create_timer(4).timeout
	var next = Catalog.read(second.directory+"/logs/observed.json")
	expect(next.get("active",false) and next.get("max_hp",0) == 35 and next.get("actions",[]).size() == 1,"C25 new actual preview receives edited HP/actions")
	expect(first.session_id != second.session_id and FileAccess.get_sha256(panel.doc.path) == before_hash,"C25 draft preview independent and source unchanged")
	for session in [first,second]:
		expect(panel.plugin.launcher.stop(session.session_id).ok,"G08 cooperative stop owned preview")
	await get_tree().create_timer(2).timeout
	for session in [first,second]: expect(not OS.is_process_running(session.pid),"G08 owned preview exited")
	await click("reload")
func layout_checks() -> void:
	var window = get_editor_interface().get_base_control().get_window()
	await tab(5); await select("definitions","dev_paper_dummy")
	for size in [Vector2i(1280,720),Vector2i(1920,1080)]:
		window.size = size; await frames(10); await reveal(find_control("visual_id"))
		print("C_EDITOR_ACTUAL_SIZE ",window.size)
		RenderingServer.force_draw(); window.get_texture().get_image().save_png("res://artifacts/c-editor-"+str(size.x)+".png")
	var tabs_parent = dock.get_parent().get_parent() as TabContainer
	tabs_parent.current_tab = dock.get_parent().get_index()
	var popup = tabs_parent.get_popup()
	var corner = tabs_parent.get_global_rect().position+Vector2(tabs_parent.size.x-14,14)
	await mouse(corner,false); await mouse(corner,true,true); await mouse(corner,false,true); await frames(10)
	var float_button: Button
	for child in popup.find_children("*","Button",true,false):
		if child.text == "Make Floating": float_button = child
	if not popup.visible or float_button == null: expect(false,"floating menu visible"); return
	var point = Vector2(popup.position)+float_button.get_global_rect().get_center()
	OS.create_process("pwsh",PackedStringArray(["-NoProfile","-WindowStyle","Hidden","-File",ProjectSettings.globalize_path("res://tests/content_tools/native_drag.ps1"),"-EditorPid",str(OS.get_process_id()),"-FromX",str(int(point.x)),"-FromY",str(int(point.y)),"-ToX",str(int(point.x)),"-ToY",str(int(point.y)),"-ScreenCoords"]))
	await get_tree().create_timer(5.0).timeout
	var floating = dock.get_window()
	expect(floating != window,"C26 native dock floating")
	if floating != window:
		floating.size = Vector2i(660,900); await frames(10)
		expect(is_instance_valid(panel.doc.undo),"C24 floating keeps document history alive")
		RenderingServer.force_draw(); floating.get_texture().get_image().save_png("res://artifacts/c-editor-floating.png")
		print("C_FLOAT_ACTUAL_SIZE ",floating.size)
		floating.close_requested.emit(); await frames(10)
		expect(is_instance_valid(panel.doc.undo),"C24 redocking keeps document history alive")
