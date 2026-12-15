extends Control

const Copy = preload("res://文字/選單與序章文字.gd")
const Words = preload("res://文字/共用文字.gd")
const Ui = preload("res://共用/介面主題.gd")
const Controls = preload("res://共用/操作輸入.gd")

signal exit_requested

enum Arrival { FLOOR, TALK, EXIT, MIRROR }

const Wing = preload("res://孤兒院房間.gd")
const House = preload("res://孤兒院.gd")
# 房間識別碼保留在地圖，顯示名稱可獨立調整。
const ROOM_LABELS := {
	House.BEDROOM: Copy.Room.BEDROOM, House.HALL: Copy.Room.HALL,
	House.DINING: Copy.Room.DINING, House.CLASSROOM: Copy.Room.CLASSROOM, House.OFFICE: Copy.Room.OFFICE,
}
const Door = preload("res://孤兒院木門.gd")
const LineArt = preload("res://角色白描.gd")
const Gait = preload("res://主角步態.gd")
const DialogueBox = preload("res://對話訊息欄.gd")
const SleepPrompt = preload("res://床邊選項.gd")
const Triss = preload("res://NPC/001_崔絲/角色資料.tres")
const TrissMotion = preload("res://NPC/001_崔絲/場景動作.gd")
const Flow = preload("res://NPC/對話流程.gd")
const Birds = preload("res://素材/序章/窗外鳥鳴.ogg")
const Footfalls = [preload("res://素材/序章/木地板腳步一.ogg"), preload("res://素材/序章/木地板腳步二.ogg")]
const HOME_ORIGIN := House.HOME.position
const ROOM_SIZE := House.HOME.size
const HOME_CENTER := HOME_ORIGIN + ROOM_SIZE * .5
const VIEW_SIZE := Vector2(1120, 632)
const TALK_ZOOM := 1.82
const WALK_ZOOM := 1.45
const BED := Rect2(HOME_ORIGIN + House.BED.position, House.BED.size)
const BED_SEAT := BED.position + Vector2(34, 34)
const BEDSIDE := BED.position + Vector2(98, 92)
const DOOR: Rect2 = House.OPENINGS[House.BEDROOM]
const MIRROR := Rect2(HOME_ORIGIN + House.MIRROR.position, House.MIRROR.size)
const MIRROR_STEP := HOME_ORIGIN + Vector2(House.MIRROR.position.x + House.MIRROR.size.x * .5, House.WALL_BASE + 24)
# 起點、床邊停靠點和對話稱呼均取自角色檔，碰撞與點擊區共用停靠點。
static var VISIT: Dictionary = Triss.routine["序章清晨"]
static var TRISS: Vector2 = HOME_ORIGIN + VISIT["停留"]
static var TRISS_STEP: Vector2 = TRISS + Vector2(0, 47)
static var TRISS_HIT := Rect2(TRISS - Vector2(16, 23), Vector2(32, 48))
const TRISS_REACH := 77.0
static var TRISS_NAME: String = Triss.display_name
const MOVE_SPEED := 176.0
const BIRDS_DB := -27.0
const STEP_TRIM_DB := -6.0

var people := preload("res://NPC/人物紀錄.gd").new()
var _hero := Words.HERO
var _triss_pos: Vector2 = HOME_ORIGIN + VISIT["起點"]
var _triss_motion := TrissMotion.new()
var _stride := 0.0
var _alarm := 0.0
var _next_step := 0
var _gait := Gait.new()
var _camera_lead := Vector2.ZERO
var _birds := AudioStreamPlayer.new()
var _footfall := AudioStreamPlayer.new()
var _birds_fade: Tween
var _walk_released := true
var _cabin := Node2D.new()
var _house := House.new(TRISS)
var _rooms: Dictionary[String, Wing] = {}
var _trim := Node2D.new()
var _doors: Dictionary[String, Door] = {}
var _closed_doors: Array[Door] = []
var _resident := Node2D.new()
var _focus := HOME_CENTER
var _reveal := -1.0
var _where := House.BEDROOM
var _heading := Label.new()
var _heading_fade: Tween
var _actor := Node2D.new()
var _dialogue := DialogueBox.new()
var _sleep := SleepPrompt.new()
var _grooming := preload("res://整理儀容.gd").new()
var _camera_tween: Tween
# xy 是相對房間中心的構圖偏移，z 是交談鏡頭的進度。
var _shot := Vector3.ZERO
var _player := BED_SEAT
var _seated := true
var _wake_offset := 0.0
var _dismount := 0.0
var _waypoints := PackedVector2Array()
var _arrival := Arrival.FLOOR
var _active := false


