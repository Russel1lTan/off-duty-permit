extends SceneTree

const Model = preload("res://src/core/game_state_model.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS ", label)
	else:
		failed += 1
		print("FAIL ", label)

func model_tests() -> void:
	var m = Model.new()
	check(not m.try_open_cabinet("key") and not m.try_open_cabinet("crowbar") and not m.cabinet_open, "F01-01 locked without tools")
	check(not m.collect_form() and m.inventory.is_empty(), "cannot collect through locked cabinet")
	for method in ["key", "crowbar"]:
		m.reset()
		var item: String = "cabinet_key" if method == "key" else "crowbar"
		var source: String = "barkeep_key" if method == "key" else "toolbox_crowbar"
		check(m.grant_item_once(item, source), "grant " + item)
		check(not m.grant_item_once(item, source) and m.inventory.get(item) == 1, "F01-04 repeated " + item)
		check(m.try_open_cabinet(method) and m.cabinet_open and m.cabinet_method == method, "F01-02/03 open " + method)
		check(not m.has_item("blank_form"), "opening does not automatically collect")
		check(m.collect_form() and m.inventory.get("blank_form") == 1, "F01-02/03 collect " + method)
		check(not m.collect_form() and m.inventory.get("blank_form") == 1, "F01-04 repeated form")
		m.grant_item_once("cabinet_key", "barkeep_key")
		m.grant_item_once("crowbar", "toolbox_crowbar")
		check(not m.try_open_cabinet("crowbar" if method == "key" else "key") and m.cabinet_method == method, "F01-05 first method immutable " + method)
	m.reset()
	check(m.inventory.is_empty() and not m.cabinet_open and not m.cabinet_loot_taken and m.cabinet_method.is_empty(), "F01-10 reset model")
	check(not m.grant_item_once("unknown", "barkeep_key") and not m.grant_item_once("blank_form", "barkeep_key"), "invalid grants rejected")
	check(not m.try_open_cabinet("magic") and m.inventory.is_empty(), "invalid method has no effects")

func both_tools_tests() -> void:
	for method in ["key", "crowbar"]:
		var m = Model.new()
		m.grant_item_once("cabinet_key", "barkeep_key")
		m.grant_item_once("crowbar", "toolbox_crowbar")
		check(m.try_open_cabinet(method) and not m.try_open_cabinet("crowbar" if method == "key" else "key") and m.cabinet_method == method, "F01-05 both tools before opening " + method)
		check(m.collect_form() and not m.collect_form() and m.inventory.size() == 3, "F01-05 both tools single reward " + method)

