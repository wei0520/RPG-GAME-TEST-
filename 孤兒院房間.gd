extends Node2D

const House = preload("res://孤兒院.gd")
const RoomPaper = preload("res://序章房間紙紋.gdshader")
const PaperTexture = preload("res://素材/序章/房間紙紋.jpg")
const FloorTexture = preload("res://素材/序章/房間舊木地板.jpg")
const Valley = preload("res://素材/河谷遠景.png")
const Curtain = preload("res://序章窗簾.gdshader")
const BED := House.BED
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
	var window: Rect2 = plan.window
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
	finish.set_shader_parameter("room_size", paper.size)
	finish.set_shader_parameter("room_origin", position)
	finish.set_shader_parameter("corridor", House.is_corridor(place))
	finish.set_shader_parameter("hall_edges", Vector2(House.CROSS_HALL.position.y + WALL_BASE, House.BOUNDS.end.y))
	finish.set_shader_parameter("entry_center", Vector2(House.GATE.get_center().x, House.BOUNDS.end.y + 10))
	finish.set_shader_parameter("window_sill", Vector2(window.get_center().x, WALL_BASE))
	if place == House.BEDROOM:
		finish.set_shader_parameter("bed_bounds", Vector4(BED.position.x, BED.position.y, BED.size.x, BED.size.y))
		var a: Vector2 = House.OTHER_BEDS[0].position
		var b: Vector2 = House.OTHER_BEDS[1].position
		finish.set_shader_parameter("other_beds", Vector4(a.x, a.y, b.x, b.y))
	else:
		finish.set_shader_parameter("wood_strength", .62)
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
		var lit_side := x + (13 if x < plan.window.get_center().x else 1)
		_draw_pencil_line(Vector2(lit_side, 11), Vector2(lit_side, WALL_BASE), Color("#494949"), 1.1)
		_draw_pencil_line(Vector2(x + 6, 20), Vector2(x + 5, 86), Color("#282828"), .8)
	if place in [House.BEDROOM, House.DINING, House.CLASSROOM, House.OFFICE]:
		var x := 0.0 if place in [House.BEDROOM, House.DINING] else room.x - 7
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
	_draw_window(plan.window)
	match place:
		House.BEDROOM:
			for i in House.OTHER_BEDS.size():
				_draw_bed(House.OTHER_BEDS[i], i + 1)
			_draw_bed(BED)
		House.NORTH:
			_plant(plan.plant)
			_mat(Rect2(51, 167, 74, 344))
		House.HALL:
			_notice_board()
			_plant(plan.plant)
			_mat(Rect2(48, 218, 92, 62))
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
			_mat(Rect2(77, 143, 244, 138))
	for fixture: Array in plan.fixtures:
		var bounds: Rect2 = fixture[1]
		draw_set_transform(bounds.position)
		# 陰影沿窗光偏向左下。四邊逐層淡出，留出桌腳下方的空隙。
		for inset in range(0, 10, 2):
			var shadow := Rect2(Vector2(-6, 7), bounds.size).grow(3 - inset)
			draw_rect(shadow, Color(Color.BLACK, .085))
		match fixture[0]:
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


func _plant(p: Vector2) -> void:
	draw_set_transform(p)
	draw_colored_polygon(PackedVector2Array([Vector2(-11, -19), Vector2(11, -19),
		Vector2(7, 0), Vector2(-8, 0)]), Color("#363636"))
	_wood(Rect2(-12, -23, 24, 4), .26, 2)
	for i in 7:
		var root := Vector2(0, -22)
		var tip := Vector2((i - 3) * 6.6, -51 + absf(i - 3) * 5 + 5 * sin(i * 4.6))
		var mid := root.lerp(tip, .6) - Vector2(0, 5)
		var side := root.direction_to(tip).orthogonal() * 4
		draw_colored_polygon(PackedVector2Array([root, mid + side, tip, mid - side]),
			Color("#545454") if i % 2 else Color("#393939"))
		_line(mid + side, tip, .49)
	draw_set_transform(Vector2.ZERO)


