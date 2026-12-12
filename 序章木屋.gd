extends Control

signal exit_requested

enum Arrival { FLOOR, TALK, EXIT }

const Arena = preload("res://戰場座標與路徑.gd")
const LineArt = preload("res://角色白描.gd")
const DialogueBox = preload("res://對話訊息欄.gd")
const RoomPaper = preload("res://序章房間紙紋.gdshader")
const PaperTexture = preload("res://素材/序章/房間紙紋.jpg")
const FloorTexture = preload("res://素材/序章/房間舊木地板.jpg")
const Valley = preload("res://素材/河谷遠景.png")
const TrissPortrait = preload("res://素材/序章/崔絲半身立繪.png")
const ROOM_SIZE := Vector2(602, 372)
const VIEW_SIZE := Vector2(1120, 632)
const WALL_BASE := 124.0
const FLOOR := Rect2(0, WALL_BASE, ROOM_SIZE.x, ROOM_SIZE.y - WALL_BASE)
const BED := Rect2(122, 121, 68, 104)
const BED_SEAT := BED.position + Vector2(34, 34)
const BEDSIDE := BED.position + Vector2(98, 92)
const WINDOW := Rect2(281, 23, 84, 69)
const DOOR := Rect2(464, 27, 69, 98)
const DOOR_STEP := Vector2(DOOR.position.x + DOOR.size.x * .5, WALL_BASE + 40.0)
const DOOR_REACH := 44.0
const TRISS := Vector2(246, 170)
const TRISS_STEP := TRISS + Vector2(0, 47)
const TRISS_HIT := Rect2(TRISS - Vector2(16, 23), Vector2(32, 48))
const TRISS_REACH := 77.0
const TRISS_NAME := "崔絲"
const TRISS_PROMPT := "[E] 與" + TRISS_NAME + "交談"
const WAKING_LINES := [
	"(主角名)! 你還好嗎?",
	"又.....又作惡夢了?...",
	"我在....沒事的(主角名) 我在....",
	"唉....又是那個夢嗎....?",
	"恩.....院長說要找你....應該是關於成年後的打算....",
	"(主角名)先到處走走吧...緩一緩",
]
const RETURN_LINE := "還不舒服的話，就在這裡再坐一會兒。"
const MOVE_SPEED := 176.0
const PLAYER_RADIUS := 22.0
const INK := Color("#0b0b0b")
const WOOD_EDGE := Color("#525252")
const LIGHT := Color("#dedede")

var _cabin := Node2D.new()
var _actor := Node2D.new()
var _dialogue := DialogueBox.new()
var _walkable := FLOOR.grow(-PLAYER_RADIUS - 4.0)
var _obstacles := [BED.grow(PLAYER_RADIUS), Rect2(TRISS - Vector2(8, 7), Vector2(16, 14)).grow(PLAYER_RADIUS)]
var _player := BED_SEAT
var _facing := 1.0
var _wake_offset := 0.0
var _dismount := 0.0
var _waypoints := PackedVector2Array()
var _arrival := Arrival.FLOOR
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
	finish.set_shader_parameter("paper_texture", PaperTexture)
	finish.set_shader_parameter("wood_texture", FloorTexture)
	finish.set_shader_parameter("room_size", ROOM_SIZE)
	finish.set_shader_parameter("window_sill", Vector2(WINDOW.get_center().x, WALL_BASE))
	finish.set_shader_parameter("bed_bounds", Vector4(BED.position.x, BED.position.y, BED.size.x, BED.size.y))
	paper.material = finish
	_cabin.add_child(paper)
	_actor.name = "Traveler"
	_actor.draw.connect(_draw_traveler)
	_cabin.add_child(_actor)
	_dialogue.name = "Dialogue"
	_dialogue.closed.connect(_resume_exploration)
	add_child(_dialogue)
	_dialogue.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_fit_room)
	_fit_room()
	set_active(false)


func set_active(enabled: bool) -> void:
	_active = enabled
	mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
	set_process(enabled)
	set_process_unhandled_key_input(enabled)
	_actor.queue_redraw()


