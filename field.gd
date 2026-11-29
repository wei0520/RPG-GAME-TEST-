extends Control

signal terrain_clicked(point: Vector2)

const Arena = preload("res://arena.gd")
const Encounter = preload("res://encounter.gd")
const CombatFx = preload("res://combat_fx.gd")
const INK := Color("#12191a")
const GROUND := Color("#172323")
const MUTED := Color("#9aada6")
const PAPER := Color("#ecede7")
const MINT := Color("#accead")
const GOLD := Color("#e7bf83")
const RED := Color("#ef9d87")
const CAMERA_ZOOM := 1.5
const CAMERA_TOP := 51.0
const CAMERA_ANCHOR := Vector2(.46, .56)
const CAMERA_DEADZONE := Vector2(69.0, 43.0)
const CAMERA_PADDING := 42.0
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

var model: Encounter
var display_name := "旅人"
var keyboard_destination := Vector2.INF
var _mouse_screen := Vector2.INF
var _effects: Array[Dictionary] = []
var _main_trail := PackedVector2Array()
var _lower_trail := PackedVector2Array()
var _camera_origin := Vector2.ZERO
var _view := Control.new()
var _world := Node2D.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func(): _mouse_screen = Vector2.INF)
	_view.name = "CameraViewport"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.clip_contents = true
	add_child(_view)
	_view.add_child(_world)
	_world.draw.connect(_draw_world)
	resized.connect(_layout_camera)
	_layout_camera()
	snap_camera()
	_main_trail = _bake_trail(PackedVector2Array([
		Vector2(-288, 499), Vector2(-151, 428), Vector2(14, 393), Arena.CAMP + Vector2(15, -4),
		Vector2(252, 306), Vector2(309, 145), Vector2(458, 146), Vector2(594, 206),
		Vector2(815, 235), Vector2(1100, 159), Vector2(1436, 180), Vector2(1844, 258),
	]))
	_lower_trail = _bake_trail(PackedVector2Array([
		Vector2(594, 206), Vector2(551, 388), Vector2(727, 540), Vector2(1017, 570),
		Vector2(1338, 498), Vector2(1533, 609), Vector2(1844, 590),
	]))
	if model != null:
		model.impact.connect(_add_effect)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		keyboard_destination = Vector2.INF
		_mouse_screen = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		keyboard_destination = Vector2.INF
		_mouse_screen = event.position
		var point := preview_destination()
		if Arena.BOUNDS.has_point(point):
			terrain_clicked.emit(point)
			accept_event()


func _add_effect(kind: String, from: Vector2, to: Vector2, amount: float) -> void:
	_effects.push_back({"kind": kind, "from": from, "to": to, "amount": amount, "age": 0.0})


func _process(delta: float) -> void:
	for index in range(_effects.size() - 1, -1, -1):
		_effects[index].age += delta
		if _effects[index].age >= 0.85:
			_effects.remove_at(index)
	_follow_player(delta)
	_world.queue_redraw()


func _layout_camera() -> void:
	_view.position = Vector2(0.0, CAMERA_TOP)
	_view.size = Vector2(size.x, maxf(1.0, size.y - CAMERA_TOP))
	_camera_origin = _limit_origin(_camera_origin)
	_apply_camera()
	queue_redraw()


func _limit_origin(origin: Vector2) -> Vector2:
	var camera_bounds := Arena.BOUNDS.grow(CAMERA_PADDING)
	var last := (camera_bounds.end - _view.size / CAMERA_ZOOM).max(camera_bounds.position)
	return origin.clamp(camera_bounds.position, last)


func _apply_camera() -> void:
	_world.scale = Vector2.ONE * CAMERA_ZOOM
	_world.position = -_camera_origin * CAMERA_ZOOM


func snap_camera() -> void:
	if model == null:
		return
	_camera_origin = _limit_origin(model.player - _view.size / CAMERA_ZOOM * CAMERA_ANCHOR)
	_apply_camera()


func _follow_player(delta: float) -> void:
	if model == null:
		return
	var focus := _camera_origin + _view.size / CAMERA_ZOOM * CAMERA_ANCHOR
	var displacement := model.player - focus
	var inner := displacement.clamp(-CAMERA_DEADZONE, CAMERA_DEADZONE)
	var destination := _limit_origin(_camera_origin + displacement - inner)
	_camera_origin = _camera_origin.lerp(destination, 1.0 - exp(-9.0 * delta))
	_apply_camera()


