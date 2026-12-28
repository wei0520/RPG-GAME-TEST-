extends Node2D

const Paths = preload("res://共用/步行路網.gd")
const Bridge = preload("res://外庭/木橋.gd")
const Prop = preload("res://外庭/庭院物件.gd")
# 先在主執行緒載入街區腳本與著色器片段。場景仍在出門前背景讀取。
const TreeShape = preload("res://外庭/樹形.gd")
const CliffShape = preload("res://外庭/岩層.gd")
const Smith = preload("res://NPC/003_班伯特/打鐵.gd")
const BuildingInk = preload("res://外庭/建築筆觸.gdshaderinc")
const LAYOUT := "res://外庭/外庭配置.tscn"
const HEDGES := [
	preload("res://素材/村莊/地表/高灌叢.png"),
	preload("res://素材/村莊/地表/低黃荊.png"),
	preload("res://素材/村莊/地表/野莓叢.png"),
]
const UNIT := .68
const WEST := -2688.0
const EXTENT := Vector2(3456,5376) * UNIT

var _visible_area := Rect2()
var grid: Paths
var layout: Node2D
var landing: Vector2
var steps: Vector2
var sign_at: Vector2
var path_end: Vector2
var fork_at: Vector2
var hood_crossing: Vector2
var bridge_sign: Vector2
var well_at: Vector2
var shop_door: Vector2
var forge_at: Vector2
var _farm: Node2D
var farm_door: Vector2
var store_door: Vector2
var bridge: Vector2
var _east: Node2D
var _street: Node2D
var _square: Node2D
var _hill: Node2D
var _chimney: Vector2
var _branches: Vector2
var _occluders: Array[Prop] = []
var _grass: ShaderMaterial
var _sun := ShaderMaterial.new()
var _wind := ShaderMaterial.new()
var _air := Node2D.new()
var _time := 0.0
var _next_frame := 0.0
var _path_task := -1
const AIR_BOUNDS := Rect2(60, 0, 1550, 1880)
const BUTTERFLIES := [Vector2(637,677),Vector2(971,508),Vector2(1445,648),
		Vector2(623,1133),Vector2(1241,1563),Vector2(466,1806)]


func build(scene: PackedScene, background_paths := false) -> void:
	name = "Courtyard"
	layout = scene.instantiate()
	layout.scale = Vector2.ONE * UNIT
	add_child(layout)
	_grass = layout.get_node("草地").material
	_hill = layout.get_node("下坡村道")
	_square = layout.get_node("水井廣場")
	_street = layout.get_node("鐵匠鋪前街")
	_farm = layout.get_node("西北農田")
	_east = layout.get_node("東村溪岸")
	# 區塊各有自己的排序，所有地面先繪，避免相鄰區塊的路蓋住樹冠。
	layout.y_sort_enabled = true
	_vary_verges()
	rebuild_paths(background_paths)
	_make_grass()
	var light := ColorRect.new()
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.position.x = WEST * UNIT
	light.size = EXTENT - light.position
	light.z_index = 2
	_sun.shader = preload("res://外庭日照.gdshader")
	light.material = _sun
	add_child(light)
	_air.scale = Vector2.ONE * UNIT
	_air.z_index = 3
	_air.draw.connect(_draw_air)
	add_child(_air)


func _anchor(path: NodePath) -> Vector2:
	var pin: Marker2D = layout.get_node(path)
	return layout.to_local(pin.global_position)


