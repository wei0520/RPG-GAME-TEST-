extends RefCounted

const Arena = preload("res://戰場座標與路徑.gd")
const HALF_WIDTH := 9.0
const HEEL := 7.0
const TOE := 19.0

var walkable: Rect2
var obstacles: Array[Rect2] = []
var _graph := AStar2D.new()
var _link_limit_squared := 0.0
const CELL := 320.0
var _nearby_walls: Dictionary = {}


func _block(body: Rect2) -> void:
	_nearby_walls.clear()
	obstacles.append(body.grow_individual(HALF_WIDTH, TOE, HALF_WIDTH, -HEEL))


# 村道按線段中點取附近障礙，兩端離中點至多半個連線距離。
# 跨區長線與沒有分區的室內仍檢查所有障礙。
func _walls(from: Vector2, to: Vector2) -> Array[Rect2]:
	if _link_limit_squared <= 0 or from.distance_squared_to(to) > _link_limit_squared:
		return obstacles
	var cell := Vector2i(((from+to)*.5 / CELL).floor())
	if not _nearby_walls.has(cell):
		var area := Rect2(Vector2(cell)*CELL, Vector2.ONE*CELL).grow(sqrt(_link_limit_squared)*.5+.02)
		var group: Array[Rect2] = []
		for wall in obstacles:
			if wall.intersects(area):
				group.append(wall)
		_nearby_walls[cell] = group
	return _nearby_walls[cell]


func clear_path(from: Vector2, to: Vector2) -> bool:
	if not walkable.has_point(to):
		return false
	# 用水平、垂直和線段法線三個投影判斷碰撞，避免建路網時反覆配置四個牆角。
	var delta := to - from
	var normal := Vector2(-delta.y, delta.x)
	var reach := normal.abs() * .5
	var span := Rect2(from, delta).abs()
	var nearby := span.grow(.01)
	for obstacle in _walls(from,to):
		if not obstacle.intersects(nearby):
			continue
		# 沿用戰場的邊緣容差，角色可貼牆走。
		var inner := obstacle.grow(-.05)
		var separation := absf(normal.dot(inner.get_center() - from)) - reach.dot(inner.size)
		if inner.intersects(span, true) and separation <= 0.0:
			return false
		# 幾乎擦邊的線段交給舊判定，保留原有浮點容差。
		if inner.intersects(nearby) and separation < .01 * (absf(delta.x) + absf(delta.y)):
			if not Arena.segment_clear(from, to, obstacle):
				return false
	return true


func _build_paths(link_limit := 0.0) -> void:
	_graph.clear()
	_nearby_walls.clear()
	_link_limit_squared = link_limit * link_limit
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
		if other == id:
			continue
		var end := _graph.get_point_position(other)
		# 村道的固定節點先連附近轉角。玩家起點與目的地仍可直連所有看得見的點。
		if id >= 2 and _link_limit_squared > 0 and point.distance_squared_to(end) > _link_limit_squared:
			continue
		if clear_path(point, end):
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
	if path.is_empty() and _link_limit_squared > 0:
		# 後續地圖若有跨越大片空地的唯一通路，退回全距離搜尋。
		_build_paths()
		return route(origin, point)
	if not path.is_empty():
		path.remove_at(0)
	return path
