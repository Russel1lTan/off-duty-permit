extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var player = load("res://src/player/player.tscn").instantiate()
	root.add_child(player)
	var before: Vector2 = player.position
	if not InputMap.has_action("move_up"):
		print("FAIL F125-M01 move_up missing")
		player.queue_free()
		quit(1)
		return
	Input.action_press("move_up")
	for i in 15:
		await physics_frame
	Input.action_release("move_up")
	var ok: bool = player.position.y < before.y - 40 and player.get_node("CollisionShape2D").shape is CircleShape2D
	print("PASS" if ok else "FAIL", " F125-M01 upward foot movement")
	player.queue_free()
	quit(0 if ok else 1)
