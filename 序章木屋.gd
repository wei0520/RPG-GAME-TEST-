extends Control

const Copy = preload("res://文字/選單與序章文字.gd")
const Words = preload("res://文字/共用文字.gd")
const Ui = preload("res://共用/介面主題.gd")
const Controls = preload("res://共用/操作輸入.gd")

const Yard = preload("res://孤兒院外庭.gd")
var _yard: Yard
var _outside := false
var _crossing := false
var _loading_yard := false
var _curtain := ColorRect.new()
var _latch := AudioStreamPlayer.new()

enum Arrival { FLOOR, MIRROR }

const Wing = preload("res://孤兒院房間.gd")
const House = preload("res://孤兒院.gd")
const Door = preload("res://孤兒院木門.gd")
const SideDoor = preload("res://孤兒院側門.gd")
const LineArt = preload("res://角色白描.gd")
const Gait = preload("res://主角步態.gd")
const DialogueBox = preload("res://對話訊息欄.gd")
const SleepPrompt = preload("res://床邊選項.gd")
const Roster = preload("res://NPC/場景名冊.gd")
const Actor = preload("res://NPC/場景人物.gd")
const Flow = preload("res://NPC/對話流程.gd")
const Birds = preload("res://素材/序章/窗外鳥鳴.ogg")
const Footfalls = [preload("res://素材/序章/木地板腳步一.ogg"), preload("res://素材/序章/木地板腳步二.ogg")]
const RugSteps = [preload("res://素材/序章/地毯腳步一.ogg"), preload("res://素材/序章/地毯腳步二.ogg")]
var _step_side := 0
const HOME_ORIGIN := House.HOME.position
const ROOM_SIZE := House.HOME.size
const HOME_CENTER := HOME_ORIGIN + ROOM_SIZE * .5
const VIEW_SIZE := Vector2(1120, 632)
const TALK_ZOOM := 1.82
const WALK_ZOOM := 1.45
const BED := Rect2(HOME_ORIGIN + House.BED.position, House.BED.size)
const BED_SEAT := BED.position + Vector2(34, 34)
const BEDSIDE := Vector2(BED.end.x + 14, BED_SEAT.y)
const MIRROR_REACH := 15.0
const DOOR: Rect2 = House.OPENINGS[House.BEDROOM]
const MIRROR := Rect2(HOME_ORIGIN + House.MIRROR.position, House.MIRROR.size)
const MIRROR_STEP := HOME_ORIGIN + Vector2(House.MIRROR.position.x + House.MIRROR.size.x * .5, House.WALL_BASE + 9)
const MOVE_SPEED := 176.0
const MAX_WALK_STEP := 1.0 / 30.0
const BIRDS_DB := -27.0
const OUTDOOR_BIRDS_DB := -18.0
const STEP_TRIM_DB := -6.0
const HINT_SIZE := 16
const HINT_SCALE := .65

