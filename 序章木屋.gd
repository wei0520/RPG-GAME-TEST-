extends Control

signal exit_requested

const Arena = preload("res://戰場座標與路徑.gd")
const LineArt = preload("res://角色白描.gd")
const RoomPaper = preload("res://序章房間紙紋.gdshader")
const ROOM_SIZE := Vector2(602, 372)
const VIEW_SIZE := Vector2(1120, 632)
const WALL_BASE := 124.0
const FLOOR := Rect2(0, WALL_BASE, ROOM_SIZE.x, ROOM_SIZE.y - WALL_BASE)
const BED := Rect2(99, 122, 88, 127)
const TABLE := Rect2(43, 132, 39, 41)
const WINDOW := Rect2(321, 32, 74, 64)
const DOOR := Rect2(454, 28, 94, 98)
const DOOR_STEP := Vector2(DOOR.position.x + DOOR.size.x * .5, WALL_BASE + 40.0)
const DOOR_REACH := 44.0
const MOVE_SPEED := 176.0
const PLAYER_RADIUS := 22.0
const INK := Color("#0b0b0b")
const WOOD_EDGE := Color("#525252")
const LIGHT := Color("#dedede")

var _cabin := Node2D.new()
var _actor := Node2D.new()
var _walkable := FLOOR.grow(-PLAYER_RADIUS - 4.0)
var _obstacles := [BED.grow(PLAYER_RADIUS), TABLE.grow(PLAYER_RADIUS)]
var _player := Vector2(231, 205)
var _facing := -1.0
var _waypoints := PackedVector2Array()
var _exit_on_arrival := false
var _active := false


func _ready() -> void:
	_cabin.name = "Cabin"
	_cabin.draw.connect(_draw_cabin)
	add_child(_cabin)
	var paper := ColorRect.new()
	paper.name = "PaperAndLight"
	paper.size = ROOM_SIZE
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var finish := ShaderMaterial.new()
	finish.shader = RoomPaper
	finish.set_shader_parameter("room_size", ROOM_SIZE)
	finish.set_shader_parameter("window_sill", Vector2(WINDOW.get_center().x, WALL_BASE))
	paper.material = finish
	_cabin.add_child(paper)
	_actor.name = "Traveler"
	_actor.draw.connect(_draw_traveler)
	_cabin.add_child(_actor)
	resized.connect(_fit_room)
	_fit_room()
	set_active(false)


func set_active(enabled: bool) -> void:
	_active = enabled
	mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
	set_process(enabled)
	set_process_unhandled_key_input(enabled)


func _fit_room() -> void:
	var factor := minf(size.x / VIEW_SIZE.x, size.y / VIEW_SIZE.y)
	if factor <= 0.0:
		return
	_cabin.scale = Vector2.ONE * factor
	_cabin.position = (size - ROOM_SIZE * factor) * .5
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)


func _gui_input(event: InputEvent) -> void:
	if not _active or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if _cabin.scale.x <= 0.0:
		return
	var point: Vector2 = (event.position - _cabin.position) / _cabin.scale
	var going_to_door := DOOR.grow(10.0).has_point(point)
	var route := _path_to(DOOR_STEP if going_to_door else point)
	if route.is_empty():
		return
	_waypoints = route
	_exit_on_arrival = going_to_door
	_actor.queue_redraw()
	accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if key == KEY_E and _near_door():
		get_viewport().set_input_as_handled()
		exit_requested.emit()