func world_to_screen(point: Vector2) -> Vector2:
	return _view.position + (point - _camera_origin) * CAMERA_ZOOM


func screen_to_world(point: Vector2) -> Vector2:
	return _camera_origin + (point - _view.position) / CAMERA_ZOOM


func _visible_world() -> Rect2:
	return Rect2(_camera_origin, _view.size / CAMERA_ZOOM)


func _draw_world() -> void:
	_draw_landscape()
	if model == null:
		return
	_draw_camp()
	if model.phase == Encounter.Phase.WALK or not model.in_battle:
		_draw_committed_route()
	if model.phase == Encounter.Phase.PLACE:
		_draw_move_limit()
	if model.phase in [Encounter.Phase.AIM, Encounter.Phase.FOLLOW] or model.ready():
		_draw_weapon_range()
	if model.windup > 0.0:
		_draw_telegraph()
	var wolf_info := _draw_combatants()
	for effect in _effects:
		if _visible_world().grow(45.0).has_point(effect.to):
			CombatFx.draw_effect(_world, effect, _visible_world())
	if model.phase == Encounter.Phase.PLACE:
		_draw_route_preview(wolf_info)
	elif model.phase in [Encounter.Phase.WALK, Encounter.Phase.FOLLOW]:
		_draw_move_readout(wolf_info)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GROUND)
	var font := get_theme_default_font()
	draw_string(font, Vector2(23, 33), "林地", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, PAPER)
	var scale_end := size.x - 24.0
	var scale_start := scale_end - Arena.UNIT * CAMERA_ZOOM
	var arrow := scale_start - 102.0
	draw_string(font, Vector2(arrow - 29.0, 32), "北", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MUTED)
	draw_line(Vector2(arrow, 34), Vector2(arrow, 17), MUTED, 1.1, true)
	draw_polyline(PackedVector2Array([Vector2(arrow - 4, 22), Vector2(arrow, 17),
		Vector2(arrow + 4, 22)]), MUTED, 1.1, true)
	draw_string(font, Vector2(scale_start - 51.0, 32), "1 身位", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MUTED)
	draw_line(Vector2(scale_start, 26), Vector2(scale_end, 26), MUTED, 1.0, true)
	for x in [scale_start, scale_end]:
		draw_line(Vector2(x, 22), Vector2(x, 30), MUTED, 1.0, true)
	draw_line(Vector2(23, 49), Vector2(scale_end, 49), Color("#2e4140"), 1.0, true)


func _draw_landscape() -> void:
	_world.draw_rect(Arena.BOUNDS.grow(CAMERA_PADDING), Color("#13201e"))
	_world.draw_rect(Arena.BOUNDS, GROUND)
	_world.draw_rect(Arena.BOUNDS, Color("#334940"), false, 1.0)

	_draw_copse(PackedVector2Array([Vector2(.011, .12), Vector2(.06, .049), Vector2(.126, .099),
		Vector2(.184, .086), Vector2(.216, .223), Vector2(.119, .258), Vector2(.049, .223)]))
	_draw_copse(PackedVector2Array([Vector2(.733, .114), Vector2(.809, .062), Vector2(.902, .07),
		Vector2(.984, .15), Vector2(.991, .328), Vector2(.946, .362), Vector2(.876, .224)]))
	_draw_copse(PackedVector2Array([Vector2(.565, .92), Vector2(.644, .805), Vector2(.728, .87),
		Vector2(.827, .831), Vector2(.936, .87), Vector2(.969, .967), Vector2(.822, .995), Vector2(.634, .971)]))
	_draw_trail(_main_trail, 40.0)
	_draw_trail(_lower_trail, 27.0)
	for pine: Vector3 in PINES:
		_draw_pine(_world_point(Vector2(pine.x, pine.y)), pine.z)
	for pine: Vector3 in ROAD_TREES:
		_draw_pine(Vector2(pine.x, pine.y), pine.z)
	for grass: Vector2 in GRASS:
		_draw_grass(_world_point(grass))
	_draw_stones(_world_point(Vector2(.829, .51)))
	_draw_stones(_world_point(Vector2(.277, .788)))
	_draw_stones(Vector2(34, 287))
	_draw_stones(Vector2(508, 360))
	_draw_wall()