var people := preload("res://NPC/人物紀錄.gd").new()
var _hero := Words.HERO
var profiles: Array = Roster.PROFILES
var _roster := Roster.new()
var _pickups := preload("res://共用/取得通知.gd").new()
var _speaker: Actor
var _focus_section := House.BEDROOM
var _next_step := 0
var _gait := Gait.new()
var _camera_lead := Vector2.ZERO
var _birds := AudioStreamPlayer.new()
var _footfall := AudioStreamPlayer.new()
var _birds_fade: Tween
var _walk_released := true
var _cabin := Node2D.new()
var _house: House
var _rooms: Dictionary[String, Wing] = {}
var _trim := Node2D.new()
var _doors: Dictionary[String, Door] = {}
var _closed_doors: Array[Door] = []
var _focus := HOME_CENTER
var _reveal := -1.0
var _actor := Node2D.new()
var _quilt := Node2D.new()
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
const Bag = preload("res://物品欄.gd")
const Battle = preload("res://戰鬥與讀條.gd")
const Quest = preload("res://任務紀錄.gd")
const Icons = preload("res://共用/物品圖示.gd")
const KNIFE_REACH := 62.0
const KNIFE_POS := House.PANTRY.position + House.BOARD_CENTER
var _tracker := preload("res://任務追蹤.gd").new()
var _journal := preload("res://任務本.gd").new()
var _notice := Label.new()
var _dizzy := preload("res://序章暈眩.gd").new()
var _unlocks := Label.new()
var _unlock_time := -1.0
var _fade: Tween
var _bag := Bag.new()
var _bag_hint := preload("res://共用/背包提示.gd").new()
var _bag_model: Battle
var _ground := preload("res://共用/地面物品.gd").new()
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
		var south := room.position.y >= House.CROSS_HALL.end.y
		var facade := Door.new(House.closed_door(room), false, south, true)
		facade.name = "臥室門" + str(_closed_doors.size() + 1)
		_trim.add_child(facade)
		_closed_doors.append(facade)
	# 東側外牆不開通道，保留門閂回饋。
	var east := SideDoor.new(House.OFFICE_LOCK, false, true)
	east.name = "院長室東門"
	_trim.add_child(east)
	_closed_doors.append(east)
	# 餐廳西門在接下主線後解鎖。
	for section: String in House.OPENINGS:
		var door: Door
		if section != House.CLASSROOM:
			door = SideDoor.new(House.OPENINGS[section], section == House.OFFICE, section == House.KITCHEN)
		else:
			door = Door.new(House.OPENINGS[section], false)
		door.name = section + "門"
		_doors[section] = door
		_cabin.add_child(door)
		if section == House.KITCHEN:
			_closed_doors.append(door)
			_rooms[section].hide()
	var gate := Door.new(House.GATE, false, true, true)
	gate.name = "大門"
	_doors[gate.name] = gate
	_cabin.add_child(gate)
	var areas := {}
	for section in House.PLANS:
		areas[section] = House.PLANS[section].area
	_roster.populate(profiles, "孤兒院", "序章清晨", areas, _rooms, _window_light)
	_house = House.new(_roster.obstacles())
	_birds.stream = Birds
	_birds.volume_db = -55.0
	add_child(_birds)
	add_child(_footfall)
	_actor.name = "Traveler"
	_actor.draw.connect(_draw_traveler)
	_cabin.add_child(_actor)
	_quilt.position = HOME_ORIGIN
	_quilt.material = _rooms[House.BEDROOM].material
	_quilt.draw.connect(Wing.draw_quilt.bind(_quilt))
	_cabin.add_child(_quilt)
	add_child(_dizzy)
	_dizzy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bag_hint.name = "BagHint"
	add_child(_bag_hint)
	_bag_hint.pressed.connect(_open_bag)
	people.received.connect(func(_item, _count): _bag_hint.unlock())
	if not people.gifts.is_empty():
		_bag_hint.unlock()
	_dialogue.name = "Dialogue"
	_dialogue.closed.connect(_after_talk)
	_dialogue.expression_changed.connect(_on_expression)
	add_child(_dialogue)
	_dialogue.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sleep.name = "SleepPrompt"
	_sleep.closed.connect(_resume_exploration)
	add_child(_sleep)
	_sleep.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grooming.name = "MirrorEditor"
	add_child(_grooming)
	_grooming.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_tracker)
	_tracker.setup(people.loadout.quests)
	people.loadout.quests.changed.connect(_refresh_offers)
	_pickups.tracker = _tracker
	add_child(_pickups)
	_bag_model = Battle.new(Battle.Weapon.UNARMED, null, people.loadout)
	_bag_model.player = _player
	add_child(_ground)
	_ground.setup(_bag_model, &"孤兒院", _cabin, _bag, _clear_walk)
	_cabin.move_child(_ground.marks, _actor.get_index())
	people.loadout.life.changed.connect(_actor.queue_redraw)
	_bag.name = "InventoryOverlay"
	add_child(_bag)
	_bag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bag.close_requested.connect(_close_bag)
	add_child(_notice)
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_notice.offset_left = -240
	_notice.offset_right = 240
	_notice.offset_top = 60
	_notice.offset_bottom = 104
	_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice.add_theme_font_size_override("font_size",18)
	_notice.add_theme_color_override("font_color",Color("#ead9bb"))
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.06,0.06,0.07,.91)
	paper.border_color = Color("#786548")
	paper.border_width_bottom = 1
	_notice.add_theme_stylebox_override("normal",paper)
	add_child(_unlocks)
	_unlocks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unlocks.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_unlocks.offset_left = -125
	_unlocks.offset_right = 125
	_unlocks.offset_top = 114
	_unlocks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unlocks.add_theme_font_size_override("font_size",17)
	_unlocks.add_theme_color_override("font_color",Color("#ead9bb"))
	_unlocks.add_theme_stylebox_override("normal",paper)
	_unlocks.hide()
	_notice.hide()
	add_child(_journal)
	_journal.closed.connect(_resume_exploration)
	_journal.visibility_changed.connect(func():
		_pickups.visible = not _journal.visible
		if _journal.visible: _notice.hide()
	)
	people.received.connect(_pickups.push)
	_grooming.closed.connect(_on_mirror_closed)
	resized.connect(_fit_room)
	_fit_room()
	_curtain.color = Color.BLACK
	_curtain.z_index = 30
	_curtain.hide()
	add_child(_curtain)
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_latch.stream = preload("res://素材/孤兒院/門閂.wav")
	_latch.volume_db = -13
	add_child(_latch)
	set_active(false)


func _prepare_yard() -> void:
	if not _loading_yard and not _yard:
		_loading_yard = ResourceLoader.load_threaded_request(Yard.LAYOUT, "PackedScene") == OK


func _exit_tree() -> void:
	# 下床後若直接返回標題，也要取回預載結果，讓載入器釋放這次請求。
	if _loading_yard:
		ResourceLoader.load_threaded_get(Yard.LAYOUT)
		_loading_yard = false


func _cross_gate() -> void:
	if _crossing or not _active:
		return
	if not _outside and _doors["大門"].locked:
		_waypoints.clear()
		_doors["大門"].rattle()
		_notify("大門上鎖了。")
		return
	_crossing = true
	_waypoints.clear()
	_arrival = Arrival.FLOOR
	_gait.rest(Vector2.UP if _outside else Vector2.DOWN)
	_actor.queue_redraw()
	set_active(false)
	_prepare_yard()
	_notice.hide()
	_curtain.modulate.a = 0.0
	_curtain.show()
	_latch.play()
	if _birds_fade:
		_birds_fade.kill()
	if not _birds.playing:
		_birds.play()
	_birds_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_birds_fade.tween_property(_birds,"volume_db", BIRDS_DB if _outside else OUTDOOR_BIRDS_DB,.88).set_delay(.20)
	var fade := create_tween().set_trans(Tween.TRANS_SINE)
	fade.tween_property(_curtain,"modulate:a",1.0,.47)
	await fade.finished
	# 黑幕原有的停留時間同時用來組裝場景及建立路網。
	var hold := get_tree().create_timer(.18, false)
	if not _yard and _loading_yard:
		while ResourceLoader.load_threaded_get_status(Yard.LAYOUT) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		var outdoor := ResourceLoader.load_threaded_get(Yard.LAYOUT) as PackedScene
		_loading_yard = false
		if outdoor:
			_yard = Yard.new()
			_yard.hide()
			_yard.process_mode = Node.PROCESS_MODE_DISABLED
			add_child(_yard)
			move_child(_yard,_cabin.get_index()+1)
			_yard.build(outdoor, true)
			while not _yard.paths_ready():
				await get_tree().process_frame
	if hold.time_left > 0.0:
		await hold.timeout
	if _yard:
		_swap_area()
	else:
		_birds_fade.kill()
		_birds.volume_db = BIRDS_DB
		_notify(Copy.Room.YARD_ERROR)
	var reveal := create_tween().set_trans(Tween.TRANS_SINE)
	reveal.tween_property(_curtain,"modulate:a",0.0,.85)
	await reveal.finished
	_curtain.hide()
	_crossing = false
	_walk_released = _direction().is_zero_approx()
	set_active(true)
	_actor.queue_redraw()