func _ready() -> void:
	_cabin.name = "Cabin"
	add_child(_cabin)
	for section: String in House.PLANS:
		var wing := Wing.new(section)
		_rooms[section] = wing
		_cabin.add_child(wing)
	_trim.name = "Thresholds"
	_trim.draw.connect(_draw_thresholds)
	_cabin.add_child(_trim)
	# 封閉臥室只在走廊牆面顯示。它們不在開門或尋路目的地清單裡。
	for room: Rect2 in House.CLOSED_ROOMS:
		var facade := Door.new(House.closed_door(room), false, false, true)
		facade.name = "臥室門" + str(_closed_doors.size() + 1)
		_trim.add_child(facade)
		_closed_doors.append(facade)
	for section: String in House.OPENINGS:
		var door := Door.new(House.OPENINGS[section], section != House.CLASSROOM)
		door.name = section + "門"
		_doors[section] = door
		_cabin.add_child(door)
	var gate := Door.new(House.GATE, false, true)
	gate.name = "大門"
	_doors[gate.name] = gate
	_cabin.add_child(gate)
	# 場景人物按世界座標繪製，並沿用臥室的光影。
	_resident.position = -HOME_ORIGIN
	_resident.draw.connect(_draw_triss)
	_rooms[House.BEDROOM].add_child(_resident)
	_birds.stream = Birds
	_birds.volume_db = -55.0
	add_child(_birds)
	add_child(_footfall)
	_actor.name = "Traveler"
	_actor.draw.connect(_draw_traveler)
	_cabin.add_child(_actor)
	_heading.theme_type_variation = &"JourneyHeading"
	_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heading.add_theme_font_size_override("font_size", 21)
	_heading.add_theme_color_override("font_color", Ui.ROOM_LIGHT)
	_heading.add_theme_constant_override("outline_size", 6)
	_heading.add_theme_color_override("font_outline_color", Color("#0a0a0a"))
	_heading.position = Vector2(29, 22)
	_heading.hide()
	add_child(_heading)
	_dialogue.name = "Dialogue"
	_dialogue.closed.connect(_resume_exploration)
	_dialogue.expression_changed.connect(_triss_motion.change.bind(_resident))
	add_child(_dialogue)
	_dialogue.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sleep.name = "SleepPrompt"
	_sleep.closed.connect(_resume_exploration)
	add_child(_sleep)
	_sleep.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grooming.name = "MirrorEditor"
	add_child(_grooming)
	_grooming.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grooming.closed.connect(_on_mirror_closed)
	resized.connect(_fit_room)
	_fit_room()
	set_active(false)


func _leave_house() -> void:
	_waypoints.clear()
	_arrival = Arrival.FLOOR
	set_active(false)
	exit_requested.emit()


func set_active(enabled: bool) -> void:
	_active = enabled
	mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
	set_process(enabled)
	set_process_unhandled_key_input(enabled)
	_actor.queue_redraw()


