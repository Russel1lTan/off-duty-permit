@tool
extends RefCounted
const SCRIPTS = ["res://src/battle/presentation/battle_arena.gd","res://src/battle/presentation/battle_actor_view.gd","res://src/battle/presentation/actor_visual.gd"]
static func validate(path: String) -> String:
	if not path.begins_with("res://") or ".." in path or "\\" in path or not ResourceLoader.exists(path,"PackedScene"): return "非法舞台场景路径"
	var scene = ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_REUSE).instantiate()
	var reason := ""
	if scene.get_script() == null or scene.get_script().resource_path != SCRIPTS[0]: reason = "舞台必须使用已验证底板脚本"
	for name in ["PlayerFoot","EnemyFoot","PlayerActor","EnemyActor"]:
		if scene.get_node_or_null(name) == null: reason = "缺少舞台节点 "+name
	var pending: Array = [scene]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		pending.append_array(node.get_children())
		if not node is Node2D and not node is AnimationPlayer: reason = "舞台只允许表现节点"
		var script = node.get_script()
		if script != null and script.resource_path not in SCRIPTS: reason = "舞台不能包含探索或业务脚本"
	if reason.is_empty():
		for name in ["PlayerFoot","EnemyFoot"]:
			var foot: Vector2 = scene.get_node(name).position
			if not foot.is_finite() or foot.x < 100 or foot.x > 1180 or foot.y < 320 or foot.y > 435: reason = "脚点超出战斗可读区域"
		if scene.get_node("EnemyFoot").position.x-scene.get_node("PlayerFoot").position.x < 260: reason = "双方站位过近"
		for name in ["PlayerActor","EnemyActor"]:
			if scene.get_node(name).get_script() == null or scene.get_node(name).get_script().resource_path != SCRIPTS[1]: reason = "演员必须使用通用包装"
			for anchor in ["Visual","FootAnchor","ImpactAnchor","FloatingTextAnchor","StatusAnchor"]:
				if scene.get_node(name).get_node_or_null(anchor) == null: reason = "演员缺少 "+anchor
	scene.free()
	return reason

static func validate_visual(path: String) -> String:
	if not path.begins_with("res://") or ".." in path or "\\" in path or not ResourceLoader.exists(path,"PackedScene"): return "自定义视觉场景不存在"
	var scene = ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_REUSE).instantiate()
	var pending: Array = [scene]
	var reason := ""
	while not pending.is_empty():
		var node: Node = pending.pop_back(); pending.append_array(node.get_children())
		if not node is Node2D or node.get_script() != null or node is CollisionObject2D: reason = "自定义视觉仅允许无脚本的二维表现节点"
	scene.free()
	return reason
