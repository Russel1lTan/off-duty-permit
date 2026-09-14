extends Node
# Added as an autoload only in an isolated editor-test project, never in production.
var entered := false
func _process(_delta: float) -> void:
	var state = get_node_or_null("/root/GameState")
	if state == null or not state.context.active or not state.context.valid or state.context.request.mode != "battle": return
	var world = get_tree().current_scene
	if world == null or world.get("battle") == null: return
	if not entered and world.modal.visible:
		entered = true
		world.modal.options_box.get_child(0).grab_focus()
		for pressed in [true,false]:
			var event = InputEventKey.new(); event.keycode = KEY_ENTER; event.pressed = pressed
			world.get_viewport().push_input(event,true)
	if world.battle.active:
		var file = FileAccess.open(state.context.session_dir+"/logs/observed.json",FileAccess.WRITE)
		file.store_string(JSON.stringify({"active":true,"pid":OS.get_process_id(),"max_hp":world.battle.state.enemy.max_hp,"actions":world.model.registry.enemies[world.battle.state.enemy.id].get("status_actions",[])})); file.close()