func _swap_area() -> void:
	_outside = not _outside
	_footfall.stop()
	_cabin.visible = not _outside
	_cabin.process_mode = Node.PROCESS_MODE_DISABLED if _outside else Node.PROCESS_MODE_INHERIT
	_yard.visible = _outside
	_yard.process_mode = Node.PROCESS_MODE_INHERIT if _outside else Node.PROCESS_MODE_DISABLED
	_yard.set_process(_outside)
	var world: Node2D = _yard if _outside else _cabin
	_ground.area = &"孤兒院外庭" if _outside else &"孤兒院"
	_ground.marks.reparent(world, false)
	_actor.reparent(world, false)
	if not _outside:
		_cabin.move_child(_quilt,-1)
	_player = _yard.entrance() if _outside else House.GATE_STEP
	if _outside: _yard.follow(_player)
	_bag_model.player = _player
	_gait.rest(Vector2.DOWN if _outside else Vector2.UP)
	_camera_lead = Vector2.ZERO
	_focus = _player - Vector2(0,39)
	_focus_section = House.HALL
	_place_camera(Vector3.ZERO)
	_ground.marks.queue_redraw()
	_actor.queue_redraw()


func _refresh_offers(_id := "", _state := "") -> void:
	var west := _doors[House.KITCHEN]
	var entry: Dictionary = people.loadout.quests.entries.get(Quest.KNIVES,{})
	var allowed: bool = entry.get("state","") in ["進行中","已完成"]
	var gate := _doors["大門"]
	if gate.locked and allowed:
		gate.locked = false
		gate.queue_redraw()
		if _id == Quest.KNIVES and _state == "接取":
			_unlock_time = 0.
	if west.locked and allowed:
		west.locked = false
		west.open_requested = true
		_closed_doors.erase(west)
		_rooms[House.KITCHEN].show()
		west.queue_redraw()
	for actor: Actor in _roster.actors.values():
		actor.update_marker(_active, people)
	_actor.queue_redraw()


func set_active(enabled: bool) -> void:
	_active = enabled
	if not enabled:
		_dizzy.interrupt()
		_unlocks.hide()
	_refresh_offers()
	_tracker.set_exploring(enabled)
	_bag_hint.set_exploring(enabled)
	mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
	_ground.visible = enabled
	if not enabled: _ground.close()
	set_process(enabled)
	set_process_unhandled_key_input(enabled)