func sit_up(seconds: float) -> void:
	if _next_step == 3 and _triss_pos == TRISS:
		return
	if not _birds_fade:
		_birds.play()
		_birds_fade = create_tween()
		_birds_fade.tween_property(_birds, "volume_db", BIRDS_DB, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_wake_offset = 8.0 - 10.0 * smoothstep(.16, .45, seconds) + 2.0 * smoothstep(.45, .82, seconds)
	_alarm = smoothstep(.33, .47, seconds) * (1.0 - smoothstep(.84, .99, seconds))
	var progress := clampf((seconds - .83) / .78, 0.0, 1.0)
	var start: Vector2 = HOME_ORIGIN + VISIT["起點"]
	_triss_pos = start.lerp(TRISS, progress)
	_stride = sin(progress * TAU * 1.5) if progress < 1.0 else 0.0
	if _next_step < 3 and progress >= .16 + _next_step / 3.0:
		_next_step = mini(3, floori((progress - .16) * 3) + 1)
		if progress < 1.0:
			_play_step(-13.5)
	if progress >= 1.0:
		_triss_pos = TRISS
	_resident.queue_redraw()
	_actor.queue_redraw()


func fade_room_sound() -> void:
	if _birds_fade:
		_birds_fade.kill()
		create_tween().tween_property(_birds, "volume_db", -60.0, .4)


func _play_step(level: float) -> void:
	_footfall.stream = Footfalls[1] if _footfall.stream == Footfalls[0] else Footfalls[0]
	_footfall.pitch_scale = 1.03 if _footfall.stream == Footfalls[0] else .97
	_footfall.volume_db = level + STEP_TRIM_DB
	_footfall.play()


func greet_after_waking(player_name: String) -> void:
	_hero = player_name
	_speak("驚醒")


func _resume_exploration() -> void:
	if _shot != Vector3.ZERO or (_camera_tween and _camera_tween.is_valid()):
		_frame_conversation(false)
	# 關掉對話只恢復控制。選項用的方向鍵必須先放開，才算新的移動意圖。
	_walk_released = _direction() == Vector2.ZERO
	set_active(true)


func _leave_bed() -> void:
	_seated = false
	_player = BEDSIDE
	# 下床鏡頭會在半秒內插值到這個位置，落地就能接續一般跟隨。
	_focus = BEDSIDE - Vector2(0, 39)
	_gait.rest(Vector2.RIGHT)
	_resident.queue_redraw()
	var step := create_tween().tween_method(_step_off_bed, 0.0, 1.0, .5)
	step.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _step_off_bed(progress: float) -> void:
	if progress >= .90 and _dismount < .90:
		_play_step(-16)
	_dismount = progress
	# 雙腳越過床沿，落地後再交由實際走位驅動。
	_gait.facing = Vector2.RIGHT.rotated(.68 + .55 * sin(PI * progress))
	_gait.weight = sin(PI * progress)
	_gait.phase = PI * (progress + .1)
	if progress >= 1.0:
		_gait.rest(_gait.facing)
	_place_camera(_shot)
	_actor.queue_redraw()


func _chat_again() -> void:
	_speak("再聊")


func _speak(event: String) -> void:
	_waypoints.clear()
	_arrival = Arrival.FLOOR
	_camera_lead = Vector2.ZERO
	_heading.hide()
	_gait.rest(TRISS - _player)
	set_active(false)
	_frame_conversation(true)
	_dialogue.show_dialogue(Flow.new(Triss, people, _hero, event))


func _frame_conversation(entering: bool) -> void:
	# 快速關閉、再聊都從當下鏡位接續，鏡頭只移動房間，不縮放訊息欄。
	if _camera_tween and _camera_tween.is_valid():
		_camera_tween.kill()
	var midpoint := (_player + _triss_pos) * .5 - Vector2(0, 5)
	var shift := HOME_CENTER - midpoint
	var target := Vector3(shift.x, shift.y, 1) if entering else Vector3.ZERO
	var seconds := (1.5 if entering else .95) * maxf(.25, absf(target.z - _shot.z))
	_camera_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_camera_tween.tween_method(_place_camera, _shot, target, seconds)
	_camera_tween.tween_callback(_actor.queue_redraw)


func _place_camera(shot: Vector3) -> void:
	_shot = shot
	var unit := minf(size.x / VIEW_SIZE.x, size.y / VIEW_SIZE.y)
	if unit <= 0.0:
		return
	# 起身前保留床邊全景，落地後改為跟隨。交談的構圖和視窗內文字互相獨立。
	var follow := smoothstep(0.0, 1.0, _dismount)
	var zoom := unit * lerpf(lerpf(1.0, WALK_ZOOM, follow), TALK_ZOOM, shot.z)
	var base := HOME_CENTER.lerp(_focus, follow * (1.0 - shot.z))
	var offset := Vector2(shot.x, shot.y) * unit * TALK_ZOOM
	var dialogue_height := DialogueBox.FRAME_HEIGHT + DialogueBox.FRAME_BOTTOM
	offset -= Vector2(30.0, dialogue_height * .5) * shot.z
	_cabin.scale = Vector2.ONE * zoom
	_cabin.position = size * .5 - base * zoom + offset
	_rooms[House.BEDROOM].finish.set_shader_parameter("conversation", shot.z)
	# 隔壁房間仍留得見輪廓，靠近門口時自然變亮。劇情推近時只留臥室。
	var reveal := follow * (1.0 - shot.z)
	if is_equal_approx(reveal, _reveal) and is_equal_approx(_doors[House.BEDROOM].modulate.a, 1.0 - shot.z):
		return
	_reveal = reveal
	for section in _rooms:
		var wing := _rooms[section]
		wing.finish.set_shader_parameter("exploring", reveal)
		wing.finish.set_shader_parameter("traveler_position", _player)
		if section != House.BEDROOM:
			wing.modulate = Color(reveal, reveal, reveal)
			wing.visible = reveal > .001
	_trim.modulate = Color(reveal, reveal, reveal)
	_trim.visible = reveal > .001
	for section in _doors:
		var door := _doors[section]
		var opacity := 1.0 - shot.z if section == House.BEDROOM else reveal
		door.visible = opacity > .001
		door.modulate.a = opacity


func _track_player(delta: float, displacement: Vector2) -> void:
	# 只依實際位移稍微看向前方，轉彎、撞牆和停步時平順收回。
	var velocity := (displacement / maxf(.001, delta)).limit_length(MOVE_SPEED)
	_camera_lead = _camera_lead.lerp(velocity * .085, 1.0 - exp(-12.0 * delta))
	var target := _player - Vector2(0, 39) + _camera_lead
	# 外牆邊留一點黑，避免鏡頭跟到整片空白。
	var left := House.REFECTORY.position.x + 200
	target = target.clamp(Vector2(left, HOME_CENTER.y), Vector2(House.STUDY.end.x - 202, House.STUDY.get_center().y + 24))
	if _player.x < House.HOME.end.x:
		target.x = maxf(target.x, lerpf(HOME_CENTER.x - 24, left + 20, smoothstep(House.HOME.end.y - 60, House.REFECTORY.position.y + House.WALL_BASE, _player.y)))
	if not _focus.is_equal_approx(target):
		_focus = _focus.lerp(target, 1.0 - exp(-10.5 * delta))
		if _focus.distance_squared_to(target) < .01:
			_focus = target
		_place_camera(_shot)


func _update_location() -> void:
	var next := House.location(_player)
	if _where == next:
		return
	var same_hall := House.is_corridor(_where) and House.is_corridor(next)
	_where = next
	if same_hall:
		return
	_heading.text = Copy.Room.HOUSE + str(ROOM_LABELS.get(House.HALL if House.is_corridor(next) else next, next))
	_heading.show()
	if _heading_fade and _heading_fade.is_valid():
		_heading_fade.kill()
	_heading.modulate.a = 0
	_heading_fade = create_tween()
	_heading_fade.tween_property(_heading, "modulate:a", 1.0, .23)
	_heading_fade.tween_interval(1.6)
	_heading_fade.tween_property(_heading, "modulate:a", 0.0, .65)
	_heading_fade.tween_callback(_heading.hide)


func _fit_room() -> void:
	_place_camera(_shot)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)


