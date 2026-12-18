extends RefCounted

const Arena = preload("res://戰場座標與路徑.gd")
const HALF_WIDTH := 9.0
const HEEL := 7.0
const TOE := 19.0

var walkable: Rect2
var obstacles: Array[Rect2] = []
var _graph := AStar2D.new()


func _block(body: Rect2) -> void:
	obstacles.append(body.grow_individual(HALF_WIDTH, TOE, HALF_WIDTH, -HEEL))


func clear_path(from: Vector2, to: Vector2) -> bool:
	if not walkable.has_point(to):
		return false
	var span := Rect2(from, to - from).abs().grow(.01)
	for obstacle in obstacles:
		if obstacle.intersects(span) and not Arena.segment_clear(from, to, obstacle):
			return false
	return true


func _build_paths() -> void:
	# 牆角和桌角只連線一次。0、1 留作每次點地的起點與目的地。
	var index := 2
	for obstacle in obstacles:
		for corner in Arena.corners_of(obstacle.grow(1.0)):
			if clear_path(corner, corner):
				_link_point(index, corner)
				index += 1


func _link_point(id: int, point: Vector2) -> void:
	_graph.add_point(id, point)
	for other in _graph.get_point_ids():
		if other != id and clear_path(point, _graph.get_point_position(other)):
			_graph.connect_points(id, other)


func route(origin: Vector2, point: Vector2) -> PackedVector2Array:
	if not clear_path(point, point):
		return PackedVector2Array()
	if clear_path(origin, point):
		return PackedVector2Array([point])
	_link_point(0, origin)
	_link_point(1, point)
	var path := _graph.get_point_path(0, 1)
	_graph.remove_point(1)
	_graph.remove_point(0)
	if not path.is_empty():
		path.remove_at(0)
	return path
