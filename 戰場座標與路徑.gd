extends RefCounted

const Rules = preload("res://遊戲數值.gd")
const UNIT := Rules.UNIT
const BOUNDS := Rect2(-288, -96, 2448, 1048)
const WALL := Rect2(369, 187, 43, 117)
const WALK_WALL := Rect2(354, 172, 73, 147)
const CAMP := Vector2(119, 365)
const PLAYER_START := Vector2(139, 339)
const WOLF_START := Vector2(650, 231)
const STONE_BRIDGE := Vector2(1374, 328)


static func within(point: Vector2) -> Vector2:
	return point.clamp(BOUNDS.position, BOUNDS.end - Vector2(0.01, 0.01))


static func segment_clear(from: Vector2, to: Vector2, wall: Rect2 = WALK_WALL) -> bool:
	# Inset so an edge or corner remains walkable.
	var inner := wall.grow(-0.05)
	if inner.has_point(from) or inner.has_point(to):
		return false
	var corners := corners_of(inner)
	for index in range(corners.size()):
		if Geometry2D.segment_intersects_segment(
			from, to, corners[index], corners[(index + 1) % corners.size()]
		) != null:
			return false
	return true


static func corners_of(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	])


static func length(route: PackedVector2Array, from: Vector2) -> float:
	var total := 0.0
	for point in route:
		total += from.distance_to(point)
		from = point
	return total


static func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	if not BOUNDS.has_point(to) or WALK_WALL.has_point(to):
		return PackedVector2Array()
	if segment_clear(from, to):
		return PackedVector2Array([to])

	# With a single wall, the shortest route can turn only at its four corners.
	var nodes := PackedVector2Array([from, to])
	nodes.append_array(corners_of(WALK_WALL))
	var costs := [0.0, INF, INF, INF, INF, INF]
	var parents := [-1, -1, -1, -1, -1, -1]
	var closed := [false, false, false, false, false, false]
	for _turn in range(nodes.size()):
		var closest := -1
		var distance := INF
		for index in range(nodes.size()):
			if not closed[index] and costs[index] < distance:
				closest = index
				distance = costs[index]
		if closest == -1 or closest == 1:
			break
		closed[closest] = true
		for neighbor in range(nodes.size()):
			if closed[neighbor] or not segment_clear(nodes[closest], nodes[neighbor]):
				continue
			var new_cost := distance + nodes[closest].distance_to(nodes[neighbor])
			if new_cost < costs[neighbor]:
				costs[neighbor] = new_cost
				parents[neighbor] = closest

	if parents[1] == -1:
		return PackedVector2Array()
	var route := PackedVector2Array()
	var cursor := 1
	while cursor > 0:
		route.push_back(nodes[cursor])
		cursor = parents[cursor]
	route.reverse()
	return route


static func forward_limit(from: Vector2, to: Vector2) -> Vector2:
	var target := within(to)
	if segment_clear(from, target):
		return target
	var low := 0.0
	var high := 1.0
	for _check in range(13):
		var mid := (low + high) * 0.5
		if segment_clear(from, from.lerp(target, mid)):
			low = mid
		else:
			high = mid
	return from.lerp(target, low)