func _gui_input(event: InputEvent) -> void:
	if not _active or not (Controls.primary(event)):
		return
	if _cabin.scale.x <= 0.0 or (not _seated and _dismount < 1.0):
		return
	var point: Vector2 = _cabin.transform.affine_inverse() * event.position
	if _seated and not House.HOME.has_point(point) and not _door_hit(House.BEDROOM, point):
		return
	for door in _closed_doors:
		if door.gap.grow(4.0).has_point(point) or _plaque(door.gap, true).has_point(point):
			door.rattle()
			accept_event()
			return
	var arrival := Arrival.FLOOR
	if TRISS_HIT.has_point(point):
		if _near_triss():
			accept_event()
			_chat_again()
			return
		arrival = Arrival.TALK
		point = TRISS_STEP
	elif MIRROR.has_point(point):
		if _near_mirror():
			accept_event()
			_open_mirror()
			return
		arrival = Arrival.MIRROR
		point = MIRROR_STEP
	elif House.GATE.grow_individual(10,0,10,0).has_point(point):
		arrival = Arrival.EXIT
		point = House.GATE_STEP
	elif BED.has_point(point):
		point.y = maxf(point.y, HOME_ORIGIN.y + House.WALL_BASE - House.HEEL)
	else:
		for section: String in House.OPENINGS:
			if _door_hit(section, point):
				point = House.crossing(section, _player)
				break
	var route := _path_to(point)
	if route.is_empty():
		return
	if _seated:
		_leave_bed()
	_waypoints = route
	_arrival = arrival
	_actor.queue_redraw()
	accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _active or not Controls.key_press(event):
		return
	if not Controls.matches(event, &"interact") or (not _seated and _dismount < 1.0):
		return
	if _near_mirror():
		get_viewport().set_input_as_handled()
		_open_mirror()
	elif _near_triss():
		get_viewport().set_input_as_handled()
		_chat_again()
	elif _near_gate():
		get_viewport().set_input_as_handled()
		_leave_house()
	else:
		for door in _closed_doors:
			if door.gap.grow_individual(16, 0, 16, 46).has_point(_player):
				door.rattle()
				get_viewport().set_input_as_handled()
				return
		for section: String in House.OPENINGS:
			var opening: Rect2 = House.OPENINGS[section]
			if opening.grow(46.0).has_point(_player):
				get_viewport().set_input_as_handled()
				_waypoints = _path_to(House.crossing(section, _player))
				_arrival = Arrival.FLOOR
				_actor.queue_redraw()
				break