func sit_up(seconds: float) -> void:
	# 隨驚醒的吸氣抬起身子，再輕輕沉回枕前。
	var offset := 8.0 - 10.0 * smoothstep(.16, .45, seconds) + 2.0 * smoothstep(.45, .82, seconds)
	if not is_equal_approx(offset, _wake_offset):
		_wake_offset = offset
		_actor.queue_redraw()


func greet_after_waking(player_name: String) -> void:
	var lines: Array[DialogueBox.Line] = [DialogueBox.Line.new(player_name, "!!!!!!!!!")]
	for text: String in WAKING_LINES:
		lines.append(DialogueBox.Line.new(TRISS_NAME, text.replace("(主角名)", player_name), TrissPortrait))
	_speak(lines)


func _resume_exploration() -> void:
	if _player == BED_SEAT:
		# 先把尋路起點移到床外，讓玩家可以在下床時點選目的地。
		_player = BEDSIDE
		var step := create_tween().tween_method(_step_off_bed, 0.0, 1.0, .5)
		step.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	set_active(true)


func _step_off_bed(progress: float) -> void:
	_dismount = progress
	_actor.queue_redraw()


func _chat_again() -> void:
	_speak([DialogueBox.Line.new(TRISS_NAME, RETURN_LINE, TrissPortrait)])


func _speak(lines: Array[DialogueBox.Line]) -> void:
	_waypoints.clear()
	_arrival = Arrival.FLOOR
	_facing = 1.0 if _player.x <= TRISS.x else -1.0
	set_active(false)
	_dialogue.show_lines(lines)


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
	var arrival := Arrival.FLOOR
	if TRISS_HIT.has_point(point):
		if _near_triss():
			accept_event()
			_chat_again()
			return
		arrival = Arrival.TALK
		point = TRISS_STEP
	elif DOOR.grow(10.0).has_point(point):
		arrival = Arrival.EXIT
		point = DOOR_STEP
	var route := _path_to(point)
	if route.is_empty():
		return
	_waypoints = route
	_arrival = arrival
	_actor.queue_redraw()
	accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if key != KEY_E:
		return
	if _near_triss():
		get_viewport().set_input_as_handled()
		_chat_again()
	elif _near_door():
		get_viewport().set_input_as_handled()
		exit_requested.emit()


func _process(delta: float) -> void:
	if _dismount < 1.0:
		return
	var direction := Vector2(
		float(_held(KEY_D, KEY_RIGHT)) - float(_held(KEY_A, KEY_LEFT)),
		float(_held(KEY_S, KEY_DOWN)) - float(_held(KEY_W, KEY_UP))
	)
	var previous := _player
	var distance := MOVE_SPEED * minf(delta, .05)
	if direction != Vector2.ZERO:
		if not _waypoints.is_empty():
			_waypoints.clear()
			_arrival = Arrival.FLOOR
			_actor.queue_redraw()
		_walk(direction.normalized() * distance)
	elif not _waypoints.is_empty():
		var next := _waypoints[0]
		_player = _player.move_toward(next, distance)
		if _player == next:
			_waypoints.remove_at(0)
			_actor.queue_redraw()
			if _waypoints.is_empty():
				match _arrival:
					Arrival.TALK:
						_chat_again()
						return
					Arrival.EXIT:
						_arrival = Arrival.FLOOR
						exit_requested.emit()
						return
	if previous != _player:
		if not is_equal_approx(previous.x, _player.x):
			_facing = signf(_player.x - previous.x)
		_actor.queue_redraw()


func _held(primary: Key, secondary: Key) -> bool:
	return Input.is_physical_key_pressed(primary) or Input.is_physical_key_pressed(secondary)


func _near_door() -> bool:
	return _player.distance_squared_to(DOOR_STEP) <= DOOR_REACH * DOOR_REACH