func _process(delta: float) -> void:
	var direction := Vector2(
		float(_held(KEY_D, KEY_RIGHT)) - float(_held(KEY_A, KEY_LEFT)),
		float(_held(KEY_S, KEY_DOWN)) - float(_held(KEY_W, KEY_UP))
	)
	var previous := _player
	var distance := MOVE_SPEED * minf(delta, .05)
	if direction != Vector2.ZERO:
		if not _waypoints.is_empty():
			_waypoints.clear()
			_exit_on_arrival = false
			_actor.queue_redraw()
		_walk(direction.normalized() * distance)
	elif not _waypoints.is_empty():
		var next := _waypoints[0]
		_player = _player.move_toward(next, distance)
		if _player == next:
			_waypoints.remove_at(0)
			_actor.queue_redraw()
			if _exit_on_arrival and _waypoints.is_empty():
				exit_requested.emit()
	if previous != _player:
		if not is_equal_approx(previous.x, _player.x):
			_facing = signf(_player.x - previous.x)
		_actor.queue_redraw()


func _held(primary: Key, secondary: Key) -> bool:
	return Input.is_physical_key_pressed(primary) or Input.is_physical_key_pressed(secondary)


func _near_door() -> bool:
	return _player.distance_squared_to(DOOR_STEP) <= DOOR_REACH * DOOR_REACH


func _walk(step: Vector2) -> void:
	var target := (_player + step).clamp(_walkable.position, _walkable.end)
	if _clear_walk(_player, target):
		_player = target
		return
	# Allow sliding alongside furniture when a diagonal step meets an edge.
	var along_x := Vector2(target.x, _player.y)
	if _clear_walk(_player, along_x):
		_player = along_x
	var along_y := Vector2(_player.x, target.y)
	if _clear_walk(_player, along_y):
		_player = along_y


func _clear_walk(from: Vector2, to: Vector2) -> bool:
	for obstacle: Rect2 in _obstacles:
		if not Arena.segment_clear(from, to, obstacle):
			return false
	return true


func _path_to(point: Vector2) -> PackedVector2Array:
	if not _walkable.has_point(point) or not _clear_walk(point, point):
		return PackedVector2Array()
	if _clear_walk(_player, point):
		return PackedVector2Array([point])
	# A click behind furniture can still be reached by walking around its corners.
	var nodes := PackedVector2Array([_player, point])
	for obstacle: Rect2 in _obstacles:
		for corner in Arena.corners_of(obstacle.grow(1.0)):
			if _walkable.has_point(corner):
				nodes.append(corner)
	var graph := AStar2D.new()
	for index in range(nodes.size()):
		graph.add_point(index, nodes[index])
	for index in range(nodes.size()):
		for neighbor in range(index + 1, nodes.size()):
			if _clear_walk(nodes[index], nodes[neighbor]):
				graph.connect_points(index, neighbor)
	var path := graph.get_point_path(0, 1)
	if not path.is_empty():
		path.remove_at(0)
	return path