func _world_point(fraction: Vector2) -> Vector2:
	return Arena.BOUNDS.position + Arena.BOUNDS.size * fraction


func _bake_trail(points: PackedVector2Array) -> PackedVector2Array:
	var curve := Curve2D.new()
	curve.bake_interval = 10.0
	for index in range(points.size()):
		var before := points[maxi(0, index - 1)]
		var after := points[mini(points.size() - 1, index + 1)]
		var tangent := (after - before) / 6.0
		curve.add_point(points[index], -tangent, tangent)
	return curve.get_baked_points()


func _draw_trail(path: PackedVector2Array, width: float) -> void:
	if path.size() < 2:
		return
	_world.draw_polyline(path, Color(0.32, 0.34, 0.23, .14), width, true)
	_world.draw_polyline(path, Color(0.45, 0.41, 0.28, .09), width - 10.0, true)
	_world.draw_polyline(path, Color(0.44, 0.43, 0.32, .18), 1.3, true)


func _draw_copse(outline: PackedVector2Array) -> void:
	var fill := PackedVector2Array()
	for point in outline:
		fill.append(_world_point(point))
	_world.draw_colored_polygon(fill, Color(0.094, 0.19, 0.16, .54))
	fill.append(fill[0])
	_world.draw_polyline(fill, Color(0.27, 0.37, 0.29, .26), 1.15, true)


func _draw_pine(point: Vector2, scale: float) -> void:
	var shape := PackedVector2Array([
		Vector2(0, -19), Vector2(8, -6), Vector2(4, -6), Vector2(11, 4),
		Vector2(6, 3), Vector2(13, 12), Vector2(-13, 12), Vector2(-6, 3),
		Vector2(-11, 4), Vector2(-4, -6), Vector2(-8, -6)
	])
	for index in range(shape.size()):
		shape[index] = point + shape[index] * scale
	_world.draw_colored_polygon(shape, Color("#253c33"))
	shape.append(shape[0])
	_world.draw_polyline(shape, Color("#496052"), 1.15, true)
	_world.draw_line(point + Vector2(0, 3.0) * scale, point + Vector2(0, 17.0) * scale, Color("#526152"), 1.0, true)


func _draw_grass(point: Vector2) -> void:
	_world.draw_polyline(PackedVector2Array([
		point + Vector2(-10, -3), point + Vector2(-3, 3), point + Vector2(0, -7),
		point + Vector2(3, 3), point + Vector2(10, -2)
	]), Color("#3d5148"), 1.05, true)
	_world.draw_line(point + Vector2(-12, 6), point + Vector2(10, 6), Color("#2c3e38"), 1.0, true)


func _draw_stones(point: Vector2) -> void:
	for offset: Vector3 in [Vector3(-20, 5, .72), Vector3(3, -7, 1.0), Vector3(19, 8, .57)]:
		var center := point + Vector2(offset.x, offset.y)
		var rock := PackedVector2Array([Vector2(-10, 4), Vector2(-6, -5), Vector2(2, -8),
			Vector2(10, -3), Vector2(11, 3), Vector2(4, 7)])
		for index in range(rock.size()):
			rock[index] = center + rock[index] * offset.z
		_world.draw_colored_polygon(rock, Color("#30403b"))
		rock.append(rock[0])
		_world.draw_polyline(rock, Color("#566451"), 1.0, true)


func preview_destination() -> Vector2:
	if keyboard_destination.is_finite():
		return clamp_preview_destination(keyboard_destination)
	return Arena.within(screen_to_world(_mouse_screen)) if _view.get_rect().has_point(_mouse_screen) else Vector2.INF


func clamp_preview_destination(point: Vector2) -> Vector2:
	if not point.is_finite():
		return Vector2.INF
	var screen := world_to_screen(point)
	var inset := _view.get_rect().grow(-15.0)
	var actual := screen.clamp(inset.position, inset.end)
	return Arena.within(screen_to_world(actual))


