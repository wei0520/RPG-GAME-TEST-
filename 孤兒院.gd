extends RefCounted

const Arena = preload("res://戰場座標與路徑.gd")
const BEDROOM := "臥室"
const NORTH := "內廊"
const HALL := "走廊"
const KITCHEN := "廚房"
const PANTRY := Rect2(-308, 314, 308, 364)
# 相對廚房原點。砧板與取刀點共同跟隨工作檯。
const PREP_TABLE := Rect2(67, 225, 138, 52)
const BOARD_CENTER := PREP_TABLE.position + Vector2(99, 11)
const HEARTH := Rect2(21, 114, 92, 40)
const DINING := "餐廳"
const CLASSROOM := "教室"
const OFFICE := "院長室"
const WALL_BASE := 124.0
const HOME := Rect2(124, 16, 414, 298)
const STUDY := Rect2(1353, 378, 398, 300)
const REFECTORY := Rect2(0, 314, 538, 364)
const SCHOOL := Rect2(714, 14, 412, 356)
const INNER := Rect2(538, 0, 176, 678)
const CROSS_HALL := Rect2(714, 370, 639, 308)
const BED := Rect2(212, WALL_BASE - 10, 68, 104)
const OTHER_BEDS := [Rect2(Vector2(18, 121), BED.size), Rect2(Vector2(115, 121), BED.size)]
const BEDS := [BED, OTHER_BEDS[0], OTHER_BEDS[1]]
const MIRROR := Rect2(327, 23, 54, 87)
const BOUNDS := Rect2(PANTRY.position.x, 0, STUDY.end.x - PANTRY.position.x, STUDY.end.y)
# 座標在軀幹中心，鞋底落在下方 7 至 19 像素之間。
const HALF_WIDTH := 9.0
const HEEL := 7.0
const TOE := 19.0
const OUTER_EDGE := 7.0
const DOOR_WIDTH := 40.0
const DINING_LOCK := Rect2(REFECTORY.position.x - 12, 550 - DOOR_WIDTH * .5, 24, DOOR_WIDTH)
const OFFICE_LOCK := Rect2(STUDY.end.x - 12, 608 - DOOR_WIDTH * .5, 24, DOOR_WIDTH)
const FOOT_CENTER := (HEEL + TOE) * .5
const GATE := Rect2(808 - DOOR_WIDTH * .5, 656, DOOR_WIDTH, 64)
const GATE_STEP := Vector2(GATE.position.x + DOOR_WIDTH * .5, 640)

# 不開放的兩間臥室只畫走廊一側的門面，不建立房內圖層或尋路入口。
const CLOSED_ROOMS := [
	Rect2(SCHOOL.end.x, 0, STUDY.position.x - SCHOOL.end.x, CROSS_HALL.position.y),
	Rect2(1040, CROSS_HALL.end.y, 200, 300)
]