func rebuild_paths(background := false) -> void:
	_finish_paths()
	grid = Paths.new()
	grid.walkable = Rect2(Vector2(-2440,349) * UNIT,Vector2(5710,4760) * UNIT)
	_occluders.clear()
	for region in [layout, _hill, _square, _street, _east, _farm]:
		var basis: Transform2D = region.transform if region != layout else Transform2D.IDENTITY
		for prop in region.get_children():
			if prop is Prop and prop.visible:
				prop.add_barriers(grid, UNIT, basis)
				if prop.cover.has_area():
					_occluders.append(prop)
	# 工作執行緒只讀取已收集的碰撞矩形，不碰場景樹。轉場完畢才開放路網。
	if background:
		_path_task = WorkerThreadPool.add_task(grid._build_paths.bind(420.0))
	else:
		grid._build_paths(420.0)
	landing = _anchor("孤兒院/門口") * UNIT
	steps = _anchor("石階/階口") * UNIT
	hood_crossing = _anchor("下坡村道/初遇路口") * UNIT
	sign_at = layout.to_local(_hill.get_node("木牌").global_position) * UNIT
	bridge_sign = layout.to_local(_east.get_node("木牌").global_position) * UNIT
	fork_at = layout.to_local(_square.get_node("木牌").global_position) * UNIT
	well_at = layout.to_local(_square.get_node("水井").global_position) * UNIT
	var shop := _street.get_node("鐵匠鋪") as Prop
	shop_door = layout.to_local(shop.to_global(shop.building.entrance)) * UNIT
	forge_at = _anchor("鐵匠鋪前街/鐵匠鋪/爐前") * UNIT
	var farm := _farm.get_node("農舍") as Prop
	farm_door = layout.to_local(farm.to_global(farm.building.entrance)) * UNIT
	var store := _east.get_node("雜貨店") as Prop
	store_door = layout.to_local(store.to_global(store.building.entrance)) * UNIT
	bridge = layout.to_local(_east.get_node("山溪").global_position) * UNIT
	path_end = _anchor("下坡村道/路口") * UNIT
	_chimney = _anchor("孤兒院/煙囪")
	var tree := layout.get_node_or_null("老樹") as Node2D
	_branches = tree.position if tree and tree.visible else Vector2(-1000,-1000)


func paths_ready() -> bool:
	if _path_task != -1 and not WorkerThreadPool.is_task_completed(_path_task):
		return false
	_finish_paths()
	return true


func _finish_paths() -> void:
	if _path_task != -1:
		WorkerThreadPool.wait_for_task_completion(_path_task)
		_path_task = -1


func _exit_tree() -> void:
	_finish_paths()


func entrance() -> Vector2:
	return landing + Vector2(0,63) * UNIT


# 點到物件邊緣時，最多向來處退一個腳掌半寬。點到物件深處不繞往背面。
func click_route(origin: Vector2, point: Vector2) -> PackedVector2Array:
	var goal := destination(point)
	if goal == point and grid.walkable.has_point(goal) and not grid.clear_path(goal,goal):
		var near := goal.move_toward(origin, Paths.HALF_WIDTH)
		if grid.clear_path(near,near):
			goal = near
	return grid.route(origin,goal)


# 直走只擦到物件邊角時，沿邊挪開幾像素。正面碰牆及斜走沿用一般碰撞。
func skim_corner(origin: Vector2, step: Vector2) -> Vector2:
	if (step.x != 0 and step.y != 0) or step.is_zero_approx():
		return origin
	var forward := step.normalized()
	var side := forward.orthogonal()
	for distance: float in [2., 4., 6.]:
		for sign_dir: float in [-1.,1.]:
			var edge := origin + side * (distance * sign_dir)
			if grid.clear_path(origin,edge) and grid.clear_path(edge,edge + forward * 10.):
				return origin.move_toward(edge,step.length())
	return origin


func destination(point: Vector2) -> Vector2:
	if Rect2(-50,-94,100,127).has_point((point - landing) / UNIT):
		return landing
	if Rect2(-39,-113,78,125).has_point((point-store_door)/UNIT):
		return store_door + Vector2(0,40)*UNIT
	if Rect2(-39,-113,78,125).has_point((point-farm_door)/UNIT):
		return farm_door + Vector2(0,40)*UNIT
	if hits_shop(point):
		return shop_door + Vector2(0, 40)*UNIT
	if hits_forge(point):
		return forge_at
	if hits_sign(point):
		return sign_for(point) + Vector2(-39,15) * UNIT
	if Rect2(-58,-83,128,92).has_point((point-well_at)/UNIT):
		return well_at + Vector2(0,35) * UNIT
	return point


func at_door(at: Vector2) -> bool:
	var offset := (at - landing) / UNIT
	return absf(offset.x) <= 50 and absf(offset.y) <= 32


func sign_for(at: Vector2) -> Vector2:
	var nearest := sign_at
	for post: Vector2 in [fork_at,bridge_sign]:
		if at.distance_squared_to(post) < at.distance_squared_to(nearest):
			nearest = post
	return nearest


func hits_sign(point: Vector2) -> bool:
	return Rect2(-43,-103,91,110).has_point((point-sign_for(point))/UNIT)


func near_sign(at: Vector2) -> bool:
	return at.distance_to(sign_for(at)) <= 52.0


func hits_shop(point: Vector2) -> bool:
	return Rect2(-39,-113,78,125).has_point((point-shop_door)/UNIT)


