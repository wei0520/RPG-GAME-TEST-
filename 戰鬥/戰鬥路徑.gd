extends RefCounted
## 玩家與怪物共用的路徑。每次 advance 只紀錄本次實走距離。
const Arena = preload("res://戰場座標與路徑.gd")
const Calc = preload("res://戰鬥/戰鬥計算.gd")

var points := PackedVector2Array()
var travelled := 0.0
var blocked := false
var obstacle := Vector2.ZERO
var clearance := 0.0


func blocks_step(from: Vector2, to: Vector2) -> bool:
	if clearance <= 0.0:
		return false
	var movement := to - from
	if movement.length_squared() <= Calc.EPS * Calc.EPS:
		return false
	var offset := from - obstacle
	if offset.length_squared() < clearance * clearance:
		# 重疊時容許退離，避免雙方卡住。
		return offset.dot(movement) < 0.0
	var nearest := Geometry2D.get_closest_point_to_segment(obstacle, from, to)
	return nearest.distance_squared_to(obstacle) < clearance * clearance


func plan(start: Vector2, goal: Vector2) -> PackedVector2Array:
	var route := Arena.path(start, goal)
	var from := start
	for waypoint in route:
		if blocks_step(from, waypoint):
			return PackedVector2Array()
		from = waypoint
	return route


func advance(from: Vector2, budget: float) -> Vector2:
	travelled = 0.0
	blocked = false
	while not points.is_empty():
		var next := points[0]
		var distance := from.distance_to(next)
		# 即使浮點誤差讓本步預算剛好歸零，也要移除已到達的節點。
		var reached := distance <= budget + Calc.EPS
		var end := next if reached else from.move_toward(next, budget)
		if blocks_step(from, end):
			points.clear()
			blocked = true
			break
		travelled += distance if reached else from.distance_to(end)
		from = end
		if not reached:
			break
		budget = maxf(0.0, budget - distance)
		points.remove_at(0)
	return from
