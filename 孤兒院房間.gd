extends Node2D

const House = preload("res://孤兒院.gd")
const RoomPaper = preload("res://序章房間紙紋.gdshader")
const PaperTexture = preload("res://素材/序章/房間紙紋.jpg")
const FloorTexture = preload("res://素材/序章/房間舊木地板.jpg")
const Valley = preload("res://素材/河谷遠景.png")
const Curtain = preload("res://序章窗簾.gdshader")
const DRAPES = preload("res://素材/孤兒院/布簾.png")
const FurnishingInk = preload("res://孤兒院陳設.gdshader")
const BEDS = preload("res://素材/孤兒院/單人床.png")
const CABINET = preload("res://素材/孤兒院/櫥櫃.png")
const PLANTS = preload("res://素材/孤兒院/盆栽.png")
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
const WEAVE = preload("res://素材/孤兒院/菱織毯.png")
const SCHOOL_CHAIR = preload("res://素材/孤兒院/木背椅.png")
const BED := House.BED
const OFFICE_RUG := Rect2(78, 141, 242, 135)
const RUNNER := Rect2(51, 167, 74, 344)
const ENTRY_RUG := Rect2(48, 218, 92, 62)
const MATS := {House.OFFICE: OFFICE_RUG, House.NORTH: RUNNER, House.HALL: ENTRY_RUG}
const COURTYARD_VIEWS := {
	House.BEDROOM: Rect2(165,388,194,159),
	House.NORTH: Rect2(57,446,196,161),
	House.OFFICE: Rect2(87,388,249,204),
}
const Mirror = preload("res://寢室鏡子.gd")
const WALL_BASE := House.WALL_BASE
const INK := Color("#0b0b0b")
const WOOD_EDGE := Color("#525252")

var place: String
var plan: Dictionary
var finish := ShaderMaterial.new()
var mirror: Mirror
var _garden: Texture2D


func _init(section: String) -> void:
	place = section
	plan = House.PLANS[section]
	position = plan.area.position
	name = section


func _ready() -> void:
	var ink := ShaderMaterial.new()
	ink.shader = FurnishingInk
	ink.set_shader_parameter("dye_strength", .26 if place == House.BEDROOM else .46)
	material = ink
	var window: Rect2 = plan.get("window", Rect2())
	if COURTYARD_VIEWS.has(place):
		_garden = load("res://素材/孤兒院/外庭晨景.png")
		ink.set_shader_parameter("garden_size", Vector2i(_garden.get_size()))
	if place in [House.BEDROOM, House.OFFICE]:
		for side: float in [1.0, -1.0]:
			var cloth := Node2D.new()
			cloth.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			cloth.position = window.position + Vector2(0 if side > 0 else window.size.x, -4)
			cloth.scale.x = side
			if place == House.OFFICE:
				cloth.modulate = Color("9eaa9a")
			var wind := ShaderMaterial.new()
			wind.shader = Curtain
			wind.set_shader_parameter("side", side)
			cloth.material = wind
			cloth.draw.connect(_draw_curtain.bind(cloth, side))
			add_child(cloth)
	if place == House.BEDROOM:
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
	if MATS.has(place):
		var mat: Rect2 = MATS[place]
		covers.append(Vector4(mat.position.x, mat.position.y, mat.end.x, mat.end.y))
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
	finish.set_shader_parameter("wood_strength", .47)
	if place == House.BEDROOM:
		finish.set_shader_parameter("bed_bounds", Vector4(BED.position.x, BED.position.y, BED.size.x, BED.size.y))
		var a: Vector2 = House.OTHER_BEDS[0].position
		var b: Vector2 = House.OTHER_BEDS[1].position
		finish.set_shader_parameter("other_beds", Vector4(a.x, a.y, b.x, b.y))
	if place == House.KITCHEN:
		finish.set_shader_parameter("ember_origin", House.HEARTH.position + Vector2(46, 15))
	if place == House.OFFICE:
		for fixture: Array in plan.fixtures:
			if fixture[0] == "bureau":
				finish.set_shader_parameter("lamp_origin", fixture[1].position + Vector2(141,17))
	if place == House.HALL:
		finish.set_shader_parameter("passage", Vector2(House.SCHOOL_GAP.position.x, House.SCHOOL_GAP.end.x) - Vector2.ONE * position.x)
	paper.material = finish
	add_child(paper)


