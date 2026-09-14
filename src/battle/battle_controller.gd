extends Node
const State = preload("res://src/battle/battle_state.gd")
const Data = preload("res://src/battle/battle_data.gd")
var world: Node2D
var ui: PanelContainer
var state: RefCounted
var active: bool = false
var busy: bool = false
var token: RefCounted
var item_serial: int = 0
var return_context: Dictionary = {}
var settlement: Dictionary = {}
var remaining: float = 0.0
func configure(owner_world: Node2D, panel: PanelContainer) -> void:
	world = owner_world
	ui = panel
	ui.action_selected.connect(request_action)
func start(practice: bool = false, encounter_id: String = Data.ENCOUNTER) -> bool:
	if active or world.router.transitioning or world.model.quest_completed or world.menu.mode != "" or not world.model.battle_available(encounter_id,practice):
		return false
	state = State.new()
	state.configure(world.model,practice,encounter_id)
	token = world.model.begin_battle(state)
	if token == null:
		return false
	return_context = {"scene":world.model.scene_id,"foot":world.player.get_foot_position(),"facing":world.player.facing}
	settlement.clear()
	ui.result_lines.clear()
	ui.status_popup.hide()
	var encounter: Dictionary = world.model.registry.encounters[encounter_id]
	var enemy_definition: Dictionary = world.model.registry.enemies[encounter.get("enemy_id",Data.ENEMY.id)]
	ui.stage.set_arena(world.model.registry.arenas[encounter.get("arena_id","office")].scene,enemy_definition.visual_id,enemy_definition.get("visual_scene",""))
	for i in 2:
		var actor = ui.stage.player_actor if i == 0 else ui.stage.enemy_actor
		ui.status_rows[i].position = actor.position+actor.get_node("StatusAnchor").position-Vector2(195,0)
	active = true
	busy = false
	ui.log_label.text = "%s发出挑战。你先行动；敌人攻击 %d，减去防御（至少1）。道具来自背包。" % [state.enemy.display_name,state.enemy.attack_power]
	ui.heading.text = "可选遭遇 / "+state.enemy.display_name
	ui.show()
	ui.refresh(state,busy)
	world.sync_input_lock()
	if not state.outcome.is_empty():
		finish()
	return true
func request_action(action: String) -> bool:
	if not active or busy or ui.status_popup.visible or world.character_active() or world.skills_active() or world.inventory_active():
		return false
	if action == "return":
		if state.outcome.is_empty():
			return false
		if not settlement.get("ok",false):
			finish()
			return false
		var foot: Vector2 = return_context.get("foot",world.player.global_position)
		if not world.room.is_safe_foot_position(world.room.to_local(foot)):
			foot = world.room.find_spawn("default").global_position
		world.player.place_foot(foot,return_context.get("facing",Vector2.DOWN))
		world.interact_armed = false
		world.model.end_battle()
		active = false
		ui.hide()
		world.sync_input_lock()
		var followup: String = world.model.registry.encounters[state.encounter_id].get("followup_dialogue","")
		if not followup.is_empty(): world.show_dialogue(followup)
		return true
	if action == "skill":
		if not state.can_act("skill"):
			return false
		world.show_skills()
		return true
	if action == "item":
		if not state.can_act("item"):
			return false
		world.item_picker.open(world.model,"battle")
		world.sync_input_lock()
		return true
	var event: Dictionary = state.act(action)
	if event.is_empty():
		return false
	busy = true
	event["action"] = action
	present(event)
	return true
func present(event: Dictionary) -> void:
	remaining = 0.55
	ui.show_event(event)
	world.sound.play("pickup" if event.heal else "open")
	ui.refresh(state,true)
func _process(delta: float) -> void:
	if not active or not busy or world.character_active():
		return
	remaining -= delta
	if remaining > 0:
		return
	if not state.outcome.is_empty():
		finish()
	elif state.phase == "enemy":
		var event: Dictionary = state.enemy_act()
		event["action"] = "enemy"
		present(event)
	else:
		state.next_turn()
		if not state.pending_event.is_empty():
			var tick: Dictionary = state.pending_event
			state.pending_event = {}
			present(tick)
		else:
			busy = false
			ui.refresh(state,false)


func request_item(id: String) -> bool:
	if not active or busy or not world.inventory_active() or state.phase != "player":
		return false
	busy = true
	item_serial += 1
	var result: Dictionary = world.model.try_use_item(id,"battle","battle:%d" % item_serial,token)
	if not result.ok:
		busy = false
		world.item_picker.show_result(result)
		return false
	state.complete_player_turn()
	world.item_picker.hide()
	world.sync_input_lock()
	present({"action":"item","target":"player","heal":true,"amount":result.healed,"text":result.message})
	return true

func finish() -> void:
	settlement = world.model.settle_battle()
	if settlement.code == "ALREADY_APPLIED":
		settlement.ok = true
	busy = false
	ui.refresh(state,false)
	var lines: Array[String] = []
	if not settlement.ok:
		ui.log_label.text = settlement.message
		ui.options_box.get_child(3).text = "重试结算"
		lines.append("奖励尚未提交；修复后可重试。")
	elif state.practice:
		ui.log_label.text = "演练结束：无战利品、无经验；已用道具不返还。"
		lines.append("胜败都不改变原遭遇完成记录。")
	elif state.outcome == "victory":
		var receipt: Dictionary = settlement.get("receipt",world.model.reward_ledger.get(world.model.ENCOUNTER_SOURCE,{}))
		ui.log_label.text = "奖励已收入背包 · 经验 +%d · %s" % [receipt.xp,world.model.progression_notice if not world.model.progression_notice.is_empty() else "返回探索后按 Esc 保存"]
		for id in receipt.items:
			lines.append("%s +%d" % [world.model.registry.item(id).name,receipt.items[id]])
	else:
		ui.log_label.text = "没有战利品或经验。已用道具不退还，返回探索时 HP 为 1。"
		lines.append("可向酒馆老板免费休息。")
	ui.result_lines = lines
	ui.show_details("return")


func request_skill(id: String) -> bool:
	if not active or busy or not world.skills_active() or not state.can_use_skill(id):
		return false
	var event: Dictionary = state.use_skill(id)
	if event.is_empty():
		return false
	busy = true
	world.skills_panel.hide()
	world.sync_input_lock()
	event.action = "skill"
	present(event)
	return true