func _near_gate() -> bool:
	return House.GATE.grow_individual(10, 53, 10, 0).has_point(_player)


func _direction() -> Vector2:
	return Controls.direction()


func _process(delta: float) -> void:
	var direction := _direction()
	if not _walk_released:
		_walk_released = direction == Vector2.ZERO
		direction = Vector2.ZERO
	if _seated and direction != Vector2.ZERO:
		_leave_bed()
	if _dismount < 1.0:
		return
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
						_leave_house()
						return
	for section in _doors:
		_doors[section].update_distance(_player, delta)
	var displacement := _player - previous
	var was_moving := _gait.weight > 0.0
	if _gait.advance(displacement, delta):
		_play_step(-15)
	var at_mirror := _arrival == Arrival.MIRROR and _waypoints.is_empty()
	if at_mirror:
		_gait.rest(Vector2.UP)
		_arrival = Arrival.FLOOR
		_actor.queue_redraw()
	_rooms[House.BEDROOM].mirror.reflect_player(_player - HOME_ORIGIN, _gait)
	if previous != _player:
		for section in _rooms:
			_rooms[section].finish.set_shader_parameter("traveler_position", _player)
		# 只在跨入邊界時詢問。保留滑鼠路徑，答完後可繼續穿過床。
		_update_location()
		if BED.has_point(_player) and not BED.has_point(previous):
			_gait.rest(_gait.facing)
			_camera_lead = Vector2.ZERO
			set_active(false)
			_sleep.ask()
		_actor.queue_redraw()
	elif was_moving:
		_actor.queue_redraw()
	if (previous.x <= _triss_pos.x) != (_player.x <= _triss_pos.x):
		_resident.queue_redraw()
	_track_player(delta, displacement)
	if at_mirror and _active:
		_open_mirror()


