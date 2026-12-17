extends Node2D

const House = preload("res://孤兒院.gd")
const RoomPaper = preload("res://序章房間紙紋.gdshader")
const PaperTexture = preload("res://素材/序章/房間紙紋.jpg")
const FloorTexture = preload("res://素材/序章/房間舊木地板.jpg")
const Valley = preload("res://素材/河谷遠景.png")
const Curtain = preload("res://序章窗簾.gdshader")
const FurnishingInk = preload("res://孤兒院陳設.gdshader")
const BEDS = preload("res://素材/孤兒院/單人床.png")
const CABINET = preload("res://素材/孤兒院/櫥櫃.png")
const PLANTS = preload("res://素材/孤兒院/盆栽.png")
const OAK = preload("res://素材/孤兒院/拼板木桌.png")
const CLOCK = preload("res://素材/孤兒院/擺鐘.png")
const PANELING = preload("res://素材/孤兒院/牆裙.png")
const PAINTINGS = preload("res://素材/孤兒院/風景畫.png")
const DISHES = preload("res://素材/孤兒院/餐具.png")
const KITCHEN = preload("res://素材/孤兒院/餐房用品.png")
const HEARTH = preload("res://素材/孤兒院/石砌爐灶.png")
const EMBERS = preload("res://素材/孤兒院/爐火.png")
const POT = preload("res://素材/孤兒院/湯鍋.png")
const BARREL = preload("res://素材/孤兒院/木桶.png")
const WOODPILE = preload("res://素材/孤兒院/柴薪.png")
const COUNTER = preload("res://素材/孤兒院/廚櫃.png")
const WORKBENCH = preload("res://素材/孤兒院/備餐木檯.png")
const PAPERS = preload("res://素材/孤兒院/書信.png")
const LAMPS = preload("res://素材/孤兒院/桌燈.png")
const DESK = preload("res://素材/孤兒院/辦公桌.png")
const CHAIR = preload("res://素材/孤兒院/辦公椅.png")
const RUG = preload("res://素材/孤兒院/藤紋織毯.png")
const BED := House.BED
const OFFICE_RUG := Rect2(78, 141, 242, 135)
const Mirror = preload("res://寢室鏡子.gd")
const WALL_BASE := House.WALL_BASE
const INK := Color("#0b0b0b")
const WOOD_EDGE := Color("#525252")

var place: String
var plan: Dictionary
var finish := ShaderMaterial.new()
var mirror: Mirror


func _init(section: String) -> void:
	place = section
	plan = House.PLANS[section]
	position = plan.area.position
	name = section