func _near_triss() -> bool:
	return _player.distance_squared_to(TRISS) <= TRISS_REACH * TRISS_REACH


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
	# Keep clear paths around the bed and Triss.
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
	_cabin.draw_rect(FLOOR, Color("#161616"))
	_cabin.draw_rect(Rect2(0, 0, ROOM_SIZE.x, WALL_BASE), Color("#242424"))
	# 橫樑和踢腳板，讓窗光下仍能辨認牆角。
	for y: float in [0.0, WALL_BASE - 11]:
		_cabin.draw_rect(Rect2(0, y, ROOM_SIZE.x, 12), INK)
		_draw_pencil_line(Vector2(5, y + 2), Vector2(ROOM_SIZE.x - 5, y + 2), WOOD_EDGE, 1.0)
		_draw_pencil_line(Vector2(12, y + 9), Vector2(ROOM_SIZE.x - 9, y + 9), Color("#353535"), .85)
	for x: float in [3.0, 65.0, 224.0, 407.0, ROOM_SIZE.x - 18]:
		_cabin.draw_rect(Rect2(x - 3, 10, 19, WALL_BASE - 9), Color(Color.BLACK, .42))
		_cabin.draw_rect(Rect2(x, 10, 14, WALL_BASE - 9), Color("#151515"))
		var lit_side := x + (13 if x < WINDOW.position.x else 1)
		_draw_pencil_line(Vector2(lit_side, 11), Vector2(lit_side, WALL_BASE), Color("#494949"), 1.1)
		_draw_pencil_line(Vector2(x + 6, 20), Vector2(x + 5, 86), Color("#282828"), .8)
	for x: float in [0.0, ROOM_SIZE.x - 7]:
		_cabin.draw_rect(Rect2(x, WALL_BASE, 7, FLOOR.size.y), INK)
		_draw_pencil_line(Vector2(x + 3, WALL_BASE), Vector2(x + 3, ROOM_SIZE.y - 3), Color("#313131"), 1.2)
	_cabin.draw_rect(Rect2(0, ROOM_SIZE.y - 7, ROOM_SIZE.x, 7), INK)
	_draw_pencil_line(Vector2(5, ROOM_SIZE.y - 7), ROOM_SIZE - Vector2(5, 7), Color("#363636"), 1.1)
	_draw_window()
	_draw_door()
	_draw_bed()


func _draw_window() -> void:
	_cabin.draw_set_transform(WINDOW.position)
	var frame := Rect2(Vector2.ZERO, WINDOW.size)
	_draw_worn_frame(frame.grow(5), INK, WOOD_EDGE)
	_cabin.draw_texture_rect_region(Valley, frame, Rect2(1110, 104, 578, 475))
	_cabin.draw_rect(frame, Color(Color.WHITE, .12))
	var center := frame.get_center()
	_draw_pencil_line(Vector2(center.x, 0), Vector2(center.x + .4, frame.end.y), Color("#222222"), 3.6)
	_draw_pencil_line(Vector2(0, center.y - 3), Vector2(frame.end.x, center.y - 2.7), Color("#222222"), 2.9)
	_cabin.draw_rect(Rect2(-9, frame.end.y, frame.size.x + 18, 6), Color("#181818"))
	_draw_pencil_line(Vector2(-9, frame.end.y), frame.end + Vector2(9, .2), Color("#a3a3a3"), 1.6)
	_draw_pencil_line(Vector2(-13, -5), Vector2(frame.size.x + 13, -5), WOOD_EDGE, 2.1)
	# 布簾的亮邊靠窗，兩邊的束帶刻意略有落差。
	for side: float in [1.0, -1.0]:
		var x := 0.0 if side > 0 else frame.size.x
		_cabin.draw_set_transform(WINDOW.position + Vector2(x, -4), 0, Vector2(side, 1.0))
		var tie := 47.0 + side * 1.5
		var folds := PackedVector2Array([Vector2(-10, 0), Vector2(17, 0), Vector2(12, 17),
			Vector2(6, 33), Vector2(-1, tie), Vector2(4, 64), Vector2(4, 77), Vector2(-2, 75),
			Vector2(-7, 78), Vector2(-14, 75), Vector2(-10, 58), Vector2(-8, tie), Vector2(-12, 21)])
		_cabin.draw_colored_polygon(folds, Color("#414141"))
		_cabin.draw_polyline(folds.slice(1, 9), Color("#909090"), 1.0, true)
		_draw_pencil_line(Vector2(8, 2), Vector2(-5, tie), Color("#626262"), 1.65)
		_draw_pencil_line(Vector2(-4, 1), Vector2(-6, tie), Color("#303030"), 2.2)
		_draw_pencil_line(Vector2(-5, tie), Vector2(-1, 74), Color("#666666"), 1.35)
		_draw_pencil_line(Vector2(-10, tie), Vector2(0, tie - 1), Color("#999999"), 2.1)
	_cabin.draw_set_transform(Vector2.ZERO)