func _near_mirror() -> bool:
	return not _seated and absf(_player.x - MIRROR_STEP.x) < 30 and absf(_player.y - MIRROR_STEP.y) < 39


func _open_mirror() -> void:
	_waypoints.clear()
	_arrival = Arrival.FLOOR
	_gait.rest(Vector2.UP)
	_rooms[House.BEDROOM].mirror.reflect_player(_player - HOME_ORIGIN, _gait)
	set_active(false)
	_grooming.open()


func _on_mirror_closed() -> void:
	_rooms[House.BEDROOM].mirror.reflection.queue_redraw()
	_resume_exploration()


func _near_triss() -> bool:
	if _near_mirror():
		return false
	return _player.distance_squared_to(TRISS) <= TRISS_REACH * TRISS_REACH


func _walk(step: Vector2) -> void:
	var target := (_player + step).clamp(_house.walkable.position, _house.walkable.end - Vector2(.01, .01))
	if _clear_walk(_player, target):
		_player = target
		return
	var aligned := House.align_at_jamb(_player, step)
	if aligned != _player and _clear_walk(_player, aligned):
		_player = aligned
		return
	# 前進到實際接觸點後沿另一軸滑行，幀率低時也不會提前一整步停住。
	_slide_axis(Vector2(target.x, _player.y))
	_slide_axis(Vector2(_player.x, target.y))


func _slide_axis(to: Vector2) -> void:
	if _player.is_equal_approx(to):
		return
	if _clear_walk(_player, to):
		_player = to
		return
	var low := _player
	var high := to
	for i in 6:
		var middle := low.lerp(high, .5)
		if _clear_walk(_player, middle):
			low = middle
		else:
			high = middle
	_player = low


func _clear_walk(from: Vector2, to: Vector2) -> bool:
	return _house.clear_path(from, to)


func _path_to(point: Vector2) -> PackedVector2Array:
	return _house.route(BEDSIDE if _seated else _player, point)


func _window_light(at: Vector2) -> float:
	var plan: Dictionary = House.PLANS[House.location(at)]
	var local: Vector2 = at - plan.area.position
	var depth := local.y + 16 - House.WALL_BASE
	var across := absf(local.x - plan.window.get_center().x + depth * .68)
	var width := 38.0 + depth * .14
	var spread := 4.0 + depth * .05
	var beam := 1.0 - smoothstep(width - spread, width + spread, across)
	var panes := smoothstep(1, spread, across) * smoothstep(1.5, spread, absf(depth - 110))
	return beam * smoothstep(40, 54, depth) * (1.0 - smoothstep(165, 192, depth)) * lerpf(.19, 1.0, panes)


func _draw_alarm() -> void:
	var mark := _triss_pos + Vector2(0, -36 + 6 * (1 - _alarm))
	_resident.draw_set_transform(mark, .11, Vector2.ONE * (.72 + .28 * _alarm))
	var stroke := PackedVector2Array([Vector2(-2, -10), Vector2(2.4, -10), Vector2(1, 1), Vector2(-.9, 1)])
	_resident.draw_line(Vector2(0, -10), Vector2(0, 1), Color(Color.BLACK, _alarm), 6.5, true)
	_resident.draw_colored_polygon(stroke, Color(Color.WHITE, _alarm))
	_resident.draw_circle(Vector2(0, 5.5), 3.2, Color(Color.BLACK, _alarm), true, -1, true)
	_resident.draw_circle(Vector2(0, 5.5), 1.8, Color(Color.WHITE, _alarm), true, -1, true)
	_resident.draw_set_transform(Vector2.ZERO)


