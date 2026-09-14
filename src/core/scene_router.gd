extends Node
signal transition_finished(success: bool)
var ROOMS: Dictionary = preload("res://src/content/authoring_catalog.gd").read("res://content/rooms.json")
var world: Node2D
var transitioning: bool = false
var last_error: String = ""
var last_warning: String = ""

func configure(owner_world: Node2D) -> void:
	world = owner_world
	var context = world.get_node("/root/GameState").context
	ROOMS = context.rooms.duplicate(true) if context.active else preload("res://src/content/authoring_catalog.gd").read("res://content/rooms.json")
	transitioning = false
	last_error = ""
	last_warning = ""

func request_transition(scene_id: String, spawn_id: String) -> bool:
	return _request(scene_id, spawn_id, false)

func request_restart() -> bool:
	var context = world.get_node("/root/GameState").context if is_instance_valid(world) else null
	return _request(context.room_id if context != null and context.active else "tavern", context.spawn_id if context != null and context.active else "default", true)

func _request(scene_id: String, spawn_id: String, restart: bool) -> bool:
	if not is_instance_valid(world) or transitioning or world.battle_active() or (world.inventory_active() or world.character_active() or world.skills_active()) or world.modal.visible:
		return false
	if (world.model.quest_completed or (world.menu != null and world.menu.mode != "")) and not restart:
		return false
	last_error = ""
	last_warning = ""
	if not ROOMS.has(scene_id):
		_fail("无法前往未知地点。你仍在原来的房间。")
		return false
	transitioning = true
	world.sync_input_lock()
	_perform.call_deferred(scene_id, spawn_id, restart)
	return true

func _instantiate_room(scene_id: String) -> Node2D:
	var path: String = ROOMS[scene_id]
	if not ResourceLoader.exists(path, "PackedScene"):
		return null
	var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
	if packed == null:
		return null
	return packed.instantiate() as Node2D

func _perform(scene_id: String, spawn_id: String, restart: bool, snapshot: Dictionary = {}) -> void:
	if not is_instance_valid(world):
		transitioning = false
		return
	var candidate: Node2D = _instantiate_room(scene_id)
	if candidate == null:
		_fail("目的地暂时无法加载。你仍在原来的房间。")
		return
	if not candidate.has_method("find_spawn") or not candidate.has_method("bind_state"):
		candidate.free()
		_fail("目的地缺少有效房间入口。你仍在原来的房间。")
		return
	var spawn: Marker2D = candidate.find_spawn(spawn_id)
	if spawn == null and snapshot.is_empty():
		spawn = candidate.find_spawn("default")
		if spawn != null:
			last_warning = "入口 %s 不可用，已改用 %s/default。" % [spawn_id, scene_id]
			print("ROUTE_FALLBACK ", last_warning)
	if spawn == null:
		candidate.free()
		_fail("目的地没有安全入口。你仍在原来的房间。")
		return
	var spawn_position: Vector2 = spawn.position
	var resolved_spawn: String = spawn.name
	# Validate everything before touching the current room or persistent state.
	var old_room: Node2D = world.room
	world.room_container.remove_child(old_room)
	world.room = candidate
	world.room_container.add_child(candidate)
	candidate.bind_state(world.model)
	world.player.place_foot(spawn_position)
	world.selector.target = null
	world.interact_armed = false
	if not snapshot.is_empty():
		world.model.load_from_dict(snapshot)
	else:
		if restart:
			world.model.reset()
			world.preview_context.configure_model(world.model)
			if world.preview_context.active:world.menu.service.validation_catalog=world.model.registry
		var context = world.get_node("/root/GameState").context
		if context.active:
			context.room_id = scene_id
			context.spawn_id = resolved_spawn
		else:
			world.model.set_location(scene_id, resolved_spawn)
	old_room.queue_free()
	await get_tree().process_frame
	transitioning = false
	if is_instance_valid(world):
		world.sync_input_lock()
		world.refresh()
	transition_finished.emit(true)

func _fail(message: String) -> void:
	last_error = message
	transitioning = false
	if is_instance_valid(world):
		world.sync_input_lock()
		world.show_panel("暂时无法通行", message, [world.option("返回探索", "close")])
	transition_finished.emit(false)

func request_restore(snapshot: Dictionary) -> bool:
	if not is_instance_valid(world) or transitioning or world.battle_active() or (world.inventory_active() or world.character_active() or world.skills_active()) or world.modal.visible:
		return false
	if not GameStateModel.normalize_save(snapshot,world.model.registry).error.is_empty() or snapshot.get("quest_completed",false):
		_fail("存档快照无效，当前进度保留。")
		return false
	last_error = ""
	last_warning = ""
	transitioning = true
	world.sync_input_lock()
	var context = world.get_node("/root/GameState").context
	_perform.call_deferred(context.room_id if context.active else snapshot.scene_id, context.spawn_id if context.active else snapshot.spawn_id, false, snapshot.duplicate(true))
	return true
