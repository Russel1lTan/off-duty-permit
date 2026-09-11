extends Node
var target: Node2D
func refresh(origin: Vector2, candidates: Array, blocked: bool = false) -> Node2D:
	var best: Node2D = null
	var distance: float = INF
	for candidate in candidates:
		if not is_instance_valid(candidate) or candidate.is_queued_for_deletion():
			continue
		candidate.highlighted = false
		if blocked or not candidate.enabled or not candidate.is_visible_in_tree():
			continue
		var d: float = origin.distance_to(candidate.global_position)
		if d > candidate.radius:
			continue
		if d < distance or (is_equal_approx(d, distance) and (best == null or candidate.interaction_id < best.interaction_id)):
			best = candidate
			distance = d
	target = best
	if is_instance_valid(target):
		target.highlighted = true
	return target