func hits_forge(point: Vector2) -> bool:
	return Rect2(-85,-175,170,143).has_point((point-forge_at)/UNIT)


func at_shop(at: Vector2) -> bool:
	var local := (at-shop_door)/UNIT
	return absf(local.x) <= 52 and local.y >= -8 and local.y <= 60


func at_forge(at: Vector2) -> bool:
	return at.distance_to(forge_at) < 46


func at_edge(at: Vector2) -> bool:
	return at.y > 5048 * UNIT and absf(at.x - 972 * UNIT) < 105


func at_bridge(at: Vector2) -> bool:
	var offset := (at-bridge)/UNIT
	return absf(offset.x) <= Bridge.WIDTH and absf(offset.y+16) <= Bridge.EDGE


func at_farm(at: Vector2) -> bool:
	var local := (at-farm_door)/UNIT
	return absf(local.x) <= 52 and local.y >= -8 and local.y <= 60


func at_store(at: Vector2) -> bool:
	var local := (at-store_door)/UNIT
	return absf(local.x) <= 52 and local.y >= -8 and local.y <= 60


func at_east_end(at: Vector2) -> bool:
	return at.x > 3208*UNIT and absf(at.y-3025*UNIT) < 92


# 以螢幕上的實際像素換算。介於兩倍數之間的視窗保留視野，避免把村道放得過大。
func walk_zoom(desired: float) -> float:
	var pixels := desired * UNIT * get_viewport().get_screen_transform().get_scale().x
	var nearest := maxf(1., roundf(pixels))
	if absf(nearest - pixels) > pixels * .22:
		return desired
	return desired * nearest / pixels


func camera(viewport: Vector2, focus: Vector2, zoom: float) -> void:
	zoom = maxf(zoom, maxf(viewport.x/EXTENT.x, viewport.y/EXTENT.y))
	var half := viewport * .5 / zoom
	scale = Vector2.ONE * zoom
	# 過了山坡才向東放開鏡頭，保留孤兒院東牆原有的畫面邊界。
	var limit := EXTENT - half
	limit.x = lerpf(maxf(half.x,1672*UNIT-half.x),limit.x,smoothstep(1770,2350,focus.y/UNIT))
	var lower := half
	var west_open := smoothstep(690,1010,focus.y/UNIT) * (1.0-smoothstep(3360,3920,focus.y/UNIT))
	lower.x += WEST * UNIT * west_open
	# 將鏡頭對齊實體畫素，避免在非整數視窗倍率下，細線隨移動忽粗忽細。
	var screen := get_viewport().get_screen_transform()
	var origin := viewport * .5 - focus.clamp(lower, limit) * zoom
	position = screen.affine_inverse() * (screen * origin).round()
	_grass.set_shader_parameter("village_origin", layout.global_position)
	# 同一張連續地圖。走近坡頂再顯示下坡場景，離開後只保留路網與物件狀態。
	var bottom := (viewport.y-position.y) / zoom / UNIT
	var top := -position.y / zoom / UNIT
	var left := -position.x / zoom / UNIT
	var right := (viewport.x-position.x) / zoom / UNIT
	_farm.visible = right > WEST and left < 1360 and bottom >= 380 and top < 4050
	_visible_area = Rect2(left-65,top-80,right-left+130,bottom-top+160)
	_air.visible = _visible_area.intersects(AIR_BOUNDS)
	_hill.visible = right > -560 and bottom >= 360.0 and top < 3070.0
	_square.visible = right > -560 and bottom >= 1770.0
	_street.visible = bottom >= 3380.0
	_east.visible = (bottom >= 1350 and right > 560) or (bottom >= 540 and right > 1420)


func follow(at: Vector2) -> void:
	var local := at / UNIT
	for prop in _occluders:
		var region := prop.get_parent() as Node2D
		if region.visible:
			prop.follow(local if region == layout else region.transform.affine_inverse() * local)


func _process(delta: float) -> void:
	_time += delta
	_sun.set_shader_parameter("breeze", _time)
	_wind.set_shader_parameter("breeze", _time)
	if _air.visible and _time >= _next_frame:
		_next_frame = _time + 1.0/24.0
		_air.queue_redraw()