func _draw_triss() -> void:
	var feet := _triss_pos - Vector2(0, absf(_stride) * 1.75)
	LineArt.triss(_resident, feet, -1.0 if _player.x <= feet.x else 1.0, _stride, _window_light(feet), _triss_motion)
	if _alarm > .01:
		_draw_alarm()


func _draw_traveler() -> void:
	if _active and _shot.z <= 0.001 and (_seated or _dismount >= 1.0):
		_draw_interaction_hints()
	var at := _player
	if _dismount < 1.0:
		at = BED_SEAT.bezier_interpolate(BED_SEAT + Vector2(47, -7), BEDSIDE + Vector2(-32, 3), BEDSIDE, _dismount)
		at.y += _wake_offset
	_actor.draw_set_transform(at + Vector2(0, 16), 0.0, Vector2(1, .29))
	_actor.draw_circle(Vector2.ZERO, 12.0, Color(Color.BLACK, .69 * _dismount), true, -1.0, true)
	var ink := Color("#dedede").lerp(Color.WHITE, _window_light(at))
	if _dismount == 0.0:
		LineArt.traveler(_actor, at, LineArt.UNARMED, ink)
	else:
		_gait.draw(_actor, at, ink)
	if _dismount < 1.0 and at.x < BED.end.x + 12:
		Wing.draw_quilt(_actor, HOME_ORIGIN)


func _draw_interaction_hints() -> void:
	var font := get_theme_default_font()
	if _seated:
		_actor.draw_string(font, HOME_ORIGIN + Vector2(0, ROOM_SIZE.y + 31), Controls.hint(Copy.Room.BEDSIDE) % TRISS_NAME,
			HORIZONTAL_ALIGNMENT_CENTER, ROOM_SIZE.x, 16, Color("#bcbcbc"))
		return
	if not _waypoints.is_empty() and _arrival == Arrival.FLOOR:
		_actor.draw_circle(_waypoints[-1], 7.0, Color(Ui.ROOM_LIGHT, .62), false, 1.15, true)
	if _near_mirror():
		var pos := MIRROR.position + Vector2(MIRROR.size.x * .5 - 57, 18)
		_actor.draw_rect(Rect2(pos - Vector2(0,16), Vector2(114,22)), Color(0,0,0,.8))
		_actor.draw_string(font, pos, Controls.hint(Copy.Room.MIRROR), HORIZONTAL_ALIGNMENT_CENTER, 114, 15, Color.WHITE)
	if _near_triss():
		var caption := TRISS - Vector2(53, 31)
		_actor.draw_rect(Rect2(caption - Vector2(0, 16), Vector2(110, 21)), Color(0, 0, 0, .66))
		_actor.draw_string(font, caption, Controls.hint(Copy.Room.TALK) % TRISS_NAME,
			HORIZONTAL_ALIGNMENT_CENTER, 110, 15, Color("#dedede"))
	var face := get_theme_font("font", "JourneyHeading")
	for section: String in House.OPENINGS:
		var opening: Rect2 = House.OPENINGS[section]
		var distance := opening.get_center().distance_to(_player)
		var nearby := 1.0 - smoothstep(247, 345, distance)
		if _where == section:
			nearby = 1.0
		if nearby > .01:
			var sign := _sign_rect(section)
			var label: String = House.HALL if _where == section else section
			_draw_plaque(_actor, sign, label, nearby)
	var exit_text := Controls.hint(Copy.Room.LEAVE) if _near_gate() else Copy.Room.GATE
	_actor.draw_string(face, House.GATE.position + Vector2(House.GATE.size.x * .5 - 70, 61), exit_text,
		HORIZONTAL_ALIGNMENT_CENTER, 140, 14, Ui.ROOM_LIGHT)