func _draw_wall() -> void:
	var wall := Arena.WALL
	var footprint := Arena.WALK_WALL
	_world.draw_rect(footprint, Color(0.035, 0.06, 0.065, 0.38))
	var outline := Arena.corners_of(footprint)
	for index in range(outline.size()):
		_world.draw_dashed_line(outline[index], outline[(index + 1) % outline.size()], Color("#536260"), 1.0, 4.0, true, true)
	_world.draw_rect(Rect2(wall.position + Vector2(4, 5), wall.size), Color("#101819"))
	_world.draw_rect(wall, Color("#3a4544"))
	_world.draw_rect(wall, Color("#87938b"), false, 1.2)
	var left := wall.position.x
	var top := wall.position.y
	for row in range(1, 6):
		var y := top + row * 19.5
		_world.draw_line(Vector2(left + 1.0, y), Vector2(wall.end.x - 1.0, y), Color("#232f30"), 1.0, true)
		var join := left + (15.0 if row % 2 == 0 else 27.0)
		_world.draw_line(Vector2(join, y - 18.0), Vector2(join, y), Color("#293435"), 1.0, true)
	_world.draw_line(wall.position + Vector2(2, 1), Vector2(wall.end.x - 2.0, top + 1.0), Color("#9ba49b"), 1.0, true)
	_world_label(Vector2(wall.get_center().x, footprint.position.y - 11.0), "矮牆", MUTED, 13)


func _draw_camp() -> void:
	var camp := Arena.CAMP
	var tint := GOLD if model.quest_ready else Color("#bb9d72")
	if model.quest_ready:
		_range_ring(camp, Arena.UNIT * .95, _alpha(tint, .55), 1.2, true)
	_world.draw_circle(camp, 17.0, Color("#282620"), true, -1.0, true)
	_world.draw_arc(camp, 17.0, 0, TAU, 40, _alpha(tint, .7), 1.15, true)
	_world.draw_polyline(PackedVector2Array([
		camp + Vector2(-9, 6), camp + Vector2(0, -8), camp + Vector2(10, 6),
		camp + Vector2(-9, 6)
	]), tint, 1.3, true)
	_world.draw_line(camp + Vector2(0, -5), camp + Vector2(0, 6), tint, 1.2, true)
	_world_label(camp + Vector2(0, 34), "回營地交付" if model.quest_ready else "營地", tint, 14)


func _draw_move_limit() -> void:
	var max_distance := model.charge / Encounter.MOVE_COST * Arena.UNIT
	_range_ring(model.player, max_distance, _alpha(MUTED, .30), 1.0, true)


func _draw_weapon_range() -> void:
	var allowed := model.can_attack()
	var tint := MINT if allowed else MUTED
	_range_ring(model.player, Arena.UNIT * model.attack_range(), _alpha(tint, .56), 1.25, true)
	if model.phase == Encounter.Phase.IDLE and model.weapon == Encounter.Weapon.BOW:
		var outer := GOLD if model.can_attack(true) else MUTED
		_range_ring(model.player, Arena.UNIT * model.attack_range(true), _alpha(outer, .34), 1.0, true)
	if model.phase == Encounter.Phase.IDLE or model.wolf_state == Encounter.Wolf.DOWN:
		return
	var aim_tint := MINT if allowed else RED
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
	var tint := _alpha(MINT, .74) if model.phase == Encounter.Phase.WALK else _alpha(MUTED, .53)
	_draw_route(route, tint, false)
	_mark(route[route.size() - 1], 8.0, tint)


func _draw_route_preview(wolf_info: Rect2) -> void:
	var goal := preview_destination()
	if not Arena.BOUNDS.has_point(goal):
		return
	var route := model.plan_path(goal)
	var cost := model.cost_of(route)
	if route.is_empty() or cost <= Encounter.EPS:
		var reason := "選擇新的落點" if not route.is_empty() else "這個落點走不到"
		_mark(goal, 7.0, RED)
		_draw_movement_note(goal, reason, "請選可站立的地面", RED, wolf_info)
		return

	var distance := cost / Encounter.MOVE_COST
	if not model.can_commit_path(route, cost):
		_draw_route(route, RED, true)
		_mark(goal, 7.0, RED)
		_draw_movement_note(goal, "讀條不夠走到這裡",
			"%.1f 身位 · 需 %s／可用 %s" % [distance, Encounter.fmt(cost), Encounter.fmt_charge(model.charge)], RED, wolf_info)
		return

	var projected := maxf(0.0, model.charge - cost)
	var special := model.weapon != Encounter.Weapon.BOW
	var blocker := model.attack_block_reason_at(goal, projected, special)
	var tint := MINT if blocker.is_empty() else GOLD
	_draw_route(route, tint, true)
	_draw_landing_aim(goal, tint, special)
	_draw_movement_note(goal, "可接%s" % model.attack_name(special) if blocker.is_empty() else blocker,
		"%.1f 身位 · 耗 %s · 剩 %s" % [distance, Encounter.fmt(cost), Encounter.fmt_charge(projected)], tint, wolf_info)


