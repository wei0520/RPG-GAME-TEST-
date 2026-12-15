extends Node2D

const Arena = preload("res://戰場座標與路徑.gd")
const House = preload("res://孤兒院.gd")
const REACH := 24.0
const OPEN_TIME := .21
const SHUT_TIME := .36
const DARK := Color("#101010")
const EDGE := Color("#777777")
const STEEL := Color("#cacaca")

var gap: Rect2
var passage: Rect2
var half_span: float
var depth: float
var amount := 0.0
var locked: bool
var open_requested := false
var _rattle := 0.0


func _init(opening: Rect2, vertical: bool, entrance := false, sealed := false) -> void:
	locked = sealed
	gap = opening
	# 側門的門框對齊鞋底。換算到角色中心，避免貼近上緣穿過門板。
	passage = gap.grow_individual(0, House.TOE, 0, -House.HEEL) if vertical else gap
	position = gap.get_center()
	rotation = PI * .5 if vertical else 0.0
	half_span = (gap.size.y if vertical else gap.size.x) * .5
	depth = 20.0 if vertical else (30.0 if entrance else 64.0)
	if entrance:
		position.y = gap.position.y + depth * .5
	elif not vertical:
		position.y = gap.end.y - depth * .5 - 4


func _ready() -> void:
	set_process(false)


func rattle() -> void:
	if not locked:
		return
	_rattle = .42
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_rattle = maxf(0.0, _rattle - delta)
	queue_redraw()
	if _rattle == 0:
		set_process(false)


func in_reach(player: Vector2) -> bool:
	return player.distance_to(player.clamp(gap.position, gap.end)) <= REACH


func can_toggle(player: Vector2) -> bool:
	# 門洞內保留通行空間，走到任一側才可關門。
	if locked or not in_reach(player):
		return false
	return not open_requested or Arena.segment_clear(player, player, passage)


func toggle(player: Vector2) -> void:
	if can_toggle(player):
		open_requested = not open_requested


func blocks(from: Vector2, to: Vector2) -> bool:
	if open_requested and amount >= 1.0:
		return false
	return not Arena.segment_clear(from, to, passage)


func advance(delta: float) -> void:
	var old := amount
	amount = move_toward(amount, 1.0 if open_requested else 0.0, delta / (OPEN_TIME if open_requested else SHUT_TIME))
	if amount != old:
		queue_redraw()


func _draw() -> void:
	var h := depth * .5
	var open := smoothstep(.0, 1.0, amount)
	var track := Rect2(-half_span, -h, half_span * 2, depth)
	draw_rect(track, Color(0, 0, 0, .32 - .2 * open))
	for y: float in [-h, h]:
		draw_line(Vector2(-half_span, y), Vector2(half_span, y), DARK, 2.45)
		draw_line(Vector2(-half_span, y - 1), Vector2(half_span, y - 1), Color(EDGE, .49), .85)
	_leaf(half_span - (2.0 * half_span - 2.0) * open, h)
	for x: float in [-half_span, half_span]:
		var post := Rect2(x - 4, -h - 3, 8, depth + 6)
		draw_rect(post, DARK)
		draw_rect(post.grow(-2.0), Color("#303030"))
		draw_rect(post.grow(-2.0), Color("#656565"), false, .82)
		draw_line(Vector2(x - .76,-h + 1), Vector2(x - .76,h), Color("#191919"), 1.2)
		draw_rect(Rect2(x - 5, -h - 4, 10, 4), Color("#444444"))
		draw_line(Vector2(x - 5, -h - 4), Vector2(x + 5,-h - 4), EDGE, 1.1)
	if depth > 40:
		draw_rect(Rect2(-half_span - 6, -h - 5, half_span * 2 + 12, 6), Color("#333333"))
		draw_line(Vector2(-half_span - 6, -h - 5), Vector2(half_span + 6,-h - 5), EDGE, 1.1)


func _leaf(right: float, h: float) -> void:
	var left := -half_span
	if right < left + 4:
		return
	var wood := Color("#303030") if locked else Color("#3c3c3c")
	draw_rect(Rect2(left, -h, right - left, depth + 1.0), DARK)
	draw_rect(Rect2(left, -h + 1, right - left - 1.5, depth - 2), wood)
	# 木板、橫檔及把手跟著門移動，超出左門框的部分不繪製。
	for i in range(1, 6):
		var x := right - half_span * .4 * i
		if x < left + 2:
			break
		draw_line(Vector2(x,4 - h), Vector2(x,h - 4), Color("#181818"), .92)
		draw_line(Vector2(x + 1.3,4 - h), Vector2(x + 1.3,h - 4), Color("#515151"), .73)
		draw_line(Vector2(x + 4,5 - h), Vector2(x + 4.54,h * .21 + sin(i) * 3), wood.lightened(.052), .8)
	if right > left + 6:
		var rails := [-h + 2, h - 5]
		if h > 16:
			rails.append(h * .25)
		for y: float in rails:
			draw_rect(Rect2(left, y, right - left - 2, 3), wood.lightened(.044))
			draw_line(Vector2(left,y + 3), Vector2(right - 2,y + 3), DARK, .86)
		draw_line(Vector2(right - 2.4,1 - h), Vector2(right - 2.4,h - 2), EDGE, .92)
	if right > left + 15:
		var pull := Vector2(right - 11, -.6 + sin(_rattle * 46) * _rattle * 4.0)
		draw_rect(Rect2(pull - Vector2(3.75,5), Vector2(7.5,11)), DARK)
		draw_arc(pull + Vector2(0,1), 2.75, 0, TAU, 14, Color("#a1a1a1"), 1.12, true)
		draw_circle(pull - Vector2(0,1.64), 1.46, STEEL, true, -1.0, true)
	if locked:
		# 門閂在試開時短暫晃動，門板本身始終關閉。
		var padlock := Vector2(half_span - 10, -7)
		draw_arc(padlock, 3, PI, TAU, 10, STEEL, 1.4)
		draw_rect(Rect2(padlock - Vector2(4, 0), Vector2(8, 6)), STEEL)
		draw_circle(padlock + Vector2(0, 2), 1.0, DARK)
		var slide := sin(_rattle * 46) * _rattle * 4.0
		var metal := EDGE.lerp(STEEL, _rattle * 2.0)
		draw_rect(Rect2(half_span - 19 + slide, -12, 22, 5), DARK)
		draw_line(Vector2(half_span - 19 + slide,-11), Vector2(half_span + 3,-11), metal, 1.2)
		draw_rect(Rect2(half_span - 12, -14, 5, 9), metal)