func _draw_door() -> void:
	_cabin.draw_set_transform(DOOR.position)
	var frame := Rect2(Vector2.ZERO, DOOR.size)
	_draw_worn_frame(frame.grow(5), INK, Color("#424242"))
	_draw_worn_frame(frame, Color("#292929"), WOOD_EDGE)
	for plank in range(1, 5):
		var x := frame.size.x * plank / 5.0
		_draw_pencil_line(Vector2(x, 2), Vector2(x + .3, frame.end.y - 2), INK, 1.2)
		_draw_pencil_line(Vector2(x + 1, 3), Vector2(x + 1.3, frame.end.y - 5), Color("#3d3d3d"), .9)
	for y: float in [15.0, frame.end.y - 21]:
		_cabin.draw_rect(Rect2(1, y, frame.size.x - 2, 7), Color("#181818"))
		_draw_pencil_line(Vector2(2, y), Vector2(frame.end.x - 2, y + .3), WOOD_EDGE, .9)
		for x: float in [6.0, frame.end.x - 6]:
			_cabin.draw_circle(Vector2(x, y + 3), 1.05, Color("#737373"), true, -1.0, true)
	var handle := Vector2(frame.end.x - 10, frame.size.y * .54)
	_cabin.draw_rect(Rect2(handle - Vector2(3, 7), Vector2(6, 12)), INK)
	_cabin.draw_circle(handle, 3.2, Color("#bfbfbf"), false, 1.1, true)
	_draw_pencil_line(Vector2(2, frame.end.y + 2), frame.end + Vector2(-2, 2), Color("#939393"), 1.3)
	_cabin.draw_set_transform(Vector2.ZERO)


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


func _draw_bed() -> void:
	_cabin.draw_set_transform(BED.position)
	var frame := Rect2(Vector2.ZERO, BED.size)
	_cabin.draw_rect(Rect2(Vector2(-3, 6), BED.size), Color(Color.BLACK, .68))
	_draw_worn_frame(frame, Color("#212121"), WOOD_EDGE)
	_draw_worn_frame(frame.grow(-5), Color("#737373"), Color("#363636"))
	_cabin.draw_rect(Rect2(1, -5, frame.size.x - 2, 15), Color("#262626"))
	_draw_pencil_line(Vector2(2, -5), Vector2(frame.end.x - 2, -5), Color("#777777"), 1.7)
	_draw_pencil_line(Vector2(4, 6), Vector2(frame.end.x - 4, 6), WOOD_EDGE, 1.0)
	var pillow := PackedVector2Array([Vector2(12, 13), Vector2(30, 14), Vector2(55, 13),
		Vector2(57, 20), Vector2(55, 30), Vector2(33, 29), Vector2(12, 30), Vector2(11, 19)])
	_cabin.draw_colored_polygon(pillow, Color("#ababab"))
	_cabin.draw_polyline(pillow.slice(3, 8), Color("#494949"), 1.8, true)
	_cabin.draw_polyline(pillow.slice(0, 4), Color("#cccccc"), 1.2, true)
	_draw_pencil_line(Vector2(13, 28), Vector2(18, 24), Color("#858585"), 1.2)
	_draw_pencil_line(Vector2(54, 15), Vector2(50, 19), Color("#939393"), .9)
	for y: float in [-7.0, frame.end.y - 10]:
		for x: float in [0.0, frame.end.x - 6]:
			_cabin.draw_rect(Rect2(x, y, 6, 13), Color("#383838"))
			_draw_pencil_line(Vector2(x, y), Vector2(x + 6, y), Color("#9c9c9c"), 1.65)
	_draw_pencil_line(Vector2(6, frame.end.y - 6), frame.end - Vector2(6, 6), WOOD_EDGE, 1.3)
	_cabin.draw_set_transform(Vector2.ZERO)
	_draw_quilt(_cabin)


