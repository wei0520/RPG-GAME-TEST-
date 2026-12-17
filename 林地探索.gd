extends Control

const Copy = preload("res://文字/林地文字.gd")
const Words = preload("res://文字/共用文字.gd")
const Ui = preload("res://共用/介面主題.gd")
const Controls = preload("res://共用/操作輸入.gd")

signal terrain_clicked(point: Vector2)

const Arena = preload("res://戰場座標與路徑.gd")
const Encounter = preload("res://戰鬥與讀條.gd")
const CombatFx = preload("res://戰鬥特效.gd")
const LineArt = preload("res://角色白描.gd")
const SlowMotion = preload("res://行動慢鏡.gd")
const Valley = preload("res://素材/河谷遠景.png")
const ValleyFade = preload("res://河谷遠景銜接.gdshader")
const GroundShader = preload("res://河谷地面.gdshader")
const GrassShader = preload("res://林地草葉.gdshader")
const PineShader = preload("res://林地松樹.gdshader")
const CAMERA_ZOOM := 1.5
const EXPLORATION_ZOOM := 1.14
const CAMERA_ANCHOR := Vector2(.46, .56)
const EXPLORATION_ANCHOR := Vector2(.44, .70)
const CAMERA_DEADZONE := Vector2(69.0, 43.0)
const CAMERA_MARGIN := Vector2(155.0, 182.0)
const LOOKOUT_MARGIN := 286.0
const REDRAW_INTERVAL := 0.05
const PINES := [
	Vector3(.034, .12, 1.13), Vector3(.058, .23, .81), Vector3(.081, .16, .94),
	Vector3(.186, .12, .77), Vector3(.21, .103, 1.31), Vector3(.229, .18, .89),
	Vector3(.454, .105, 1.14), Vector3(.482, .13, .87), Vector3(.501, .086, .69),
	Vector3(.684, .12, .89), Vector3(.71, .10, 1.31), Vector3(.734, .164, 1.02),
	Vector3(.863, .12, 1.00), Vector3(.884, .093, 1.28), Vector3(.91, .153, .9),
	Vector3(.942, .33, .82), Vector3(.966, .27, 1.16), Vector3(.955, .53, .77),
	Vector3(.208, .92, .88), Vector3(.244, .87, 1.05), Vector3(.276, .92, .76),
	Vector3(.593, .918, 1.03), Vector3(.624, .936, .73), Vector3(.644, .853, .91),
	Vector3(.845, .893, .84), Vector3(.878, .928, 1.1), Vector3(.911, .916, .88),
]
const GRASS := [
	Vector2(.041, .41), Vector2(.097, .33), Vector2(.139, .41), Vector2(.178, .31),
	Vector2(.26, .32), Vector2(.267, .62), Vector2(.224, .66), Vector2(.168, .84),
	Vector2(.351, .91), Vector2(.384, .86), Vector2(.427, .58), Vector2(.46, .36),
	Vector2(.548, .49), Vector2(.579, .40), Vector2(.631, .53), Vector2(.659, .34),
	Vector2(.711, .40), Vector2(.776, .55), Vector2(.821, .45), Vector2(.872, .57),
	Vector2(.877, .71), Vector2(.825, .82), Vector2(.746, .89), Vector2(.692, .76),
	Vector2(.546, .80), Vector2(.46, .88), Vector2(.389, .71), Vector2(.941, .76),
]
const ROAD_TREES := [
	Vector3(-198, 208, 1.23), Vector3(-163, 228, .92), Vector3(-130, 192, 1.07),
	Vector3(-91, 245, .78), Vector3(-49, 206, .95), Vector3(32, 166, .92),
	Vector3(258, 178, 1.10), Vector3(287, 148, .83), Vector3(473, 191, .89),
	Vector3(514, 227, 1.20), Vector3(546, 190, .86), Vector3(466, 444, 1.02),
	Vector3(507, 422, .78), Vector3(531, 460, .94),
]
const FOREGROUND_PINES := [
	Vector3(-163, 597, 2.15), Vector3(-89, 563, 1.62), Vector3(-27, 618, 2.36),
	Vector3(227, 73, 1.58), Vector3(321, 74, 1.42), Vector3(514, 117, 1.80),
	Vector3(302, 534, 2.08), Vector3(389, 588, 1.63), Vector3(450, 617, 1.25),
	Vector3(699, 588, 1.42), Vector3(750, 647, 1.70), Vector3(843, 719, 1.90),
	Vector3(421, 529, 2.75), Vector3(1578, 542, 2.38),
	Vector3(1891, 581, 1.56), Vector3(1965, 668, 2.05), Vector3(2045, 591, 2.42),
]
const PINE_SHAPE := [
	Vector2(0, -58), Vector2(7, -41), Vector2(4, -42), Vector2(14, -29),
	Vector2(7, -32), Vector2(20, -14), Vector2(13, -16), Vector2(25, -2),
	Vector2(15, -4), Vector2(9, -1), Vector2(1, -3), Vector2(-7, 1), Vector2(-23, -1),
	Vector2(-14, -10), Vector2(-19, -9), Vector2(-9, -24), Vector2(-14, -22),
	Vector2(-5, -38), Vector2(-8, -37),
]