func _draw_landing_aim(goal: Vector2, tint: Color, special: bool) -> void:
	var radius := Arena.UNIT * model.attack_range(special)
	_range_ring(goal, radius, _alpha(tint, .78), 1.4, false)
	if model.wolf_state != Encounter.Wolf.DOWN and _visible_world().has_point(model.wolf):
		var direction := goal.direction_to(model.wolf)
		if goal.distance_to(model.wolf) > 46.0:
			_world.draw_dashed_line(goal + direction * 19.0, model.wolf - direction * 24.0,
				_alpha(tint, .57), 1.2, 5.0, true, true)
	_world.draw_circle(goal, 17.0, _alpha(INK, .46), true, -1.0, true)
	_world.draw_arc(goal, 17.0, 0, TAU, 40, _alpha(tint, .60), 1.15, true)
	_draw_traveler(goal, tint, .64)


func _draw_move_readout(wolf_info: Rect2) -> void:
	var progress := "抵達 · %.2f 身位" % model.last_move_distance
	if model.phase == Encounter.Phase.WALK:
		progress = "距落點 %.2f 身位" % model.move_distance_left()
	_draw_movement_note(model.player + Vector2(21.0, 19.0), progress,
		"耗 %s · 剩 %s" % [Encounter.fmt(model.last_move_cost), Encounter.fmt_charge(model.charge)], MINT, wolf_info)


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
	_world.draw_rect(Rect2(card, dimensions), _alpha(INK, .94))
	_world.draw_rect(Rect2(card, Vector2(1.5, dimensions.y)), tint)
	_caption(card + Vector2(10, 16), line_one, tint, 14)
	_caption(card + Vector2(10, 32), line_two, PAPER, 12)


func _draw_route(route: PackedVector2Array, tint: Color, preview: bool) -> void:
	var previous := model.player
	for point in route:
		var start := previous.move_toward(point, 24.0) if preview and previous == model.player else previous
		if start.distance_squared_to(point) > 1.0:
			_world.draw_line(start, point, Color(0.04, 0.08, 0.08, .7), 4.0 if preview else 3.0, true)
			_world.draw_dashed_line(start, point, tint, 1.9 if preview else 1.5, 6.0, true, true)
		_world.draw_circle(point, 2.0, tint, true, -1.0, true)
		previous = point


func _draw_telegraph() -> void:
	var target := model.wolf
	var pounce := model.wolf_attack == "撲咬"
	var radius := Arena.UNIT * (2.0 if pounce else 1.1)
	var progress := 1.0 - clampf(model.windup / (1.05 if pounce else .57), 0.0, 1.0)
	_range_ring(target, radius, _alpha(RED, .48 + progress * .31), 1.5, true)
	var direction := target.direction_to(model.player)
	var extent := minf(radius, target.distance_to(model.player) - 22.0)
	if extent > 30.0:
		var end := target + direction * extent
		_world.draw_dashed_line(target + direction * 25.0, end, _alpha(RED, .56), 1.75, 5.0, true, true)
		_world.draw_polyline(PackedVector2Array([end - direction.rotated(.49) * 8.0,
			end, end - direction.rotated(-.49) * 8.0]), RED, 1.25, true)