func run() -> void:
	model_tests()
	both_tools_tests()
	content_tests()
	await preload("res://tests/scene_tests.gd").new().run(self, check)
	if "--feature=F01" not in OS.get_cmdline_user_args():
		await preload("res://tests/navigation_tests.gd").new().run(self, check)
	if "--feature=F01" not in OS.get_cmdline_user_args() and "--feature=F02" not in OS.get_cmdline_user_args():
		await preload("res://tests/quest_tests.gd").new().run(self, check)
	if "--feature=F12.5" in OS.get_cmdline_user_args() or "--feature=F12" in OS.get_cmdline_user_args() or "--feature=F11" in OS.get_cmdline_user_args() or "--feature=F10" in OS.get_cmdline_user_args() or "--feature=F09" in OS.get_cmdline_user_args() or "--feature=F08" in OS.get_cmdline_user_args() or "--feature=F07" in OS.get_cmdline_user_args() or "--feature=F06" in OS.get_cmdline_user_args() or "--feature=F04" in OS.get_cmdline_user_args() or "--feature=F05" in OS.get_cmdline_user_args():
		await preload("res://tests/save_tests.gd").new().run(self, check)
	if "--feature=F12.5" in OS.get_cmdline_user_args() or "--feature=F12" in OS.get_cmdline_user_args() or "--feature=F11" in OS.get_cmdline_user_args() or "--feature=F10" in OS.get_cmdline_user_args() or "--feature=F09" in OS.get_cmdline_user_args() or "--feature=F08" in OS.get_cmdline_user_args() or "--feature=F07" in OS.get_cmdline_user_args() or "--feature=F06" in OS.get_cmdline_user_args() or "--feature=F05" in OS.get_cmdline_user_args():
		await preload("res://tests/release_tests.gd").new().run(self, check)
	if "--feature=F12.5" in OS.get_cmdline_user_args() or "--feature=F12" in OS.get_cmdline_user_args() or "--feature=F11" in OS.get_cmdline_user_args() or "--feature=F10" in OS.get_cmdline_user_args() or "--feature=F09" in OS.get_cmdline_user_args() or "--feature=F08" in OS.get_cmdline_user_args() or "--feature=F07" in OS.get_cmdline_user_args() or "--feature=F06" in OS.get_cmdline_user_args():
		await preload("res://tests/battle_tests.gd").new().run(self, check)
	if "--feature=F12.5" in OS.get_cmdline_user_args() or "--feature=F12" in OS.get_cmdline_user_args() or "--feature=F11" in OS.get_cmdline_user_args() or "--feature=F10" in OS.get_cmdline_user_args() or "--feature=F09" in OS.get_cmdline_user_args() or "--feature=F08" in OS.get_cmdline_user_args() or "--feature=F07" in OS.get_cmdline_user_args():
		await preload("res://tests/battle_ui_tests.gd").new().run(self,check)
	if "--feature=F12.5" in OS.get_cmdline_user_args() or "--feature=F12" in OS.get_cmdline_user_args() or "--feature=F11" in OS.get_cmdline_user_args() or "--feature=F10" in OS.get_cmdline_user_args() or "--feature=F09" in OS.get_cmdline_user_args() or "--feature=F08" in OS.get_cmdline_user_args():
		await preload("res://tests/f08_tests.gd").new().run(self,check)
	if "--feature=F12.5" in OS.get_cmdline_user_args() or "--feature=F12" in OS.get_cmdline_user_args() or "--feature=F11" in OS.get_cmdline_user_args() or "--feature=F10" in OS.get_cmdline_user_args() or "--feature=F09" in OS.get_cmdline_user_args():
		await preload("res://tests/f09_tests.gd").new().run(self,check)
	if "--feature=F12.5" in OS.get_cmdline_user_args() or "--feature=F12" in OS.get_cmdline_user_args() or "--feature=F11" in OS.get_cmdline_user_args() or "--feature=F10" in OS.get_cmdline_user_args():
		await preload("res://tests/f10_tests.gd").new().run(self,check)
	if "--feature=F12.5" in OS.get_cmdline_user_args() or "--feature=F12" in OS.get_cmdline_user_args() or "--feature=F11" in OS.get_cmdline_user_args():
		await preload("res://tests/f11_tests.gd").new().run(self,check)
	if "--feature=F12.5" in OS.get_cmdline_user_args() or "--feature=F12" in OS.get_cmdline_user_args():
		await preload("res://tests/f12_tests.gd").new().run(self,check)
	if "--feature=F12.5" in OS.get_cmdline_user_args():
		await preload("res://tests/f12_5_tests.gd").new().run(self,check)
	print("SUMMARY passed=", passed, " failed=", failed)
	quit(1 if failed > 0 or passed == 0 else 0)


func content_tests() -> void:
	var items = JSON.parse_string(FileAccess.get_file_as_string("res://content/items.json"))
	var nodes = JSON.parse_string(FileAccess.get_file_as_string("res://content/dialogues/barkeep.json"))
	check(items is Dictionary and items.size() == 16, "content item catalog")
	for id in items:
		check(items[id].name is String and not items[id].use.is_empty(), "content item description " + id)
	check(nodes is Dictionary and nodes.has("start"), "content dialogue start")
	for id in nodes:
		var node: Dictionary = nodes[id]
		var valid: bool = not node.speaker.is_empty() and not node.text.is_empty() and not node.options.is_empty()
		for option in node.options:
			valid = valid and option.action in ["close", "goto", "borrow_key", "supplies", "rest", "work_kit", "organize_supplies"] and not option.text.is_empty()
			if option.has("next"):
				valid = valid and nodes.has(option.next)
			if option.has("item_id"):
				valid = valid and items.has(option.item_id)
		check(valid, "content node/actions/references " + id)
	for action in ["move_left", "move_right", "interact", "inventory", "ui_accept", "ui_cancel"]:
		check(InputMap.has_action(action) and not InputMap.action_get_events(action).is_empty(), "InputMap " + action)