func _door_hit(section: String, point: Vector2) -> bool:
	# 縮小可見門板後，保留原來的滑鼠點擊範圍。
	var gap: Rect2 = House.OPENINGS[section]
	var target := gap.grow_individual(14,4,14,4) if section == House.CLASSROOM else gap.grow_individual(4,14,4,14)
	return target.has_point(point) or _sign_rect(section).grow(4).has_point(point)


func _sign_rect(section: String) -> Rect2:
	return _plaque(House.OPENINGS[section], section == House.CLASSROOM)


func _plaque(gap: Rect2, horizontal: bool) -> Rect2:
	var y := gap.position.y + 28 if horizontal else gap.position.y - 28
	return Rect2(gap.get_center().x - 24, y, 48, 19)


func _draw_plaque(layer: CanvasItem, sign: Rect2, title: String, opacity: float, locked := false) -> void:
	var face := get_theme_font("font", "JourneyHeading")
	var p := sign.position
	layer.draw_rect(sign, Color(Color("#131313"), opacity * .95))
	layer.draw_rect(sign, Color(Color("#555555"), opacity), false, .8)
	layer.draw_line(p + Vector2(1,1), p + Vector2(47,1), Color(Ui.ROOM_LIGHT, opacity * .28), .72)
	var fg := Color(Ui.ROOM_LIGHT, opacity)
	if locked:
		var lock := p + Vector2(38.5, 9)
		layer.draw_arc(lock, 2.3, PI, TAU, 10, fg, 1.1, true)
		layer.draw_rect(Rect2(lock - Vector2(3.3,0), Vector2(6.6,5)), fg)
		layer.draw_circle(lock + Vector2(0,2.1), .92, Color(0,0,0,opacity))
	layer.draw_string(face, p + Vector2(0, 14.4), title, HORIZONTAL_ALIGNMENT_CENTER,
		34 if locked else 48, 13, fg)


func _draw_thresholds() -> void:
	# 靜態隔牆與門框只畫一次，活動門板獨立重繪。
	for wall: Rect2 in House.DIVIDERS:
		var x := wall.position.x
		var low := wall.position.y
		var high := wall.end.y
		_trim.draw_rect(Rect2(x - 8, low, 16, high - low), Color("#0a0a0a"))
		for edge: float in [x - 5, x + 5]:
			_trim.draw_line(Vector2(edge, low), Vector2(edge, high), Color("#494949"), 1.25, true)
		_trim.draw_line(Vector2(x, low), Vector2(x, high), Color("#1a1a1a"), 4)
	for section: String in House.OPENINGS:
		var rect: Rect2 = House.OPENINGS[section]
		if section == House.CLASSROOM:
			for edge: float in [rect.position.x, rect.end.x]:
				_trim.draw_rect(Rect2(edge - 6, rect.position.y, 12, rect.size.y), Color("#101010"))
				_trim.draw_line(Vector2(edge, rect.position.y), Vector2(edge, rect.end.y), Color("#494949"), 1.3)
	for door in _closed_doors:
		_draw_plaque(_trim, _plaque(door.gap, true), House.BEDROOM, .86, true)
	var gate := House.GATE
	for i in 3:
		var tread := Rect2(gate.position + Vector2(2 - i * 2, 14 + i * 12), Vector2(gate.size.x - 4 + 4 * i, 12))
		_trim.draw_rect(tread, Color("#343434").darkened(i * .22))
		_trim.draw_line(tread.position, Vector2(tread.end.x, tread.position.y), Color(Ui.ROOM_LIGHT, .63 - i * .16), 1.3)
	for x: float in [gate.position.x, gate.end.x]:
		_trim.draw_rect(Rect2(x - 5, gate.position.y - 6, 10, 36), Color("#141414"))
		_trim.draw_rect(Rect2(x - 5, gate.position.y - 6, 10, 36), Color("#545454"), false, 1.25)
		_trim.draw_rect(Rect2(x - 6, gate.position.y - 8, 12, 5), Color("#5f5f5f"))
