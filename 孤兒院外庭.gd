extends Node2D

const Paths = preload("res://共用/步行路網.gd")
const Bridge = preload("res://外庭/木橋.gd")
const Prop = preload("res://外庭/庭院物件.gd")
const Roster = preload("res://NPC/場景名冊.gd")
const Walker = preload("res://NPC/村民/日常.gd")
const RESIDENTS := [
	preload("res://NPC/村民/取水.tres"),
	preload("res://NPC/村民/理菜.tres"),
	preload("res://NPC/村民/過橋.tres"),
]
const NEIGHBORHOODS := {
	"井畔": Rect2(880,2750,490,118),
	"菜畦": Rect2(-1390,1940,560,122),
	"溪畔": Rect2(1960,3000,1100,240),
}
const LAYOUT := "res://外庭/外庭配置.tscn"
const UNIT := .68
const WEST := -2688.0
const EXTENT := Vector2(3456,5376) * UNIT

var residents := Roster.new()
var _visible_area := Rect2()
var _hero := Vector2.ZERO
var _village_tick := 0.0
var grid: Paths
var layout: Node2D
var landing: Vector2
var steps: Vector2
var sign_at: Vector2
var path_end: Vector2
var fork_at: Vector2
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
	rebuild_paths(background_paths)
	_make_grass()
	_populate()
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


func _populate() -> void:
	var layers := {}
	for key in NEIGHBORHOODS:
		var layer := Node2D.new()
		layer.name = key
		layer.position = NEIGHBORHOODS[key].position * UNIT
		layer.scale = Vector2.ONE * UNIT
		add_child(layer)
		layers[key] = layer
	residents.populate(RESIDENTS,"村莊",Walker.PERIOD,NEIGHBORHOODS,layers)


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
	position = (viewport * .5 - focus.clamp(lower, limit) * zoom).round()
	_grass.set_shader_parameter("village_origin", layout.global_position)
	# 同一張連續地圖。走近坡頂再顯示下坡場景，離開後只保留路網與物件狀態。
	var bottom := (viewport.y-position.y) / zoom / UNIT
	var top := -position.y / zoom / UNIT
	var left := -position.x / zoom / UNIT
	var right := (viewport.x-position.x) / zoom / UNIT
	_farm.visible = right > WEST and left < 1120 and bottom >= 620 and top < 3900
	_visible_area = Rect2(left-65,top-80,right-left+130,bottom-top+160)
	_air.visible = _visible_area.intersects(AIR_BOUNDS)
	_hill.visible = right > -350 and bottom >= 680.0 and top < 2760.0
	_square.visible = right > -350 and bottom >= 2100.0
	_street.visible = bottom >= 3600.0
	_east.visible = (bottom >= 1610 and right > 800) or (bottom >= 810 and right > 1672)


func follow(at: Vector2) -> void:
	var local := at / UNIT
	_hero = local
	for prop in _occluders:
		var region := prop.get_parent() as Node2D
		if region.visible:
			prop.follow(local if region == layout else region.transform.affine_inverse() * local)


func _process(delta: float) -> void:
	_village_tick += minf(delta,.1)
	if _village_tick >= 1.0/30.0:
		for walker: Walker in residents.actors.values():
			walker.advance(_village_tick,_hero,grid,UNIT,_visible_area)
		_village_tick = 0.
	_time += delta
	_sun.set_shader_parameter("breeze", _time)
	_wind.set_shader_parameter("breeze", _time)
	if _air.visible and _time >= _next_frame:
		_next_frame = _time + 1.0/24.0
		_air.queue_redraw()

# 一次建立三角形草叢，風只推動每片葉尖。
func _make_grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4241
	var points := PackedVector2Array()
	var tones := PackedColorArray()
	var tex := PackedVector2Array()
	for patch: Vector3 in [Vector3(387,481,52),Vector3(735,546,40),Vector3(664,713,63),
			Vector3(558,759,73),Vector3(921,761,55),Vector3(1022,675,59),
			Vector3(1136,547,35),Vector3(1074,414,23),Vector3(948,550,41),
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
			Vector3(-1130,2750,75),Vector3(-898,2994,83),Vector3(-117,2914,55)]:
		for i in 14:
			var base := Vector2(patch.x + rng.randf_range(-patch.z,patch.z),patch.y+rng.randf_range(-11,11))
			for blade in 5:
				var p := base + Vector2(rng.randf_range(-7,7),0)
				var tip := p + Vector2(rng.randf_range(-7,9),-rng.randf_range(5,18))
				points.append_array([p,p+Vector2(2.4,0),tip])
				tex.append_array([Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN])
				var ink := Color("938d5c").lerp(Color("efe1ab"),rng.randf())
				tones.append_array([Color("55543d66"),Color("55543d66"),Color(ink,.46)])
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