func _draw() -> void:
	var room: Vector2 = plan.area.size
	draw_rect(Rect2(Vector2.ZERO, room), Color("#161616"))
	_draw_oak_floor(room)
	if place == House.HALL:
		# 教室下緣接的是真正的走道，木地板從牆中間穿過。
		_back_wall(0, House.SCHOOL_GAP.position.x - position.x)
		_back_wall(House.SCHOOL_GAP.end.x - position.x, room.x)
	else:
		_back_wall(0, room.x)
	for x: float in plan.posts:
		var lit_from_right: bool = plan.has("window") and x < plan.window.get_center().x
		for reach in [5, 10, 18]:
			draw_rect(Rect2(x - reach if lit_from_right else x + 14, 12, reach, WALL_BASE - 12).intersection(Rect2(0,0,room.x,WALL_BASE)), Color("241f1b15"))
		draw_rect(Rect2(x - 3, 10, 19, WALL_BASE - 9), Color(Color.BLACK, .42))
		draw_rect(Rect2(x, 10, 14, WALL_BASE - 9), Color("#43352c"))
		var lit_side := x + (13 if lit_from_right else 1)
		var rim := Color("917450") if plan.has("window") else Color("695340")
		_draw_pencil_line(Vector2(lit_side, 11), Vector2(lit_side, WALL_BASE), rim, 1.1)
		draw_rect(Rect2(lit_side + (-2 if lit_from_right else 2), 15, 1.5, WALL_BASE-17), Color("80654a80"))
		draw_rect(Rect2(x-1, 11, 16, 9), Color("322920"))
		draw_rect(Rect2(x-1, 19, 16, 1), Color("71583d"))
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
			draw_rect(Rect2(22,45,57,23),Color("221b1566"))
			draw_rect(Rect2(129,33,23,88),Color("211a145e"))
			_prop(PAINTINGS, Rect2(7, 101, 81, 25), Rect2(24, 43, 56, 23), .75)
			_prop(CLOCK, Rect2(6, 22, 20, 74), Rect2(132, 30, 23, 89), .86)
			for i in House.OTHER_BEDS.size():
				_draw_bed(House.OTHER_BEDS[i], i + 1)
			_draw_bed(BED)
		House.NORTH:
			_plant(plan.plant)
			_mat(RUNNER)
		House.HALL:
			_notice_board()
			_mat(ENTRY_RUG)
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
			_mat(OFFICE_RUG)
	var desk_number := 0
	for fixture: Array in plan.fixtures:
		var bounds: Rect2 = fixture[1]
		draw_set_transform(bounds.position)
		# 小物件以底部接地，桌面與櫃體則沿窗光投下短影。
		if fixture[0] in ["barrel","woodpile"]:
			var logs: bool = fixture[0] == "woodpile"
			var contact := Vector2(18,10) if logs else Vector2(18,20)
			draw_set_transform(bounds.position + contact,.32 if logs else 0.,Vector2(1,.36))
			draw_circle(Vector2.ZERO,bounds.size.x*.49,Color("140f0b75"))
			draw_circle(Vector2.ZERO,bounds.size.x*.40,Color("140f0b54"))
			draw_set_transform(bounds.position)
		else:
			for inset in range(0, 10, 2):
				var shadow := Rect2(Vector2(-4, 6), bounds.size).grow(3 - inset)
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
			"desk":
				_school_desk(desk_number)
				desk_number += 1
			"bureau": _office_desk()
		draw_set_transform(Vector2.ZERO)