func _notice_board() -> void:
	_wood(Rect2(65, 34, 77, 47), .13, 3)
	for i in 3:
		var p := Vector2(71 + i * 22, 43 + sin(i * 4) * 3)
		draw_rect(Rect2(p, Vector2(17, 24 + i * 2)), Color("#888888") if i != 1 else Color("#666666"))
		draw_circle(p + Vector2(8, 2), 1.5, Color("#191919"))
		for n in 3:
			_line(p + Vector2(3, 9 + n * 4), p + Vector2(14 - n, 9.4 + n * 4), .26, .75)


func _shelf(rect: Rect2, dishes := false) -> void:
	draw_set_transform(rect.position)
	var w := rect.size.x
	var h := rect.size.y
	draw_rect(Rect2(-4, 0, w + 7, h + 6), Color("#0a0a0a"))
	for x: float in [0., w - 6]:
		draw_rect(Rect2(x, 0, 6, h), Color("#252525"))
		_line(Vector2(x, 3), Vector2(x + .2, h), .36)
	var rows := 3 if h < 100 else 4
	for i in rows:
		var y := (i + 1) * (h - 6) / rows
		_wood(Rect2(1, y, w - 2, 4), .19, 2)
		if dishes and i == rows - 1:
			for left: float in [7., w * .5 + 1]:
				_wood(Rect2(left, y - 20, w * .5 - 8, 18), .19, 2)
				draw_circle(Vector2(w * .5 - 8 if left < 8 else w * .5 + 8, y - 11), 1.8, Color("#919191"))
		elif dishes:
			for j in 4:
				var p := Vector2(23 + j * 30, y - 9)
				for n in (1 + (i + j * 2) % 3):
					var rim := p - Vector2(0, n * 3)
					draw_arc(rim, 9, .2, PI - .2, 14, Color("#747474"), 2, true)
					_line(rim - Vector2(10, 0), rim + Vector2(10, 0), .54)
		else:
			var x := 9.0
			while x < w - 12:
				var tone := .24 + .13 * sin(x * 3.2 + y)
				var spine := 4 + fmod(x * 1.7 + y, 4)
				var height := (h / rows - 8.0) * (.84 + .16 * sin(x + i))
				draw_rect(Rect2(x, y - height, spine, height), Color(tone, tone, tone))
				_line(Vector2(x, y - 4), Vector2(x + spine, y - 4), tone + .19)
				x += spine + 1.5
	_wood(Rect2(-3, -3, w + 6, 5), .26, 2)
	draw_set_transform(Vector2.ZERO)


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


func _dining_table(width: float) -> void:
	_bench(Vector2(11, 0), width - 22)
	_wood(Rect2(0, 17, width, 55), .26, 10)
	for y in [34, 54]:
		_line(Vector2(1, y), Vector2(width - 1, y + .5), .15)
	for x: float in [46., 122., 204., 279.]:
		for y: float in [29., 60.]:
			var p := Vector2(x + 3 * sin(y + x), y + 1.6 * sin(x))
			draw_circle(p + Vector2(-1, 1), 9.0, Color("#181818"), true, -1, true)
			draw_circle(p, 8.2, Color("#757575"), true, -1, true)
			draw_circle(p, 5.3, Color("#535353"), false, 1.0, true)
			draw_arc(p, 7.6, PI, 1.9 * PI, 15, Color("#bbbbbb"), 1.15, true)
			var spoon := p + Vector2(14 + 1.6 * sin(x + y), -4)
			_line(spoon, p + Vector2(14, 6), .62, 1.15)
			draw_circle(spoon, 1.75, Color("#a1a1a1"), true, -1, true)
	_bench(Vector2(11, 86), width - 22)


func _school_desk(at: Vector2) -> void:
	for x: float in [6., 81.]:
		draw_rect(Rect2(x, 28, 5, 15), Color("#161616"))
		_line(Vector2(x, 32), Vector2(x, 43), .31)
	_bench(Vector2(25, 29), 41)
	_wood(Rect2(0, 0, 91, 28), .22 + .025 * sin(at.x + at.y), 6)
	_line(Vector2(3, 14), Vector2(88, 14.4), .15, .9)
	if at.x == 160 or (at.x == 36 and at.y > 250):
		draw_set_transform(at + Vector2(29 + sin(at.y + at.x) * 10, 5), sin(at.y + at.x) * .115)
		draw_rect(Rect2(-1, 1, 26, 18), Color("#131313"))
		draw_rect(Rect2(0, 0, 25, 17), Color("#969696"))
		_line(Vector2(12, 0), Vector2(12, 17), .32)
		for y in [4, 7, 10]:
			_line(Vector2(3, y), Vector2(9, y), .32, .65)
		_line(Vector2(31, 15), Vector2(35, 4), .7, 1.4)


