@tool
extends VBoxContainer
const Doc = preload("res://addons/project_content_tools/combat/document.gd")
const Contract = preload("res://src/content/combat_contract.gd")
const Repo = preload("res://src/content/content_repository.gd")
var plugin: EditorPlugin
var kind := "enemies"
var documents := {}
var doc: RefCounted
var controls := {}
var filling := false
var message: Label
func field(key: String, title: String, value: String = "") -> LineEdit:
	var label = Label.new(); label.text = title; add_child(label)
	var input = LineEdit.new(); input.name = key; input.text = value; input.select_all_on_focus = true; add_child(input); controls[key] = input
	return input
func choice(key: String, title: String, values: Array) -> OptionButton:
	var label = Label.new(); label.text = title; add_child(label)
	var input = OptionButton.new(); input.name = key; input.fit_to_longest_item = false; add_child(input); controls[key] = input
	for value in values: input.add_item(str(value)); input.set_item_metadata(input.item_count-1,value)
	return input
func button(key: String, title: String, action: Callable) -> void:
	var b = Button.new(); b.name = key; b.text = title; b.pressed.connect(action); add_child(b); controls[key] = b
func value(key: String) -> String:
	var c = controls[key]
	return str(c.get_selected_metadata()) if c is OptionButton else c.text
func report(result: Dictionary) -> void:
	message.text = result.code+" · "+result.message
	for issue in result.get("issues",[]): message.text += "\n"+issue.message
func setup(owner_plugin: EditorPlugin, type: String) -> void:
	plugin = owner_plugin; kind = type
	choice("scope","编辑范围",["制作样例","正式定义"]).item_selected.connect(func(_i): switch_document())
	choice("definitions","已有定义",[]).item_selected.connect(func(i): doc.selected = controls.definitions.get_item_metadata(i); fill())
	field("new_id","新建 / 复制的新ID")
	button("new","新建",func(): report(doc.create(value("new_id"),default_definition())))
	button("copy","复制选中定义（分配独立身份）",func(): if doc.data.has(doc.selected): report(doc.create(value("new_id"),doc.data[doc.selected])))
	field("name","显示名字").text_changed.connect(func(_v): edited())
	if kind == "enemies":
		var preview = Control.new(); preview.custom_minimum_size = Vector2(240,220); add_child(preview)
		var actor = preload("res://src/battle/presentation/battle_actor_view.tscn").instantiate(); actor.position = Vector2(120,210); preview.add_child(actor); controls.actor_preview = actor
		choice("visual_id","外观",["deadline_cabinet","worker","paper_dummy"]).item_selected.connect(func(_i): edited())
		field("visual_scene","自定义无脚本二维视觉场景（留空用上方外观）").text_changed.connect(func(_v): edited())
		for entry in [["hp","最大HP"],["attack_power","普通攻击原始伤害"],["defense","防御"]]: field(entry[0],entry[1]).text_changed.connect(func(_v): edited())
		choice("status_id","附加状态（周期行动）",[""]+Repo.Catalog.read("res://content/statuses.json").keys()).item_selected.connect(func(_i): edited())
		field("first","首次行动序号","2").text_changed.connect(func(_v): edited())
		field("every","每N次行动（N至少1）","2").text_changed.connect(func(_v): edited())
	else:
		choice("enemy_id","敌人",[]).item_selected.connect(func(_i): edited())
		choice("arena_id","舞台",[]).item_selected.connect(func(_i): edited())
		choice("condition","可挑战条件",Repo.Catalog.CONDITIONS).item_selected.connect(func(_i): edited())
		choice("reward_mode","奖励归属",["standalone_once","objective","practice"]).item_selected.connect(func(_i): edited())
		field("reward_source","稳定来源（复制会重新分配）").text_changed.connect(func(_v): edited())
		controls.reward_source.editable = false
		field("xp","普通奖励XP").text_changed.connect(func(_v): edited())
		choice("item_id","普通掉落物品",[""]+Repo.Catalog.read("res://content/items.json").keys()).item_selected.connect(func(_i): edited())
		for entry in [["min_qty","最少数量"],["max_qty","最多数量"],["chance_bp","概率/10000"]]: field(entry[0],entry[1]).text_changed.connect(func(_v): edited())
		field("objective_id","目标ID").text_changed.connect(func(_v): edited())
		field("method_id","目标combat方法ID").text_changed.connect(func(_v): edited())
	button("save","校验并安全保存",func(): report(doc.save()); plugin.get_editor_interface().get_resource_filesystem().scan())
	button("undo","撤销草稿",func(): doc.undo.undo())
	button("redo","重做草稿",func(): doc.undo.redo())
	button("reload","重载磁盘（保留恢复副本）",reload_document)
	button("restore","恢复未保存草稿",func(): report(doc.restore()))
	button("preview","启动当前草稿隔离战斗",start_preview)
	if kind == "encounters":
		field("arena_new_id","新舞台ID")
		button("new_arena","从所选舞台创建独立场景",create_arena)
		field("arena_title","当前舞台标题")
		for entry in [["player_x","玩家脚点X","370"],["player_y","玩家脚点Y","420"],["enemy_x","敌人脚点X","900"],["enemy_y","敌人脚点Y","422"]]: field(entry[0],entry[1],entry[2])
		button("apply_arena","应用当前舞台标题 / 站位（场景撤销）",apply_arena)
		field("placement_id","新遭遇摆放ID")
		field("placement_x","摆放脚点X","500")
		field("placement_y","摆放脚点Y","450")
		button("place","放入当前房间（场景撤销）",place_encounter)
	message = Label.new(); message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(message)
	var raw = TextEdit.new(); raw.editable = false; raw.custom_minimum_size.y = 160; raw.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY; add_child(raw); controls.raw = raw
	switch_document()