# 木面與短凳的明暗以同一組胡桃木色階繪製。
func _line(a: Vector2, b: Vector2, value: float, weight := 1.0) -> void:
	draw_line(a, b, Color(value, value, value), weight, true)


func _wood(rect: Rect2, value := .23, depth := 6.0) -> void:
	var p := rect.position
	var q := rect.end
	draw_rect(Rect2(p - Vector2.ONE, rect.size + Vector2(2, depth + 2)), Color("201711"))
	draw_rect(Rect2(p.x,q.y,rect.size.x,depth),Color("493021"))
	draw_rect(rect, Color(value*2.0, value*1.48, value*1.09))
	draw_line(p, Vector2(q.x, p.y + .35), Color("af895e"), 1.2)
	_line(Vector2(p.x, q.y), q, value + .11)
	_line(Vector2(p.x + 1, q.y + 2), q + Vector2(-1, 2), .12, 2.5)
	for y in range(3, int(rect.size.y) - 1, 4):
		var shift := .30 + sin(p.y + y * 4.2) * .27
		var start := p + Vector2(rect.size.x * shift, y)
		draw_line(start, start + Vector2(rect.size.x * (.28 + cos(y) * .11), .55), Color("241b1860"), 1.)


func _bench(p: Vector2, width: float) -> void:
	for x: float in [p.x + 5, p.x + width - 10]:
		draw_rect(Rect2(x, p.y + 9, 6, 15), Color("291e17"))
		draw_rect(Rect2(x+1,p.y+16,3,7),Color("523926"))
	_wood(Rect2(p, Vector2(width, 12)), .21, 4)


func _mat(rect: Rect2) -> void:
	# 地毯邊緣留一線接地暗部。經線沿長邊，只有兩個短邊收穗。
	draw_rect(Rect2(rect.position + Vector2(-1,2),rect.size), Color("1e17129a"))
	var runner := rect == RUNNER
	var office := rect == OFFICE_RUG
	var shade := Color("414840") if office else (Color("573a32") if runner else Color("544637"))
	var yarn := Color("a7a585") if office else Color("b49970")
	var length := int(rect.size.x if runner else rect.size.y)
	for offset in range(3,length-3,3):
		var loose := 1 + posmod(offset*offset + 3*offset,5) / 2
		var along := Vector2(offset,0) if runner else Vector2(0,offset)
		var across := Vector2.DOWN if runner else Vector2.RIGHT
		for edge: int in [-1,1]:
			var p := rect.position + along
			if edge > 0:
				p += across * (rect.size.y if runner else rect.size.x)
			draw_line(p,p+across*edge*(loose+1),yarn.darkened(.25 if offset%2 else .41),1.)
	draw_rect(rect,shade)
	draw_rect(rect.grow(-2),yarn.darkened(.32),false,1.)
	var field := rect.grow(-6)
	if office:
		# 保留藤蔓的原始比例，讓長邊露出兩排織帶。
		var inset := field.grow_individual(0,-12,0,-12)
		_prop(RUG,Rect2(0,0,160,64),inset,.39)
		for y in [field.position.y,field.end.y-10]:
			draw_rect(Rect2(field.position.x,y,field.size.x,10),Color("313931"))
			for dy in [2,7]:
				draw_rect(Rect2(field.position.x+3,y+dy,field.size.x-6,1),yarn.darkened(.43))
	else:
		# 中間三十二像素是無縫單元，最後一段依地毯長度裁切。
		var tint := Color("98554a") if runner else Color("9a845e")
		var y := 0.
		while y < field.size.y:
			var h := minf(32.,field.size.y-y)
			draw_texture_rect_region(WEAVE, Rect2(field.position+Vector2(0,y),Vector2(field.size.x,h)),
					Rect2(296,128,80,h),tint)
			y += h
		draw_rect(field, Color(shade,.32))
		draw_rect(field.grow(1),yarn.darkened(.20),false,1.)
	draw_rect(rect,Color("261f18"),false,1.)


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
	draw_rect(Rect2(62,37,79,52),Color("241c1699"))
	_wood(Rect2(65, 34, 77, 47), .16, 3)
	draw_rect(Rect2(68,37,71,41),Color("251e16"),false,1.)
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
	draw_rect(Rect2(162,28,175,78),Color("23191280"))
	_wood(Rect2(166, 24, 173, 72), .24)
	draw_rect(Rect2(171, 29, 163, 62), Color("#28332e"))
	draw_rect(Rect2(171,29,163,2),Color("171c19"))
	draw_rect(Rect2(171,31,2,60),Color("1e2724"))
	for stroke in [Rect2(193,77,35,1), Rect2(222,42,40,2), Rect2(201,45,31,1),Rect2(261,68,48,1)]:
		draw_rect(stroke,Color("d6dbc00e"))
	var chalk := Color("#c1bfa4")
	draw_arc(Vector2(207, 60), 20, 0, TAU, 33, chalk, 1.18, true)
	_line(Vector2(187, 61), Vector2(226, 60), .5)
	_line(Vector2(207, 41), Vector2(207, 80), .42)
	draw_polyline(PackedVector2Array([Vector2(254, 78), Vector2(274, 40),
		Vector2(309, 77), Vector2(254, 78)]), chalk, 1.05, true)
	for y in range(45, 77, 5):
		_line(Vector2(274, y), Vector2(274, y + 2), .46)
	_line(Vector2(306, 89), Vector2(316, 89), .82, 2)