func _draw_combatants() -> Rect2:
	var hero := model.player
	var animal := model.wolf
	var hero_effect := _actor_effect(true)
	var wolf_effect := _actor_effect(false)
	var marker := hero + _impact_offset(hero_effect)
	var hero_glint := _impact_strength(hero_effect)
	var hero_tint := GOLD if hero_effect.get("kind", "") in ["guard", "blocked"] else RED
	if model.defeated:
		_world.draw_circle(hero, 20.0, Color("#282429"), true, -1.0, true)
		_world.draw_set_transform(hero, -PI / 2.0)
		_draw_traveler(Vector2.ZERO, Color("#c2a7a7"), .78)
		_world.draw_set_transform(Vector2.ZERO)
	else:
		_world.draw_circle(marker, 20.0, Color("#223530").lerp(hero_tint, hero_glint * .23), true, -1.0, true)
		_world.draw_arc(marker, 23.0, 0, TAU, 54, Color("#6f897c").lerp(hero_tint, hero_glint * .64), 1.05, true)
		_draw_traveler(marker, PAPER.lerp(hero_tint, hero_glint * .47))
	if model.in_battle and model.charge > Encounter.EPS:
		_world.draw_arc(marker, 23.0, -PI / 2.0, -PI / 2.0 + TAU * model.charge / 100.0, 64, MINT, 2.3, true)
	if model.guard_left > 0.0:
		var defense_tint := GOLD
		if model.guard_mode == Encounter.Defense.WARD:
			defense_tint = Color("#adbcff")
		elif model.guard_mode == Encounter.Defense.DODGE:
			defense_tint = MINT
		_world.draw_arc(marker, 30.0, 0, TAU, 56, _alpha(defense_tint, .80), 1.8, true)

	var wolf_marker := animal + _impact_offset(wolf_effect)
	if model.wolf_state == Encounter.Wolf.DOWN:
		_world.draw_circle(wolf_marker, 13.0, Color("#253130"), true, -1.0, true)
		_world.draw_line(wolf_marker - Vector2(6, 6), wolf_marker + Vector2(6, 6), MUTED, 1.6, true)
		_world.draw_line(wolf_marker + Vector2(-6, 6), wolf_marker + Vector2(6, -6), MUTED, 1.6, true)
	else:
		_draw_wolf_marker(wolf_marker, _impact_strength(wolf_effect))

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
	_world_label(name_anchor + Vector2(0, side * 38.0), display_name, PAPER, 15)
	if model.counter_left > 0.0:
		_world_label(name_anchor + Vector2(0, side * 58.0), "反擊機會", GOLD, 14)
	return wolf_info


func _draw_traveler(at: Vector2, tint: Color, opacity: float = 1.0) -> void:
	var silhouette := PackedVector2Array([
		at + Vector2(-9, 10), at + Vector2(-6, 1), at + Vector2(-6, -5),
		at + Vector2(-3, -10), at + Vector2(2, -11), at + Vector2(6, -7),
		at + Vector2(5, 1), at + Vector2(9, 9), at + Vector2(3, 8), at + Vector2(-2, 11)
	])
	_world.draw_colored_polygon(silhouette, _alpha(Color("#49695e"), opacity))
	silhouette.append(silhouette[0])
	_world.draw_polyline(silhouette, _alpha(tint, opacity), 1.4, true)
	_world.draw_circle(at + Vector2(1, -4), 3.05, _alpha(tint, opacity), true, -1.0, true)
	match model.weapon:
		Encounter.Weapon.BOW:
			var bow_tint := _alpha(GOLD, opacity)
			var grip := at + Vector2(9, 2)
			_world.draw_arc(grip, 8, -1.22, 1.22, 16, bow_tint, 1.45, true)
			_world.draw_line(grip + Vector2(2.75, -7.5), grip + Vector2(2.75, 7.5), bow_tint, 0.85, true)
		Encounter.Weapon.STAFF:
			_world.draw_line(at + Vector2(8, 11), at + Vector2(14, -10), _alpha(GOLD, opacity), 1.6, true)
			_world.draw_circle(at + Vector2(14, -10), 2.75, _alpha(Color("#afbcff"), opacity), true, -1.0, true)
		_:
			_world.draw_line(at + Vector2(6, 7), at + Vector2(15, -2), _alpha(GOLD, opacity), 1.4, true)
			_world.draw_line(at + Vector2(6, 3), at + Vector2(10, 7), _alpha(GOLD, opacity), 1.1, true)