func default_definition() -> Dictionary:
	if kind == "enemies": return {"id":"","name":"新敌人","hp":24,"attack_power":4,"defense":0,"visual_id":"paper_dummy","status_actions":[]}
	return {"id":"","name":"新遭遇","enemy_id":"deadline_cabinet","arena_id":"office","condition":"always","reward_mode":"standalone_once","reward_source":"","victory_resolution":{},"reward":{"xp":0,"drops":[]}}
func switch_document() -> void:
	var path = (Contract.DEV if controls.scope.selected == 0 else "res://content/")+kind+".json"
	if not documents.has(path):
		var next = Doc.new()
		var result = next.open(path)
		if not result.ok: next.dispose(); report(result); return
		documents[path] = next
		next.changed.connect(fill)
	doc = documents[path]
	fill()
func reload_document() -> void:
	doc.recover(); documents.erase(doc.path); doc.dispose(); switch_document()
func select_value(key: String, selected: Variant) -> void:
	var input = controls[key]
	for i in input.item_count:
		if input.get_item_metadata(i) == selected: input.select(i); return
	input.select(-1)
func fill() -> void:
	if doc == null or filling: return
	filling = true
	controls.definitions.clear()
	for id in doc.data: controls.definitions.add_item(id); controls.definitions.set_item_metadata(controls.definitions.item_count-1,id)
	select_value("definitions",doc.selected)
	var d = doc.data.get(doc.selected,default_definition())
	controls.name.text = d.get("name",d.get("id",""))
	if kind == "enemies":
		select_value("visual_id",d.get("visual_id","paper_dummy"))
		controls.actor_preview.visual_id = d.get("visual_id","paper_dummy")
		controls.visual_scene.text = d.get("visual_scene","")
		controls.actor_preview.visual_scene = d.get("visual_scene","")
		for key in ["hp","attack_power","defense"]: controls[key].text = str(d.get(key,0))
		var rules = d.get("status_actions",[])
		var rule = rules[0] if not rules.is_empty() else {}
		select_value("status_id",rule.get("status_id",""))
		controls.first.text = str(rule.get("first",2)); controls.every.text = str(rule.get("every",2))
	else:
		var registry = Contract.catalog_for(doc.path,doc.data)
		for pair in [["enemy_id","enemies"],["arena_id","arenas"]]:
			controls[pair[0]].clear()
			for id in registry.get(pair[1]): controls[pair[0]].add_item(id); controls[pair[0]].set_item_metadata(controls[pair[0]].item_count-1,id)
		for key in ["enemy_id","arena_id","condition","reward_mode"]: select_value(key,d.get(key,"always" if key == "condition" else "standalone_once"))
		controls.reward_source.text = d.get("reward_source","")
		var reward = d.get("reward",registry.rewards.get(d.get("reward_source",""),{"xp":0,"drops":[]}))
		controls.xp.text = str(reward.xp)
		var drop = reward.drops[0] if not reward.drops.is_empty() else {}
		select_value("item_id",drop.get("item_id",""))
		for key in ["min_qty","max_qty","chance_bp"]: controls[key].text = str(drop.get(key,10000 if key == "chance_bp" else 1))
		controls.objective_id.text = d.get("victory_resolution",{}).get("objective_id","")
		controls.method_id.text = d.get("victory_resolution",{}).get("method_id","")
	controls.raw.text = JSON.stringify(d,"  ")
	message.text = doc.path+"\n"+doc.state()+" · 奖励仅由遭遇或目标拥有；敌人旧奖励字段保留但不叠加。"
	filling = false