func _ready() -> void:
	var ink := ShaderMaterial.new()
	ink.shader = FurnishingInk
	material = ink
	var window: Rect2 = plan.get("window", Rect2())
	if place == House.BEDROOM:
		for side: float in [1.0, -1.0]:
			var cloth := Node2D.new()
			cloth.position = window.position + Vector2(0 if side > 0 else window.size.x, -4)
			cloth.scale.x = side
			var wind := ShaderMaterial.new()
			wind.shader = Curtain
			wind.set_shader_parameter("side", side)
			cloth.material = wind
			cloth.draw.connect(_draw_curtain.bind(cloth, side))
			add_child(cloth)
		mirror = Mirror.new()
		add_child(mirror)
	var paper := ColorRect.new()
	paper.name = "PaperAndLight"
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.size = plan.area.size
	finish.shader = RoomPaper
	finish.set_shader_parameter("paper_texture", PaperTexture)
	finish.set_shader_parameter("wood_texture", FloorTexture)
	# 紙紋和窗光仍保留在家具表面，地板紋理只出現在空地。
	var covers: Array[Vector4] = []
	for fixture: Array in plan.fixtures:
		var bounds: Rect2 = fixture[1]
		covers.append(Vector4(bounds.position.x, bounds.position.y, bounds.end.x, bounds.end.y))
	if place == House.OFFICE:
		covers.append(Vector4(OFFICE_RUG.position.x, OFFICE_RUG.position.y, OFFICE_RUG.end.x, OFFICE_RUG.end.y))
	finish.set_shader_parameter("cover_count", mini(covers.size(), 8))
	covers.resize(8)
	finish.set_shader_parameter("covers", covers)
	finish.set_shader_parameter("room_size", paper.size)
	finish.set_shader_parameter("room_origin", position)
	finish.set_shader_parameter("corridor", House.is_corridor(place))
	finish.set_shader_parameter("hall_edges", Vector2(House.CROSS_HALL.position.y + WALL_BASE, House.BOUNDS.end.y))
	finish.set_shader_parameter("entry_center", Vector2(House.GATE.get_center().x, House.BOUNDS.end.y + 10))
	finish.set_shader_parameter("window_sill", Vector2(window.get_center().x, WALL_BASE))
	finish.set_shader_parameter("has_window", plan.has("window"))
	if place == House.BEDROOM:
		finish.set_shader_parameter("bed_bounds", Vector4(BED.position.x, BED.position.y, BED.size.x, BED.size.y))
		var a: Vector2 = House.OTHER_BEDS[0].position
		var b: Vector2 = House.OTHER_BEDS[1].position
		finish.set_shader_parameter("other_beds", Vector4(a.x, a.y, b.x, b.y))
	else:
		finish.set_shader_parameter("wood_strength", .62)
	if place == House.KITCHEN:
		finish.set_shader_parameter("ember_origin", House.HEARTH.position + Vector2(46, 15))
	if place == House.HALL:
		finish.set_shader_parameter("passage", Vector2(House.SCHOOL_GAP.position.x, House.SCHOOL_GAP.end.x) - Vector2.ONE * position.x)
	paper.material = finish
	add_child(paper)