# 同一張平面圖。房間原點、門洞及大門使用世界座標。家具和窗戶的位置相對於各室原點。
const PLANS := {
	BEDROOM: {
		"area": HOME,
		"window": Rect2(212, 23, 84, 69), "posts": [3, 93, 186, 303, 396],
		"fixtures": [],
	},
	NORTH: {
		"area": INNER,
		"window": Rect2(46, 23, 84, 69), "posts": [3, 25, 138, 158],
		"plant": Vector2(26, 131),
		"fixtures": [["bench", Rect2(46, 116, 92, 24)]],
	},
	KITCHEN: {
		"area": PANTRY, "posts": [3, 113, 287],
		"fixtures": [
			["range", HEARTH], ["counter", Rect2(132, 117, 148, 42)],
			["woodpile", Rect2(17, 168, 44, 22)], ["prep", PREP_TABLE],
			["barrel", Rect2(242, 297, 38, 25)],
		],
	},
	DINING: {
		"area": REFECTORY,
		"posts": [3, 183, 350, 451, 520],
		"plant": Vector2(400, 133),
		"fixtures": [["table", Rect2(104, 179, 330, 108)]],
	},
	CLASSROOM: {
		"area": SCHOOL,
		"window": Rect2(228, 23, 84, 69), "posts": [3, 201, 317, 394],
		"fixtures": [
			["desk", Rect2(36, 166, 91, 51)], ["desk", Rect2(160, 166, 91, 51)],
			["desk", Rect2(284, 166, 91, 51)], ["desk", Rect2(36, 254, 91, 51)],
			["desk", Rect2(160, 254, 91, 51)], ["desk", Rect2(284, 254, 91, 51)],
		],
	},
	HALL: {
		"area": CROSS_HALL,
		"posts": [3, 34, 161, 209, 360, 501, 621],
		"fixtures": [["bench", Rect2(59, 116, 90, 24)]],
	},
	OFFICE: {
		"area": STUDY,
		"window": Rect2(157, 23, 84, 69), "posts": [3, 118, 267, 380],
		"fixtures": [["bureau", Rect2(113, 164, 172, 85)]],
	},
}
const OPENINGS := {
	KITCHEN: DINING_LOCK,
	BEDROOM: Rect2(HOME.end.x - 12, 242 - DOOR_WIDTH * .5, 24, DOOR_WIDTH),
	DINING: Rect2(REFECTORY.end.x - 12, 585 - DOOR_WIDTH * .5, 24, DOOR_WIDTH),
	CLASSROOM: Rect2(981 - DOOR_WIDTH * .5, SCHOOL.end.y, DOOR_WIDTH, WALL_BASE),
	OFFICE: Rect2(STUDY.position.x - 12, 588 - DOOR_WIDTH * .5, 24, DOOR_WIDTH),
}
const ENTRY_DIRECTION := {
	KITCHEN: Vector2.LEFT,
	BEDROOM: Vector2.LEFT, DINING: Vector2.LEFT, CLASSROOM: Vector2.UP, OFFICE: Vector2.RIGHT
}
const SCHOOL_GAP: Rect2 = OPENINGS[CLASSROOM]
# 牆段與門洞同時供繪圖與碰撞使用。
const DIVIDERS := [
	Rect2(0, REFECTORY.position.y + WALL_BASE, 0, DINING_LOCK.position.y - REFECTORY.position.y - WALL_BASE),
	Rect2(0, DINING_LOCK.end.y, 0, BOUNDS.end.y - DINING_LOCK.end.y),
	Rect2(INNER.position.x, WALL_BASE, 0, OPENINGS[BEDROOM].position.y - WALL_BASE),
	Rect2(INNER.position.x, OPENINGS[BEDROOM].end.y, 0, OPENINGS[DINING].position.y - OPENINGS[BEDROOM].end.y),
	Rect2(INNER.position.x, OPENINGS[DINING].end.y, 0, BOUNDS.end.y - OPENINGS[DINING].end.y),
	Rect2(INNER.end.x, WALL_BASE, 0, CROSS_HALL.position.y),
	Rect2(STUDY.position.x, STUDY.position.y + WALL_BASE, 0, OPENINGS[OFFICE].position.y - STUDY.position.y - WALL_BASE),
	Rect2(STUDY.position.x, OPENINGS[OFFICE].end.y, 0, BOUNDS.end.y - OPENINGS[OFFICE].end.y),
]

var walkable := BOUNDS.grow_individual(-OUTER_EDGE - HALF_WIDTH, -WALL_BASE + HEEL,
	-OUTER_EDGE - HALF_WIDTH, -OUTER_EDGE - TOE)
var obstacles: Array[Rect2] = []
var _graph := AStar2D.new()


