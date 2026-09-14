extends Node2D
const Selector = preload("res://src/interaction/interaction_controller.gd")
const ModalPanel = preload("res://src/dialogue/dialogue_panel.gd")
const Ending = preload("res://src/ui/ending_screen.gd")
const ObjectiveInteractions = preload("res://src/world/objective_interactions.gd")
const DialogueContract = preload("res://src/content/dialogue_contract.gd")
var dialogue_token := 0
var dialogue_id := "barkeep"
var dialogue_node := ""
var interact_armed := true
var pending_exit := {}
var preview_context
var preview_badge: Label
var preview_poll := 0.0
var objectives: RefCounted
const Quest = preload("res://src/world/quest_interactions.gd")
const GameAudio = preload("res://src/audio/game_audio.gd")
const BattleController = preload("res://src/battle/battle_controller.gd")
const BattleUI = preload("res://src/battle/battle_ui.gd")
const SkillsPanel = preload("res://src/ui/skills_panel.gd")
var skills_panel: PanelContainer
const CharacterPanel = preload("res://src/ui/character_panel.gd")
var character_panel: PanelContainer
var character_from_inventory := false
const ItemPicker = preload("res://src/ui/item_picker.gd")
var item_picker: PanelContainer
var item_command_serial: int = 0
var battle: Node
var battle_panel: PanelContainer
var sound: Node
const SessionMenu = preload("res://src/ui/session_menu.gd")
@export var start_with_title: bool = true
var save_directory: String = "user://save"
var menu: RefCounted
const Hud = preload("res://src/ui/hud.gd")
var model: GameStateModel
var selector: Node
var modal: PanelContainer
var hud: Control
var shade: ColorRect
var items: Dictionary
var dialogue: Dictionary
var dialogues: Dictionary = {}
var router: Node
var ending: PanelContainer
var quest: RefCounted
@onready var room_container: Node2D = $Rooms
@onready var player: CharacterBody2D = $Player
@onready var room: Node2D = $Rooms/Tavern

func _ready() -> void:
	preview_context = get_node("/root/GameState").context
	if preview_context.active and not preview_context.valid:
		set_physics_process(false)
		get_tree().quit(2)
		return
	preview_context.configure_world(self)
	if not InputMap.has_action("character"):
		InputMap.add_action("character")
		var binding := InputEventKey.new()
		binding.physical_keycode = KEY_C
		InputMap.action_add_event("character",binding)
	if not InputMap.has_action("skills"):
		InputMap.add_action("skills")
		var binding := InputEventKey.new()
		binding.physical_keycode = KEY_K
		InputMap.action_add_event("skills",binding)
	get_window().title = "下班许可证"
	get_window().focus_exited.connect(on_focus_lost)
	if not preview_context.active and "--portable" in OS.get_cmdline_user_args():
		save_directory = OS.get_executable_path().get_base_dir().path_join("save")
	model = get_node("/root/GameState").model
	items = JSON.parse_string(FileAccess.get_file_as_string("res://content/items.json"))
	for npc in ["barkeep", "clerk", "gatekeeper"]:
		dialogues[npc] = JSON.parse_string(FileAccess.get_file_as_string("res://content/dialogues/%s.json" % npc))
	dialogue = dialogues["barkeep"]
	router = get_node("/root/SceneRouter")
	router.configure(self)
	sound = GameAudio.new()
	add_child(sound)
	sound.observe(model, true)
	selector = Selector.new()
	add_child(selector)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var ui := Control.new()
	ui.theme = make_theme()
	canvas.add_child(ui)
	hud = Hud.new()
	ui.add_child(hud)
	hud.skills_requested.connect(show_skills)
	shade = ColorRect.new()
	shade.size = Vector2(1280, 720)
	shade.color = Color(0, 0, 0, 0.28)
	shade.hide()
	ui.add_child(shade)
	modal = ModalPanel.new()
	ui.add_child(modal)
	ending = Ending.new()
	ui.add_child(ending)
	ending.action_selected.connect(on_action)
	battle_panel = BattleUI.new()
	ui.add_child(battle_panel)
	battle = BattleController.new()
	add_child(battle)
	battle.configure(self,battle_panel)
	item_picker = ItemPicker.new()
	ui.add_child(item_picker)
	item_picker.use_requested.connect(use_item)
	item_picker.dismissed.connect(item_picker_closed)
	item_picker.reset_requested.connect(func(): on_action("confirm_reset",""))
	character_panel = CharacterPanel.new()
	ui.add_child(character_panel)
	character_panel.dismissed.connect(character_closed)
	item_picker.character_requested.connect(show_character)
	skills_panel = SkillsPanel.new()
	ui.add_child(skills_panel)
	skills_panel.dismissed.connect(skills_closed)
	skills_panel.use_requested.connect(battle.request_skill)
	quest = Quest.new(self)
	objectives = ObjectiveInteractions.new(self)
	menu = SessionMenu.new(self, save_directory)
	if preview_context.active:
		menu.service = preload("res://src/content/preview_save_service.gd").new(preview_context)
		preview_badge = Label.new()
		preview_badge.text = "制作预览 / 不影响正式进度 · 新游戏 · " + preview_context.request.session_id
		preview_badge.position = Vector2(20,102)
		preview_badge.custom_minimum_size.x=1220
		preview_badge.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		preview_badge.add_theme_font_size_override("font_size",14)
		ui.add_child(preview_badge)
		preview_context.write_owner()
	router.transition_finished.connect(menu.transition_done)
	modal.dialogue_choice.connect(on_dialogue_choice)
	modal.action_selected.connect(on_action)
	modal.closed.connect(sync_input_lock)
	model.changed.connect(refresh)
	room.bind_state(model)
	refresh()
	if not model.registry.error.is_empty():
		menu.mode = "content_error"
		show_panel("内容校验失败",model.registry.error,[option("退出游戏","menu_quit")],"content_error")
		return
	if preview_context.active and preview_context.request.mode=="dialogue":
		router.transition_finished.connect(open_preview_dialogue,CONNECT_ONE_SHOT)
	if preview_context.active and preview_context.request.mode=="battle":
		router.transition_finished.connect(func(success): if success: request_encounter(preview_context.request.target),CONNECT_ONE_SHOT)
	if preview_context.active:
		router.request_transition(preview_context.room_id,preview_context.spawn_id)
	if start_with_title:
		menu.open_title()

