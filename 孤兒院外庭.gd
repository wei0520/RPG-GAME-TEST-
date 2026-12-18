extends Node2D

const Paths = preload("res://共用/步行路網.gd")
const Prop = preload("res://外庭/庭院物件.gd")
const LAYOUT := "res://外庭/外庭配置.tscn"
const UNIT := .68
const EXTENT := Vector2(1672,2320) * UNIT

var grid: Paths
var layout: Node2D
var landing: Vector2
var steps: Vector2
var sign_at: Vector2
var path_end: Vector2
var _hill: Node2D
var _chimney: Vector2
var _branches: Vector2
var _occluders: Array[Prop] = []
var _road: TileMapLayer
var _sun := ShaderMaterial.new()
var _wind := ShaderMaterial.new()
var _air := Node2D.new()
var _time := 0.0
var _next_frame := 0.0


func build(scene: PackedScene) -> void:
	name = "Courtyard"
	layout = scene.instantiate()
	layout.scale = Vector2.ONE * UNIT
	add_child(layout)
	_road = layout.get_node("石板")
	_hill = layout.get_node("下坡村道")
	rebuild_paths()
	_make_grass()
	var light := ColorRect.new()
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.size = EXTENT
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


func rebuild_paths() -> void:
	grid = Paths.new()
	grid.walkable = Rect2(Vector2(46,349) * UNIT,Vector2(1569,1748) * UNIT)
	_occluders.clear()
	for region in [layout, _hill]:
		var basis: Transform2D = _hill.transform if region == _hill else Transform2D.IDENTITY
		for prop in region.get_children():
			if prop is Prop and prop.visible:
				prop.add_barriers(grid, UNIT, basis)
				if prop.cover.has_area():
					_occluders.append(prop)
	grid._build_paths()
	landing = _anchor("孤兒院/門口") * UNIT
	steps = _anchor("石階/階口") * UNIT
	sign_at = layout.to_local(_hill.get_node("木牌").global_position) * UNIT
	path_end = _anchor("下坡村道/路口") * UNIT
	_chimney = _anchor("孤兒院/煙囪")
	var tree := layout.get_node_or_null("老樹") as Node2D
	_branches = tree.position if tree and tree.visible else Vector2(-1000,-1000)


func entrance() -> Vector2:
	return landing + Vector2(0,63) * UNIT


func destination(point: Vector2) -> Vector2:
	if Rect2(-50,-94,100,127).has_point((point - landing) / UNIT):
		return landing
	if hits_sign(point):
		return sign_at + Vector2(-39,15) * UNIT
	return point


func on_stone(at: Vector2) -> bool:
	if at_door(at) or at_steps(at):
		return true
	var p := _road.transform.affine_inverse() * (at / UNIT + Vector2(0,22))
	var cell := _road.local_to_map(p)
	var tile := _road.get_cell_atlas_coords(cell)
	if tile.x < 0:
		return false
	# 依實際鋪設的石板選腳步聲，忽略邊磚上的草地。
	var size := Vector2(_road.tile_set.tile_size)
	var texel := Vector2(tile - cell) * size + p
	return absf(texel.x - lerpf(835,787,smoothstep(437,755,texel.y))) < 63


func at_door(at: Vector2) -> bool:
	var offset := (at - landing) / UNIT
	return absf(offset.x) <= 50 and absf(offset.y) <= 32


func at_steps(at: Vector2) -> bool:
	var offset := (at - steps) / UNIT
	return offset.y >= -36 and offset.y <= 204 and absf(offset.x) < 73


func hits_sign(point: Vector2) -> bool:
	return Rect2(-43,-103,91,110).has_point((point-sign_at)/UNIT)


func near_sign(at: Vector2) -> bool:
	return at.distance_to(sign_at) <= 52.0


func at_edge(at: Vector2) -> bool:
	return at.y > path_end.y - 34 and absf(at.x - path_end.x) < 91


func camera(viewport: Vector2, focus: Vector2, zoom: float) -> void:
	zoom = maxf(zoom, maxf(viewport.x/EXTENT.x, viewport.y/EXTENT.y))
	var half := viewport * .5 / zoom
	scale = Vector2.ONE * zoom
	position = (viewport * .5 - focus.clamp(half, EXTENT - half) * zoom).round()
	# 同一張連續地圖。走近坡頂再顯示下坡場景，離開後只保留路網與物件狀態。
	_hill.visible = (viewport.y-position.y) / zoom >= 680.0 * UNIT

func follow(at: Vector2) -> void:
	var local := at / UNIT
	var slope := _hill.transform.affine_inverse() * local
	for prop in _occluders:
		prop.follow(slope if prop.get_parent() == _hill else local)


func _process(delta: float) -> void:
	_time += delta
	_sun.set_shader_parameter("breeze", _time)
	_wind.set_shader_parameter("breeze", _time)
	if _time >= _next_frame:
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
			Vector3(1132,1991,136),Vector3(945,2164,78)]:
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
	for i in (6 if _hill.visible else 3):
		var t := _time + i*26.4
		var p := [Vector2(637,677),Vector2(971,508),Vector2(1445,648),Vector2(623,1133),Vector2(1241,1563),Vector2(466,1806)][i] as Vector2
		p += Vector2(70*sin(.77*t)+20*sin(1.41*t),23*cos(t)+11*sin(2.2*t))
		var flap := 1.1 + 3*absf(sin(11*t))
		for side in [-1,1]:
			_air.draw_colored_polygon([p,p+Vector2(side*flap,-4),p+Vector2(side*flap*.85,1)],Color(.96,.88,.67,.78))