func _kitchen_wall() -> void:
	# 食器櫃半開半閉，與餐廳的整排碗櫃區隔。
	draw_rect(Rect2(198,34,82,78),Color("21181398"))
	_prop(CABINET, Rect2(32,101,32,69), Rect2(202,31,36,76), .99)
	_prop(CABINET, Rect2(64,5,32,69), Rect2(238,31,39,76), 1.26)
	draw_rect(Rect2(200,29,79,3),Color("644732"))
	draw_rect(Rect2(201,29,77,1),Color("a38765"))
	_wood(Rect2(129, 44, 66, 4), .23, 1.0)
	for x in [135, 158, 183]:
		_line(Vector2(x,46),Vector2(x,55),.14,2.5)
		draw_circle(Vector2(x,46),1.3,Color("#ad9c87"))
	_prop(KITCHEN, Rect2(160,41,13,23), Rect2(126,49,19,34), 1.69)
	_prop(KITCHEN, Rect2(173,41,9,14), Rect2(152,49,13,21), 1.78)
	_prop(KITCHEN, Rect2(184,41,8,19), Rect2(178,49,12,29), 1.8)
	_line(Vector2(129,74),Vector2(132,71),.55,1.)
	_line(Vector2(133,80),Vector2(138,80),.38,1.)


func _hearth() -> void:
	# 以原圖集的石造壁爐作為灶口，餘燼置於鍋底。
	_prop(HEARTH, Rect2(7,113,82,76), Rect2(-1,-85,94,121), .92)
	draw_rect(Rect2(22,-39,48,44),Color("201713bd"))
	for i in 4:
		draw_rect(Rect2(22,-36+10*i,48,1),Color("100d0b85"))
		for x in [32,54]:
			draw_rect(Rect2(x+8*(i%2),-35+10*i,1,9),Color("17120f8e"))
	_prop(EMBERS, Rect2(0,128,32,32), Rect2(23,-10,46,34), 1.15)
	_line(Vector2(23,-27),Vector2(69,-27),.13,2.8)
	_line(Vector2(23,-28),Vector2(69,-28),.48,.85)
	_line(Vector2(46,-27),Vector2(46,-13),.40,1.5)
	_prop(POT, Rect2(0,0,32,32), Rect2(29,-19,34,34), 1.32)