# 一次建立三角形草叢，風只推動每片葉尖。
func _vary_verges() -> void:
	# 位置取樣只在建村時執行。大灌木及岩石固定腳底，僅調整繪圖子節點。
	var rng := RandomNumberGenerator.new()
	for region in [layout, _hill, _square, _street, _east, _farm]:
		for prop in region.get_children():
			if not prop is Node2D: continue
			var kind: String = prop.scene_file_path.get_file()
			if kind not in ["灌木.tscn","岩壁.tscn","苔岩.tscn","芒草.tscn","溪石.tscn","小石.tscn","雛菊.tscn","野花.tscn"]: continue
			var pos: Vector2 = prop.position.round()
			rng.seed = hash(pos)
			var shade := prop.get_node_or_null("落影") as Polygon2D
			if shade:
				shade.modulate.a = rng.randf_range(.65,1.)
				# 以圖稿像素對齊陰影，岩面大小由圖集決定。
				shade.scale = Vector2.ONE / prop.scale.abs()
				if kind in ["岩壁.tscn", "苔岩.tscn"]:
					shade.position = Vector2(0, -6) * shade.scale
					var extent: Vector2 = prop.cover.size * prop.scale.abs()
					var w := roundf(extent.x * .51)
					var h := clampf(roundf(extent.y * .22), 10., 34.)
					shade.polygon = PackedVector2Array([Vector2(-w,-h), Vector2(w,-h), Vector2(w,h), Vector2(-w,h)])
			if kind == "灌木.tscn":
				var art := prop.get_node("外觀") as Sprite2D
				var variety := posmod(hash(pos), HEDGES.size())
				if region == _street:
					match prop.name:
						&"灌木3", &"灌木7": variety = 0
						&"灌木5", &"灌木9": variety = 1
						&"灌木4", &"灌木8": variety = 2
				art.texture = HEDGES[variety]
				art.scale = Vector2.ONE / prop.scale.abs()
				art.position = Vector2(-110, -113) * art.scale
				prop.cover = Rect2(art.position, art.texture.get_size() * art.scale)
				if shade:
					shade.position.y = -3. * shade.scale.y
					shade.modulate.a = .95
			elif kind == "芒草.tscn" and prop.footprints.is_empty():
				var sparse := sin(pos.x*.012+pos.y*.008) + cos(pos.x*.005-pos.y*.014) > .72
				prop.position += Vector2(rng.randi_range(-17,17),rng.randi_range(-11,11))
				prop.rotation += rng.randf_range(-.13,.13)
				prop.scale *= Vector2(-1. if rng.randf()<.45 else 1.,rng.randf_range(.79,1.19)) * (.61 if sparse else 1.)
			elif kind in ["溪石.tscn","小石.tscn","雛菊.tscn","野花.tscn"]:
				# 每列三款透明底圖。位置決定款式，鏡頭移出再回來時保持不變。
				var sprig := prop.get_node("草間石頭" if kind in ["小石.tscn","溪石.tscn"] else "花叢") as Sprite2D
				var cell := sprig.region_rect
				cell.position.x = rng.randi_range(0, 2) * cell.size.x
				sprig.region_rect = cell
				sprig.flip_h = rng.randf() < .5
				sprig.scale = Vector2.ONE / prop.scale.abs()
				var anchor := Vector2(-56,-61) if kind == "溪石.tscn" else Vector2(-40,-50)
				sprig.position = anchor * sprig.scale