func _draw_cabin() -> void:
	var wall := Rect2(0, 0, ROOM_SIZE.x, WALL_BASE)
	_cabin.draw_rect(FLOOR, Color("#090909"))
	_cabin.draw_rect(wall, Color("#191919"))
	_cabin.draw_rect(Rect2(0, 0, ROOM_SIZE.x, 12), Color("#111111"))
	for y: float in [38.0, 79.0]:
		_draw_pencil_line(Vector2(16, y), Vector2(ROOM_SIZE.x - 16, y - .25), Color("#0e0e0e"), 1.55)
		_draw_pencil_line(Vector2(18, y + 1.8), Vector2(ROOM_SIZE.x - 17, y + 1.2), Color("#303030"), .80)
	_draw_pencil_line(Vector2(188, 12), Vector2(188.8, 38), Color("#111111"), 1.0)
	_draw_pencil_line(Vector2(234, 79), Vector2(233.1, 117), Color("#111111"), 1.0)
	_draw_pencil_line(Vector2(479, 38), Vector2(479.4, 79), Color("#111111"), 1.0)
	for x: float in [0.0, ROOM_SIZE.x - 14.0]:
		_cabin.draw_rect(Rect2(x, 0, 14, WALL_BASE), Color("#161616"))
		_draw_pencil_line(Vector2(x + 3, 1), Vector2(x + 3.45, WALL_BASE - 1), Color("#383838"), .9)
	_cabin.draw_rect(Rect2(0, WALL_BASE - 6, ROOM_SIZE.x, 10), Color("#111111"))
	_draw_pencil_line(Vector2(7, WALL_BASE + 3), Vector2(ROOM_SIZE.x - 8, WALL_BASE + 2.65), Color("#3a3a3a"), 1.1)
	_cabin.draw_rect(Rect2(0, WALL_BASE, 7, FLOOR.size.y), Color("#131313"))
	_cabin.draw_rect(Rect2(ROOM_SIZE.x - 7, WALL_BASE, 7, FLOOR.size.y), Color("#131313"))
	var corners := Arena.corners_of(Rect2(Vector2.ONE, ROOM_SIZE - Vector2(2, 2)))
	for index in range(corners.size()):
		_draw_pencil_line(corners[index], corners[(index + 1) % corners.size()], Color("#3e3e3e"), 1.2)
	_draw_pencil_line(Vector2(9, ROOM_SIZE.y - 6), Vector2(ROOM_SIZE.x - 9, ROOM_SIZE.y - 6.4), Color("#292929"), 1.0)
	_draw_surface_marks()
	_draw_window_and_door()
	_draw_bed()
	_draw_table()
	_cabin.draw_string(get_theme_default_font(), Vector2(0, ROOM_SIZE.y + 31), "WASD／方向鍵／點地移動",
		HORIZONTAL_ALIGNMENT_CENTER, ROOM_SIZE.x, 16, Color("#a9a9a9"))


func _draw_window_and_door() -> void:
	var window_center := WINDOW.get_center()
	_cabin.draw_rect(Rect2(WINDOW.position + Vector2(4, 5), WINDOW.size).grow(4), INK)
	_draw_worn_frame(WINDOW.grow(4), Color("#343434"), Color("#585858"))
	_cabin.draw_polygon(Arena.corners_of(WINDOW), PackedColorArray([
		Color("#6a6a6a"), Color("#626262"), Color("#4a4a4a"), Color("#515151"),
	]))
	_draw_pencil_line(Vector2(window_center.x, WINDOW.position.y), Vector2(window_center.x + .6, WINDOW.end.y), Color("#242424"), 3.0)
	_draw_pencil_line(Vector2(WINDOW.position.x, window_center.y - 3), Vector2(WINDOW.end.x, window_center.y - 2.6), Color("#242424"), 2.65)
	_draw_pencil_line(Vector2(313, 102), Vector2(403, 101.6), WOOD_EDGE, 2.05)
	_draw_pencil_line(Vector2(318, 99), Vector2(336, 98.5), Color("#777777"), .76)
	_draw_pencil_line(Vector2(395.2, 79), Vector2(393.9, 87), Color("#767676"), .65)

	_cabin.draw_rect(DOOR.grow(5), INK)
	_draw_worn_frame(DOOR, Color("#202020"), WOOD_EDGE)
	for board in range(1, 4):
		var x := DOOR.position.x + board * DOOR.size.x / 4.0
		_draw_pencil_line(Vector2(x, DOOR.position.y + 3), Vector2(x + .4, DOOR.end.y - 2), Color("#151515"), 1.2)
	_cabin.draw_rect(Rect2(DOOR.position + Vector2(4, 18), Vector2(DOOR.size.x - 8, 4)), Color("#383838"))
	_cabin.draw_rect(Rect2(DOOR.position + Vector2(4, 78), Vector2(DOOR.size.x - 8, 4)), Color("#383838"))
	_draw_pencil_line(DOOR.position + Vector2(5, 18), DOOR.position + Vector2(24, 18.7), Color("#555555"), .9)
	_draw_pencil_line(DOOR.end - Vector2(15, 4), DOOR.end - Vector2(4, 3.1), Color("#777777"), .9)
	_cabin.draw_circle(DOOR.position + Vector2(76, 56), 3.4, Color("#a7a7a7"), false, 1.1, true)
	_draw_pencil_line(Vector2(DOOR.position.x + 7, DOOR.end.y + 2), DOOR.end + Vector2(-7, 2.2), Color(LIGHT, .43), 1.15)