func sit_up(seconds: float) -> void:
	var actor := _roster.opening_actor
	if _next_step == 3 and actor != null and actor.approach == 1.0:
		return
	if not _birds_fade:
		_birds.play()
		_birds_fade = create_tween()
		_birds_fade.tween_property(_birds, "volume_db", BIRDS_DB, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_wake_offset = 8.0 - 10.0 * smoothstep(.16, .45, seconds) + 2.0 * smoothstep(.45, .82, seconds)
	_actor.queue_redraw()
	if actor == null:
		return
	var alarm := smoothstep(.33, .47, seconds) * (1.0 - smoothstep(.84, .99, seconds))
	var progress := clampf((seconds - .83) / .78, 0.0, 1.0)
	actor.set_approach(progress, alarm)
	if _next_step < 3 and progress >= .16 + _next_step / 3.0:
		_next_step = mini(3, floori((progress - .16) * 3) + 1)
		if progress < 1.0 and actor.start != actor.stop:
			_play_step(-13.5)


func fade_room_sound() -> void:
	if _birds_fade:
		_birds_fade.kill()
		create_tween().tween_property(_birds, "volume_db", -60.0, .4)


func _play_step(level: float) -> void:
	if _outside:
		return
	var feet := _player + Vector2(0,16)
	var section := House.location(feet)
	var rug := Wing.MATS.has(section) and (Wing.MATS[section] as Rect2).has_point(feet - House.PLANS[section].area.position)
	_footfall.stream = RugSteps[_step_side] if rug else Footfalls[_step_side]
	_footfall.pitch_scale = 1.03 if _step_side == 0 else .97
	_step_side = 1 - _step_side
	if rug:
		level -= 4.
	_footfall.volume_db = level + STEP_TRIM_DB
	_footfall.play()


func greet_after_waking(player_name: String) -> void:
	_hero = player_name
	var actor := _roster.opening_actor
	if actor == null or not _speak(actor, actor.opening):
		_resume_exploration()


const SmithFlow = preload("res://NPC/003_班伯特/店鋪對話.gd")
const EncounterScene = preload("res://NPC/004_神祕斗篷人/初遇.gd")
var _encounter: Node
var _leaving_forge := false
var _smith_scene: Control

func _talk_smith() -> void:
	if not _active or not _outside or not _yard.at_forge(_player): return
	_waypoints.clear()
	_arrival = Arrival.FLOOR
	_gait.rest(Vector2.UP)
	set_active(false)
	var smith = _yard.layout.get_node("鐵匠鋪前街/鐵匠鋪/班伯特")
	smith.converse(true)
	if not _smith_scene:
		_smith_scene = preload("res://NPC/003_班伯特/磨刀演出.gd").new()
		add_child(_smith_scene)
		move_child(_smith_scene,_dialogue.get_index())
		_smith_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var flow = SmithFlow.start(people,_hero)
	flow.cue.connect(_smith_scene.play.bind(_dialogue))
	_dialogue.show_dialogue(flow)

func _after_talk() -> void:
	if _encounter: return
	if _dialogue._flow is SmithFlow:
		_leaving_forge = not people.completed("004","消失") and EncounterScene.ready_to_meet(people.loadout)
		_smith_scene.stop(_dialogue)
		_yard.layout.get_node("鐵匠鋪前街/鐵匠鋪/班伯特").converse(false)
	var flow = _dialogue._flow
	_resume_exploration()
	if flow.quest_notice != "": _notify(flow.quest_notice)

func _notify(message: String) -> void:
	if _fade: _fade.kill()
	_notice.text = message
	_notice.show()
	_notice.modulate.a = 0
	_fade = create_tween()
	_fade.tween_property(_notice,"modulate:a",1.0,.18)
	_fade.tween_interval(3.2)
	_fade.tween_property(_notice,"modulate:a",0.0,.5)
	_fade.tween_callback(_notice.hide)

func _near_knives() -> bool:
	return not _outside and people.loadout.quests.at_step(Quest.KNIVES,0) and House.location(_player) == House.KITCHEN and _player.distance_to(KNIFE_POS) <= KNIFE_REACH

func _take_knives() -> void:
	if not _near_knives(): return
	_waypoints.clear()
	if not people.loadout.receive_gifts({Icons.KNIVES: 1}):
		_notify("背包已滿，先騰出一格再拿刀具。")
		return
	people.loadout.quests.advance(Quest.KNIVES,0)
	_pickups.push(Icons.KNIVES,1)
	_actor.queue_redraw()

func _resume_exploration() -> void:
	if _shot != Vector3.ZERO or (_camera_tween and _camera_tween.is_valid()):
		_frame_conversation(false)
	_speaker = null
	# 關掉對話只恢復控制。選項用的方向鍵必須先放開，才算新的移動意圖。
	_walk_released = _direction() == Vector2.ZERO
	set_active(true)


func _leave_bed() -> void:
	_seated = false
	_prepare_yard()
	_player = BEDSIDE
	# 下床鏡頭會在半秒內插值到這個位置，落地就能接續一般跟隨。
	_focus = BEDSIDE - Vector2(0, 39)
	_gait.rest(Vector2.RIGHT)
	var step := create_tween().tween_method(_step_off_bed, 0.0, 1.0, .5)
	step.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _step_off_bed(progress: float) -> void:
	if progress >= .90 and _dismount < .90:
		_play_step(-16)
	_dismount = progress
	# 雙腳越過床沿，落地後再交由實際走位驅動。
	_gait.facing = Vector2.RIGHT.rotated(.32 * sin(PI * progress))
	_gait.motion = _gait.facing
	_gait.weight = sin(PI * progress)
	_gait.phase = PI * (progress + .1)
	if progress >= 1.0:
		_gait.rest(_gait.facing)
	_place_camera(_shot)
	_actor.queue_redraw()


func _on_expression(mood: String) -> void:
	if _speaker != null:
		_speaker.change(mood)


func _speak(actor: Actor, event: String) -> bool:
	var flow := Flow.new(actor.profile, people, _hero, event)
	if flow.line.is_empty():
		return false
	_speaker = actor
	_focus_section = actor.section
	_waypoints.clear()
	_arrival = Arrival.FLOOR
	_camera_lead = Vector2.ZERO
	_gait.rest(actor.at - _player)
	set_active(false)
	_frame_conversation(true)
	_dialogue.show_dialogue(flow)
	return true


func _frame_conversation(entering: bool) -> void:
	# 快速關閉、再聊都從當下鏡位接續，鏡頭只移動房間，不縮放訊息欄。
	if _camera_tween and _camera_tween.is_valid():
		_camera_tween.kill()
	var target := Vector3.ZERO
	if entering:
		var midpoint := (_player + _speaker.at) * .5 - Vector2(0, 5)
		var shift := HOME_CENTER.lerp(_focus, smoothstep(0.0, 1.0, _dismount)) - midpoint
		target = Vector3(shift.x, shift.y, 1)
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
	if _outside:
		var walk := _yard.walk_zoom(unit * WALK_ZOOM)
		_yard.camera(size, _focus, lerpf(walk, unit * TALK_ZOOM, shot.z))
		return
	var base := HOME_CENTER.lerp(_focus, follow)
	var offset := Vector2(shot.x, shot.y) * zoom
	var dialogue_height := DialogueBox.FRAME_HEIGHT + DialogueBox.FRAME_BOTTOM
	offset -= Vector2(30.0, dialogue_height * .5) * shot.z
	_cabin.scale = Vector2.ONE * zoom
	_cabin.position = size * .5 - base * zoom + offset
	# 交談時只保留說話者所在的房間，回拉後恢復探索視野。
	var reveal := follow * (1.0 - shot.z)
	if is_equal_approx(reveal, _reveal) and is_equal_approx(_doors[House.BEDROOM].modulate.a, 1.0 - shot.z):
		return
	_reveal = reveal
	for section in _rooms:
		var wing := _rooms[section]
		var focus_room := section == _focus_section
		wing.finish.set_shader_parameter("conversation", shot.z if focus_room else 0.0)
		wing.finish.set_shader_parameter("exploring", reveal)
		wing.finish.set_shader_parameter("traveler_position", _player)
		var brightness := 1.0 if focus_room else reveal
		wing.modulate = Color(brightness, brightness, brightness)
		wing.visible = brightness > .001 and (section != House.KITCHEN or not _doors[section].locked)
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
	if _outside:
		if _focus.is_equal_approx(target): return
		_focus = _focus.lerp(target,1.0 - exp(-10.5 * delta))
		_place_camera(_shot)
		return
	# 外牆邊留一點黑，避免鏡頭跟到整片空白。
	var left := (House.REFECTORY.position.x if _doors[House.KITCHEN].locked else House.PANTRY.position.x) + 200
	target = target.clamp(Vector2(left, HOME_CENTER.y), Vector2(House.STUDY.end.x - 202, House.STUDY.get_center().y + 24))
	if _player.x < House.HOME.end.x:
		target.x = maxf(target.x, lerpf(HOME_CENTER.x - 24, left + 20, smoothstep(House.HOME.end.y - 60, House.REFECTORY.position.y + House.WALL_BASE, _player.y)))
	if not _focus.is_equal_approx(target):
		_focus = _focus.lerp(target, 1.0 - exp(-10.5 * delta))
		if _focus.distance_squared_to(target) < .01:
			_focus = target
		_place_camera(_shot)


func _fit_room() -> void:
	_place_camera(_shot)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)