func _draw() -> void:
	var room: Vector2 = plan.area.size
	draw_rect(Rect2(Vector2.ZERO, room), Color("#161616"))
	if place == House.HALL:
		# 教室下緣接的是真正的走道，木地板從牆中間穿過。
		_back_wall(0, House.SCHOOL_GAP.position.x - position.x)
		_back_wall(House.SCHOOL_GAP.end.x - position.x, room.x)
	else:
		_back_wall(0, room.x)
	for x: float in plan.posts:
		draw_rect(Rect2(x - 3, 10, 19, WALL_BASE - 9), Color(Color.BLACK, .42))
		draw_rect(Rect2(x, 10, 14, WALL_BASE - 9), Color("#151515"))
		if plan.has("window"):
			var lit_side := x + (13 if x < plan.window.get_center().x else 1)
			_draw_pencil_line(Vector2(lit_side, 11), Vector2(lit_side, WALL_BASE), Color("#494949"), 1.1)
		_draw_pencil_line(Vector2(x + 6, 20), Vector2(x + 5, 86), Color("#282828"), .8)
	if place in [House.BEDROOM, House.KITCHEN, House.CLASSROOM, House.OFFICE]:
		var x := 0.0 if place in [House.BEDROOM, House.KITCHEN] else room.x - 7
		draw_rect(Rect2(x, WALL_BASE, 7, room.y - WALL_BASE), INK)
		_draw_pencil_line(Vector2(x + 3, WALL_BASE), Vector2(x + 3, room.y - 3), Color("#343434"), 1.3)
	if place == House.CLASSROOM:
		_front_edge(0, House.SCHOOL_GAP.position.x - position.x, room.y)
		_front_edge(House.SCHOOL_GAP.end.x - position.x, room.x, room.y)
	elif place == House.HALL:
		_front_edge(0, House.GATE.position.x - position.x, room.y)
		_front_edge(House.GATE.end.x - position.x, room.x, room.y)
	else:
		_front_edge(0, room.x, room.y)
	if plan.has("window"):
		_draw_window(plan.window)
	match place:
		House.BEDROOM:
			_prop(PAINTINGS, Rect2(7, 101, 81, 25), Rect2(24, 43, 56, 23), .75)
			_prop(CLOCK, Rect2(6, 22, 20, 74), Rect2(132, 30, 23, 89), .86)
			for i in House.OTHER_BEDS.size():
				_draw_bed(House.OTHER_BEDS[i], i + 1)
			_draw_bed(BED)
		House.NORTH:
			_plant(plan.plant)
			_mat(Rect2(51, 167, 74, 344))
		House.HALL:
			_notice_board()
			_mat(Rect2(48, 218, 92, 62))
		House.KITCHEN:
			_kitchen_wall()
		House.DINING:
			_shelf(Rect2(32, 33, 138, 95), true)
			_plant(plan.plant)
		House.CLASSROOM:
			draw_set_transform(Vector2(-145, 0))
			_blackboard()
			draw_set_transform(Vector2.ZERO)
			_shelf(Rect2(332, 58, 61, 70))
		House.OFFICE:
			_shelf(Rect2(24, 19, 85, 111))
			_shelf(Rect2(289, 19, 87, 111))
			_prop(RUG, Rect2(0, 64, 160, 64), OFFICE_RUG, .37)
	for fixture: Array in plan.fixtures:
		var bounds: Rect2 = fixture[1]
		draw_set_transform(bounds.position)
		# 陰影沿窗光偏向左下。四邊逐層淡出，留出桌腳下方的空隙。
		for inset in range(0, 10, 2):
			var shadow := Rect2(Vector2(-6, 7), bounds.size).grow(3 - inset)
			draw_rect(shadow, Color(Color.BLACK, .085))
		match fixture[0]:
			"range": _hearth()
			"woodpile":
				_prop(WOODPILE, Rect2(64,64,64,32), Rect2(-2,-4,49,26), .75)
				_prop(WOODPILE, Rect2(64,64,64,32), Rect2(-3,-10,49,26), .88)
				_prop(WOODPILE, Rect2(160,0,32,32), Rect2(3,-18,34,29), .90)
			"barrel": _prop(BARREL, Rect2(32,0,32,49), Rect2(0,-32,38,58), .95)
			"counter": _kitchen_counter()
			"prep": _prep_table()
			"bench": _bench(Vector2.ZERO, bounds.size.x)
			"table": _dining_table(bounds.size.x)
			"desk": _school_desk(bounds.position)
			"bureau": _office_desk()
		draw_set_transform(Vector2.ZERO)


# 木面、短凳及紙張共用一套灰階筆觸。
func _line(a: Vector2, b: Vector2, value: float, weight := 1.0) -> void:
	draw_line(a, b, Color(value, value, value), weight, true)


func _wood(rect: Rect2, value := .23, depth := 6.0) -> void:
	var p := rect.position
	var q := rect.end
	draw_rect(Rect2(p - Vector2.ONE, rect.size + Vector2(2, depth + 2)), Color("#090909"))
	draw_rect(rect, Color(value, value, value))
	_line(p, Vector2(q.x, p.y + .35), value + .24, 1.35)
	_line(Vector2(p.x, q.y), q, value + .11)
	_line(Vector2(p.x + 1, q.y + 2), q + Vector2(-1, 2), .12, 2.5)
	for y in range(3, int(rect.size.y) - 1, 4):
		var shift := .30 + sin(p.y + y * 4.2) * .27
		var start := p + Vector2(rect.size.x * shift, y)
		_line(start, start + Vector2(rect.size.x * (.28 + cos(y) * .11), .55), value - .044, .8)


func _bench(p: Vector2, width: float) -> void:
	for x: float in [p.x + 5, p.x + width - 10]:
		draw_rect(Rect2(x, p.y + 9, 6, 15), Color("#101010"))
		_line(Vector2(x, p.y + 12), Vector2(x, p.y + 22), .33)
	_wood(Rect2(p, Vector2(width, 12)), .21, 4)