func _draw_pencil_line(from: Vector2, to: Vector2, ink: Color, weight: float) -> void:
	var span := from.distance_to(to)
	var count := clampi(ceili(span / 39.0), 2, 14)
	var normal := from.direction_to(to).orthogonal()
	var seed := from.dot(Vector2(.14, .11)) + to.x * .04
	var points := PackedVector2Array([from])
	for step in range(1, count):
		var progress := float(step) / float(count)
		var sway := sin(seed + step * 2.19) * .57 * sin(progress * PI)
		points.append(from.lerp(to, progress) + normal * sway)
	points.append(to)
	_cabin.draw_polyline(points, Color(ink, ink.a * .19), weight + 1.2, true)
	for step in range(count):
		var pressure := .86 + .17 * sin(seed + step * 1.71)
		_cabin.draw_line(points[step], points[step + 1], Color(ink, ink.a * pressure), weight * pressure, true)


func _draw_worn_frame(bounds: Rect2, fill: Color, edge: Color) -> void:
	var start := bounds.position
	var end := bounds.end
	var corners := PackedVector2Array([
		start + Vector2(1.7, .35), Vector2(end.x - 2.1, start.y - .5),
		Vector2(end.x + .3, start.y + 2.2), end + Vector2(-.5, -2.8),
		end + Vector2(-2.7, .35), Vector2(start.x + 2.25, end.y - .35),
		Vector2(start.x - .5, end.y - 2.15), start + Vector2(.45, 2.75),
	])
	_cabin.draw_colored_polygon(corners, fill)
	for index in range(corners.size()):
		_draw_pencil_line(corners[index], corners[(index + 1) % corners.size()], edge, 1.0)


func _draw_surface_marks() -> void:
	var wood_ink := Color("#424242", .39)
	for grain: Vector4 in [Vector4(54, 32, 118, 32.5), Vector4(165, 55, 199, 53.8),
		Vector4(203, 57, 217, 56.3), Vector4(248, 92, 293, 93),
		Vector4(37, 103, 82, 103.7), Vector4(398, 14, 425, 14.3), Vector4(555, 101, 579, 99.8)]:
		_draw_pencil_line(Vector2(grain.x, grain.y), Vector2(grain.z, grain.w), wood_ink, .86)
	var floor_ink := Color("#414141", .26)
	for scratch: Vector4 in [Vector4(55, 226, 96, 222.5), Vector4(71, 232, 87, 230.4),
		Vector4(141, 279, 177, 277.1), Vector4(276, 322, 309, 321.5),
		Vector4(466, 149, 490, 158), Vector4(493, 159, 512, 163.5), Vector4(524, 277, 555, 274.4)]:
		_draw_pencil_line(Vector2(scratch.x, scratch.y), Vector2(scratch.z, scratch.w), floor_ink, .82)


