extends Node
var target: Node2D
var current_room: Node2D
func candidate_distance(origin: Vector2, candidate: Node2D) -> float:
	if not is_instance_valid(candidate) or candidate.is_queued_for_deletion() or not candidate.enabled or not candidate.is_visible_in_tree():
		return INF
	if is_instance_valid(current_room) and not current_room.is_ancestor_of(candidate):
		return INF
	var best := INF
	for point in candidate.get_access_points():
		if is_instance_valid(current_room) and not current_room.is_safe_foot_position(current_room.to_local(point)):
			continue
		var distance: float = origin.distance_to(point)
		if distance > candidate.radius:
			continue
		var ray := PhysicsRayQueryParameters2D.create(origin,point,1)
		ray.hit_from_inside = true
		if not candidate.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		best = minf(best,distance)
	return best
func refresh(origin: Vector2, candidates: Array, blocked: bool = false) -> Node2D:
	var old := target
	if is_instance_valid(old):
		old.highlighted = false
	target = null
	var nearest := INF
	for candidate in candidates:
		if not is_instance_valid(candidate):
			continue
		candidate.highlighted = false
		if blocked:
			continue
		var distance := candidate_distance(origin,candidate)
		if distance == INF:
			continue
		if distance < nearest or (is_equal_approx(distance,nearest) and (target == null or candidate.interaction_id < target.interaction_id)):
			target = candidate
			nearest = distance
	if not blocked and is_instance_valid(old) and old in candidates and candidate_distance(origin,old) <= nearest + 8.0 and candidate_distance(origin,old) != INF:
		target = old
	if is_instance_valid(target):
		target.highlighted = true
	return target