func _input(event: InputEvent) -> void:
	if _dizzy.visible: return
	if not is_visible_in_tree() or not Controls.key_press(event):
		return
	if _bag.visible:
		if Controls.matches(event, &"inventory") or Controls.matches(event, &"cancel"):
			get_viewport().set_input_as_handled()
			_close_bag()
		return
	if not _active or (not _seated and _dismount < 1.0):
		return
	if Controls.matches(event, &"journal"):
		get_viewport().set_input_as_handled()
		_waypoints.clear()
		_arrival = Arrival.FLOOR
		set_active(false)
		_journal.open(people.loadout.quests)
	elif Controls.matches(event, &"interact") and _near_knives():
		get_viewport().set_input_as_handled()
		_take_knives()
	elif Controls.matches(event, &"inventory"):
		get_viewport().set_input_as_handled()
		_open_bag()
	elif Controls.matches(event, &"interact") and _near_mirror():
		get_viewport().set_input_as_handled()
		_open_mirror()


func _open_bag() -> void:
	if _dizzy.visible: return
	if not _active or (not _seated and _dismount < 1.0):
		return
	_waypoints.clear()
	_arrival = Arrival.FLOOR
	set_active(false)
	_bag_model.player = _player
	_bag.show_items(_bag_model, _hero)
	# 讓跨級台詞與飢餓傷害跟著背包人偶，拾取輸入仍由背包鎖定。
	_ground.show()
	set_process(true)


func _close_bag() -> void:
	_bag.hide()
	_resume_exploration()


func _gui_input(event: InputEvent) -> void:
	if _dizzy.visible: return
	if not _active or not (Controls.primary(event)):
		return
	if _cabin.scale.x <= 0.0 or (not _seated and _dismount < 1.0):
		return
	if _outside:
		var yard_point: Vector2 = _yard.transform.affine_inverse() * event.position
		if _yard.hits_forge(yard_point) and _yard.at_forge(_player):
			_talk_smith()
			accept_event()
			return
		if _yard.hits_sign(yard_point) and _yard.near_sign(_player) and _yard.sign_for(yard_point) == _yard.sign_for(_player):
			_read_sign()
			accept_event()
			return
		var path := _yard.click_route(_player, yard_point)
		# 點選北面的院門時，沿村道路口回程，避免自動尋路穿草地略過初遇。
		if _leaving_forge and not path.is_empty() and _player.y > _yard.hood_crossing.y and path[-1].distance_to(_yard.landing) < 90.:
			var via := _yard.grid.route(_player, _yard.hood_crossing)
			if not via.is_empty(): path = via
		if not path.is_empty():
			_waypoints = path
			_actor.queue_redraw()
		accept_event()
		return
	var point: Vector2 = _cabin.transform.affine_inverse() * event.position
	if point.distance_to(KNIFE_POS) <= 22 and _near_knives():
		accept_event()
		_take_knives()
		return
	if _seated and not House.HOME.has_point(point) and not _door_hit(House.BEDROOM, point):
		return
	for door in _closed_doors:
		if door.face_hit(point) or door.gap.grow(4.0).has_point(point):
			if door.in_reach(_player):
				door.rattle()
			accept_event()
			return
	var arrival := Arrival.FLOOR
	var clicked := _roster.clicked(point)
	if clicked != null:
		# 點人物只檢查當下的交談距離，並取消尚未走完的路線。
		accept_event()
		_waypoints.clear()
		_arrival = Arrival.FLOOR
		_walk_released = _direction().is_zero_approx()
		_actor.queue_redraw()
		if clicked.can_talk(_player, House.location(_player), people) and not _interaction_blocked():
			_speak(clicked, clicked.talk_event(people))
		return
	elif MIRROR.has_point(point):
		if _near_mirror():
			accept_event()
			_open_mirror()
			return
		arrival = Arrival.MIRROR
		point = MIRROR_STEP
	elif House.GATE.grow_individual(10,0,10,0).has_point(point):
		point = House.GATE_STEP
	elif House.bed_at(point) >= 0:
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


func _read_sign() -> void:
	_waypoints.clear()
	var post := _yard.sign_for(_player)
	_gait.rest(post - _player)
	_actor.queue_redraw()
	if post == _yard.bridge_sign:
		_notify(Copy.Room.BRIDGE_SIGN)
	else:
		_notify(Copy.Room.FORK if post == _yard.fork_at else Copy.Room.SIGN)


func _unhandled_key_input(event: InputEvent) -> void:
	if _dizzy.visible: return
	if not _active or not Controls.key_press(event):
		return
	if not Controls.matches(event, &"interact") or (not _seated and _dismount < 1.0):
		return
	if _outside:
		if _yard.at_door(_player):
			get_viewport().set_input_as_handled()
			_cross_gate()
		elif _yard.at_forge(_player):
			get_viewport().set_input_as_handled()
			_talk_smith()
		elif _yard.near_sign(_player):
			get_viewport().set_input_as_handled()
			_read_sign()
		return
	var target := _near_npc()
	if _near_mirror():
		get_viewport().set_input_as_handled()
		_open_mirror()
	elif target != null:
		get_viewport().set_input_as_handled()
		_speak(target, target.talk_event(people))
	elif _near_gate():
		get_viewport().set_input_as_handled()
		_cross_gate()
	else:
		for door in _closed_doors:
			if door.in_reach(_player):
				door.rattle()
				get_viewport().set_input_as_handled()
				return
		for section: String in House.OPENINGS:
			var door := _doors[section]
			if door.can_toggle(_player):
				door.toggle(_player)
				get_viewport().set_input_as_handled()
				_waypoints.clear()
				_arrival = Arrival.FLOOR
				_actor.queue_redraw()
				break


