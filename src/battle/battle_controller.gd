extends Node
const State = preload("res://src/battle/battle_state.gd")
const Data = preload("res://src/battle/battle_data.gd")
var world: Node2D
var ui: PanelContainer
var state: RefCounted
var active: bool = false
var busy: bool = false
var remaining: float = 0.0
func configure(owner_world: Node2D, panel: PanelContainer) -> void:
	world = owner_world
	ui = panel
	ui.action_selected.connect(request_action)
func start() -> bool:
	if active or world.router.transitioning or world.model.quest_completed or world.menu.mode != "" or world.model.battle_results.has(Data.ENCOUNTER):
		return false
	state = State.new()
	active = true
	busy = false
	ui.log_label.text = "催办柜：你的下班申请正在被催办。\n玩家先行动，敌人每次反击 7 点；技能和凉茶各一次。"
	ui.show()
	ui.refresh(state,busy)
	world.sync_input_lock()
	return true
func request_action(action: String) -> bool:
	if not active or busy:
		return false
	if action == "return":
		if state.outcome.is_empty():
			return false
		active = false
		ui.hide()
		world.sync_input_lock()
		return true
	var event: Dictionary = state.act(action)
	if event.is_empty():
		return false
	busy = true
	present(event)
	return true
func present(event: Dictionary) -> void:
	remaining = 0.45
	ui.show_event(event)
	world.sound.play("pickup" if event.heal else "open")
	ui.refresh(state,true)
func _process(delta: float) -> void:
	if not active or not busy:
		return
	remaining -= delta
	if remaining > 0:
		return
	if not state.outcome.is_empty():
		world.model.record_battle_result(Data.ENCOUNTER,state.outcome)
		busy = false
		ui.refresh(state,false)
	elif state.phase == "enemy":
		present(state.enemy_act())
	else:
		state.next_turn()
		busy = false
		ui.refresh(state,false)
