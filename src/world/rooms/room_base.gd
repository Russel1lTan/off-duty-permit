@tool
extends Node2D
@export var room_id := ""
@export var display_name := ""
@export var floor_rect := Rect2(24,428,1232,220)
@export var debug_ground := false
var model: GameStateModel
func bind_state(state: GameStateModel) -> void:
	model = state
	if not model.changed.is_connected(refresh_state):
		model.changed.connect(refresh_state)
	refresh_state()
func refresh_state() -> void:
	for child in get_children():
		if child.has_method("bind_state"):
			child.bind_state(model)
	queue_redraw()
func obstacle_rects() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for child in get_children():
		if child.has_method("ground_rect") and child.solid_enabled:
			result.append(child.ground_rect())
	return result
func is_safe_foot_position(p: Vector2, margin: float = 16.0) -> bool:
	if not is_finite(p.x) or not is_finite(p.y) or not floor_rect.grow(-margin).has_point(p):
		return false
	for rect in obstacle_rects():
		if rect.grow(margin).has_point(p):
			return false
	return true
func find_spawn(id: String) -> Marker2D:
	var markers := get_node_or_null("Entrances")
	if markers != null:
		for child in markers.get_children():
			if child is Marker2D and str(child.name) == id and is_safe_foot_position(child.position):
				return child
	return null
func target_by_id(id: String) -> Node2D:
	for child in get_children():
		if child.get("interaction_id") == id:
			return child
	return null
func _draw() -> void:
	if debug_ground:
		draw_rect(floor_rect,Color(0.2,0.6,0.5),false,2)
		for rect in obstacle_rects():
			draw_rect(rect,Color(1,0,0,0.4),false,2)