func _init(residents: Array[Rect2]) -> void:
	# 用主角的鞋底範圍擴展實體邊緣。點地尋路和鍵盤走位共用同一份資料。
	for room: Rect2 in CLOSED_ROOMS:
		_block(room)
	for area: Rect2 in [HOME, SCHOOL, STUDY]:
		_block(Rect2(area.position.x, 0, area.size.x, area.position.y + WALL_BASE))
	_block(Rect2(BOUNDS.position.x, 0, HOME.position.x - BOUNDS.position.x + OUTER_EDGE, HOME.end.y))
	_block(Rect2(PANTRY.position, Vector2(PANTRY.size.x, WALL_BASE)))
	_block(Rect2(REFECTORY.position - Vector2(0, OUTER_EDGE), Vector2(REFECTORY.size.x, WALL_BASE + OUTER_EDGE)))
	_block(Rect2(CROSS_HALL.position, Vector2(SCHOOL_GAP.position.x - CROSS_HALL.position.x + 6, WALL_BASE)).grow_side(SIDE_TOP, OUTER_EDGE))
	_block(Rect2(SCHOOL_GAP.end.x - 6, CROSS_HALL.position.y - OUTER_EDGE,
		CROSS_HALL.end.x - SCHOOL_GAP.end.x + 6, WALL_BASE + OUTER_EDGE))
	for wall: Rect2 in DIVIDERS:
		# 牆身左右各 8 像素，門框端帽沿通道只伸出 5 像素。
		_block(wall.grow_individual(8, 5, 8, 5))
	for plan: Dictionary in PLANS.values():
		if plan.has("plant"):
			_block(Rect2(plan.area.position + plan.plant - Vector2(10, 20), Vector2(20, 20)))
		for fixture: Array in plan.fixtures:
			var bounds: Rect2 = fixture[1]
			bounds.position += plan.area.position
			if fixture[0] == "bureau":
				# 椅背比桌面窄，保留兩側通道。
				_block(Rect2(bounds.position + Vector2(61, -10), Vector2(50, 28)))
				bounds = bounds.grow_side(SIDE_TOP, -18)
			_block(bounds)
	for body in residents:
		_block(body)
	_build_paths()


func _block(body: Rect2) -> void:
	obstacles.append(body.grow_individual(HALF_WIDTH, TOE, HALF_WIDTH, -HEEL))


static func closed_door(room: Rect2) -> Rect2:
	var x := room.get_center().x - DOOR_WIDTH * .5
	if room.position.y >= CROSS_HALL.end.y:
		return Rect2(x, CROSS_HALL.end.y - 22, DOOR_WIDTH, 30)
	return Rect2(x, room.end.y, DOOR_WIDTH, WALL_BASE)


# 三張床共用可穿越的床面，回傳索引讓進入判定區分不同床位。
static func bed_at(at: Vector2) -> int:
	if HOME.has_point(at):
		for i in BEDS.size():
			if BEDS[i].has_point(at - HOME.position):
				return i
	return -1


static func location(at: Vector2) -> String:
	if SCHOOL_GAP.has_point(at):
		return CLASSROOM if at.y < SCHOOL_GAP.get_center().y else HALL
	for section: String in PLANS:
		if PLANS[section].area.has_point(at):
			return section
	return HALL


static func is_corridor(section: String) -> bool:
	return section == NORTH or section == HALL


static func crossing(name: String, origin: Vector2) -> Vector2:
	# 點門只設定跨到另一側的落點，人物仍沿完整路徑行走。
	var opening: Rect2 = OPENINGS[name]
	var direction: Vector2 = ENTRY_DIRECTION[name]
	var from_room := location(origin) == name
	var depth := opening.size.y * .5 + 41.0 if name == CLASSROOM else 56.0
	return passage_center(name) + direction * (-depth if from_room else depth)


static func passage_center(section: String) -> Vector2:
	var gap: Rect2 = OPENINGS[section]
	# 門洞以鞋底對準正中，橫走時人物中心要比門檻高。
	return gap.get_center() - Vector2(0, 0 if section == CLASSROOM else FOOT_CENTER)


static func align_at_jamb(at: Vector2, step: Vector2) -> Vector2:
	# 只在正向走到門框時協助橫移。斜走與沿牆走仍由玩家控制。
	if step.x * step.y != 0.0:
		return at
	for section: String in OPENINGS:
		var gap: Rect2 = OPENINGS[section]
		var offset := passage_center(section) - at
		if section == CLASSROOM:
			if step.y * offset.y > 0 and absf(offset.x) <= DOOR_WIDTH * .5 and absf(offset.y) <= gap.size.y * .5 + 35:
				return at + Vector2(clampf(offset.x, -step.length(), step.length()), 0)
		elif step.x * offset.x > 0 and absf(offset.y) <= DOOR_WIDTH * .5 and absf(offset.x) < 28:
			return at + Vector2(0, clampf(offset.y, -step.length(), step.length()))
	return at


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