func _near_gate() -> bool:
	return _doors["大門"].in_reach(_player)


func _direction() -> Vector2:
	return Controls.direction()


func _process(delta: float) -> void:
	# 保留這一幀實際進食的秒數，避免吃完的瞬間整幀都用全速。
	var life := people.loadout.life
	var eating := 0.0
	if _active and life.meal != null:
		eating = clampf(life.meal.eat_seconds - life.meal_time, 0.0, delta)
	var rate := life.speed_rate()
	if _active or _bag.visible:
		_bag_model.player = _player
		people.loadout.life.advance(_bag_model, delta)
		if _bag_model.defeated:
			set_active(false)
			set_process_input(false)
			people.starved.emit()
			return
		if people.loadout.life.meal != null:
			_actor.queue_redraw()
	if not _active: return
	var direction := _direction()
	if not _walk_released:
		_walk_released = direction == Vector2.ZERO
		direction = Vector2.ZERO
	if _seated and direction != Vector2.ZERO:
		_leave_bed()
	if _dismount < 1.0:
		return
	# 完整使用遊戲時間，分小步處理門、床和碰撞。觸發互動後立即停步。
	var count := maxi(1, ceili(delta / MAX_WALK_STEP))
	var dt := delta / count
	for i in count:
		var slow := minf(dt, eating)
		_move_step(direction, dt, MOVE_SPEED * (dt - slow * (1.0 - rate)))
		eating -= slow
		if not _active:
			break


func _move_step(direction: Vector2, delta: float, distance: float) -> void:
	if _unlock_time >= 0.:
		_unlock_time += delta
		var t := _unlock_time
		_unlocks.text = "廚房已解鎖" if t < 1.85 else "孤兒院大門已解鎖"
		var phase := fmod(t,1.85)
		_unlocks.modulate.a = smoothstep(0.,.2,phase)*(1.-smoothstep(1.55,1.85,phase))
		_unlocks.visible = t < 3.7
		if t >= 3.7: _unlock_time = -1.
	else:
		if _outside and _leaving_forge and EncounterScene.at_crossing(_yard, _player):
			_leaving_forge = false
			if EncounterScene.ready_to_meet(people.loadout):
				_encounter = EncounterScene.new()
				add_child(_encounter)
				_encounter.play(self)
				return
		var was_dizzy := _dizzy.visible
		if not _leaving_forge: _dizzy.tick(delta,false)
		if _dizzy.visible:
			direction = Vector2.ZERO
			if not was_dizzy:
				_waypoints.clear()
				_arrival = Arrival.FLOOR
				_gait.rest(_gait.facing)
				_actor.queue_redraw()
	var previous := _player
	if direction != Vector2.ZERO:
		if not _waypoints.is_empty():
			_waypoints.clear()
			_arrival = Arrival.FLOOR
			_actor.queue_redraw()
		_walk(direction.normalized() * distance)
	else:
		# 抵達轉角後，將本步剩餘距離用於下一段路。
		while distance > 0.0 and not _waypoints.is_empty():
			var next := _waypoints[0]
			var target := _player.move_toward(next, distance)
			var barrier := _blocking_door(_player, target) if not _outside else null
			if barrier != null:
				if not barrier.open_requested:
					_waypoints.clear()
					_arrival = Arrival.FLOOR
					_actor.queue_redraw()
				break
			distance -= _player.distance_to(target)
			_player = target
			if _player != next:
				break
			_waypoints.remove_at(0)
			_actor.queue_redraw()

	if not _outside:
		for section in _doors:
			_doors[section].advance(delta)
	_bag_model.player = _player
	var displacement := _player - previous
	var was_moving := _gait.weight > 0.0
	if _gait.advance(displacement, delta):
		_play_step(-15)
	if _outside:
		# 從樹木較多的北坡走進街區時，鳥鳴逐漸退到背景。
		var street := smoothstep(_yard.well_at.y, _yard.shop_door.y, _player.y)
		var birds_db := OUTDOOR_BIRDS_DB - street * 3.5
		if absf(_birds.volume_db - birds_db) > .02:
			_birds.volume_db = lerpf(_birds.volume_db, birds_db, 1.0 - exp(-2.5 * delta))
		if was_moving or previous != _player:
			_yard.follow(_player)
			_actor.queue_redraw()
		_track_player(delta,displacement)
		return
	var at_mirror := _arrival == Arrival.MIRROR and _waypoints.is_empty()
	if at_mirror:
		_gait.rest(Vector2.UP)
		_arrival = Arrival.FLOOR
		_actor.queue_redraw()
	_rooms[House.BEDROOM].mirror.reflect_player(_player - HOME_ORIGIN, _gait)
	if previous != _player:
		var entered := House.location(_player)
		if entered != House.location(previous):
			for resident: Actor in _roster.actors.values():
				if resident.section == entered:
					resident.player_entered()
		for section in _rooms:
			_rooms[section].finish.set_shader_parameter("traveler_position", _player)
		# 只在跨入邊界時詢問。保留滑鼠路徑，答完後可繼續穿過床。
		var bed := House.bed_at(_player)
		if bed >= 0 and bed != House.bed_at(previous):
			_gait.rest(_gait.facing)
			_camera_lead = Vector2.ZERO
			set_active(false)
			_sleep.ask()
		_actor.queue_redraw()
	elif was_moving:
		_actor.queue_redraw()
	_track_player(delta, displacement)
	if at_mirror and _active:
		_open_mirror()


func _near_mirror() -> bool:
	# 以腳底投影對準鏡面，碰到左右邊框也能互動。
	return not _outside and not _seated and House.HOME.has_point(_player) and _player.y <= MIRROR_STEP.y + MIRROR_REACH \
		and absf(_player.x - MIRROR_STEP.x) <= MIRROR.size.x * .5 + House.HALF_WIDTH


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