func _mat(rect: Rect2) -> void:
	draw_rect(rect, Color("#1b1b1b"))
	for inset: float in [3.0, 7.0]:
		draw_rect(rect.grow(-inset), Color("#454545"), false, .85)
	for y: float in [rect.position.y + 12, rect.end.y - 12]:
		for x in range(14, int(rect.size.x) - 9, 11):
			var p := Vector2(rect.position.x + x, y)
			_line(p - Vector2(3, 0), p - Vector2(0, 2), .21)
			_line(p - Vector2(0, 2), p + Vector2(3, 0), .21)
	for x: float in [rect.position.x, rect.end.x]:
		for y in range(2, int(rect.size.y), 4):
			var p := Vector2(x, rect.position.y + y)
			_line(p, p + Vector2(4 * signf(x - rect.get_center().x), .55 * sin(y)), .21)


# 圖集裁切以原圖像素為準，目的矩形沿用原有家具和通行範圍。
func _prop(sheet: Texture2D, region: Rect2, dest: Rect2, tone := 1.0) -> void:
	draw_texture_rect_region(sheet, dest, region, Color(tone, tone, tone))


func _plant(p: Vector2) -> void:
	var region := Rect2(128, 33, 32, 47)
	if place == House.DINING:
		region = Rect2(64, 0, 32, 80)
	var height := 46 if place != House.DINING else 66
	draw_set_transform(p, 0, Vector2(1, .32))
	draw_circle(Vector2(-3, 1), 14, Color(0, 0, 0, .51))
	draw_set_transform(Vector2.ZERO)
	_prop(PLANTS, region,
		Rect2(p.x - 17, p.y - height, 34, height), .86)


func _notice_board() -> void:
	_wood(Rect2(65, 34, 77, 47), .13, 3)
	for i in 3:
		var p := Vector2(72 + i * 21, 42 + [2, -3, 4][i])
		_prop(PAPERS, Rect2(42 if i != 1 else 10, 67, 15, 23), Rect2(p, Vector2(16, 25)), .68)
		draw_circle(p + Vector2(7, 3), 1.45, Color("#282321"))


func _shelf(rect: Rect2, dishes := false) -> void:
	draw_rect(rect.grow_individual(4, 0, 0, 5), Color(0, 0, 0, .52))
	var slots := 3 if dishes else 2
	var slot_width := rect.size.x / slots
	for i in slots:
		var column := 1 if dishes else 2 + (i + int(rect.position.x)) % 3
		var dest := Rect2(rect.position + Vector2(i * slot_width, 0), Vector2(slot_width, rect.size.y))
		if dishes and i == 1:
			_prop(CABINET, Rect2(64, 5, 32, 69), dest, 1.22)
		else:
			_prop(CABINET, Rect2(32 * column, 101, 32, 69), dest, 1.05)


func _blackboard() -> void:
	_wood(Rect2(166, 24, 173, 72), .24)
	draw_rect(Rect2(171, 29, 163, 62), Color("#111111"))
	var chalk := Color("#939393")
	draw_arc(Vector2(207, 60), 20, 0, TAU, 33, chalk, 1.18, true)
	_line(Vector2(187, 61), Vector2(226, 60), .5)
	_line(Vector2(207, 41), Vector2(207, 80), .42)
	draw_polyline(PackedVector2Array([Vector2(254, 78), Vector2(274, 40),
		Vector2(309, 77), Vector2(254, 78)]), chalk, 1.05, true)
	for y in range(45, 77, 5):
		_line(Vector2(274, y), Vector2(274, y + 2), .46)
	_line(Vector2(306, 89), Vector2(316, 89), .82, 2)