func _draw_bed() -> void:
	_cabin.draw_set_transform(BED.position)
	var frame := Rect2(Vector2.ZERO, BED.size)
	_cabin.draw_rect(Rect2(Vector2(3, 5), BED.size), Color.BLACK)
	_cabin.draw_rect(frame, Color("#292929"))
	_cabin.draw_rect(frame, Color("#676767"), false, 1.25)
	var mattress := frame.grow(-7)
	_cabin.draw_rect(mattress, Color("#5d5d5d"))
	_cabin.draw_rect(Rect2(0, 0, frame.size.x, 10), Color("#212121"))
	_cabin.draw_line(Vector2(2, 1), Vector2(frame.end.x - 2, 1), Color("#777777"), 1.4)
	var pillow := PackedVector2Array([Vector2(21, 17), Vector2(67, 17), Vector2(71, 21), Vector2(71, 32),
		Vector2(67, 36), Vector2(21, 36), Vector2(17, 32), Vector2(17, 21)])
	_cabin.draw_colored_polygon(pillow, Color("#b7b7b7"))
	pillow.append(pillow[0])
	_cabin.draw_polyline(pillow, Color("#828282"), 1.05, true)
	_cabin.draw_line(Vector2(22, 21), Vector2(66, 21), Color("#cccccc"), .8)
	var quilt := Rect2(8, 42, 72, 73)
	_cabin.draw_rect(quilt, Color("#3c3c3c"))
	_cabin.draw_rect(quilt, Color("#777777"), false, 1.1)
	_cabin.draw_rect(Rect2(9, 43, 70, 9), Color("#676767"))
	_cabin.draw_line(Vector2(11, 52), Vector2(77, 52), Color("#272727"), 1.0)
	_cabin.draw_polyline(PackedVector2Array([Vector2(13, 56), Vector2(13, 110), Vector2(75, 110), Vector2(75, 56)]),
		Color("#575757"), .8)
	_cabin.draw_rect(Rect2(1, frame.end.y - 7, frame.size.x - 2, 6), Color("#222222"))
	_cabin.draw_line(Vector2(2, frame.end.y - 7), frame.end - Vector2(2, 7), WOOD_EDGE, 1.0)
	_draw_pencil_line(Vector2(3, 15), Vector2(3.6, 29), Color("#707070"), .78)
	_draw_pencil_line(Vector2(68, 124), Vector2(79, 123.6), Color("#626262"), .74)
	_cabin.draw_set_transform(Vector2.ZERO)


func _draw_table() -> void:
	_cabin.draw_rect(Rect2(TABLE.position + Vector2(3, 4), TABLE.size), Color.BLACK)
	_draw_worn_frame(TABLE, Color("#252525"), WOOD_EDGE)
	_cabin.draw_line(TABLE.position + Vector2(3, 28), Vector2(TABLE.end.x - 3, TABLE.position.y + 28), Color("#151515"), 1.0)
	_draw_pencil_line(TABLE.position + Vector2(1.8, 7), TABLE.position + Vector2(2.4, 15), Color("#787878"), .78)
	_draw_pencil_line(TABLE.end - Vector2(13, 1.8), TABLE.end - Vector2(5, 2.1), Color("#636363"), .79)
	var cup := TABLE.position + Vector2(18, 15)
	_cabin.draw_circle(cup + Vector2(5, 0), 2.8, Color("#777777"), false, .9, true)
	_cabin.draw_circle(cup, 5.5, Color("#1a1a1a"), true, -1.0, true)
	_cabin.draw_circle(cup, 5.3, Color("#8a8a8a"), false, .95, true)


func _draw_traveler() -> void:
	if not _waypoints.is_empty() and not _exit_on_arrival:
		_actor.draw_circle(_waypoints[-1], 7.0, Color(LIGHT, .62), false, 1.15, true)
	var nearby := _near_door()
	var hint := "[E] 離開" if nearby else "離開"
	_actor.draw_string(get_theme_default_font(), DOOR.position - Vector2(16, 9), hint,
		HORIZONTAL_ALIGNMENT_CENTER, DOOR.size.x + 32, 15, LIGHT if nearby else Color("#aaaaaa"))
	if nearby:
		_actor.draw_line(Vector2(DOOR.position.x + 7, DOOR.end.y + 3), DOOR.end + Vector2(-7, 3), LIGHT, 1.5, true)
	_actor.draw_set_transform(_player + Vector2(0, 16), 0.0, Vector2(1, .29))
	_actor.draw_circle(Vector2.ZERO, 12.0, Color(Color.BLACK, .69), true, -1.0, true)
	LineArt.traveler(_actor, _player, LineArt.UNARMED, Color("#d9d9d9"), _facing)
