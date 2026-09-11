extends Node2D
var model: GameStateModel
func bind_state(state: GameStateModel) -> void:
	model = state
	if not model.changed.is_connected(queue_redraw):
		model.changed.connect(queue_redraw)
	queue_redraw()
func find_spawn(id: String) -> Marker2D:
	# Only direct named markers, never interpret caller data as an arbitrary path.
	var markers := get_node_or_null("Entrances")
	if markers == null:
		return null
	for child in markers.get_children():
		if child is Marker2D and str(child.name) == id:
			var p: Vector2 = child.position
			if is_finite(p.x) and p.x >= 70 and p.x <= 1210 and is_equal_approx(p.y, 514):
				return child
	return null