func _kitchen_wall() -> void:
	_shelf(Rect2(202, 28, 78, 85), true)
	_wood(Rect2(129, 44, 66, 4), .23, 1.0)
	for x in [135, 158, 183]:
		_line(Vector2(x,46),Vector2(x,55),.14,2.5)
		draw_circle(Vector2(x,46),1.3,Color("#ad9c87"))
	_prop(KITCHEN, Rect2(160,41,13,23), Rect2(124,49,23,40), 1.45)
	_prop(KITCHEN, Rect2(173,41,9,14), Rect2(152,49,16,25), 1.53)
	_prop(KITCHEN, Rect2(184,41,8,19), Rect2(178,49,14,33), 1.68)


func _hearth() -> void:
	# 以原圖集的石造壁爐作為灶口，餘燼置於鍋底。
	_prop(HEARTH, Rect2(7,113,82,76), Rect2(-1,-85,94,121), .92)
	_prop(EMBERS, Rect2(0,128,32,32), Rect2(23,-10,46,34), 1.15)
	_line(Vector2(23,-27),Vector2(69,-27),.13,2.8)
	_line(Vector2(23,-28),Vector2(69,-28),.48,.85)
	_line(Vector2(46,-27),Vector2(46,-13),.40,1.5)
	_prop(POT, Rect2(0,0,32,32), Rect2(29,-19,34,34), 1.32)


func _kitchen_counter() -> void:
	_prop(COUNTER, Rect2(64,140,128,46), Rect2(0,-9,148,53), 1.13)
	_prop(KITCHEN, Rect2(128,65,31,28), Rect2(5,-26,39,35), .92)
	_prop(DISHES, Rect2(3,37,27,22), Rect2(55,-7,24,17), .66)
	_prop(KITCHEN, Rect2(132,37,24,22), Rect2(106,-14,29,24), .95)


func _prep_table() -> void:
	_prop(WORKBENCH, Rect2(33,7,94,46), Rect2(-2,-11,142,66), .76)
	_prop(KITCHEN, Rect2(98,68,30,21), Rect2(9,-1,33,22), .91)
	# 砧板只作場景陳設。菜刀另由任務進度控制，拾取後留下刀痕。
	var center := House.BOARD_CENTER - House.PREP_TABLE.position
	var board := Rect2(center - Vector2(27,15), Vector2(54,30))
	_wood(board, .34, 2)
	_prop(KITCHEN, Rect2(66,71,28,19), board.grow(-1), 1.03)
	for i in 5:
		var p := center + Vector2(-14 + 5*i, -7 + 2*sin(i))
		_line(p, p + Vector2(6+i,10-i), .34,.8)


func _dining_table(width: float) -> void:
	_bench(Vector2(11, 0), width - 22)
	_wood(Rect2(0, 17, width, 55), .22, 10)
	for y in [34, 54]:
		_line(Vector2(1, y), Vector2(width - 1, y + .5), .14)
	for x: float in [40., 117., 206., 285.]:
		for y: float in [29., 60.]:
			var p := Vector2(x + 3 * sin(y + x), y + 1.6 * sin(x))
			_prop(DISHES, Rect2(3, 37, 27, 22), Rect2(p - Vector2(11, 8), Vector2(22, 16)), .70)
			_line(p + Vector2(15, -4), p + Vector2(14, 6), .53, 1)
			draw_circle(p + Vector2(15, -4), 1.6, Color("#908c82"))
	_prop(KITCHEN, Rect2(34, 69, 30, 20), Rect2(66, 36, 37, 20), .88)
	_prop(KITCHEN, Rect2(34, 99, 28, 27), Rect2(150, 27, 27, 26), .96)
	_prop(KITCHEN, Rect2(98, 68, 30, 21), Rect2(234, 31, 37, 22), 1.0)
	_bench(Vector2(11, 86), width - 22)