func _office_desk() -> void:
	_wood(Rect2(61, -13, 50, 42), .18)
	_wood(Rect2(66, -8, 40, 21), .12)
	_wood(Rect2(0, 18, 172, 41), .23, 24)
	for x: float in [4., 124.]:
		_wood(Rect2(x, 63, 44, 13), .16, 4)
		draw_circle(Vector2(x + 22, 69), 1.8, Color("#b6b6b6"))
	for i in 3:
		_wood(Rect2(12 + i * 2, 33 - i * 4, 28, 14), .32 - i * .08, 3)
	draw_rect(Rect2(69, 25, 34, 25), Color("#b1b1b1"))
	for n in 4:
		_line(Vector2(74, 31 + n * 4), Vector2(98 - n, 31 + n * 4), .33, .8)
	draw_rect(Rect2(130, 29, 11, 10), Color("#090909"))
	_line(Vector2(135, 30), Vector2(151, 6), .73, 1.3)
	draw_colored_polygon(PackedVector2Array([Vector2(139, 23), Vector2(141, 11),
		Vector2(154, 2), Vector2(149, 16)]), Color("#acacac"))


func _back_wall(left: float, right: float) -> void:
	draw_rect(Rect2(left, 0, right - left, WALL_BASE), Color("#242424"))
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
	var view_x := 530 if place in [House.NORTH, House.CLASSROOM] else 1110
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
	var tie := 47.0 + side * 1.5
	var folds := PackedVector2Array([Vector2(-10, 0), Vector2(17, 0), Vector2(12, 17),
		Vector2(6, 33), Vector2(-1, tie), Vector2(4, 64), Vector2(4, 77), Vector2(-2, 75),
		Vector2(-7, 78), Vector2(-14, 75), Vector2(-10, 58), Vector2(-8, tie), Vector2(-12, 21)])
	cloth.draw_colored_polygon(folds, Color("#414141"))
	cloth.draw_polyline(folds.slice(1, 9), Color("#909090"), 1.0, true)
	cloth.draw_polyline(PackedVector2Array([Vector2(8, 2), Vector2(2, 24), Vector2(-5, tie)]), Color("#626262"), 1.65, true)
	cloth.draw_polyline(PackedVector2Array([Vector2(-4, 1), Vector2(-5, 22), Vector2(-6, tie)]), Color("#303030"), 2.2, true)
	cloth.draw_polyline(PackedVector2Array([Vector2(-5, tie), Vector2(-3, 61), Vector2(-1, 74)]), Color("#666666"), 1.35, true)
	cloth.draw_line(Vector2(-10, tie), Vector2(0, tie - 1), Color("#999999"), 2.1, true)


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
	draw_set_transform(bed.position)
	var frame := Rect2(Vector2.ZERO, BED.size)
	draw_rect(Rect2(Vector2(-3, 6), BED.size), Color(Color.BLACK, .68))
	_draw_worn_frame(frame, Color("#212121"), WOOD_EDGE)
	_draw_worn_frame(frame.grow(-5), Color("#737373"), Color("#363636"))
	draw_rect(Rect2(1, -5, frame.size.x - 2, 15), Color("#262626"))
	_draw_pencil_line(Vector2(2, -5), Vector2(frame.end.x - 2, -5), Color("#777777"), 1.7)
	_draw_pencil_line(Vector2(4, 6), Vector2(frame.end.x - 4, 6), WOOD_EDGE, 1.0)
	var angle := deg_to_rad([1.5, -5.0, 3.8][style])
	var pivot := Vector2(34, 21)
	draw_set_transform(bed.position + pivot - pivot.rotated(angle), angle)
	var pillow := PackedVector2Array([Vector2(12, 13), Vector2(30, 14), Vector2(55, 13),
		Vector2(57, 20), Vector2(55, 30), Vector2(33, 29), Vector2(12, 30), Vector2(11, 19)])
	draw_colored_polygon(pillow, Color("#ababab"))
	draw_polyline(pillow.slice(3, 8), Color("#494949"), 1.8, true)
	draw_polyline(pillow.slice(0, 4), Color("#cccccc"), 1.2, true)
	_draw_pencil_line(Vector2(13, 28), Vector2(18, 24), Color("#858585"), 1.2)
	_draw_pencil_line(Vector2(54, 15), Vector2(50, 19), Color("#939393"), .9)
	draw_set_transform(bed.position)
	for y: float in [-7.0, frame.end.y - 10]:
		for x: float in [0.0, frame.end.x - 6]:
			draw_rect(Rect2(x, y, 6, 13), Color("#383838"))
			_draw_pencil_line(Vector2(x, y), Vector2(x + 6, y), Color("#9c9c9c"), 1.65)
	_draw_pencil_line(Vector2(6, frame.end.y - 6), frame.end - Vector2(6, 6), WOOD_EDGE, 1.3)
	draw_set_transform(Vector2.ZERO)
	draw_quilt(self, bed.position - BED.position, style)