func _kitchen_counter() -> void:
	_prop(COUNTER, Rect2(64,140,128,46), Rect2(0,-9,148,53), 1.13)
	for x in [19,67,120]:
		draw_rect(Rect2(x-14,7,25,3), Color("211a1448"))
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
	for cut: Vector4 in [Vector4(-19,-6,-13,2),Vector4(-15,-4,-10,3),Vector4(6,1,15,9)]:
		draw_line(center+Vector2(cut.x,cut.y),center+Vector2(cut.z,cut.w),Color("452f206e"),1.)


# 餐桌與長凳都依原尺寸繪製，長木料只延伸中間，端面和榫腳保持原來的比例。
func _long_board(box: Rect2, grain: int, value: float) -> void:
	draw_rect(box,Color("4c3224"))
	var x := 1.
	var strip := 0
	while x < box.size.x-1:
		var w := minf(box.size.x-1-x,92.+((grain*13+strip*31)%26))
		var u := 36 + (grain*5 + strip*7)%13
		# 只取桌面內側，避開桌裙與桌腳的陰影。
		var v := 10 + ((grain + strip*2)%3)*5
		var dest := Rect2(box.position+Vector2(x,1),Vector2(w,box.size.y-2))
		_prop(WORKBENCH,Rect2(u,v,maxf(1.,roundf(72.*w/118.)),7),dest,value)
		x += w
		strip += 1
	draw_rect(Rect2(box.position+Vector2(1,1),Vector2(box.size.x-2,1)),Color("ffd78b46"))
	for end: float in [box.position.x+6,box.end.x-8]:
		draw_rect(Rect2(end,box.get_center().y,2,2), Color("40291bc4"))


func _long_bench(p: Vector2, width: float) -> void:
	for x: float in [p.x+8,p.x+width*.5-4,p.x+width-16]:
		draw_rect(Rect2(x-2,p.y+17,12,4),Color("20140e88"))
		draw_rect(Rect2(x,p.y+8,8,12),Color("231b16"))
		draw_rect(Rect2(x+1,p.y+10,6,9),Color("5e412e"))
	draw_rect(Rect2(p+Vector2(1,6),Vector2(width-2,9)),Color("332419"))
	draw_rect(Rect2(p+Vector2(2,11),Vector2(width-4,3)),Color("523426"))
	_long_board(Rect2(p,Vector2(width,12)),int(p.y),.71)


func _dining_table(width: float) -> void:
	_long_bench(Vector2(12,0),width-24)
	# 桌腳位於桌裙後面，桌面比底座略寬。
	for x: float in [9.,width-21.]:
		draw_rect(Rect2(x-3,78,15,5), Color("1b120fa0"))
		_prop(WORKBENCH,Rect2(35,38,12,15),Rect2(x,65,12,17),.81)
	draw_rect(Rect2(5,64,width-10,12),Color("261910"))
	draw_rect(Rect2(6,69,width-12,5),Color("63432e"))
	for plank in 3:
		_long_board(Rect2(0,16+plank*17,width,18),plank+1,[.80,.85,.78][plank])
	# 兩側餐具朝各自的座位，保留八份原有的碗盤。
	var settings := [Vector2(37,28),Vector2(116,27),Vector2(205,29),Vector2(283,27),
			Vector2(44,57),Vector2(123,56),Vector2(201,58),Vector2(291,56)]
	for i in settings.size():
		var p: Vector2 = settings[i]
		var side := -1. if i < 4 else 1.
		var dish := Rect2(3,37,27,22) if i not in [1,4,6] else Rect2(33,36,30,23)
		var size := Vector2(21,15) if i%3 else Vector2(23,16)
		draw_texture_rect_region(DISHES,Rect2(p-size*.5+Vector2(-1,2),size),dish,Color("18100caa"))
		_prop(DISHES,dish,Rect2(p-size*.5,size),.75+.03*(i%3))
		var bowl := p+Vector2(15*side,-4*side)
		var handle := p+Vector2((14+i%4)*side,6*side)
		draw_line(bowl,handle,Color("42352b"),2.)
		draw_line(bowl,handle,Color("aa9e83"),1.)
		draw_circle(bowl,1.8,Color("b7ac91"))
		draw_circle(bowl,1.,Color("776b5a"))
	_prop(KITCHEN, Rect2(34, 69, 30, 20), Rect2(66, 36, 37, 20), .88)
	_prop(KITCHEN, Rect2(34, 99, 28, 27), Rect2(150, 27, 27, 26), .96)
	_prop(KITCHEN, Rect2(98, 68, 30, 21), Rect2(234, 31, 37, 22), 1.0)
	_long_bench(Vector2(14,86),width-28)