func _interaction_blocked() -> bool:
	if _near_mirror() or _near_gate():
		return true
	for door in _doors.values() + _closed_doors:
		if door.in_reach(_player):
			return true
	return false


func _near_npc() -> Actor:
	if _interaction_blocked():
		return null
	return _roster.nearest(_player, House.location(_player), people)


func _walk(step: Vector2) -> void:
	var bounds: Rect2 = _yard.grid.walkable if _outside else _house.walkable
	var target := (_player + step).clamp(bounds.position, bounds.end - Vector2(.01, .01))
	if _clear_walk(_player, target):
		_player = target
		return
	var aligned := _yard.skim_corner(_player, step) if _outside else House.align_at_jamb(_player, step)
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
	if _outside: return _yard.grid.clear_path(from, to)
	return _house.clear_path(from, to) and _blocking_door(from, to) == null


func _blocking_door(from: Vector2, to: Vector2) -> Door:
	for section: String in House.OPENINGS:
		var door := _doors[section]
		if door.blocks(from, to):
			return door
	return null


func _path_to(point: Vector2) -> PackedVector2Array:
	if point.x < 0 and _doors[House.KITCHEN].locked: return PackedVector2Array()
	for section: String in House.OPENINGS:
		if section != House.CLASSROOM and House.OPENINGS[section].has_point(point):
			point.y = House.passage_center(section).y
			break
	return _house.route(BEDSIDE if _seated else _player, point)


func _window_light(at: Vector2, offset := Vector2.ZERO) -> float:
	var section := House.location(at)
	var plan: Dictionary = House.PLANS[section]
	if not plan.has("window"):
		return 0.0
	var local: Vector2 = at - plan.area.position + offset
	var edge := minf(local.x, plan.area.size.x - local.x)
	if section == House.BEDROOM:
		var foot := local + Vector2(0, 16)
		if House.BED.has_point(foot):
			return 0.0
		for bed: Rect2 in House.OTHER_BEDS:
			if bed.has_point(foot):
				return 0.0
	var depth := local.y + 16 - House.WALL_BASE
	var across := absf(local.x - plan.window.get_center().x + depth * .68)
	var width := 38.0 + depth * .14
	var spread := 4.0 + depth * .05
	var beam := 1.0 - smoothstep(width - spread, width + spread, across)
	var panes := smoothstep(1, spread, across) * smoothstep(1.5, spread, absf(depth - 110))
	return smoothstep(0.0, 31.0, edge) * beam * smoothstep(40, 54, depth) * (1.0 - smoothstep(165, 192, depth)) * lerpf(.19, 1.0, panes)


func _draw_traveler() -> void:
	if _outside:
		_actor.draw_set_transform(_player + Vector2(1,16),0,Vector2(1,.30))
		_actor.draw_circle(Vector2.ZERO, 13, Color(0.08,0.07,0.05,.45),true,-1,true)
		_actor.draw_set_transform(Vector2.ZERO)
		var outdoor_life := people.loadout.life
		_gait.draw(_actor, _player, Color.WHITE, Vector3(.28,.06,.05), outdoor_life.progress() if outdoor_life.meal != null else -1.0)
		if _active:
			if not _waypoints.is_empty():
				_actor.draw_circle(_waypoints[-1],7,Color(1,.93,.7,.8),false,1.2,true)
			if _yard.at_door(_player):
				_draw_hint(_yard.landing - Vector2(0,73), Controls.hint(Copy.Room.ENTER))
			elif _yard.at_farm(_player):
				_draw_hint(_yard.farm_door - Vector2(0,88), Copy.Room.FARM)
			elif _yard.at_store(_player):
				_draw_hint(_yard.store_door - Vector2(0,88), Copy.Room.STORE)
			elif _yard.at_east_end(_player):
				_draw_hint(_player - Vector2(28,37), Copy.Room.EAST_END)
			elif _player.x > 1578 * Yard.UNIT and _player.y < 900 * Yard.UNIT:
				_draw_hint(_player - Vector2(28,37), Copy.Room.EAST)
			elif _yard.near_sign(_player):
				var post := _yard.sign_for(_player)
				_draw_hint(Vector2(post.x,minf(post.y-85,_player.y-44)),Controls.hint(Copy.Room.READ_SIGN))
			elif _player.distance_to(_yard.well_at) < 65.:
				_draw_hint(_yard.well_at-Vector2(0,144),Copy.Room.WELL)
			elif _yard.at_shop(_player):
				_draw_hint(_yard.shop_door - Vector2(0,88),Copy.Room.SMITHY)
			elif _yard.at_forge(_player):
				_draw_hint(_player + Vector2(0,33),Controls.hint(Copy.Room.FORGE))
			elif _yard.at_edge(_player):
				_draw_hint(_player - Vector2(0,37),Copy.Room.SOUTH_END)
		return
	if people.loadout.quests.at_step(Quest.KNIVES,0):
		_actor.draw_texture_rect(Icons.icon(Icons.KNIVES), Rect2(KNIFE_POS - Vector2(16,16),Vector2(32,32)),false)
		if _active and _near_knives():
			# 從工作檯後方靠近時，避免提示蓋住主角。
			var hint := KNIFE_POS + Vector2(0, 34 if _player.y < KNIFE_POS.y - 23 else -35)
			_draw_hint(hint, Controls.hint(Copy.Room.TAKE_KNIFE))
	if _active and _shot.z <= 0.001 and (_seated or _dismount >= 1.0):
		_draw_interaction_hints()
	var at := _player
	if _dismount < 1.0:
		at = BED_SEAT.bezier_interpolate(BED_SEAT + Vector2(16, -6), BEDSIDE + Vector2(-15, -4), BEDSIDE, _dismount)
		at.y += _wake_offset
	_actor.draw_set_transform(at + Vector2(0, 16), 0.0, Vector2(1, .29))
	_actor.draw_circle(Vector2.ZERO, 12.0, Color(Color.BLACK, .69 * _dismount), true, -1.0, true)
	# 在兩肩與鞋底分別取樣，穿過窗格時光線逐側掃過身體。
	var sun := Vector3(_window_light(at, Vector2(-9, 0)), _window_light(at, Vector2(9, 0)), _window_light(at))
	var strength := maxf(sun.z, (sun.x + sun.y) * .5) * _dismount
	if strength > .01:
		_actor.draw_set_transform(at + Vector2(0, 16), 0.0)
		for i in 8:
			var along := float(i) / 7.0
			var center := Vector2(-.68, 1.0) * (4.0 + 24.0 * along)
			_actor.draw_circle(center, 5.5 + 2.0 * along, Color(Color.BLACK, .14 * strength * (1.0 - .65 * along)), true, -1, true)
	var ink := Color("#dedede")
	if _dismount == 0.0:
		LineArt.traveler(_actor, at, LineArt.UNARMED, ink)
	else:
		var life := people.loadout.life
		_gait.draw(_actor, at, ink, sun, life.progress() if life.meal != null else -1.0)
	_quilt.visible = _dismount < 1.0 and at.x < BED.end.x + 12