func _school_desk(at: Vector2) -> void:
	_bench(Vector2(25, 29), 41)
	_prop(OAK, Rect2(7, 21, 82, 43), Rect2(0, 0, 91, 44), .79)
	if at.x == 160 or (at.x == 36 and at.y > 250):
		var x := 28 + sin(at.y + at.x) * 10
		if at.y < 250:
			_prop(PAPERS, Rect2(69, 66, 22, 22), Rect2(x, 2, 23, 21), .72)
		elif at.x == 36:
			_prop(PAPERS, Rect2(4, 37, 22, 17), Rect2(50, 6, 23, 15), .75)
		else:
			_prop(PAPERS, Rect2(40, 72, 18, 20), Rect2(x, 4, 19, 19), .67)
			_line(Vector2(x + 26, 17), Vector2(x + 30, 6), .65, 1.3)


func _office_desk() -> void:
	_prop(CHAIR, Rect2(1, 2, 31, 38), Rect2(61, -12, 50, 60), 1.55)
	_prop(DESK, Rect2(96, 12, 96, 39), Rect2(0, 18, 172, 66), 1.1)
	_prop(PAPERS, Rect2(9, 67, 16, 22), Rect2(19, 20, 20, 25), .69)
	_prop(PAPERS, Rect2(38, 71, 20, 21), Rect2(68, 23, 26, 22), .87)
	_prop(LAMPS, Rect2(0, 0, 32, 32), Rect2(124, -1, 35, 37), .91)


func _back_wall(left: float, right: float) -> void:
	draw_rect(Rect2(left, 0, right - left, WALL_BASE), Color("#242424"))
	var panels := maxi(1, roundi((right - left) / 36.0))
	var width := (right - left) / panels
	for i in panels:
		_prop(PANELING, Rect2(0, 8, 32, 24), Rect2(left + i * width, WALL_BASE - 37, width, 27), .76)
	for y: float in [0.0, WALL_BASE - 11]:
		draw_rect(Rect2(left, y, right - left, 12), INK)
		_draw_pencil_line(Vector2(left + 5, y + 2), Vector2(right - 5, y + 2), WOOD_EDGE, 1.0)
		_draw_pencil_line(Vector2(left + 12, y + 9), Vector2(right - 9, y + 9), Color("#353535"), .85)


func _front_edge(left: float, right: float, y: float) -> void:
	draw_rect(Rect2(left, y - 7, right - left, 7), INK)
	_draw_pencil_line(Vector2(left + 3, y - 7), Vector2(right - 3, y - 7), Color("#3b3b3b"), 1.05)


func _draw_window(window: Rect2) -> void:
	draw_set_transform(window.position)
	var frame := Rect2(Vector2.ZERO, window.size)
	_draw_worn_frame(frame.grow(5), INK, WOOD_EDGE)
	var view_x := clampf(position.x * .82 + 75.0, 0, Valley.get_width() - 578.0)
	draw_texture_rect_region(Valley, frame, Rect2(view_x, 104, 578, 475))
	draw_rect(frame, Color(Color.WHITE, .12))
	var center := frame.get_center()
	_draw_pencil_line(Vector2(center.x, 0), Vector2(center.x + .4, frame.end.y), Color("#222222"), 3.6)
	_draw_pencil_line(Vector2(0, center.y - 3), Vector2(frame.end.x, center.y - 2.7), Color("#222222"), 2.9)
	draw_rect(Rect2(-9, frame.end.y, frame.size.x + 18, 6), Color("#181818"))
	_draw_pencil_line(Vector2(-9, frame.end.y), frame.end + Vector2(9, .2), Color("#a3a3a3"), 1.6)
	_draw_pencil_line(Vector2(-13, -5), Vector2(frame.size.x + 13, -5), WOOD_EDGE, 2.1)
	draw_set_transform(Vector2.ZERO)