func _school_desk(number: int) -> void:
	# 六個原有桌位，桌面磨痕、紙張和椅子的收放依座位固定。
	var tones := [.72,.79,.75,.82,.71,.77]
	var index := number % tones.size()
	var cuts := [Vector2(36,10),Vector2(46,9),Vector2(39,12),
			Vector2(50,10),Vector2(41,9),Vector2(36,12)]
	var chair_offsets := [Vector2(30,28),Vector2(26,31),Vector2(32,26),
			Vector2(28,30),Vector2(34,29),Vector2(29,27)]
	var seat: Vector2 = chair_offsets[index]
	draw_rect(Rect2(seat+Vector2(-2,13),Vector2(32,8)),Color("21171291"))
	_prop(WORKBENCH,Rect2(33,7,94,46),Rect2(1,0,89,44),tones[index])
	_prop(WORKBENCH,Rect2(cuts[index],Vector2(72,16)),Rect2(3,2,85,17),tones[index])
	# 椅背朝玩家，椅面嵌在桌邊下方。
	_prop(SCHOOL_CHAIR,Rect2(163,139,26,21),Rect2(seat,Vector2(30,21)),1.24)
	_prop(SCHOOL_CHAIR,Rect2(194,133,28,20),Rect2(seat+Vector2(-1,-4),Vector2(32,21)),1.45)
	match number:
		1:
			_prop(PAPERS, Rect2(69, 66, 22, 22), Rect2(22, 2, 23, 21), .72)
		3:
			_prop(PAPERS, Rect2(4, 37, 22, 17), Rect2(50, 6, 23, 15), .75)
		4:
			_prop(PAPERS, Rect2(40, 72, 18, 20), Rect2(20, 4, 19, 19), .67)
			_line(Vector2(46, 17), Vector2(50, 6), .65, 1.3)


func _office_desk() -> void:
	_prop(CHAIR, Rect2(1, 2, 31, 38), Rect2(61, -12, 50, 60), 1.55)
	_prop(DESK, Rect2(96, 12, 96, 39), Rect2(0, 18, 172, 66), 1.1)
	_prop(PAPERS, Rect2(9, 67, 16, 22), Rect2(19, 20, 20, 25), .69)
	_prop(PAPERS, Rect2(38, 71, 20, 21), Rect2(68, 23, 26, 22), .87)
	_prop(LAMPS, Rect2(0, 0, 32, 32), Rect2(124, -1, 35, 37), .91)


# 每排第一個值為板寬，隨後是榫接座標。走廊連通處使用同一組世界座標。
const PLANKS := [[15,127,316], [16,61,236], [13,161,365], [18,95,283],
		[14,213,351], [16,154], [15,74,257], [13,128,336], [17,192], [14,71,281], [16,166,373]]
const OAK_TONES := [Color("58493c"), Color("534437"), Color("5b4a3c"), Color("544639")]