func number(key: String) -> Variant:
	var text: String = controls[key].text
	return text.to_float() if text.is_valid_float() else text
func edited() -> void:
	if filling or doc == null or not doc.data.has(doc.selected): return
	var next = doc.data.duplicate(true)
	var d = next[doc.selected]
	d.name = value("name")
	if kind == "enemies":
		d.visual_id = value("visual_id")
		d.visual_scene = value("visual_scene")
		for key in ["hp","attack_power","defense"]: d[key] = number(key)
		# The visible row edits only the first rule; all later/unknown fields survive.
		var rules: Array = d.get("status_actions",[]).duplicate(true)
		if value("status_id").is_empty():
			if not rules.is_empty(): rules.remove_at(0)
		else:
			var rule = rules[0] if not rules.is_empty() else {"practice_only":false}
			rule.merge({"status_id":value("status_id"),"first":number("first"),"every":number("every")},true)
			if rules.is_empty(): rules.append(rule)
		d.status_actions = rules
	else:
		for key in ["enemy_id","arena_id","condition","reward_mode"]: d[key] = value(key)
		d.reward_source = value("reward_source") if d.reward_mode == "standalone_once" else ""
		d.victory_resolution = {"kind":"objective","objective_id":value("objective_id"),"method_id":value("method_id")} if d.reward_mode == "objective" else {}
		if d.reward_mode == "standalone_once":
			var registry = Contract.catalog_for(doc.path,doc.data)
			var reward = d.get("reward",registry.rewards.get(d.reward_source,{"xp":0,"drops":[]})).duplicate(true)
			reward.xp = number("xp")
			if value("item_id").is_empty(): reward.drops = []
			else:
				var drop = reward.drops[0] if not reward.drops.is_empty() else {}
				drop.item_id = value("item_id")
				for key in ["min_qty","max_qty","chance_bp"]: drop[key] = number(key)
				if reward.drops.is_empty(): reward.drops.append(drop)
			d.reward = reward
		else: d.erase("reward")
	# A keystroke updates the model without resetting the active LineEdit caret.
	# Undo/redo and document selection still refresh every control through changed.
	filling = true
	doc.edit(next,"编辑战斗定义")
	filling = false
	controls.raw.text = JSON.stringify(d,"  ")
	message.text = doc.path+"\n"+doc.state()
func start_preview() -> void:
	var data = preload("res://src/content/battle_preview.gd").bundle()
	data[kind].merge(doc.data,true)
	var target = doc.selected
	if kind == "enemies":
		target = "dev_enemy_preview"
		data.encounters[target] = {"id":target,"name":"敌人草稿预览","enemy_id":doc.selected,"arena_id":"office","reward_mode":"practice","reward_source":"","victory_resolution":{}}
	var result = plugin.launcher.start({"mode":"battle","target":target,"room":"tavern","fixture":"new_game","bundle":data})
	if result.ok: plugin.preview_ids.append(result.payload.session_id)
	report(result)
