extends Node2D

const Arena = preload("res://戰場座標與路徑.gd")
const House = preload("res://孤兒院.gd")
const REACH := 24.0
const OPEN_TIME := .21
const SHUT_TIME := .36
const DARK := Color("#101010")
const EDGE := Color("#777777")
const SHADE := Color("191818")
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
	half_span = (gap.size.y if vertical else gap.size.x) * .5
	depth = 18.0 if vertical else (52.0 if entrance else 56.0)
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


func face_hit(point: Vector2) -> bool:
	return Rect2(-half_span, -depth * .5, half_span * 2, depth).has_point(point - position)


func _draw() -> void:
	var h := depth * .5
	var swing := smoothstep(0.0, 1.0, amount)
	draw_rect(Rect2(-half_span, -h, half_span * 2, depth), Color(0, 0, 0, .82 - .66 * swing))
	for x: float in [-half_span, half_span]:
		draw_rect(Rect2(x - 2, -h - 2, 4, depth + 4), SHADE)
		draw_line(Vector2(x, -h - 2), Vector2(x, h + 2), Color("555451"), 1.25, true)
	for y: float in [-h - 1, h + 1]:
		draw_rect(Rect2(-half_span - 2, y - 1, half_span * 2 + 4, 3), Color("353432"))
		draw_line(Vector2(-half_span, y), Vector2(half_span, y), Color("696863"))
	_draw_leaf(Vector2(2 - half_span, -h), 2 * half_span - 4, depth, swing)


# 各朝向共用一張 28 × 55 的門板，鉸鏈固定在左上角。
func _draw_leaf(hinge: Vector2, width: float, height: float, swing: float) -> void:
	if swing > .98:
		return
	var angle := swing * PI * .48
	var axis := Vector2(width / 28.0 * cos(angle), -.32 * sin(angle))
	var far := hinge + axis * 28
	draw_rect(Rect2(far, Vector2(1.8 * swing, height)), Color("292725"))
	draw_set_transform_matrix(Transform2D(axis, Vector2.DOWN * height / 55.0, hinge))
	draw_rect(Rect2(0,0,28,55), Color("55524f").darkened(.42 * swing))
	draw_rect(Rect2(0,0,28,55), DARK, false, 1.5)
	for panel: Rect2 in [Rect2(4,4,20,27), Rect2(4,36,20,15)]:
		draw_rect(panel.grow(1), Color("77746d"))
		draw_rect(panel, Color("2b2928"))
		draw_rect(panel.grow(-1.5), Color("43413f"))
		for i in 3:
			var p := panel.position + Vector2(5 + i * 5, 3 + i)
			draw_line(p, p + Vector2(.5, panel.size.y * .54), Color("575451"), .8)
	draw_line(Vector2(2,2),Vector2(2,52), Color("77736c"), 1)
	# 五金保持原比例，避免寬門把手被拉長。
	if width > 28:
		draw_set_transform_matrix(Transform2D(Vector2(cos(angle), axis.y), Vector2.DOWN,
			hinge + axis * 24 - Vector2(cos(angle), axis.y) * 24 + Vector2.DOWN * (height - 55) * .54))
	if swing < .92:
		draw_rect(Rect2(22,27,4,7), SHADE)
		draw_circle(Vector2(24,29.5), 1.8, Color("bcb8ab"))
		draw_circle(Vector2(23.5,29), .8, Color("eee9df"))
	if locked:
		var lock := Vector2(22 + sin(_rattle * 46) * _rattle * 3.0, 37)
		draw_arc(lock, 2.5, PI, TAU, 10, STEEL, 1.2)
		draw_rect(Rect2(lock - Vector2(3, 0), Vector2(6, 6)), STEEL)
		draw_circle(lock + Vector2(0, 2.5), 1, DARK)
	draw_set_transform(hinge)
	for y in [8.0, height - 11.0]:
		draw_rect(Rect2(-2,y,4,5), SHADE)
		draw_line(Vector2(-2,y),Vector2(2,y), EDGE)