func _draw_oak_floor(room: Vector2) -> void:
	# 臥室沿用樣板；其餘區域從同一排木料往下鋪。走廊上方先鋪滿再蓋牆，保留教室門洞。
	var origin := Vector2.ZERO if place == House.BEDROOM else position
	var first_y := 0. if place == House.HALL else WALL_BASE
	var y := WALL_BASE - origin.y
	var row := 0
	while y < room.y:
		var planks: Array = PLANKS[row % PLANKS.size()]
		var next_y := y + float(planks[0])
		if next_y > first_y:
			var top := maxf(y, first_y)
			var bottom := minf(next_y, room.y)
			# 先決定整片板材的明暗與刨痕，最後才裁到房界，避免走廊接縫。
			var shift := origin.x + floori(float(row) / PLANKS.size()) * 57
			var base := floorf(shift / 518.) * 518. - shift
			var start := base - 518. + float(planks.back())
			while start < room.x:
				for i in range(1,planks.size()):
					var end := base + float(planks[i])
					if end > 0 and start < room.x:
						var tone := posmod(row*3+i+roundi((base+shift)/518.),OAK_TONES.size())
						_draw_plank(start, end, room.x, top, bottom-top, OAK_TONES[tone], y >= first_y)
					start = end
				base += 518.
		row += 1
		y = next_y
	if place == House.BEDROOM:
		_draw_scuffs()
	for i in 5:
		var shade := Color(0,0,0,.12)
		if place == House.HALL:
			var gap := House.SCHOOL_GAP.position.x - position.x
			draw_rect(Rect2(0,WALL_BASE,gap,2+i*2),shade)
			draw_rect(Rect2(gap+House.DOOR_WIDTH,WALL_BASE,room.x-gap-House.DOOR_WIDTH,2+i*2),shade)
		else:
			draw_rect(Rect2(0,WALL_BASE,room.x,2+i*2),shade)


func _draw_plank(start: float, end: float, width: float, y: float, height: float, tone: Color, seam: bool) -> void:
	var x := maxf(0,start)
	var span := minf(end,width) - x
	draw_rect(Rect2(x,y,span,height),tone)
	if seam:
		draw_rect(Rect2(x,y,span,1),Color("20191480"))
		var glint := maxf(0,start+2)
		var length := minf(width,lerpf(start,end,.56))-glint
		if length > 0:
			draw_rect(Rect2(glint,y+1,length,1),Color("dfba8213"))
	if start > 0 and span > 2:
		draw_rect(Rect2(x,y,1,height),Color("241b146e"))
		draw_rect(Rect2(x+1,y+1,1,height*.56),Color("efc99921"))
		if span >= 7 and height >= 8:
			draw_rect(Rect2(x+4,y+height-4,1.5,1.5),Color("2a211b99"))
			draw_rect(Rect2(x-minf(x,9),y+4,minf(x,9),1),Color("251f1855"))


func _draw_scuffs() -> void:
	for mark in [Vector3(303,148,26),Vector3(314,150,9),Vector3(93,206,18),
			Vector3(336,210,29),Vector3(59,241,33),Vector3(69,243,11),
			Vector3(183,258,42),Vector3(217,256,15),Vector3(323,271,24),Vector3(115,284,19)]:
		draw_rect(Rect2(mark.x,mark.y,mark.z,1),Color("ceb07b24"))
		draw_rect(Rect2(mark.x+4,mark.y+1,mark.z*.7,1),Color("24191039"))


func _back_wall(left: float, right: float) -> void:
	var plaster := Color("#827668") if plan.has("window") else Color("#726454")
	draw_rect(Rect2(left, 0, right - left, WALL_BASE), plaster)
	for depth in [18, 9, 5, 3]:
		draw_rect(Rect2(left, 12, right-left, depth), Color("231d192a"))
	draw_rect(Rect2(left, WALL_BASE-39, right-left, 3), Color("453628"))
	draw_rect(Rect2(left, WALL_BASE-39, right-left, 1), Color("a48a68"))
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
	if _garden:
		draw_texture_rect_region(_garden, frame, COURTYARD_VIEWS[place])
		draw_rect(frame, Color("bbce9b42"))
	else:
		var view_x := clampf(position.x * .82 + 75.0, 0, Valley.get_width() - 578.0)
		draw_texture_rect_region(Valley, frame, Rect2(view_x, 104, 578, 475))
		draw_rect(frame, Color("adc5c248"))
	draw_rect(Rect2(0,0,frame.size.x,3),Color("34332655"))
	var center := frame.get_center()
	_draw_pencil_line(Vector2(center.x, 0), Vector2(center.x + .4, frame.end.y), Color("#222222"), 3.6)
	_draw_pencil_line(Vector2(0, center.y - 3), Vector2(frame.end.x, center.y - 2.7), Color("#222222"), 2.9)
	draw_rect(Rect2(-9, frame.end.y, frame.size.x + 18, 6), Color("#181818"))
	draw_rect(Rect2(center.x+2,0,1,frame.size.y),Color("dbbd8791"))
	draw_rect(Rect2(0,center.y-5,frame.size.x,1),Color("ebd5a788"))
	draw_rect(Rect2(-8,frame.end.y+1,frame.size.x+16,3),Color("715c47"))
	_draw_pencil_line(Vector2(-9, frame.end.y), frame.end + Vector2(9, .2), Color("#a3a3a3"), 1.6)
	_draw_pencil_line(Vector2(-13, -5), Vector2(frame.size.x + 13, -5), WOOD_EDGE, 2.1)
	draw_set_transform(Vector2.ZERO)


