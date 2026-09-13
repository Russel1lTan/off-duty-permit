extends RefCounted
# Test-only routing: never loaded by production scenes. Axis grid cannot cut corners.
static func clear_segment(room: Node2D,a: Vector2,b: Vector2) -> bool:
	var steps := maxi(1,ceili(a.distance_to(b)/4.0))
	for i in steps+1:
		if not room.is_safe_foot_position(a.lerp(b,float(i)/steps)):
			return false
	return true
static func path(room: Node2D,start: Vector2,finish: Vector2) -> Array[Vector2]:
	if (absf(start.x-finish.x) < 3.0 or absf(start.y-finish.y) < 3.0) and clear_segment(room,start,finish):
		return [finish]
	var points: Array[Vector2] = []
	var indexes := {}
	for y in range(444,633,16):
		for x in range(40,1241,16):
			var p := Vector2(x,y)
			if room.is_safe_foot_position(p):
				indexes[Vector2i(x,y)] = points.size()
				points.append(p)
	var first := -1
	var last := -1
	var sd := INF
	var ed := INF
	for i in points.size():
		var p := points[i]
		if p.distance_to(start) < sd and clear_segment(room,start,p):
			first = i
			sd = p.distance_to(start)
		if p.distance_to(finish) < ed and clear_segment(room,p,finish):
			last = i
			ed = p.distance_to(finish)
	if first < 0 or last < 0:
		return []
	var queue := [first]
	var parents := {first:-1}
	var cursor := 0
	while cursor < queue.size() and not parents.has(last):
		var current: int = queue[cursor]
		cursor += 1
		for offset in [Vector2i(16,0),Vector2i(-16,0),Vector2i(0,16),Vector2i(0,-16)]:
			var next: int = indexes.get(Vector2i(points[current])+offset,-1)
			if next >= 0 and not parents.has(next) and clear_segment(room,points[current],points[next]):
				parents[next] = current
				queue.append(next)
	if not parents.has(last):
		return []
	var reverse: Array[Vector2] = [finish]
	var at := last
	while at >= 0:
		reverse.append(points[at])
		at = parents[at]
	reverse.reverse()
	var result: Array[Vector2] = []
	for p in reverse:
		if result.size() >= 2 and (result[-1]-result[-2]).normalized().is_equal_approx((p-result[-1]).normalized()):
			result[-1] = p
		else:
			result.append(p)
	return result
static func press(code: int,down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
static func walk(harness: RefCounted,point: Vector2) -> bool:
	var route := path(harness.world.room,harness.world.player.global_position,point)
	if route.is_empty():
		return false
	var held := []
	for waypoint in route:
		for frame in 500:
			var delta: Vector2 = waypoint-harness.world.player.global_position
			if delta.length() < 4.5:
				break
			var wanted := []
			if absf(delta.x) > 3.0:
				wanted.append(KEY_D if delta.x > 0 else KEY_A)
			if absf(delta.y) > 3.0:
				wanted.append(KEY_S if delta.y > 0 else KEY_W)
			for code in held:
				if code not in wanted:
					press(code,false)
			for code in wanted:
				if code not in held:
					press(code,true)
			held = wanted
			await harness.frames(1)
		if harness.world.player.global_position.distance_to(waypoint) >= 8.0:
			print("WALK_STUCK actual=",harness.world.player.global_position," waypoint=",waypoint," locked=",harness.world.player.input_locked," modal=",harness.world.modal.visible)
	for code in held:
		press(code,false)
	await harness.frames(2)
	return harness.world.player.global_position.distance_to(point) < 8.0