func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 20
	theme.default_font = preload("res://assets/fonts/GameFont.tres")
	for type in ["Label", "Button"]:
		theme.set_color("font_color", type, Color("242424"))
		theme.set_color("font_hover_color", type, Color.BLACK)
		theme.set_color("font_focus_color", type, Color.BLACK)
		theme.set_color("font_pressed_color", type, Color.BLACK)
	theme.set_color("font_disabled_color", "Button", Color("686868"))
	for style in ["panel", "normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("dedbd2") if style in ["hover", "pressed"] else Color("f6f4ed")
		box.border_color = Color("99958e") if style == "disabled" else Color("292929")
		box.set_border_width_all(3 if style == "focus" else 2)
		box.content_margin_left = 12
		box.content_margin_right = 12
		if style == "focus":
			box.bg_color = Color(0, 0, 0, 0)
		theme.set_stylebox(style, "PanelContainer" if style == "panel" else "Button", box)
	return theme

func refresh() -> void:
	if sound != null:
		sound.observe(model, router.transitioning)
	hud.refresh(model)
	room.queue_redraw()

func _physics_process(_delta: float) -> void:
	if preview_context != null and preview_context.active:
		if preview_badge != null: preview_badge.position = Vector2(40,52) if battle_active() else Vector2(20,102)
		preview_poll += _delta
		if preview_poll > 0.5:
			preview_poll = 0.0
			var stop = preload("res://src/content/authoring_catalog.gd").read(preview_context.session_dir+"/stop.json")
			if stop.get("token","") == preview_context.request.token: get_tree().quit()
	if not Input.is_action_pressed("interact"):
		interact_armed = true
	update_target()

func battle_active() -> bool:
	return battle != null and battle.active

func can_explore() -> bool:
	return not (battle_active() or character_active() or skills_active() or inventory_active() or modal.visible or router.transitioning or model.quest_completed or (menu != null and menu.mode != ""))

func update_target() -> void:
	selector.current_room = room
	var target: Node2D = selector.refresh(player.global_position, get_tree().get_nodes_in_group("interactables"), not can_explore())
	hud.prompt.text = "[ E ]  " + target.display_name if target != null else ""

func sync_input_lock() -> void:
	if not can_explore() or Input.is_action_pressed("interact"):
		interact_armed = false
	model.objective_locked = router.transitioning or model.quest_completed or (menu != null and menu.mode != "") or character_active() or skills_active() or inventory_active()
	model.equipment_locked = modal.visible or router.transitioning or model.quest_completed or (menu != null and menu.mode != "")
	hud.visible = not battle_active() and (menu == null or menu.mode != "title")
	if battle_active():
		hud.save_status.text = "战斗中 · 返回探索后可保存"
	elif router.transitioning:
		hud.save_status.text = "正在切换场景 · 暂时不能保存"
	elif model.quest_completed:
		hud.save_status.text = "已到结尾 · 不能保存，可重新开始"
	elif modal.visible and modal.kind != "pause":
		hud.save_status.text = "对话或面板打开中 · 暂时不能保存"
	else:
		hud.save_status.text = "Esc 暂停 · 可手动保存进度"
	player.lock_input(not can_explore())
	var was_visible: bool = ending.visible
	ending.visible = model.quest_completed and not modal.visible
	if ending.visible and not was_visible and ending.options_box.get_child_count() > 0:
		ending.options_box.get_child(0).grab_focus()
	shade.visible = battle_active() or character_active() or skills_active() or inventory_active() or modal.visible or ending.visible
	update_target()

func show_panel(title: String, text: String, options: Array, kind: String = "dialogue") -> void:
	modal.open_panel(title, text, options, kind)
	sync_input_lock()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("skills") and not event.is_echo():
		show_skills()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("character") and not event.is_echo():
		show_character()
		get_viewport().set_input_as_handled()
		return
	if character_active() or skills_active():
		get_viewport().set_input_as_handled()
		return
	if inventory_active():
		get_viewport().set_input_as_handled()
		return
	if battle_active():
		get_viewport().set_input_as_handled()
		return
	if menu.mode != "" and not router.transitioning:
		if event.is_action_pressed("ui_cancel"):
			menu.cancel()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and not modal.visible and not router.transitioning and not model.quest_completed:
		menu.open_pause()
		get_viewport().set_input_as_handled()
		return
	if router.transitioning or (model.quest_completed and not modal.visible):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and modal.visible:
		modal.close_panel()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory") and not event.is_echo():
		if not modal.visible:
			show_inventory()
		elif modal.kind == "inventory":
			modal.close_panel()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and not event.is_echo():
		if can_explore() and interact_armed:
			interact_armed = false
			update_target()
			if is_instance_valid(selector.target):
				interact(selector.target.interaction_id)
		get_viewport().set_input_as_handled()

func load_dialogue(npc: String) -> Dictionary:
	if preview_context.active and preview_context.request.mode=="dialogue" and preview_context.dialogues.has(npc):
		return preview_context.dialogues[npc].duplicate(true)
	return preload("res://src/content/authoring_catalog.gd").read("res://content/dialogues/"+npc+".json")

func show_dialogue(id: String, npc: String = "") -> void:
	if ":" in id:
		npc=id.get_slice(":",0);id=id.get_slice(":",1)
	if not npc.is_empty():
		dialogue_id=npc
		if not dialogues.has(npc):dialogues[npc]=load_dialogue(npc)
		dialogue=dialogues[npc].duplicate(true)
	if not dialogue.get(id) is Dictionary:
		show_panel("对白不可用","节点不存在："+id,[option("返回探索","close")]);return
	dialogue_node=id;dialogue_token+=1
	var node:Dictionary=dialogue[id]
	var options:Array=[]
	for raw in node.get("options",[]):
		if not raw is Dictionary:continue
		var opt:Dictionary=raw.duplicate(true)
		var allowed=DialogueContract.available(opt,model)
		# Preserve old conditional visibility; new stable choices show their reason.
		if not allowed.ok and opt.has("condition") and not opt.has("id"):continue
		opt.disabled=not allowed.ok
		if not allowed.reason.is_empty():
			opt.hint=allowed.reason
			if not allowed.ok:opt.text+=" · "+allowed.reason
		opt._dialogue_token=dialogue_token
		options.append(opt)
	if options.is_empty() or not options.any(func(o):return not o.disabled):options.append(option("返回探索","close"))
	show_panel(str(node.get("speaker","旁白")),str(node.get("text","")),options)
	update_preview_badge("")

func on_dialogue_choice(opt: Dictionary) -> void:
	if not modal.visible or opt.get("_dialogue_token",-1)!=dialogue_token:return
	dialogue_token+=1
	var allowed=DialogueContract.available(opt,model)
	if not allowed.ok:
		show_panel("条件已变化",allowed.reason,[option("返回探索","close")]);update_preview_badge(allowed.reason);return
	if opt.action=="objective":
		var result=model.try_resolve_objective(opt.objective_id,opt.method_id,"dialogue:%d:%d"%[Time.get_ticks_usec(),dialogue_token])
		if result.ok and not opt.get("next","").is_empty():show_dialogue(opt.next)
		else:show_panel("事务结果",result.message,[option("返回探索","close")])
		update_preview_badge(result.message)
	elif opt.action=="encounter":
		request_encounter(opt.get("encounter_id",""))
	else:
		on_action(opt.action,opt.get("next",""))
		if opt.action not in ["goto","borrow_key","brief_clerk","close"] and not opt.get("next","").is_empty():show_dialogue(opt.next)
		update_preview_badge("已执行："+opt.action)

func update_preview_badge(result: String) -> void:
	if preview_badge==null:return
	preview_badge.text="制作预览 / 不影响正式进度 · "+preview_context.request.fixture+" · "+preview_context.request.session_id
	if preview_context.request.mode=="dialogue":
		preview_badge.text+="\n入口 "+dialogue_id+":"+dialogue_node+" · 凉茶 %d · XP %d · 账本 %d"%[model.get_item_count("cool_tea"),model.xp_total,model.reward_ledger.size()]
		if not result.is_empty():preview_badge.text+="\n"+result.replace("\n","；").left(100)

func open_preview_dialogue(success: bool) -> void:
	if not success:return
	var request=preview_context.request
	var npc=request.target.get_file().get_basename()
	var node=request.node
	if request.entry=="正式NPC入口":
		var definitions=preview_context.npcs
		for definition in definitions.values():
			if definition.get("dialogue_id","")!=npc:continue
			for rule in definition.get("entry_rules",[]):
				if DialogueContract.Catalog.condition(rule.get("condition","always"),model):node=rule.node;break
			break
	dialogues[npc]=load_dialogue(npc)
	show_dialogue(node,npc)

func interact(id: String) -> void:
	if battle_active() or character_active() or skills_active() or inventory_active():
		return
	sound.play("interact")
	var bound = room.target_by_id(id)
	if bound != null and bound.has_method("open_interaction"):
		bound.open_interaction(self)
		return
	if objectives.interact(id):
		return
	if quest.interact(id):
		return
	match id:
		"status_supplies":
			show_panel("急救小架","鼓劲药水、薄荷茶、干净绷带各两份。茶让头脑清醒，绷带只负责已经发生的麻烦。",[option("领取状态补给","take_status_supplies"),option("返回探索","close")])
		"old_clothes_chest":
			show_panel("旧衣箱","一件加厚外套。穿上只增加生命上限，不恢复 HP。",[option("拿走外套","padded_coat"),option("留在箱里","close")])
		"deadline_cabinet":
			if model.battle_results.has("office_deadline"):
				show_panel("催办柜 · 已结束", "这个遭遇已经结束。你可以继续办理下班手续。", [option("返回探索","close"),option("演练（无战利品与经验）","practice_battle")])
			else:
				show_panel("催办柜 · 可选挑战", "自动催办装置正在催你加班。挑战完全自愿，离开也能照常通关。\n攻击、据理力争和凉茶可用于战斗；胜败都不损失主线物品。", [option("挑战催办柜","start_battle"),option("直接离开","close")])
		"barkeep": show_dialogue("start", "barkeep")
		"toolbox":
			if model.has_item("crowbar"):
				show_panel("工具箱", "箱子空了。撬棍已经在你的背包里。", [option("关上箱子", "close")])
			else:
				show_panel("工具箱", "一根撬棍躺在里面。它擅长解决不开门的问题。", [option("拿走撬棍", "take_crowbar"), option("先不拿", "close")])
		"cabinet": show_cabinet()
		"exit": show_panel("前往街道", "街道连接酒馆、办事处与小镇出口。", [option("走到街道", "go_street"), option("留在酒馆", "close")])
		"to_tavern": show_panel("返回酒馆", "老板和柜子都还在那里。", [option("进入酒馆", "go_tavern"), option("留在街道", "close")])
		"to_office": show_panel("进入办事处", "进去向办事员询问领证规则。", [option("进入办事处", "go_office"), option("留在街道", "close")])
		"to_street": show_panel("返回街道", "回到告示牌与守门人所在的街道。", [option("走到街道", "go_street"), option("留在办事处", "close")])
		"office_rules": show_panel("办事须知", "先领表，再盖章，最后向守门人出示许可证。\n请到右边窗口向办事员取得完整指引。", [option("去找办事员", "close"),option("阅读工作手册","read_handbook"),option("读侧边补充说明","read_bonus_hint")])

func request_encounter(id: String) -> void:
	if battle_active() or not model.registry.encounters.has(id): return
	var definition: Dictionary = model.registry.encounters[id]
	var practice: bool = definition.get("reward_mode","") == "practice"
	if not model.battle_available(id,practice):
		show_panel("挑战不可用","已完成或尚未满足条件。",[option("返回探索","close")])
		return
	show_panel(definition.get("name",id),"挑战是可选的。取消不会消耗物品或回合。",[{"text":"开始挑战","action":"confirm_encounter","next":id},option("暂不挑战","close")])

func option(text: String, action: String) -> Dictionary:
	return {"text": text, "action": action}

func show_cabinet() -> void:
	if model.cabinet_loot_taken:
		show_panel("空柜子", "申请表已收好。柜子终于获准空着上班。", [option("关上对话", "close")])
	elif model.cabinet_open:
		show_panel("柜子打开了", "里面有一张空白申请表，尚未领取。", [option("取走申请表", "collect_form"), option("稍后再取", "close")])
	else:
		var options: Array = []
		if model.has_item("cabinet_key"):
			options.append(option("用钥匙开柜", "open_key"))
		if model.has_item("crowbar"):
			options.append(option("用撬棍开柜", "open_crowbar"))
		var hint := "选择开柜方式。" if not options.is_empty() else "锁住了。找左边老板借钥匙，或搜索旁边的工具箱。"
		options.append(option("先离开", "close"))
		show_panel("申请表柜 · 上锁", hint, options)

func inventory_active() -> bool:
	return item_picker != null and item_picker.visible

func show_inventory() -> void:
	if battle_active() or character_active() or skills_active() or modal.visible or router.transitioning or menu.mode != "" or model.quest_completed:
		return
	item_picker.open(model,"exploration")
	sync_input_lock()

func use_item(id: String) -> void:
	if not inventory_active():
		return
	if battle_active():
		battle.request_item(id)
	else:
		item_command_serial += 1
		var result := model.try_use_item(id,"exploration","explore:%d" % item_command_serial)
		item_picker.show_result(result)
		if result.ok:
			sound.play("pickup")

func item_picker_closed() -> void:
	if battle_active():
		battle_panel.options_box.get_child(2).grab_focus()
	sync_input_lock()

func on_action(action: String, next_id: String) -> void:
	if action == "authoring_travel":
		if not pending_exit.is_empty() and preload("res://src/content/authoring_catalog.gd").condition(pending_exit.condition,model):
			modal.close_panel()
			router.request_transition(pending_exit.target,pending_exit.spawn)
		pending_exit = {}
		return
	if battle_active() or character_active() or skills_active() or inventory_active():
		return
	if menu.handle(action):
		return
	if router.transitioning or (model.quest_completed and action not in ["restart_ending", "quit_game", "close"]):
		return
	if action == "confirm_encounter":
		if not model.registry.encounters.has(next_id): return
		modal.close_panel()
		battle.start(model.registry.encounters[next_id].get("reward_mode","") == "practice",next_id)
		return
	if action == "objective_dialogue" and modal.kind == "objective_result" and next_id in model.registry.dialogue_nodes:
		var parts := next_id.split(":")
		show_dialogue(parts[1],parts[0])
		return
	if objectives.perform(action):
		return
	if quest.perform(action):
		return
	match action:
		"practice_battle":
			modal.close_panel()
			battle.start(true)
		"start_battle":
			modal.close_panel()
			battle.start()
		"restart_ending": router.request_restart()
		"quit_game": get_tree().quit()
		"close": modal.close_panel()
		"goto": show_dialogue(next_id)
		"organize_supplies":
			show_panel("整理补给箱","你把茶、药水和三明治分开放好。老板终于不再把午饭当成急救用品。",[option("完成整理","finish_organize"),option("稍后再来","close")])
		"read_handbook":
			show_panel("工作手册","第一条：办理下班手续不代表放弃准时下班。第二条：遇到催办装置可以离开，领证和挂牌都无需战斗。",[option("读完并收好","finish_handbook"),option("暂时合上","close")])
		"finish_organize", "finish_handbook":
			var result := model.grant_progression_source(model.ORGANIZE_SOURCE if action == "finish_organize" else model.HANDBOOK_SOURCE)
			show_panel("工作记录",result.message,[option("返回探索","close")])
		"take_status_supplies":
			var result := model.grant_status_supplies()
			show_panel("急救小架",("各两份已收入背包。按 I 使用薄荷茶；药水和绷带在战斗中使用。" if result.ok else result.message),[option("收好了","close")])
		"work_kit", "padded_coat":
			var result := model.grant_equipment(model.KIT_SOURCE if action == "work_kit" else model.COAT_SOURCE)
			show_panel("旧工作装备",result.message + "\n按 C 打开人物页，选择装备后确认穿戴。",[option("收好了","close")])
		"supplies", "rest":
			var result := model.grant_supplies() if action == "supplies" else model.rest()
			show_panel("老板 · 老栓",result.message,[option("明白了","close")])
		"borrow_key":
			model.grant_item_once("cabinet_key", "barkeep_key")
			show_dialogue(next_id)
		"take_crowbar":
			model.grant_item_once("crowbar", "toolbox_crowbar")
			show_panel("获得撬棍", "撬棍已放进背包。去右边柜子试试；按 I 可看用途。", [option("去开柜子", "close")])
		"open_key", "open_crowbar":
			model.try_open_cabinet("key" if action == "open_key" else "crowbar")
			show_cabinet()
		"collect_form":
			model.collect_form()
			show_panel("✓ 申请表已取得", "取表目标完成！申请表已放入背包。\n从右侧门去街道，再到办事处询问领证规则。", [option("继续在酒馆看看", "close")])
		"confirm_reset": show_panel("重新试玩？", "将清空物品与办事指引，回到酒馆入场位置。", [option("取消，保留进度", "close"), option("确认重新开始", "reset")])
		"reset":
			modal.close_panel()
			router.request_restart()
		"brief_clerk":
			model.brief_clerk()
			show_dialogue(next_id)
		"go_street", "go_tavern", "go_office":
			var target: String = {"go_street": "street", "go_tavern": "tavern", "go_office": "office"}[action]
			var entry: String = "from_" + model.scene_id
			modal.close_panel()
			router.request_transition(target, entry)

func _exit_tree() -> void:
	if is_instance_valid(router) and menu != null and router.transition_finished.is_connected(menu.transition_done):
		router.transition_finished.disconnect(menu.transition_done)

func character_active() -> bool:
	return character_panel != null and character_panel.visible

func show_character(item_id: String = "") -> void:
	if character_active() or skills_active() or modal.visible or router.transitioning or menu.mode != "" or model.quest_completed:
		return
	if inventory_active() and item_picker.context == "battle":
		return
	character_from_inventory = inventory_active()
	item_picker.hide()
	character_panel.open(model,battle_active(),item_id)
	character_panel.close_button.grab_focus()
	sync_input_lock()

func character_closed() -> void:
	if character_from_inventory:
		item_picker.show()
		item_picker.rebuild()
	elif battle_active():
		battle_panel.refresh(battle.state,battle.busy)
	sync_input_lock()

func skills_active() -> bool:
	return skills_panel != null and skills_panel.visible

func show_skills() -> void:
	if skills_active() or character_active() or inventory_active() or modal.visible or router.transitioning or menu.mode != "" or model.quest_completed:
		return
	if battle_active() and (battle.busy or not battle.state.outcome.is_empty()):
		return
	skills_panel.open(model,battle.state if battle_active() else null)
	sync_input_lock()

func skills_closed() -> void:
	if battle_active():
		battle_panel.refresh(battle.state,battle.busy)
	sync_input_lock()

func on_focus_lost() -> void:
	for code in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT,KEY_E]:
		var released := InputEventKey.new()
		released.physical_keycode = code
		released.keycode = code
		Input.parse_input_event(released)
	interact_armed = false
	if menu != null:
		menu.open_pause()
	if player != null:
		player.velocity = Vector2.ZERO
