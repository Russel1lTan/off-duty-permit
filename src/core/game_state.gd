extends Node
const Model = preload("res://src/core/game_state_model.gd")
var context = preload("res://src/content/preview_context.gd").detect()
var model: GameStateModel = Model.new()
func _ready() -> void:
	context.configure_model(model)
	if context.active and not context.valid:
		push_error(context.error)
		get_tree().quit(2)