func _draw_quilt(canvas: CanvasItem) -> void:
	# 同一條被面也覆在剛驚醒的主角腰間。
	canvas.draw_set_transform(BED.position)
	var cover := PackedVector2Array([Vector2(4, 40), Vector2(63, 39), Vector2(65, 92), Vector2(4, 93)])
	canvas.draw_polygon(cover, PackedColorArray([Color("#494949"), Color("#626262"), Color("#434343"), Color("#303030")]))
	canvas.draw_polyline(cover, Color("#797979"), .95, true)
	canvas.draw_line(Vector2(9, 48), Vector2(8, 91), Color("#212121"), 1.7, true)
	canvas.draw_line(Vector2(58, 49), Vector2(60, 91), Color("#797979"), 1.1, true)
	canvas.draw_line(Vector2(13, 50), Vector2(18, 68), Color("#393939"), 1.2, true)
	canvas.draw_line(Vector2(54, 49), Vector2(48, 60), Color("#686868"), 1.3, true)
	for y: float in [84.0, 87.0]:
		canvas.draw_line(Vector2(9, y), Vector2(59, y - .4), Color("#686868"), .95, true)
	var cuff := PackedVector2Array([Vector2(4, 39), Vector2(31, 38), Vector2(50, 39), Vector2(63, 38),
		Vector2(64, 46), Vector2(43, 48), Vector2(4, 47)])
	canvas.draw_colored_polygon(cuff, Color("#929292"))
	canvas.draw_polyline(cuff.slice(0, 4), Color("#bebebe"), 1.0, true)
	canvas.draw_polyline(cuff.slice(4, 7), Color("#222222"), 1.25, true)
	canvas.draw_set_transform(Vector2.ZERO)


func _draw_traveler() -> void:
	if _active and _dismount >= 1.0:
		_draw_interaction_hints()
	LineArt.triss(_actor, TRISS, -1.0 if _player.x <= TRISS.x else 1.0)
	var at := _player
	if _dismount < 1.0:
		at = BED_SEAT.bezier_interpolate(BED_SEAT + Vector2(45, -10), BEDSIDE - Vector2(0, 44), BEDSIDE, _dismount)
		at.y += _wake_offset
	_actor.draw_set_transform(at + Vector2(0, 16), 0.0, Vector2(1, .29))
	_actor.draw_circle(Vector2.ZERO, 12.0, Color(Color.BLACK, .69 * _dismount), true, -1.0, true)
	LineArt.traveler(_actor, at, LineArt.UNARMED, Color("#e5e5e5"), _facing)
	if _dismount < 1.0 and at.x < BED.end.x + 12:
		_draw_quilt(_actor)


func _draw_interaction_hints() -> void:
	var font := get_theme_default_font()
	if not _waypoints.is_empty() and _arrival == Arrival.FLOOR:
		_actor.draw_circle(_waypoints[-1], 7.0, Color(LIGHT, .62), false, 1.15, true)
	if _near_triss():
		_actor.draw_string(font, TRISS - Vector2(72, 27), TRISS_PROMPT,
			HORIZONTAL_ALIGNMENT_CENTER, 144, 15, Color("#b8b8b8"))
	var nearby := _near_door()
	var hint := "[E] 離開" if nearby else "離開"
	_actor.draw_string(font, DOOR.position - Vector2(16, 9), hint,
		HORIZONTAL_ALIGNMENT_CENTER, DOOR.size.x + 32, 15, LIGHT if nearby else Color("#aaaaaa"))
	if nearby:
		_actor.draw_line(Vector2(DOOR.position.x + 7, DOOR.end.y + 3), DOOR.end + Vector2(-7, 3), LIGHT, 1.5, true)
	_actor.draw_string(font, Vector2(0, ROOM_SIZE.y + 31), "WASD／方向鍵／點地移動",
		HORIZONTAL_ALIGNMENT_CENTER, ROOM_SIZE.x, 16, Color("#a9a9a9"))