func _draw_curtain(cloth: Node2D, side: float) -> void:
	# LPC 米白簾左片。沿束帶分條，讓風動只牽動布面與下襬。
	var cuts := [0, 8, 19, 31, 43, 53, 59, 62, 69, 74, 80]
	var atlas := DRAPES.get_size()
	var height := 1.0 if side > 0 else .97
	for i in cuts.size()-1:
		var top: float = cuts[i]
		var bottom: float = cuts[i+1]
		var points := PackedVector2Array()
		var tex := PackedVector2Array()
		for v: Vector2 in [Vector2(0,top),Vector2(23,top),Vector2(23,bottom),Vector2(0,bottom)]:
			points.append(Vector2(-16 + v.x*1.34, v.y*height))
			tex.append((v + Vector2(551,320)) / atlas)
		cloth.draw_polygon(points, PackedColorArray([Color("c1b69b")]), tex, DRAPES)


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
	# 陰影收進床腳，厚木框下留出地板。
	draw_rect(Rect2(bed.position + Vector2(2, 5), bed.size-Vector2(6,3)), Color("150e0ac0"))
	for leg in [bed.position.x+4, bed.end.x-6]:
		draw_rect(Rect2(leg-5,bed.end.y-2,8,6),Color("160e0aa8"))
	if style == 1:
		draw_set_transform(Vector2(bed.end.x, bed.position.y), 0, Vector2(-1, 1))
		_prop(BEDS, source, Rect2(Vector2.ZERO, bed.size), .90)
		draw_set_transform(Vector2.ZERO)
	else:
		_prop(BEDS, source, bed, .90)
	if style == 2:
		# 中床床單反摺，折線順著枕頭下方的凹陷。
		var fold := PackedVector2Array([Vector2(6,39), Vector2(18,37), Vector2(37,38),
				Vector2(48,39), Vector2(61,38), Vector2(61,44), Vector2(49,46),
				Vector2(35,44), Vector2(16,43), Vector2(6,45)])
		draw_set_transform(bed.position+Vector2(0,2))
		draw_colored_polygon(fold,Color("322a22a8"))
		draw_set_transform(bed.position)
		draw_colored_polygon(fold,Color("bcb298"))
		draw_polyline(fold.slice(5),Color("8b8069"),1.)
		draw_line(Vector2(11,41),Vector2(23,40),Color("e2d9c0"))
		draw_line(Vector2(45,42),Vector2(50,44),Color("948975"))
		draw_set_transform(Vector2.ZERO)


static func draw_quilt(canvas: CanvasItem) -> void:
	# 起身時只把床單下半段疊回主角腰前，與底層床鋪對齊。
	var start := 32.0
	var drop := start / 88.0 * BED.size.y
	var dest := BED.grow_side(SIDE_TOP, -drop)
	canvas.draw_texture_rect_region(BEDS, dest, Rect2(262, 232 + start, 50, 88 - start), Color(.90, .90, .90))