static func draw_quilt(canvas: CanvasItem, origin := Vector2.ZERO, style := 0) -> void:
	# 同一條被面也覆在剛驚醒的主角腰間。
	canvas.draw_set_transform(origin + BED.position)
	var cover := PackedVector2Array([Vector2(4, 40), Vector2(63, 39), Vector2(65, 92), Vector2(4, 93)])
	canvas.draw_polygon(cover, PackedColorArray([Color("#494949"), Color("#626262"), Color("#434343"), Color("#303030")]))
	canvas.draw_polyline(cover, Color("#797979"), .95, true)
	canvas.draw_line(Vector2(9, 48), Vector2(8, 91), Color("#212121"), 1.7, true)
	canvas.draw_line(Vector2(58, 49), Vector2(60, 91), Color("#797979"), 1.1, true)
	if style == 1:
		canvas.draw_rect(Rect2(10, 67, 47, 13), Color(0,0,0,.24))
		canvas.draw_line(Vector2(10, 66), Vector2(57, 66), Color("#898989"), 1.0)
	elif style == 2:
		for x in [14, 19, 49, 54]:
			canvas.draw_line(Vector2(x, 47), Vector2(x, 82), Color(1,1,1,.09), 1)
	# 被角收束到不同位置，摺痕以窄三角形逐漸收尖。
	var left_tip: Vector2 = [Vector2(19, 70), Vector2(26, 58), Vector2(16, 64)][style]
	var right_tip: Vector2 = [Vector2(47, 62), Vector2(51, 75), Vector2(39, 67)][style]
	for fold: Vector2 in [left_tip, right_tip]:
		var start := Vector2(12 if fold.x < 34 else 56, 46)
		var width := Vector2(3 if fold.x < 34 else -3, 0)
		canvas.draw_colored_polygon(PackedVector2Array([start, start + width, fold]), Color(0, 0, 0, .22))
		canvas.draw_line(start + width, fold, Color(1, 1, 1, .13), .85, true)
	for y: float in [84.0, 87.0]:
		canvas.draw_line(Vector2(9, y), Vector2(59, y - .4), Color("#686868"), .95, true)
	var cuff := PackedVector2Array([Vector2(4, 39), Vector2(31, 38), Vector2(50, 39), Vector2(63, 38),
		Vector2(64, 46), Vector2(43, 48), Vector2(4, 47)])
	var tuck: float = [0.0, 1.8, -1.4][style]
	cuff[1].y += tuck
	cuff[4].y -= tuck
	cuff[5].y += tuck
	canvas.draw_colored_polygon(cuff, Color("#929292"))
	canvas.draw_polyline(cuff.slice(0, 4), Color("#bebebe"), 1.0, true)
	canvas.draw_polyline(cuff.slice(4, 7), Color("#222222"), 1.25, true)
	canvas.draw_set_transform(Vector2.ZERO)