func _make_grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4241
	var points := PackedVector2Array()
	var tones := PackedColorArray()
	var tex := PackedVector2Array()
	for patch: Vector3 in [Vector3(387,481,52),Vector3(694,546,23),Vector3(664,713,42),
			Vector3(558,759,73),Vector3(983,761,27),Vector3(1022,675,59),
			Vector3(1136,547,35),Vector3(1074,414,23),Vector3(982,550,24),
			Vector3(271,693,55),Vector3(1517,702,68),Vector3(1409,564,36),
			Vector3(412,391,63),Vector3(1470,393,75),Vector3(102,765,61),
			Vector3(499,1102,192),Vector3(1081,1118,105),Vector3(723,1216,67),
			Vector3(335,1380,89),Vector3(1210,1445,65),Vector3(735,1502,75),
			Vector3(317,1670,138),Vector3(1093,1633,83),Vector3(1335,1851,130),
			Vector3(488,1893,56),Vector3(867,1885,99),Vector3(370,2053,145),
			Vector3(1132,1991,136),Vector3(945,2164,78),
			Vector3(957,2380,61),Vector3(598,2540,93),Vector3(1087,2651,51),
			Vector3(487,2846,75),Vector3(1050,2972,120),Vector3(577,3071,58),
			Vector3(937,3110,36),Vector3(1321,3270,91),Vector3(723,3485,97),
			Vector3(217,3842,66),Vector3(594,3820,83),Vector3(342,4023,100),
			Vector3(968,4199,85),Vector3(1236,4401,122),Vector3(689,4380,41),
			Vector3(145,4672,56),Vector3(759,4853,53),Vector3(1058,4824,86),
			Vector3(389,4932,105),Vector3(498,5101,64),Vector3(1349,5045,97),
			Vector3(1854,3062,46),Vector3(2034,3379,75),Vector3(2248,3022,68),
			Vector3(2820,3277,65),Vector3(2996,3009,83),Vector3(2124,3728,49),
			Vector3(1903,4055,85),Vector3(1543,4586,39),Vector3(1869,4632,61),
			Vector3(1938,4795,81),Vector3(1661,4994,139),
			Vector3(-1652,1344,56),Vector3(-1325,1340,61),Vector3(-151,1570,95),
			Vector3(-620,1398,90),Vector3(-1015,1594,108),Vector3(-828,2450,80),
			Vector3(-1643,2118,40),Vector3(-1369,1897,43),Vector3(-420,2736,60),
			Vector3(-2215,2460,125),Vector3(-1860,2434,84),Vector3(-1680,2659,95),
			Vector3(-1130,2750,75),Vector3(-898,2994,83),Vector3(-117,2914,55),
			# 草長在樹根、側牆與籬笆內緣，避開晾衣和進門的動線。
			Vector3(157,734,48),Vector3(226,715,26),Vector3(50,790,43),
			Vector3(1136,566,29),Vector3(1242,575,32),Vector3(1611,621,26),
			Vector3(1417,791,108),Vector3(1481,781,65),Vector3(628,796,61)]:
		# 同一片草共享長勢，延續周圍的高低，避免每根草都各自隨機跳動。
		var growth := smoothstep(-.55,.85,sin(patch.x*.012+patch.y*.008)+.55*cos(patch.y*.021))
		var blade_height := lerpf(.87,1.52,growth)
		for i in 14:
			var base := Vector2(patch.x + rng.randf_range(-patch.z,patch.z),patch.y+rng.randf_range(-11,11))
			for blade in 5:
				var p := base + Vector2(rng.randf_range(-7,7),0)
				var tip := p + Vector2(rng.randf_range(-7,9),-rng.randf_range(5,18)*blade_height)
				points.append_array([p,p+Vector2(2.4,0),tip])
				tex.append_array([Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN])
				var ink := Color("938d5c").lerp(Color("efe1ab"),rng.randf())
				tones.append_array([Color("55543d66"),Color("55543d66"),Color(ink,.46+.09*growth)])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_COLOR] = tones
	data[Mesh.ARRAY_TEX_UV] = tex
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var leaves := MeshInstance2D.new()
	leaves.mesh = mesh
	_wind.shader = preload("res://外庭草尖.gdshader")
	leaves.material = _wind
	leaves.name = "草尖"
	layout.add_child(leaves)
	layout.move_child(leaves,_hill.get_index()+1)

func _draw_air() -> void:
	for i in 6:
		var s := fmod(_time*.14 + i*.167,1.0)
		var point := _chimney + Vector2(sin(i*4.8)*16 + s*42, -s*62)
		_air.draw_circle(point,4+11*s,Color(.8,.78,.7,.16*sin(PI*s)),true,-1,true)
	# 數片落葉隨陣風飄向石徑；不同週期錯開出現。
	for i in 5:
		var a := fmod(_time+i*4.1,13.0+.61*i)/5.0
		if a > 1: continue
		var leaf := _branches + Vector2(4+i*34+330*a+13*sin(a*18),-262+i*19+202*a+18*sin(a*12))
		var axis := Vector2.from_angle(a*14+i)
		_air.draw_line(leaf-axis*2.3,leaf+axis*2.3,Color(.85,.73,.43,.8*sin(PI*a)),2,true)
	for i in BUTTERFLIES.size():
		var t := _time + i*26.4
		var p: Vector2 = BUTTERFLIES[i]
		p += Vector2(70*sin(.77*t)+20*sin(1.41*t),23*cos(t)+11*sin(2.2*t))
		if not _visible_area.has_point(p): continue
		var flap := 1.1 + 3*absf(sin(11*t))
		for side in [-1,1]:
			_air.draw_colored_polygon([p,p+Vector2(side*flap,-4),p+Vector2(side*flap*.85,1)],Color(.96,.88,.67,.78))