# 場景鏡頭放大後，互動提示約為 17 像素，底色隨按鍵與人名寬度收合。
func _draw_hint(center: Vector2, line: String, backdrop := true) -> void:
	var font := get_theme_default_font()
	var half := ceilf(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE).x * .5)
	_actor.draw_set_transform(center, 0.0, Vector2.ONE * HINT_SCALE)
	if backdrop:
		_actor.draw_rect(Rect2(-half - 7, -11, 2 * half + 14, 22), Color(0, 0, 0, .72))
	var baseline := roundf((font.get_ascent(HINT_SIZE) - font.get_descent(HINT_SIZE)) * .5)
	_actor.draw_string(font, Vector2(-half, baseline), line, HORIZONTAL_ALIGNMENT_CENTER, 2 * half,
		HINT_SIZE, Ui.BAG_TEXT if backdrop else Color("#bcbcbc"))
	_actor.draw_set_transform(Vector2.ZERO)


func _draw_interaction_hints() -> void:
	if _seated:
		_draw_hint(HOME_ORIGIN + Vector2(ROOM_SIZE.x * .5, ROOM_SIZE.y + 25), Controls.hint(Copy.Room.BEDSIDE), false)
		return
	if not _waypoints.is_empty() and _arrival == Arrival.FLOOR:
		_actor.draw_circle(_waypoints[-1], 7.0, Color(Ui.ROOM_LIGHT, .62), false, 1.15, true)
	if _near_mirror():
		_draw_hint(MIRROR.position + Vector2(MIRROR.size.x * .5, 7), Controls.hint(Copy.Room.MIRROR))
	var target := _near_npc()
	if target != null:
		var line := Controls.hint(Copy.Room.TALK) % target.profile.display_name
		var y := minf(target.at.y - (60 if target.quest_marker else 35), _player.y - 35)
		_draw_hint(Vector2(target.at.x, y), line)
	var prompt := ""
	var hint_door: Door
	if _near_gate():
		prompt = Copy.Room.LOCKED if _doors["大門"].locked else Controls.hint(Copy.Room.LEAVE)
	else:
		for door in _closed_doors:
			if door.in_reach(_player):
				hint_door = door
				prompt = Copy.Room.LOCKED
				break
		for section: String in House.OPENINGS:
			var door := _doors[section]
			if door.can_toggle(_player):
				hint_door = door
				prompt = Controls.hint(Copy.Room.CLOSE_DOOR if door.open_requested else Copy.Room.OPEN_DOOR)
				break
	if not prompt.is_empty():
		# 門前的提示靠近門楣，從另一面接近時避開主角頭頂。
		var anchor := _player - Vector2(0, 36)
		if hint_door:
			var above := hint_door.prompt_anchor()
			anchor = Vector2(above.x, minf(anchor.y, above.y + 12))
		_draw_hint(anchor, prompt)


func _door_hit(section: String, point: Vector2) -> bool:
	if _doors[section].face_hit(point):
		return true
	# 縮小可見門板後，保留原來的滑鼠點擊範圍。
	var gap: Rect2 = House.OPENINGS[section]
	var target := gap.grow_individual(17,4,17,4) if section == House.CLASSROOM else gap.grow_individual(4,17,4,17)
	return target.has_point(point)


func _draw_thresholds() -> void:
	# 靜態隔牆與門框只畫一次，活動門板獨立重繪。
	for wall: Rect2 in House.DIVIDERS:
		var x := wall.position.x
		var low := wall.position.y
		var high := wall.end.y
		_trim.draw_rect(Rect2(x - 8, low, 16, high - low), Color("#1b1410"))
		for edge: float in [x - 5, x + 5]:
			_trim.draw_line(Vector2(edge, low), Vector2(edge, high), Color("#795f48"), 1.25, true)
		_trim.draw_line(Vector2(x, low), Vector2(x, high), Color("#36291f"), 4)
	for section: String in House.OPENINGS:
		var rect: Rect2 = House.OPENINGS[section]
		if section == House.CLASSROOM:
			for edge: float in [rect.position.x, rect.end.x]:
				_trim.draw_rect(Rect2(edge - 6, rect.position.y, 12, rect.size.y), Color("#1b1410"))
				_trim.draw_line(Vector2(edge, rect.position.y), Vector2(edge, rect.end.y), Color("#795f48"), 1.3)
	var gate := House.GATE
	for i in 3:
		var tread := Rect2(gate.position + Vector2(2 - i * 2, 14 + i * 12), Vector2(gate.size.x - 4 + 4 * i, 12))
		_trim.draw_rect(tread, Color("#51483d").darkened(i * .22))
		_trim.draw_line(tread.position, Vector2(tread.end.x, tread.position.y), Color(Ui.ROOM_LIGHT, .63 - i * .16), 1.3)