func _draw_curtain(cloth: Node2D, side: float) -> void:
	var tie := 47.0 + side * 2.5
	var knot := -4.0 + side * 1.3
	var folds := PackedVector2Array([Vector2(-10, 0), Vector2(17, 0), Vector2(12, 17),
		Vector2(6, 33), Vector2(knot + 3, tie), Vector2(4, 64), Vector2(4, 77), Vector2(-2, 75),
		Vector2(-7, 78), Vector2(-14, 75), Vector2(-10, 58), Vector2(knot - 4, tie), Vector2(-12, 21)])
	cloth.draw_colored_polygon(folds, Color("#414141"))
	cloth.draw_polyline(folds.slice(1, 9), Color("#909090"), 1.0, true)
	cloth.draw_polyline(PackedVector2Array([Vector2(8, 2), Vector2(2 + side * 2, 24 + side), Vector2(knot, tie)]), Color("#626262"), 1.65, true)
	cloth.draw_polyline(PackedVector2Array([Vector2(-4, 1), Vector2(-5 + side, 22), Vector2(knot - 2, tie)]), Color("#303030"), 2.2 + side * .6, true)
	cloth.draw_polyline(PackedVector2Array([Vector2(knot, tie), Vector2(-3 - side, 61), Vector2(-1 - side * 2, 74)]), Color("#666666"), 1.35, true)
	cloth.draw_line(Vector2(knot - 5, tie), Vector2(knot + 4, tie - side), Color("#999999"), 2.1, true)


func _draw_pencil_line(from: Vector2, to: Vector2, ink: Color, weight: float) -> void:
	var span := from.distance_to(to)
	var count := clampi(ceili(span / 39.0), 2, 14)
	var normal := from.direction_to(to).orthogonal()
	var seed := from.dot(Vector2(.14, .11)) + to.x * .04
	var amplitude := 1.0 + .2 * sin(seed * .73)
	var points := PackedVector2Array([from])
	for step in range(1, count):
		var progress := float(step) / float(count)
		var sway := sin(seed + step * 2.19) * amplitude * sin(progress * PI)
		points.append(from.lerp(to, progress) + normal * sway)
	points.append(to)
	draw_polyline(points, Color(ink, ink.a * .19), weight + 1.2, true)
	for step in range(count):
		var pressure := .86 + .17 * sin(seed + step * 1.71)
		draw_line(points[step], points[step + 1], Color(ink, ink.a * pressure), weight * pressure, true)


func _draw_worn_frame(bounds: Rect2, fill: Color, edge: Color) -> void:
	var start := bounds.position
	var end := bounds.end
	var corners := PackedVector2Array([
		start + Vector2(1.7, .35), Vector2(end.x - 2.1, start.y - .5),
		Vector2(end.x + .3, start.y + 2.2), end + Vector2(-.5, -2.8),
		end + Vector2(-2.7, .35), Vector2(start.x + 2.25, end.y - .35),
		Vector2(start.x - .5, end.y - 2.15), start + Vector2(.45, 2.75),
	])
	draw_colored_polygon(corners, fill)
	for index in range(corners.size()):
		_draw_pencil_line(corners[index], corners[(index + 1) % corners.size()], edge, 1.0)


func _draw_bed(bed: Rect2, style := 0) -> void:
	var source: Rect2 = [Rect2(262, 232, 50, 88), Rect2(134, 8, 50, 88), Rect2(390, 8, 50, 88)][style]
	draw_rect(Rect2(bed.position + Vector2(-3, 5), bed.size), Color(Color.BLACK, .61))
	if style == 1:
		draw_set_transform(Vector2(bed.end.x, bed.position.y), 0, Vector2(-1, 1))
		_prop(BEDS, source, Rect2(Vector2.ZERO, bed.size), .90)
		draw_set_transform(Vector2.ZERO)
	else:
		_prop(BEDS, source, bed, .90)


static func draw_quilt(canvas: CanvasItem) -> void:
	# 起身時只把床單下半段疊回主角腰前，與底層床鋪對齊。
	var start := 32.0
	var drop := start / 88.0 * BED.size.y
	var dest := BED.grow_side(SIDE_TOP, -drop)
	canvas.draw_texture_rect_region(BEDS, dest, Rect2(262, 232 + start, 50, 88 - start), Color(.90, .90, .90))