func create_arena() -> void:
	var id = value("arena_new_id")
	var path = Contract.DEV+id+".tscn"
	var catalog_path = Contract.DEV+"arenas.json"
	var arenas = Repo.Catalog.read(catalog_path)
	if not Repo.Catalog.valid_id(id) or arenas.has(id) or FileAccess.file_exists(path): report(Repo.result(false,"DUPLICATE_ID","舞台ID或路径已占用")); return
	var registry = Contract.catalog_for(doc.path,doc.data)
	if not registry.arenas.has(value("arena_id")): report(Repo.result(false,"MISSING_REFERENCE","先选择已有舞台")); return
	DirAccess.make_dir_recursive_absolute(Contract.DEV)
	if not preload("res://src/content/battle_preview.gd").freeze_scene(registry.arenas[value("arena_id")].scene,path): report(Repo.result(false,"IO_ERROR","舞台创建失败")); return
	arenas[id] = {"id":id,"scene":path}
	var result = Repo.new().save_document({"path":catalog_path,"data":arenas},Repo.hash_file(catalog_path),not FileAccess.file_exists(catalog_path))
	if result.ok:
		plugin.get_editor_interface().get_resource_filesystem().scan()
		plugin.get_editor_interface().open_scene_from_path(path)
	report(result)
func place_encounter() -> void:
	var root = plugin.get_editor_interface().get_edited_scene_root()
	var id = value("placement_id")
	if root == null or not root.has_method("is_safe_foot_position") or not Repo.Catalog.valid_id(id) or not doc.data.has(doc.selected): report(Repo.result(false,"INVALID_VALUE","请打开地面房间并填写唯一摆放ID")); return
	for child in root.get_children():
		if child.get("placement_id") == id: report(Repo.result(false,"DUPLICATE_ID","摆放ID已存在")); return
	var node = preload("res://src/world/templates/encounter_actor.tscn").instantiate()
	if not value("placement_x").is_valid_float() or not value("placement_y").is_valid_float(): node.free(); report(Repo.result(false,"INVALID_VALUE","脚点需要有限数字")); return
	var foot = Vector2(value("placement_x").to_float(),value("placement_y").to_float())
	if not foot.is_finite() or not root.is_safe_foot_position(foot+Vector2(0,45)): node.free(); report(Repo.result(false,"INVALID_VALUE","接近点不在合法地面")); return
	node.name = id; node.placement_id = id; node.interaction_id = id; node.encounter_id = doc.selected; node.position = foot
	var history = plugin.get_undo_redo()
	history.create_action("放置遭遇",UndoRedo.MERGE_DISABLE,root)
	history.add_do_method(root,"add_child",node)
	history.add_do_property(node,"owner",root)
	history.add_undo_method(root,"remove_child",node)
	history.add_do_reference(node)
	history.commit_action()
	plugin.get_editor_interface().get_selection().clear(); plugin.get_editor_interface().get_selection().add_node(node)
	report(Repo.result(true,"OK","已放入场景；调整脚点与Access后保存场景"))
func apply_arena() -> void:
	var root = plugin.get_editor_interface().get_edited_scene_root()
	if root == null or root.get_script() != preload("res://src/battle/presentation/battle_arena.gd"): report(Repo.result(false,"INVALID_VALUE","先打开舞台场景")); return
	for key in ["player_x","player_y","enemy_x","enemy_y"]:
		if not value(key).is_valid_float() or not is_finite(value(key).to_float()): report(Repo.result(false,"INVALID_VALUE","脚点必须为有限数字")); return
	var player = Vector2(value("player_x").to_float(),value("player_y").to_float())
	var enemy = Vector2(value("enemy_x").to_float(),value("enemy_y").to_float())
	if player.x < 100 or enemy.x > 1180 or enemy.x-player.x < 260 or player.y < 320 or player.y > 435 or enemy.y < 320 or enemy.y > 435: report(Repo.result(false,"INVALID_VALUE","站位超出可读区域")); return
	var history = plugin.get_undo_redo()
	history.create_action("编辑舞台站位",UndoRedo.MERGE_DISABLE,root)
	for entry in [[root,"wall_title",value("arena_title")],[root.get_node("PlayerFoot"),"position",player],[root.get_node("EnemyFoot"),"position",enemy],[root.get_node("PlayerActor"),"position",player],[root.get_node("EnemyActor"),"position",enemy]]:
		history.add_do_property(entry[0],entry[1],entry[2]); history.add_undo_property(entry[0],entry[1],entry[0].get(entry[1]))
	history.commit_action()
	plugin.get_editor_interface().save_scene()
	report(Repo.result(true,"OK","站位已写入当前舞台场景"))
func _exit_tree() -> void:
	for document in documents.values(): document.recover()
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for document in documents.values(): document.dispose()
		documents.clear()
