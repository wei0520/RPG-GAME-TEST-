extends Node2D

const Arena = preload("res://戰場座標與路徑.gd")
const House = preload("res://孤兒院.gd")
const REACH := 24.0
const OPEN_TIME := .21
const SHUT_TIME := .36
const DARK := Color("#101010")
const EDGE := Color("#67635c")
const SHADE := Color("191818")
const STEEL := Color("#bab7ae")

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


func prompt_anchor() -> Vector2:
	return position - Vector2(0, depth * .5 + 29)


func _draw() -> void:
	var h := depth * .5
	var swing := smoothstep(0.0, 1.0, amount)
	var w := half_span * 2
	draw_rect(Rect2(-half_span, -h, w, depth), Color(0, 0, 0, .83 - .72 * swing))
	# 內側門檻比外緣深，打開時仍能看出門框的厚度。
	draw_rect(Rect2(-half_span, h - 4, w, 6), Color("211f1e"))
	draw_line(Vector2(-half_span, h - 4), Vector2(half_span, h - 4), Color("383531"))
	for x: float in [-half_span, half_span]:
		draw_rect(Rect2(x - 2, -h - 2, 4, depth + 4), SHADE)
		draw_line(Vector2(x, -h - 2), Vector2(x, h + 2), Color("464340"), 1.25)
		draw_rect(Rect2(x - 2, h - 5, 4, 7), Color("2f2c29"))
	draw_rect(Rect2(-half_span - 2, h, w + 4, 2), Color("3b3834"))
	draw_line(Vector2(-half_span, h), Vector2(half_span, h), EDGE)
	_draw_leaf(Vector2(2 - half_span, -h), w - 4, depth, swing)
	_draw_lintel(-half_span, half_span, -h - 1)


func _draw_lintel(a: float, b: float, y: float) -> void:
	draw_rect(Rect2(a - 2, y - 2, b - a + 4, 4), Color("242220"))
	draw_rect(Rect2(a - 1, y - 1, b - a + 2, 2), Color("43403c"))
	draw_line(Vector2(a - 1, y - 1), Vector2(b + 1, y - 1), EDGE)
	draw_line(Vector2(a, y + 2), Vector2(b, y + 2), DARK, 2)


func _draw_panel(y: float, h: float, shade: float) -> void:
	# 內凹鑲板只有下緣吃光，留下深色頂邊與不等長的木紋。
	draw_rect(Rect2(3,y,22,h), Color("24201f").darkened(shade))
	draw_rect(Rect2(4,y+1,20,h-1), Color("635d55").darkened(shade))
	draw_rect(Rect2(4,y+1,19,h-2), Color("302c2a").darkened(shade))
	draw_rect(Rect2(5,y+2,18,h-3), Color("443e39").darkened(shade))
	draw_rect(Rect2(5,y+2,5,h-3), Color("49443f").darkened(shade))
	draw_rect(Rect2(17,y+2,6,h-3), Color("403c39").darkened(shade))
	for x in [10,17]:
		draw_line(Vector2(x,y+2), Vector2(x,y+h-1), Color("36322f").darkened(shade), .8)
	var glint := Color("554f49").darkened(shade)
	draw_line(Vector2(7,y+3), Vector2(7.5,y+h*.55), glint)
	draw_line(Vector2(14,y+h*.57), Vector2(13.5,y+h-2), glint)
	if h > 20:
		draw_line(Vector2(21,y+6), Vector2(20,y+14), glint)
		draw_rect(Rect2(12,y+8,1,3), Color("332f2c").darkened(shade))


# 正面和側面共用門扇，轉至接近平行時留一道暗邊貼著鉸鏈。
func _draw_leaf(hinge: Vector2, width: float, height: float, swing: float) -> void:
	var angle := swing * PI * .49
	# 遠端轉入門楣內側，避免全開時上角突出牆面。
	var axis := Vector2(width / 28.0 * cos(angle), -.30 * sin(angle) * (1.0 - .70 * swing))
	var shade := .54 * swing
	var far := hinge + axis * 28
	draw_rect(Rect2(far, Vector2(2.1 * swing, height)), Color("292724"))
	draw_set_transform_matrix(Transform2D(axis, Vector2.DOWN * height / 55.0, hinge))
	draw_rect(Rect2(0,0,28,55), Color("534d47").darkened(shade))
	draw_rect(Rect2(0,0,28,55), DARK, false, 1.3)
	_draw_panel(4, 26, shade)
	_draw_panel(36, 15, shade)
	draw_line(Vector2(1.5,2),Vector2(1.5,49), EDGE.darkened(shade))
	draw_line(Vector2(3,31),Vector2(22,31), Color("655e56").darkened(shade))
	draw_line(Vector2(4,34),Vector2(23,34), Color("39332f").darkened(shade))
	draw_rect(Rect2(1,1,26,2),Color(0,0,0,.25))
	# 把手與鎖的大小不隨門板寬度伸縮。
	var hardware := Vector2(cos(angle), axis.y)
	draw_set_transform_matrix(Transform2D(hardware, Vector2.DOWN, hinge + axis * 24 - hardware * 24 + Vector2.DOWN * (height - 55) * .54))
	var metal := Color("c4b89f").darkened(shade)
	draw_rect(Rect2(22,27,4,8), SHADE)
	draw_rect(Rect2(23,28,2,5), EDGE.darkened(shade))
	draw_circle(Vector2(24,30), 2.25, DARK)
	draw_circle(Vector2(24,29.5), 1.8, metal)
	draw_circle(Vector2(23.5,29), .8, Color("f2e6cc").darkened(shade))
	if locked:
		var lock := Vector2(22 + sin(_rattle * 46) * _rattle * 3.0, 37)
		draw_arc(lock, 2.3, PI, TAU, 10, STEEL, 1.3)
		draw_rect(Rect2(lock - Vector2(3.5,.5), Vector2(7,7)), DARK)
		draw_rect(Rect2(lock - Vector2(3,0), Vector2(6,5.5)), STEEL)
		draw_line(lock - Vector2(2,0),lock + Vector2(2,0), Color("eee9e1"))
		draw_circle(lock + Vector2(0,2), 1.1, DARK)
		draw_rect(Rect2(lock + Vector2(-.5,2), Vector2(1,2)), DARK)
	draw_set_transform(hinge)
	for y in [8.0, height - 11.0]:
		draw_rect(Rect2(-2,y,3,5), DARK)
		draw_rect(Rect2(-1,y,1,4), Color("504e4b"))
		draw_line(Vector2(-2,y),Vector2(1,y), EDGE)
	draw_set_transform(Vector2.ZERO)
