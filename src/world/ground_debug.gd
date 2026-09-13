extends Node2D
func _process(_delta: float) -> void:
	queue_redraw()
func _draw() -> void:
	var world := get_parent()
	if not is_instance_valid(world.room) or not world.room.debug_ground:
		return
	draw_rect(world.room.floor_rect,Color.DARK_GREEN,false,2)
	for rect in world.room.obstacle_rects():
		draw_rect(rect,Color(1,0,0,0.45),false,2)
	for child in world.room.get_children():
		if child.has_method("get_access_points"):
			for anchor in child.get_access_points():
				draw_circle(anchor,4,Color.BLUE)
				if child.highlighted:
					draw_arc(anchor,child.radius,0,TAU,48,Color.BLUE,1)
	draw_arc(world.player.get_foot_position(),12,0,TAU,32,Color.RED,2)