var model: Encounter
var _gait := preload("res://主角步態.gd").new()
var display_name := Words.HERO
var keyboard_destination := Vector2.INF
var _mouse_screen := Vector2.INF
var _effects: Array[Dictionary] = []
var _trail_edges: Array[PackedVector2Array] = []
var _trails: Array[PackedVector2Array] = []
var _stream := PackedVector2Array()
var _stream_banks: Array[PackedVector2Array] = []
var _water := PackedVector2Array()
var _water_tint := PackedColorArray()
var _weather_time := 0.0
var _redraw_timer := 0.0
var _zoom := EXPLORATION_ZOOM
var _camera_anchor := EXPLORATION_ANCHOR
var _camera_origin := Vector2.ZERO
var _view := Control.new()
var _vista := TextureRect.new()
var _camera := Node2D.new()
var _ground := ColorRect.new()
var _ground_material := ShaderMaterial.new()
var _terrain_ink := Node2D.new()
var _river_glints := Node2D.new()
var _grass_material := ShaderMaterial.new()
var _legacy_pines := Node2D.new()
var _world := Node2D.new()
var _scale_readout := Node2D.new()
var _slow_motion := SlowMotion.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func(): _mouse_screen = Vector2.INF)
	_view.name = "CameraViewport"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.clip_contents = true
	add_child(_view)
	_vista.texture = Valley
	_vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista.modulate = Color(0.82, 0.82, 0.82)
	var vista_material := ShaderMaterial.new()
	vista_material.shader = ValleyFade
	_vista.material = vista_material
	_view.add_child(_vista)
	_view.add_child(_camera)
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.position = Arena.BOUNDS.position - Vector2(300, 0)
	_ground.size = Arena.BOUNDS.size + Vector2(600, 260)
	_ground_material.shader = GroundShader
	_ground.material = _ground_material
	_camera.add_child(_ground)
	_terrain_ink.draw.connect(_draw_terrain)
	_camera.add_child(_terrain_ink)
	_river_glints.draw.connect(_draw_river_glints)
	_camera.add_child(_river_glints)
	_grass_material.shader = GrassShader
	_view.add_child(_slow_motion)
	_slow_motion.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.add_child(_scale_readout)
	_scale_readout.draw.connect(_draw_scale)
	_world.draw.connect(_draw_world)
	_world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(_layout_camera)
	_layout_camera()
	snap_camera()
	_bake_trail_edges(PackedVector2Array([
		Vector2(-288, 499), Vector2(-151, 428), Vector2(14, 393), Arena.CAMP + Vector2(15, -4),
		Vector2(252, 306), Vector2(309, 145), Vector2(458, 146), Vector2(594, 206),
		Vector2(815, 235), Vector2(1040, 268), Vector2(1188, 324), Arena.STONE_BRIDGE,
		Vector2(1539, 320), Vector2(1743, 241), Vector2(2170, 248),
	]), 54.0)
	_bake_trail_edges(PackedVector2Array([
		Vector2(594, 206), Vector2(551, 388), Vector2(727, 540), Vector2(1017, 570),
		Vector2(1258, 498), Vector2(1337, 617), Vector2(1306, 883),
	]), 32.0)
	_stream = _baked_curve(PackedVector2Array([
		Vector2(1566, -86), Vector2(1502, 54), Vector2(1436, 182), Arena.STONE_BRIDGE,
		Vector2(1419, 470), Vector2(1495, 649), Vector2(1469, 807), Vector2(1540, 1071),
	]))
	_stream_banks = _ribbon_edges(_stream, 71.0)
	_water = _ribbon(_stream_banks)
	for point in _water:
		var flow_opacity := .79 * smoothstep(-60.0, 121.0, point.y)
		_water_tint.append(Color(.42, .42, .42, flow_opacity))
	_build_scenery()
	_build_pine_multimesh()
	_camera.add_child(_world)
	if model != null:
		model.impact.connect(_add_effect)
		model.loadout.life.changed.connect(_world.queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		keyboard_destination = Vector2.INF
		_mouse_screen = event.position
	elif Controls.primary(event):
		keyboard_destination = Vector2.INF
		_mouse_screen = event.position
		var point := preview_destination()
		if Arena.BOUNDS.has_point(point):
			terrain_clicked.emit(point)
			accept_event()


func _add_effect(kind: String, from: Vector2, to: Vector2, amount: float) -> void:
	_effects.push_back({"kind": kind, "from": from, "to": to, "amount": amount, "age": 0.0,
		"readout": CombatFx.damage_text(kind, amount) if amount > 0.0 else ""})


func advance_gait(displacement: Vector2, delta: float) -> void:
	var moving := _gait.weight > 0.0
	_gait.advance(displacement, delta)
	if moving and _gait.weight == 0.0:
		_world.queue_redraw()


func _process(delta: float) -> void:
	var choosing := model != null and model.in_battle and not model.defeated and model.choosing()
	var world_delta := delta * Encounter.CHOICE_RATE if choosing else delta
	_weather_time += world_delta
	_ground_material.set_shader_parameter("wind_time", _weather_time)
	_grass_material.set_shader_parameter("wind_time", _weather_time)
	for index in range(_effects.size() - 1, -1, -1):
		_effects[index].age += world_delta
		if _effects[index].age >= CombatFx.MAX_AGE:
			_effects.remove_at(index)
	_follow_player(world_delta)
	if model != null:
		_slow_motion.update_focus(choosing, world_to_screen(model.player) - _view.position, delta, world_delta)

	_redraw_timer += delta
	var needs_redraw := (model != null and model.loadout.life.meal != null) or _gait.weight > 0.0 or not _effects.is_empty() or (model != null and (model.in_battle or model.phase != Encounter.Phase.IDLE))
	if _redraw_timer >= REDRAW_INTERVAL or needs_redraw:
		_redraw_timer = 0.0
		_river_glints.queue_redraw()
		_world.queue_redraw()
		_scale_readout.queue_redraw()


func _layout_camera() -> void:
	_view.size = size
	_camera_origin = _limit_origin(_camera_origin)
	_apply_camera()
	queue_redraw()


func _limit_origin(origin: Vector2) -> Vector2:
	var camera_bounds := Arena.BOUNDS.grow_individual(CAMERA_MARGIN.x, LOOKOUT_MARGIN, CAMERA_MARGIN.x, CAMERA_MARGIN.y)
	var last := (camera_bounds.end - _view.size / _zoom).max(camera_bounds.position)
	return origin.clamp(camera_bounds.position, last)


func _apply_camera() -> void:
	_camera.scale = Vector2.ONE * _zoom
	_camera.position = -_camera_origin * _zoom
	var width := _view.size.x * 1.31
	var height := maxf(260.0, _view.size.y * .57)
	var travel := clampf((_camera_origin.x - Arena.BOUNDS.position.x) / Arena.BOUNDS.size.x, 0.0, 1.0)
	var horizon := (Arena.BOUNDS.position.y - _camera_origin.y + 33.0) * _zoom
	_vista.position = Vector2(-_view.size.x * (.13 + travel * .13), horizon - height * .64)
	_vista.size = Vector2(width, height)


func snap_camera() -> void:
	if model == null:
		return
	_zoom = CAMERA_ZOOM if model.in_battle else EXPLORATION_ZOOM
	_camera_anchor = CAMERA_ANCHOR if model.in_battle else EXPLORATION_ANCHOR
	_camera_origin = _limit_origin(model.player - _view.size / _zoom * _camera_anchor)
	_apply_camera()


func _follow_player(delta: float) -> void:
	if model == null:
		return
	var focus := _camera_origin + _view.size / _zoom * _camera_anchor
	if not model.choosing() and model.phase != Encounter.Phase.WALK:
		var target_zoom := CAMERA_ZOOM if model.in_battle else EXPLORATION_ZOOM
		var target_anchor := CAMERA_ANCHOR if model.in_battle else EXPLORATION_ANCHOR
		var ease := 1.0 - exp(-5.0 * delta)
		_zoom = lerpf(_zoom, target_zoom, ease)
		_camera_anchor = _camera_anchor.lerp(target_anchor, ease)
		_camera_origin = focus - _view.size / _zoom * _camera_anchor
	var displacement := model.player - focus
	var inner := displacement.clamp(-CAMERA_DEADZONE, CAMERA_DEADZONE)
	var destination := _limit_origin(_camera_origin + displacement - inner)
	_camera_origin = _camera_origin.lerp(destination, 1.0 - exp(-9.0 * delta))
	_apply_camera()


func world_to_screen(point: Vector2) -> Vector2:
	return _view.position + (point - _camera_origin) * _zoom


func screen_to_world(point: Vector2) -> Vector2:
	return _camera_origin + (point - _view.position) / _zoom


func _visible_world() -> Rect2:
	return Rect2(_camera_origin, _view.size / _zoom)


func _draw_world() -> void:
	_world_label(Vector2(Arena.WALL.get_center().x, Arena.WALK_WALL.position.y - 11.0), Copy.WALL, Ui.MUTED, 13)
	_world_label(Arena.STONE_BRIDGE + Vector2(0, -60), Copy.BRIDGE, Ui.TEXT, 17)
	if model == null:
		return
	if _visible_world().grow(70.0).has_point(Arena.CAMP):
		_draw_camp()
	if model.phase == Encounter.Phase.WALK or not model.in_battle:
		_draw_committed_route()
	if model.phase == Encounter.Phase.PLACE:
		_draw_move_limit()
	if model.weapon_drawn and (model.phase in [Encounter.Phase.AIM, Encounter.Phase.FOLLOW] or model.ready()):
		_draw_weapon_range()
	if model.windup > 0.0:
		_draw_telegraph()
	var wolf_info := _draw_combatants()
	for effect in _effects:
		if _visible_world().grow(45.0).has_point(effect.to):
			CombatFx.draw_effect(_world, effect, _visible_world(), get_theme_default_font())
	if model.phase == Encounter.Phase.PLACE:
		_draw_route_preview(wolf_info)
	elif model.phase in [Encounter.Phase.WALK, Encounter.Phase.FOLLOW]:
		_draw_move_readout(wolf_info)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#202020"))


func _draw_scale() -> void:
	if model == null or not model.in_battle or model.defeated:
		return
	var font := get_theme_default_font()
	var scale_end := size.x - 24.0
	var scale_start := scale_end - Arena.UNIT * _zoom
	_scale_readout.draw_string(font, Vector2(scale_start - 56.0, 104), Copy.UNIT,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Ui.TEXT)
	_scale_readout.draw_line(Vector2(scale_start, 98), Vector2(scale_end, 98), Ui.TEXT, 1.0, true)
	for x in [scale_start, scale_end]:
		_scale_readout.draw_line(Vector2(x, 94), Vector2(x, 102), Ui.TEXT, 1.0, true)


func _draw_terrain() -> void:
	for trail in _trails:
		_terrain_ink.draw_colored_polygon(trail, Color(.58, .58, .58, .25))
	for edge in _trail_edges:
		_terrain_ink.draw_polyline(edge, Color(.76, .76, .76, .17), 1.05, true)
	_terrain_ink.draw_polygon(_water, _water_tint)
	for bank in _stream_banks:
		var shadow := PackedColorArray()
		var rim := PackedColorArray()
		for point in bank:
			var mist := smoothstep(-60.0, 121.0, point.y)
			shadow.append(Color(.13, .13, .13, .41 * mist))
			rim.append(Color(.68, .68, .68, .22 * mist))
		_terrain_ink.draw_polyline_colors(bank, shadow, 3.5, true)
		_terrain_ink.draw_polyline_colors(bank, rim, 1.05, true)


func _build_scenery() -> void:
	_add_grass_layer(_seed_meadow())
	_legacy_pines.name = "LegacyPines"
	_camera.add_child(_legacy_pines)
	for pine: Vector3 in PINES:
		_add_pine(_world_point(Vector2(pine.x, pine.y)), pine.z * .83, .27)
	for pine: Vector3 in ROAD_TREES:
		_add_pine(Vector2(pine.x, pine.y), pine.z * 1.12, .41)
	for pine: Vector3 in FOREGROUND_PINES:
		_add_pine(Vector2(pine.x, pine.y), pine.z, .53)
	var path_grass: Array[Vector3] = []
	for grass: Vector2 in GRASS:
		var point := _world_point(grass)
		path_grass.append(Vector3(point.x, point.y, 1.0))
	_add_grass_layer(path_grass)
	for point: Vector2 in [_world_point(Vector2(.829, .51)), _world_point(Vector2(.277, .788)),
			Vector2(34, 287), Vector2(508, 360), Vector2(922, 336), Vector2(1182, 407), Vector2(1590, 246)]:
		var stones := Node2D.new()
		stones.draw.connect(_draw_stones.bind(stones, point))
		_camera.add_child(stones)
	var wall := Node2D.new()
	wall.draw.connect(_draw_wall.bind(wall))
	_camera.add_child(wall)
	var bridge := Node2D.new()
	bridge.draw.connect(_draw_bridge.bind(bridge))
	_camera.add_child(bridge)


func _build_pine_multimesh() -> void:
	var pines := _legacy_pines.get_children()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_2D
	batch.use_custom_data = true
	batch.mesh = _make_pine_mesh()
	batch.instance_count = pines.size()
	for index in pines.size():
		var pine: Dictionary = pines[index].get_meta(&"pine_render_data")
		var point: Vector2 = pine.position
		var scale: float = pine.scale
		var lean := sin(point.x * .041 + point.y * .013) * .13
		var span := .94 + .21 * sin(point.x * .016 - point.y * .017)
		batch.set_instance_transform_2d(index,
			Transform2D(Vector2(span * scale, 0.0), Vector2(lean * scale, scale), point))
		batch.set_instance_custom_data(index, Color(pine.edge_light, 0.0, 0.0, 0.0))
	var pine_material := ShaderMaterial.new()
	pine_material.shader = PineShader
	var multi := MultiMeshInstance2D.new()
	multi.name = "PineMultiMesh"
	multi.multimesh = batch
	multi.material = pine_material
	_camera.add_child(multi)
	_camera.move_child(multi, _legacy_pines.get_index() + 1)
	_legacy_pines.hide()


func _make_pine_mesh() -> ArrayMesh:
	var crown := PackedVector2Array(PINE_SHAPE)
	var trunk := PackedVector2Array([
		Vector2(-1.75, -15), Vector2(1.75, -15), Vector2(1.75, 9), Vector2(-1.75, 9),
	])
	var branch := PackedVector2Array([
		Vector2(-16, -5), Vector2(-5, -10), Vector2(1, -20), Vector2(13, -12),
	])
	var layers := [
		{ "polygons": [trunk], "color": Color("#161616"), "edge_light": 0.0 },
		{ "polygons": Geometry2D.offset_polygon(crown, .60, Geometry2D.JOIN_ROUND),
			"color": Color(1.0, 1.0, 1.0, .8), "edge_light": 1.0 },
		{ "polygons": [crown], "color": Color(.077, .077, .077, .96), "edge_light": 0.0 },
		{ "polygons": Geometry2D.offset_polyline(branch, .425, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND),
			"color": Color(1.0, 1.0, 1.0, .36), "edge_light": 1.0 },
	]
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for layer: Dictionary in layers:
		for polygon: PackedVector2Array in layer.polygons:
			var first := vertices.size()
			vertices.append_array(polygon)
			for _point in polygon:
				colors.append(layer.color)
				uv.append(Vector2(layer.edge_light, 0.0))
			for index in Geometry2D.triangulate_polygon(polygon):
				indices.append(first + index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _world_point(fraction: Vector2) -> Vector2:
	return Arena.BOUNDS.position + Arena.BOUNDS.size * fraction


func _bake_trail_edges(points: PackedVector2Array, width: float) -> void:
	var edges := _ribbon_edges(_baked_curve(points), width)
	_trails.append(_ribbon(edges))
	_trail_edges.append_array(edges)


func _baked_curve(points: PackedVector2Array) -> PackedVector2Array:
	var curve := Curve2D.new()
	curve.bake_interval = 10.0
	for index in range(points.size()):
		var before := points[maxi(0, index - 1)]
		var after := points[mini(points.size() - 1, index + 1)]
		var tangent := (after - before) / 6.0
		curve.add_point(points[index], -tangent, tangent)
	return curve.get_baked_points()


func _ribbon_edges(path: PackedVector2Array, width: float) -> Array[PackedVector2Array]:
	var edges: Array[PackedVector2Array] = []
	for side: float in [-1.0, 1.0]:
		var edge := PackedVector2Array()
		for index in range(path.size()):
			var previous := path[maxi(index - 1, 0)]
			var following := path[mini(index + 1, path.size() - 1)]
			var normal := previous.direction_to(following).orthogonal()
			var drift := sin(float(index) * .31) * 1.5 + cos(float(index) * .12) * 2.2
			edge.append(path[index] + normal * (side * width * .5 + drift))
		edges.append(edge)
	return edges


func _ribbon(edges: Array[PackedVector2Array]) -> PackedVector2Array:
	var bank := edges[1].duplicate()
	bank.reverse()
	return edges[0] + bank


func _seed_meadow() -> Array[Vector3]:
	var meadow: Array[Vector3] = []
	var random := RandomNumberGenerator.new()
	random.seed = 31143
	for index in range(330):
		var at := Vector2(random.randf_range(-190.0, 2130.0), random.randf_range(62.0, 930.0))
		if Geometry2D.is_point_in_polygon(at, _trails[0]) or Geometry2D.is_point_in_polygon(at, _trails[1]) \
				or Geometry2D.is_point_in_polygon(at, _water) or Arena.WALK_WALL.grow(18.0).has_point(at):
			continue
		meadow.append(Vector3(at.x, at.y, random.randf_range(.60, 1.9)))
	return meadow


func _add_pine(point: Vector2, scale: float, edge_light: float) -> void:
	var pine := Node2D.new()
	pine.set_meta(&"pine_render_data", { "position": point, "scale": scale, "edge_light": edge_light })
	pine.draw.connect(_draw_pine.bind(pine, point, scale, edge_light))
	_legacy_pines.add_child(pine)


func _draw_pine(canvas: Node2D, point: Vector2, scale: float, edge_light: float) -> void:
	var shape := PackedVector2Array(PINE_SHAPE)
	var lean := sin(point.x * .041 + point.y * .013) * 0.13
	var span := .94 + .21 * sin(point.x * .016 - point.y * .017)
	for index in range(shape.size()):
		var tip := shape[index]
		var branch := sin(float(index) * 1.65 + point.x * .07) * 1.8
		shape[index] = point + Vector2(tip.x * span + tip.y * lean + branch, tip.y) * scale
	var outline := Color(edge_light, edge_light, edge_light, .8)
	canvas.draw_line(point + Vector2(0, 9) * scale, point - Vector2(lean * 15.0, 15.0) * scale,
		Color("#161616"), 3.5 * scale, true)
	canvas.draw_colored_polygon(shape, Color(.077, .077, .077, .96))
	shape.append(shape[0])
	canvas.draw_polyline(shape, outline, 1.0, true)
	canvas.draw_polyline(PackedVector2Array([
		point + Vector2(-16, -5) * scale, point + Vector2(-5, -10) * scale,
		point + Vector2(1, -20) * scale, point + Vector2(13, -12) * scale,
	]), Color(outline, .36), .85, true)


func _add_grass_layer(tufts: Array[Vector3]) -> void:
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var blade_data := PackedFloat32Array()
	var indices := PackedInt32Array()
	for tuft in tufts:
		var point := Vector2(tuft.x, tuft.y)
		var root := point / 128.0
		var phase := root.dot(Vector2(16.3, 7.8))
		var depth := smoothstep(90.0, 740.0, point.y)
		var blade_scale := tuft.z * lerpf(.80, 1.25, depth)
		var silver := .27 + .21 * smoothstep(375.0, 1390.0, point.x)
		for blade in range(3):
			var spread := float(blade - 1)
			var shape := sin(phase + float(blade) * 2.39996)
			var start := point + Vector2(spread * 2.8, -absf(spread)) * blade_scale
			var stem := Vector2(spread * 3.7, -10.4 - shape * 3.3) * blade_scale
			var tone := silver + shape * .045
			var wind_data := PackedFloat32Array([root.x, root.y, blade_scale, float(blade)])
			var first := vertices.size()
			for height: float in [0.0, .35, .70, 1.0]:
				for edge: float in [-1.0, 1.0]:
					vertices.append(start + stem * height)
					uv.append(Vector2(height, edge))
					colors.append(Color(tone, tone, tone, .75))
					blade_data.append_array(wind_data)
			for segment in range(3):
				var left := first + segment * 2
				indices.append_array(PackedInt32Array([left, left + 1, left + 2, left + 1, left + 3, left + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_CUSTOM0] = blade_data
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var layer := MeshInstance2D.new()
	layer.mesh = mesh
	layer.material = _grass_material
	_camera.add_child(layer)


func _draw_river_glints() -> void:
	var visible := _visible_world().grow(40.0)
	for index in range(1, _stream.size() - 1, 2):
		var at := _stream[index]
		if not visible.has_point(at) or at.y < 12.0:
			continue
		var heading := _stream[index - 1].direction_to(_stream[index + 1])
		var cross := heading.orthogonal()
		var wave := sin(_weather_time * 1.4 - float(index) * .77)
		var start := at + cross * (sin(float(index) * 2.3) * 15.0) + heading * (wave * 8.0)
		var glint := .12 + .20 * smoothstep(-.5, .85, wave)
		_river_glints.draw_polyline(PackedVector2Array([start - cross * 11.0, start - heading * 2.0, start + cross * 8.0]),
			Color(.88, .88, .88, glint), 1.0, true)


func _draw_bridge(canvas: Node2D) -> void:
	var center := Arena.STONE_BRIDGE
	var deck := Rect2(center - Vector2(77, 24), Vector2(154, 48))
	canvas.draw_rect(Rect2(deck.position + Vector2(7, 15), deck.size + Vector2(0, 11)), Color("#252525"))
	canvas.draw_rect(Rect2(deck.position.x, deck.end.y - 1.0, deck.size.x, 22.0), Color("#4a4a4a"))
	var arch := Vector2(center.x, deck.end.y + 21.0)
	var cutout := PackedVector2Array([arch - Vector2(26, 0)])
	for segment in range(1, 18):
		var theta := PI + PI * float(segment) / 17.0
		cutout.append(arch + Vector2(cos(theta) * 26.0, sin(theta) * 18.0))
	canvas.draw_colored_polygon(cutout, Color("#282828"))
	canvas.draw_polyline(cutout, Color("#797979"), 1.0, true)
	canvas.draw_rect(deck, Color("#595959"))
	for row in range(1, 3):
		var y := deck.position.y + row * 16.0
		canvas.draw_line(Vector2(deck.position.x, y), Vector2(deck.end.x, y), Color("#3c3c3c"), 1.0, true)
		for column in range(1, 6):
			var x := deck.position.x + 25.0 * column + (7.0 if row == 2 else 0.0)
			canvas.draw_line(Vector2(x, y - 15.0), Vector2(x, y), Color("#414141"), 1.0, true)
	for y: float in [deck.position.y, deck.end.y]:
		canvas.draw_line(Vector2(deck.position.x - 8, y + 2), Vector2(deck.end.x + 8, y + 2), Color("#242424"), 6.0, true)
		canvas.draw_line(Vector2(deck.position.x - 8, y), Vector2(deck.end.x + 8, y), Color("#a4a4a4"), 1.5, true)
		for x: float in [deck.position.x - 5.0, deck.end.x + 5.0]:
			canvas.draw_rect(Rect2(x - 3.0, y - 4.0, 6.0, 8.0), Color("#a4a4a4"))


func _draw_stones(canvas: Node2D, point: Vector2) -> void:
	for offset: Vector3 in [Vector3(-20, 5, .72), Vector3(3, -7, 1.0), Vector3(19, 8, .57)]:
		var center := point + Vector2(offset.x, offset.y)
		var rock := PackedVector2Array([Vector2(-10, 4), Vector2(-6, -5), Vector2(2, -8),
			Vector2(10, -3), Vector2(11, 3), Vector2(4, 7)])
		for index in range(rock.size()):
			rock[index] = center + rock[index] * offset.z
		rock.append(rock[0])
		canvas.draw_polyline(rock, Color("#515151"), 1.0, true)


func preview_destination() -> Vector2:
	if keyboard_destination.is_finite():
		return clamp_preview_destination(keyboard_destination)
	if not _view.get_rect().has_point(_mouse_screen):
		return Vector2.INF
	var point := screen_to_world(_mouse_screen)
	return point if Arena.BOUNDS.has_point(point) else Vector2.INF


func clamp_preview_destination(point: Vector2) -> Vector2:
	if not point.is_finite():
		return Vector2.INF
	var screen := world_to_screen(point)
	var inset := _view.get_rect().grow(-15.0)
	var actual := screen.clamp(inset.position, inset.end)
	return Arena.within(screen_to_world(actual))


func _draw_wall(canvas: Node2D) -> void:
	var wall := Arena.WALL
	var footprint := Arena.WALK_WALL
	canvas.draw_rect(footprint, Color(0.05, 0.05, 0.05, 0.38))
	var outline := Arena.corners_of(footprint)
	for index in range(outline.size()):
		canvas.draw_dashed_line(outline[index], outline[(index + 1) % outline.size()], Color("#555555"), 1.0, 4.0, true, true)
	canvas.draw_rect(Rect2(wall.position + Vector2(4, 5), wall.size), Color("#0d0d0d"))
	canvas.draw_rect(wall, Color("#111111"))
	canvas.draw_rect(wall, Color("#777777"), false, 1.2)
	var left := wall.position.x
	var top := wall.position.y
	for row in range(1, 6):
		var y := top + row * 19.5
		canvas.draw_line(Vector2(left + 1.0, y), Vector2(wall.end.x - 1.0, y), Color("#3b3b3b"), 1.0, true)
		var join := left + (15.0 if row % 2 == 0 else 27.0)
		canvas.draw_line(Vector2(join, y - 18.0), Vector2(join, y), Color("#3e3e3e"), 1.0, true)
	canvas.draw_line(wall.position + Vector2(2, 1), Vector2(wall.end.x - 2.0, top + 1.0), Color("#6f6f6f"), 1.0, true)


func _draw_camp() -> void:
	var camp := Arena.CAMP
	var tint := Ui.EMPHASIS if model.quest_ready else Color("#a4a4a4")
	if model.quest_ready:
		_range_ring(camp, Arena.UNIT * Encounter.Rules.CAMP_REACH, _alpha(tint, .55), 1.2, true)
	_world.draw_circle(camp, 17.0, Color("#141414"), true, -1.0, true)
	_world.draw_arc(camp, 17.0, 0, TAU, 40, _alpha(tint, .7), 1.15, true)
	_world.draw_polyline(PackedVector2Array([
		camp + Vector2(-9, 6), camp + Vector2(0, -8), camp + Vector2(10, 6),
		camp + Vector2(-9, 6)
	]), tint, 1.3, true)
	_world.draw_line(camp + Vector2(0, -5), camp + Vector2(0, 6), tint, 1.2, true)
	_world_label(camp + Vector2(0, 34), Copy.CAMP, tint, 14)


func _draw_move_limit() -> void:
	var max_distance := model.charge / model.player_move_cost_per_unit() * Arena.UNIT
	_range_ring(model.player, max_distance, _alpha(Ui.MUTED, .30), 1.0, true)


func _draw_weapon_range() -> void:
	var allowed := model.can_attack()
	var tint := Ui.READY if allowed else Ui.MUTED
	_range_ring(model.player, Arena.UNIT * model.attack_range(), _alpha(tint, .56), 1.25, true)
	if model.phase == Encounter.Phase.IDLE and model.weapon == Encounter.Weapon.BOW:
		var outer := Ui.EMPHASIS if model.can_attack(true) else Ui.MUTED
		_range_ring(model.player, Arena.UNIT * model.attack_range(true), _alpha(outer, .34), 1.0, true)
	if model.phase == Encounter.Phase.IDLE or model.wolf_state == Encounter.Wolf.DOWN:
		return
	var aim_tint := Ui.READY if allowed else Ui.WARNING
	var direction := model.player.direction_to(model.wolf)
	var gap := model.player.distance_to(model.wolf)
	if gap > 49.0:
		_world.draw_dashed_line(model.player + direction * 24.0, model.wolf - direction * 25.0,
			_alpha(aim_tint, .60 if allowed else .24), 1.2, 4.0, true, true)
	if model.phase == Encounter.Phase.AIM:
		_mark(model.wolf, 27.0, _alpha(aim_tint, .85))


func _draw_committed_route() -> void:
	var route := model.current_route()
	if route.is_empty():
		return
	var tint := _alpha(Ui.READY, .74) if model.phase == Encounter.Phase.WALK else _alpha(Ui.MUTED, .53)
	_draw_route(route, tint, false)
	_mark(route[route.size() - 1], 8.0, tint)


func _draw_route_preview(wolf_info: Rect2) -> void:
	var goal := preview_destination()
	if not Arena.BOUNDS.has_point(goal):
		return
	var route := model.plan_path(goal)
	var distance := Arena.length(route, model.player) / Arena.UNIT
	var cost := distance * model.player_move_cost_per_unit()
	if route.is_empty() or cost <= Encounter.EPS:
		var reason := Copy.PICK_DESTINATION if not route.is_empty() else Copy.UNREACHABLE
		_mark(goal, 7.0, Ui.WARNING)
		_draw_movement_note(goal, reason, Copy.INVALID, Ui.WARNING, wolf_info)
		return

	if not model.can_commit_path(route, cost):
		_draw_route(route, Ui.WARNING, true)
		_mark(goal, 7.0, Ui.WARNING)
		_draw_movement_note(goal, Copy.TOO_FAR,
			Copy.REQUIRED % [distance, Encounter.fmt(cost), Encounter.fmt_charge(model.charge)], Ui.WARNING, wolf_info)
		return

	var projected := maxf(0.0, model.charge - cost)
	var special := model.weapon != Encounter.Weapon.BOW
	var blocker := model.attack_block_reason_at(goal, projected, special)
	var tint := Ui.READY if blocker.is_empty() else Ui.EMPHASIS
	_draw_route(route, tint, true)
	if model.weapon_drawn:
		_draw_landing_aim(goal, tint, special)
	else:
		_mark(goal, 7.0, tint)
	_draw_movement_note(goal, Words.CAN_FOLLOW % model.attack_name(special) if blocker.is_empty() else blocker,
		Copy.PROJECTED % [distance, Encounter.fmt(cost), Encounter.fmt_charge(projected)], tint, wolf_info)


func _draw_landing_aim(goal: Vector2, tint: Color, special: bool) -> void:
	var radius := Arena.UNIT * model.attack_range(special)
	_range_ring(goal, radius, _alpha(tint, .78), 1.4, false)
	if model.wolf_state != Encounter.Wolf.DOWN and _visible_world().has_point(model.wolf):
		var direction := goal.direction_to(model.wolf)
		if goal.distance_to(model.wolf) > 46.0:
			_world.draw_dashed_line(goal + direction * 19.0, model.wolf - direction * 24.0,
				_alpha(tint, .57), 1.2, 5.0, true, true)
	_world.draw_circle(goal, 17.0, _alpha(Ui.BACKDROP, .46), true, -1.0, true)
	_world.draw_arc(goal, 17.0, 0, TAU, 40, _alpha(tint, .60), 1.15, true)
	LineArt.traveler(_world, goal, model.weapon, _alpha(tint, .64), -1.0 if model.wolf.x < goal.x else 1.0)


func _draw_move_readout(wolf_info: Rect2) -> void:
	var progress := Copy.ARRIVED % model.last_move_distance
	if model.phase == Encounter.Phase.WALK:
		progress = Copy.DISTANCE_LEFT % model.move_distance_left()
	_draw_movement_note(model.player + Vector2(21.0, 19.0), progress,
		Copy.SPENT % [Encounter.fmt(model.last_move_cost), Encounter.fmt_charge(model.charge)], Ui.READY, wolf_info)


func _draw_movement_note(goal: Vector2, line_one: String, line_two: String, tint: Color, wolf_info: Rect2) -> void:
	var font := get_theme_default_font()
	var width := maxf(font.get_string_size(line_one, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x,
		font.get_string_size(line_two, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) + 20.0
	var dimensions := Vector2(width, 40.0)
	var visible := _visible_world().grow(-5.0)
	var right := 11.0 if goal.x + width + 11.0 < visible.end.x else -width - 11.0
	var left := -width - right
	var below := 27.0
	var above := -dimensions.y - below
	var wolf_marker := Rect2(model.wolf - Vector2(25, 25), Vector2(50, 50))
	var hero_marker := Rect2(model.player - Vector2(25, 25), Vector2(50, 50))
	var landing_marker := Rect2(goal - Vector2(18, 18), Vector2(36, 36))
	var smallest_overlap := INF
	var card := Vector2.ZERO
	var offsets: Array[Vector2] = [Vector2(right, below), Vector2(left, below), Vector2(right, above), Vector2(left, above)]
	for offset in offsets:
		var candidate := (goal + offset).clamp(visible.position, visible.end - dimensions)
		var bounds := Rect2(candidate, dimensions)
		var overlap := bounds.intersection(wolf_marker).get_area() + bounds.intersection(hero_marker).get_area() \
			+ bounds.intersection(wolf_info).get_area() + bounds.intersection(landing_marker).get_area()
		if overlap < smallest_overlap:
			smallest_overlap = overlap
			card = candidate
		if overlap <= 0.0:
			break
	_world.draw_rect(Rect2(card, dimensions), _alpha(Ui.BACKDROP, .94))
	_world.draw_rect(Rect2(card, Vector2(1.5, dimensions.y)), tint)
	_caption(card + Vector2(10, 16), line_one, tint, 14)
	_caption(card + Vector2(10, 32), line_two, Ui.TEXT, 12)


func _draw_route(route: PackedVector2Array, tint: Color, preview: bool) -> void:
	var previous := model.player
	for point in route:
		var start := previous.move_toward(point, 24.0) if preview and previous == model.player else previous
		if start.distance_squared_to(point) > 1.0:
			_world.draw_line(start, point, Color(0.035, 0.035, 0.035, .7), 4.0 if preview else 3.0, true)
			_world.draw_dashed_line(start, point, tint, 1.9 if preview else 1.5, 6.0, true, true)
		_world.draw_circle(point, 2.0, tint, true, -1.0, true)
		previous = point


func _draw_telegraph() -> void:
	var target := model.wolf
	var skill := model.enemy.attack
	var radius := Arena.UNIT * skill.reach
	var progress := 1.0 - clampf(model.windup / skill.windup, 0.0, 1.0)
	_range_ring(target, radius, _alpha(Ui.WARNING, .48 + progress * .31), 1.5, true)
	var direction := target.direction_to(model.player)
	var extent := minf(radius, target.distance_to(model.player) - 22.0)
	if extent > 30.0:
		var end := target + direction * extent
		_world.draw_dashed_line(target + direction * 25.0, end, _alpha(Ui.WARNING, .56), 1.75, 5.0, true, true)
		_world.draw_polyline(PackedVector2Array([end - direction.rotated(.49) * 8.0,
			end, end - direction.rotated(-.49) * 8.0]), Ui.WARNING, 1.25, true)


func _draw_combatants() -> Rect2:
	var hero := model.player
	var animal := model.wolf
	var hero_effect := _actor_effect(true)
	var wolf_effect := _actor_effect(false)
	var marker := hero + _impact_offset(hero_effect)
	var hero_glint := _impact_strength(hero_effect)
	var hero_tint := Color.WHITE
	var hero_facing := -1.0 if animal.x < hero.x else 1.0
	var shown_weapon: int = model.weapon if model.weapon_drawn else LineArt.UNARMED
	if model.defeated:
		LineArt.traveler(_world, hero, shown_weapon, Color("#929292"), hero_facing, true)
	else:
		_world.draw_circle(marker, 23.0, Ui.WORLD_GROUND, true, -1.0, true)
		_world.draw_arc(marker, 23.0, 0, TAU, 54, Color("#626262").lerp(hero_tint, hero_glint * .64), 1.05, true)
		var target := hero_facing if model.in_battle else 0.0
		if model.loadout.life.meal != null:
			_gait.draw(_world, marker, Ui.TEXT, Vector3.ZERO, model.loadout.life.progress())
		else:
			LineArt.walking_traveler(_world, marker, shown_weapon, Ui.TEXT.lerp(hero_tint, hero_glint * .47), _gait, target)
	if model.in_battle and model.charge > Encounter.EPS:
		_world.draw_arc(marker, 23.0, -PI / 2.0, -PI / 2.0 + TAU * model.charge / Encounter.MAX_CHARGE, 64, Ui.READY, 2.3, true)
	if model.guard_left > 0.0:
		var defense_tint := Ui.EMPHASIS
		if model.guard_mode == Encounter.Defense.WARD:
			defense_tint = Color("#ededed")
		elif model.guard_mode == Encounter.Defense.DODGE:
			defense_tint = Ui.READY
		_world.draw_arc(marker, 30.0, 0, TAU, 56, _alpha(defense_tint, .80), 1.8, true)

	var wolf_marker := animal + _impact_offset(wolf_effect)
	if model.wolf_state == Encounter.Wolf.DOWN:
		_world.draw_circle(wolf_marker, 13.0, Color("#191919"), true, -1.0, true)
		_world.draw_line(wolf_marker - Vector2(6, 6), wolf_marker + Vector2(6, 6), Ui.MUTED, 1.6, true)
		_world.draw_line(wolf_marker + Vector2(-6, 6), wolf_marker + Vector2(6, -6), Ui.MUTED, 1.6, true)
	else:
		var aim := model.part if model.phase == Encounter.Phase.AIM else -1
		var facing := -1.0 if hero.x < animal.x else 1.0
		var outline := Color("#dddddd").lerp(Color.WHITE, _impact_strength(wolf_effect))
		LineArt.wolf(_world, wolf_marker, facing, aim, outline)

	var wolf_info := _draw_wolf_overhead(animal)
	var visible := _visible_world()
	var side := 1.0 if hero.y < visible.position.y + 59.0 else -1.0
	var font := get_theme_default_font()
	var name_width := font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var hero_info := Rect2(hero + Vector2(-name_width * .5, side * 38.0 - 10.0), Vector2(name_width, 22.0))
	var name_anchor := hero
	if wolf_info.has_area() and wolf_info.grow(6.0).intersects(hero_info):
		var other_side := hero.y - side * 38.0
		if other_side > visible.position.y + 16.0 and other_side < visible.end.y - 16.0:
			side *= -1.0
		else:
			var away := -1.0 if hero.x < animal.x else 1.0
			if absf(hero.x - animal.x) < 18.0:
				away = 1.0 if hero.x < visible.get_center().x else -1.0
			name_anchor.x += away * (name_width * .5 + 89.0)
	_world_label(name_anchor + Vector2(0, side * 38.0), display_name, Ui.TEXT, 15)
	if model.can_counter():
		_world_label(name_anchor + Vector2(0, side * 58.0), Words.COUNTER_WINDOW, Ui.EMPHASIS, 14)
	return wolf_info


func _draw_wolf_overhead(animal: Vector2) -> Rect2:
	var visible := _visible_world()
	if not visible.grow(8.0).has_point(animal):
		return Rect2()
	var active := model.wolf_state in [Encounter.Wolf.WATCH, Encounter.Wolf.ALERT, Encounter.Wolf.HOSTILE]
	var aiming := model.phase == Encounter.Phase.AIM and model.wolf_state != Encounter.Wolf.DOWN
	var show_health := model.in_battle and model.wolf_state != Encounter.Wolf.DOWN
	var height := 20.0 + (14.0 if active else 0.0) + (14.0 if show_health else 0.0) + (19.0 if aiming else 0.0)
	var center := clampf(animal.x, visible.position.x + 83.0, visible.end.x - 83.0)
	var top := animal.y - 29.0 - height
	if top < visible.position.y + 3.0:
		top = animal.y + 29.0
	_world.draw_rect(Rect2(center - 72.0, top - 3.0, 144.0, height + 1.0), Color(Ui.WORLD_GROUND, .94))
	var tint := Ui.MUTED
	if model.wolf_state in [Encounter.Wolf.WATCH, Encounter.Wolf.ALERT]:
		tint = Ui.EMPHASIS
	elif model.wolf_state == Encounter.Wolf.HOSTILE:
		tint = Ui.WARNING
	_world_label(Vector2(center, top + 8.0), model.enemy.data.label + " · " + _wolf_activity(), tint, 15)
	var next_line := top + 25.0
	if show_health:
		_draw_wolf_meter(Vector2(center - 58.0, next_line), model.wolf_health / model.enemy.data.max_hp,
			Copy.LIFE + Encounter.fmt(model.wolf_health), Color("#dddddd"))
		next_line += 14.0
	if active:
		_draw_wolf_meter(Vector2(center - 58.0, next_line), model.wolf_charge / Encounter.MAX_CHARGE,
			Copy.CHARGE % roundi(model.wolf_charge), tint)
		next_line += 14.0
	if aiming:
		var hint := Copy.AIM + Encounter.part_name(model.part) if model.part >= 0 else Copy.SELECT_PART
		_world_label(Vector2(center, next_line), hint, Ui.READY if model.can_attack() else Ui.WARNING, 13)
	return Rect2(center - 83.0, top - 3.0, 166.0, height + 9.0)


func _draw_wolf_meter(at: Vector2, fraction: float, label: String, tint: Color) -> void:
	_world.draw_line(at + Vector2(0, 1), at + Vector2(59, 1), _alpha(Ui.BACKDROP, .82), 4.4, true)
	_world.draw_line(at, at + Vector2(59, 0), Color("#4a4a4a"), 2.8, true)
	if fraction > 0.0:
		_world.draw_line(at, at + Vector2(59.0 * clampf(fraction, 0.0, 1.0), 0), tint, 2.8, true)
	_caption(at + Vector2(67, 4), label, tint, 12)


func _wolf_activity() -> String:
	if model.windup > 0.0:
		return Copy.WINDUP + model.enemy.attack.label
	match model.wolf_state:
		Encounter.Wolf.WATCH: return Copy.WATCH
		Encounter.Wolf.ALERT: return Copy.ALERT
		Encounter.Wolf.HOSTILE:
			if model.recovery > Encounter.EPS:
				return Copy.RECOVER
			if model.wolf_is_approaching():
				return Copy.CHASE
			if model.enemy.attack != null:
				return Copy.HOLD + model.enemy.attack.label
			return Copy.HOSTILE
		Encounter.Wolf.RETREAT: return Copy.RETREAT
		Encounter.Wolf.DOWN: return Copy.DOWN
		_: return Copy.RETREAT if model.wolf_is_withdrawn() else Copy.ROAM


func _actor_effect(hero: bool) -> Dictionary:
	for index in range(_effects.size() - 1, -1, -1):
		var effect := _effects[index]
		if float(effect.age) >= .24:
			break
		var kind: String = effect.kind
		if hero and kind in ["bite", "blocked", "bleed", "guard", "dodge", "dodge_ready", "dodge_fail", "ward", "ward_hit"]:
			return effect
		if not hero and kind in ["attack", "heavy", "counter", "bow_shot", "snipe", "magic_bolt"]:
			return effect
	return {}


func _impact_strength(effect: Dictionary) -> float:
	return 1.0 - smoothstep(0.02, .24, float(effect.get("age", .24)))


func _impact_offset(effect: Dictionary) -> Vector2:
	if effect.is_empty() or not effect.kind in ["bite", "attack", "heavy", "counter"]:
		return Vector2.ZERO
	var from: Vector2 = effect.from
	var to: Vector2 = effect.to
	var age: float = effect.age
	var push := smoothstep(0.0, .04, age) * (1.0 - smoothstep(.04, .23, age))
	return from.direction_to(to) * push * (7.5 if effect.kind == "heavy" else 4.0)


func _range_ring(center: Vector2, radius: float, tint: Color, weight: float, dashed: bool) -> void:
	if radius <= 2.0:
		return
	var segments := maxi(24, ceili(TAU * radius / 8.0))
	var previous := center + Vector2(radius, 0.0)
	var stroke := PackedVector2Array()
	for index in range(1, segments + 1):
		var point := center + Vector2.from_angle(TAU * float(index) / segments) * radius
		if (not dashed or index % 3 != 0) and Arena.BOUNDS.has_point(point) and Arena.BOUNDS.has_point(previous):
			if stroke.is_empty():
				stroke.append(previous)
			stroke.append(point)
		elif not stroke.is_empty():
			_world.draw_polyline(stroke, tint, weight, true)
			stroke.clear()
		previous = point
	if not stroke.is_empty():
		_world.draw_polyline(stroke, tint, weight, true)


func _mark(center: Vector2, spread: float, tint: Color) -> void:
	var arm := minf(7.0, spread * .67)
	for horizontal in [-1.0, 1.0]:
		for vertical in [-1.0, 1.0]:
			var corner := center + Vector2(horizontal, vertical) * spread
			_world.draw_polyline(PackedVector2Array([
				corner - Vector2(horizontal * arm, 0), corner, corner - Vector2(0, vertical * arm)
			]), tint, 1.5, true)


func _world_label(center: Vector2, value: String, tint: Color, height: int) -> void:
	var visible := _visible_world()
	if not visible.grow(14.0).has_point(center):
		return
	var text_width := get_theme_default_font().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	var x := clampf(center.x - text_width * .5, visible.position.x + 3.0,
		visible.end.x - text_width - 3.0)
	var y := clampf(center.y + height * .31, visible.position.y + height,
		visible.end.y - 7.0)
	var at := Vector2(x, y)
	_caption(at + Vector2(1.0, 1.5), value, Color("#070707"), height)
	_caption(at, value, tint, height)


func _alpha(color: Color, amount: float) -> Color:
	return Color(color.r, color.g, color.b, amount)


func _caption(at: Vector2, value: String, tint: Color, height: int) -> void:
	_world.draw_string(get_theme_default_font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)