func _draw_wolf_marker(at: Vector2, glint: float) -> void:
	var line := RED.lerp(PAPER, glint * .74)
	_world.draw_circle(at, 20.0, Color("#392b29").lerp(GOLD, glint * .27), true, -1.0, true)
	_world.draw_arc(at, 23.0, 0, TAU, 56, Color("#a16d60").lerp(line, glint), 1.1, true)
	var wolf_mark := PackedVector2Array([
		at + Vector2(-10, -4), at + Vector2(-10, -12), at + Vector2(-3, -7),
		at + Vector2(3, -7), at + Vector2(10, -12), at + Vector2(10, -4),
		at + Vector2(6, 3), at + Vector2(0, 10), at + Vector2(-6, 3), at + Vector2(-10, -4)
	])
	_world.draw_polyline(wolf_mark, line, 1.75, true)
	_world.draw_line(at + Vector2(-4, -1), at + Vector2(-2, 0), line, 1.25, true)
	_world.draw_line(at + Vector2(2, 0), at + Vector2(4, -1), line, 1.25, true)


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
	var tint := MUTED
	if model.wolf_state in [Encounter.Wolf.WATCH, Encounter.Wolf.ALERT]:
		tint = GOLD
	elif model.wolf_state == Encounter.Wolf.HOSTILE:
		tint = RED
	_world_label(Vector2(center, top + 8.0), "野狼 · " + _wolf_activity(), tint, 15)
	var next_line := top + 25.0
	if show_health:
		_draw_wolf_meter(Vector2(center - 58.0, next_line), model.wolf_health / Encounter.WOLF_MAX_HP,
			"生命 " + Encounter.fmt(model.wolf_health), Color("#daa89d"))
		next_line += 14.0
	if active:
		_draw_wolf_meter(Vector2(center - 58.0, next_line), model.wolf_charge / Encounter.MAX_CHARGE,
			"讀條 %d" % roundi(model.wolf_charge), tint)
		next_line += 14.0
	if aiming:
		var hint := "瞄準 " + Encounter.part_name(model.part) if model.part >= 0 else "選擇瞄準部位"
		_world_label(Vector2(center, next_line), hint, MINT if model.can_attack() else RED, 13)
	return Rect2(center - 83.0, top - 3.0, 166.0, height + 9.0)


func _draw_wolf_meter(at: Vector2, fraction: float, label: String, tint: Color) -> void:
	_world.draw_line(at + Vector2(0, 1), at + Vector2(59, 1), _alpha(INK, .82), 4.4, true)
	_world.draw_line(at, at + Vector2(59, 0), Color("#485a53"), 2.8, true)
	if fraction > 0.0:
		_world.draw_line(at, at + Vector2(59.0 * clampf(fraction, 0.0, 1.0), 0), tint, 2.8, true)
	_caption(at + Vector2(67, 4), label, tint, 12)


func _wolf_activity() -> String:
	if model.windup > 0.0:
		return "準備" + model.wolf_attack
	match model.wolf_state:
		Encounter.Wolf.WATCH: return "觀察"
		Encounter.Wolf.ALERT: return "警戒"
		Encounter.Wolf.HOSTILE:
			if model.recovery > Encounter.EPS:
				return "收招"
			if model.wolf_is_approaching():
				return "追近"
			if model.wolf_attack == "撲咬":
				return "蓄勢撲咬"
			return "進攻"
		Encounter.Wolf.RETREAT: return "退開"
		Encounter.Wolf.DOWN: return "倒下"
		_: return "退開" if model.wolf_is_withdrawn() else "遊蕩"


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
	for index in range(1, segments + 1):
		var point := center + Vector2.from_angle(TAU * float(index) / segments) * radius
		if (not dashed or index % 3 != 0) and Arena.BOUNDS.has_point(point) and Arena.BOUNDS.has_point(previous):
			_world.draw_line(previous, point, tint, weight, true)
		previous = point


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
	_caption(at + Vector2(1.0, 1.5), value, Color("#081011"), height)
	_caption(at, value, tint, height)


func _alpha(color: Color, amount: float) -> Color:
	return Color(color.r, color.g, color.b, amount)


func _caption(at: Vector2, value: String, tint: Color, height: int) -> void:
	_world.draw_string(get_theme_default_font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)
