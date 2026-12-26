extends SceneTree

const Room = preload("res://序章木屋.gd")
const House = preload("res://孤兒院.gd")
const Director = preload("res://NPC/002_赫爾歐伯斯/場景動作.gd")
const Game = preload("res://遊戲流程.gd")

class WalkRoom extends Room:
	var input := Vector2.ZERO

	func _direction() -> Vector2:
		return input


var room: Room
var failures := 0
var crossed: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_gait()
	_check_walk_speed()
	room = Room.new()
	var game := Game.new()
	room.theme = game._make_theme()
	game.free()
	room.size = Vector2(1280, 720)
	root.add_child(room)
	# 動線測試需要不中斷的路徑，暈眩另以 WalkRoom 驗證。
	room._dizzy.countdown = INF
	room.sit_up(2.0)
	room.people.remember("001", "惡夢", "坦白")
	room.set_active(true)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_B
	room._input(key)
	_check(room._bag.visible and not room._active, "B 打開孤兒院背包")
	key.keycode = KEY_ESCAPE
	room._input(key)
	_check(not room._bag.visible and room._active, "關閉背包恢復移動")
	for door in room._doors.values() + room._closed_doors:
		_check(door.half_span == 20.0, "門寬統一為 40")
	var hint := room._bag_hint
	_check(not hint.visible, "未收到贈禮不顯示背包")
	var world := room._cabin
	var wings := room._rooms.duplicate()
	_check_edges_and_doors()
	_check(room._window_light(Vector2(1050, 565)) == 0 and not House.PLANS[House.HALL].has("window"), "教室門旁移除窗戶和投光")
	_check(House.PLANS[House.CLASSROOM].has("window"), "保留教室後牆的窗")
	_check(room._window_light(Vector2(177, 567)) == 0.0 and not House.PLANS[House.DINING].has("window"), "餐廳內牆沒有窗景或人物投光")
	_check(room._clear_walk(Vector2(907, 550), Vector2(907, 496)), "走廊長椅旁移除盆栽後可貼牆行走")
	_check(room._window_light(Vector2(1110, 565)) < .01, "離開光束後不再受光")
	_check(room._window_light(Room.BED_SEAT) == 0, "床面遮住地面投影")
	_click(Room.DOOR.get_center())
	_check(not room._seated and room._arrival == Room.Arrival.FLOOR, "點臥室門口會起身")
	room._step_off_bed(1.0)
	_check(room._player.y == Room.BED_SEAT.y and room._player.x > Room.BED.end.x, "從座位側邊落地")
	_check(room._clear_walk(room._player, room._player), "落腳點和崔絲留有空間")
	var initial := world.position
	_walk_route()
	_check(House.location(room._player) == House.BEDROOM and room._doors[House.BEDROOM].amount == 0, "點門停在門內")
	for i in 20:
		room._walk(Vector2.RIGHT * 4.0)
	_check(House.location(room._player) == House.BEDROOM, "鍵盤也不能穿過關門")
	var doorstep := room._player
	_press_e()
	_wait_for_door()
	_check(room._player == doorstep and room._waypoints.is_empty(), "開門後原地等待")
	_press_e()
	_wait_for_door()
	_check(room._player == doorstep and room._doors[House.BEDROOM].amount == 0, "原地手動關門")
	_press_e()
	_wait_for_door()
	_click(Room.DOOR.get_center())
	_walk_route()
	_check(House.location(room._player) == House.NORTH and room._active, "穿過臥室門口不會停住")
	_check(room._doors[House.BEDROOM].amount == 1.0, "穿過臥室門板順利打開")
	_check(world.position.x < initial.x - 200, "鏡頭向東跟隨")
	_check(room._camera_lead.x > 0 and room._gait.weight > 0, "行進時鏡頭稍微往前帶")
	var stopped := room._player
	for i in 40:
		room._process(.025)
	_check(room._player == stopped and room._gait.weight == 0.0 and room._camera_lead.length() < .01, "停步不滑行，鏡頭收回")
	_check(room._path_to(Vector2(68, 231)).is_empty(), "無法走進縮小臥室後的牆外區域")
	_check(room._path_to(Vector2(2050, 672)).is_empty(), "無法走出院長室右牆")
	_check(room._path_to(Vector2(1677, 470)).is_empty(), "院長室書架後方不能穿牆")
	_check(not room._clear_walk(Vector2(625, 283), Vector2(510, 283)), "不能穿過臥室牆")
	_check(not room._clear_walk(Vector2(650, 241), Vector2(966, 241)), "內廊與教室有牆隔開")
	_check(not room._clear_walk(Vector2(473, 286), Vector2(473, 540)), "不能從臥室穿牆進餐廳")
	for section: String in House.OPENINGS:
		var gap: Rect2 = House.OPENINGS[section]
		var direction: Vector2 = House.ENTRY_DIRECTION[section]
		var start := House.crossing(section, gap.get_center() + direction * 90)
		var stop := House.crossing(section, gap.get_center() - direction * 90)
		_check(room._house.clear_path(start, stop), section + "門洞沒有靜態障礙")
	for section: String in House.PLANS:
		var plan: Dictionary = House.PLANS[section]
		for fixture: Array in plan.fixtures:
			var center: Vector2 = plan.area.position + fixture[1].get_center()
			_check(room._path_to(center).is_empty(), section + "不穿桌椅")
	_walk_to(Vector2(626, 581), House.NORTH)
	_check(room._doors[House.BEDROOM].amount == 1, "走遠後臥室門仍然開著")
	_check(world.position.y < initial.y - 400, "鏡頭向南跟隨")
	# 直接點下一個房間的地面。路線必須經門洞，不依靠換房事件。
	_walk_to(Vector2(28, 620), House.DINING)
	var west := room._closed_doors.back() as Room.Door
	_walk_to(Vector2(28, House.DINING_LOCK.get_center().y), House.DINING)
	_click(west.position + Vector2(-18, -34))
	_check(west.locked and west._rattle > 0, "餐廳西門點擊試鎖")
	west._process(.5)
	_press_e()
	_check(west._rattle > 0 and not west.open_requested and room._path_to(Vector2(-8, 550)).is_empty(), "西門不能穿越")
	_check(not room._sleep.visible, "走過餐廳不觸發臥室的床")
	_walk_to(Vector2(930, 570), House.HALL)
	_check(not room._clear_walk(Vector2(1070, 606), Vector2(1070, 340)), "無法穿過教室背牆")
	_walk_to(Vector2(945, 239), House.CLASSROOM)
	var director := room._roster.actors["002"] as Director
	_check(director.section == House.OFFICE and director.frame().y == 2, "院長在書架前背對房間等候")
	_walk_to(Vector2(1420, 582), House.OFFICE)
	_check(director.frame().x >= 4 and director.facing == Vector2.DOWN, "跨進院長室時開始走動")
	director._process(.5)
	_check(director.approach > 0 and director.approach < 1, "院長未瞬移到桌旁")
	director._process(1)
	director.player_entered()
	_check(director.position == director.stop and director.frame().x < 4, "停步後再次進房不重播")
	_check(not room._clear_walk(director.at, director.at), "院長的停留位置不可穿越")
	_check(director.can_talk(director.at, House.OFFICE, room.people), "院長到達桌旁後可交談")
	director._blink = .01
	director._process(.02)
	_check(director.frame().x == 1, "院長閉眼")
	director._process(.15)
	_check(director.frame().x == 0, "院長睜眼")
	director._process(2.4)
	_check(director.frame().x == 2, "呼吸時肩膀抬起")
	_check(crossed.has(House.HALL), "由教室出門回走廊再到院長室")
	_walk_to(Vector2(1677, 631), House.OFFICE)
	_check(room._cabin == world and room._rooms == wings, "所有房間共用同一場景")
	_check(room._cabin.transform * room._player != room._player, "點地路徑使用移動後的座標")
	_check_closed_bedrooms()
	_walk_to(Vector2(626, 235), House.NORTH)
	_click(Room.DOOR.get_center())
	_walk_route()
	_check(House.location(room._player) == House.BEDROOM and not room._seated and not room._dialogue.visible, "回臥室不重播驚醒")
	_check_beds_and_mirror()
	_click(room._roster.actors["001"].at)
	_walk_route()
	_check(room._dialogue.visible and room._dialogue._body.text.contains("敲我的門"), "回房後保留崔絲的記憶")
	room._dialogue._close()
	room._camera_tween.custom_step(2.0)
	room.set_active(false)
	room.people.grant_once("002", "提示測試", 0, {&"silver": 3, &"bread": 2})
	_check(not hint.visible, "贈禮對話期間不遮住文字")
	room.set_active(true)
	hint._process(.3)
	_check(hint.size.x == 72, "停留時維持大圖示")
	_check(hint.visible and hint.get_index() < room._dialogue.get_index(), "贈禮後顯示背包且低於對話框")
	hint._process(1.4)
	_check(hint.size == Vector2(36,36), "背包縮小停靠")
	hint.pressed.emit()
	_check(room._bag.visible and not hint.visible, "點擊提示打開背包")
	room._close_bag()
	_check(hint.visible and hint.size.x == 36, "背包關閉恢復提示")
	_walk_to(House.GATE_STEP, House.HALL)
	_check(not room._outside and room._active, "走到門邊也不會自動結束序章")
	_press_e()
	_check(not room._crossing and room._doors["大門"].locked and room._notice.text=="大門上鎖了。","接任務前大門上鎖")
	var gear := room.people.loadout
	_check(gear.quests.accept(gear.quests.KNIVES,gear),"接取主線")
	_check(not room._doors["大門"].locked and not room._doors[House.KITCHEN].locked,"同步解鎖兩扇門")
	_press_e()
	_press_e()
	_check(room._crossing and not room._active, "大門轉場期間連按不會重複觸發")
	var deadline := Time.get_ticks_msec()+5000
	while room._crossing and Time.get_ticks_msec()<deadline:
		await process_frame
	_check(room._outside and room._active and room._yard.visible and not room._cabin.visible, "大門前往外庭")
	room.queue_free()
	await create_timer(.75).timeout
	print("Orphanage regression: %d failed" % failures)
	quit(1 if failures else 0)


func _check_beds_and_mirror() -> void:
	_check(House.OTHER_BEDS.size() == 2, "主角床以外再放兩張床")
	for bed: Rect2 in House.OTHER_BEDS:
		_check(not room._path_to(Room.HOME_ORIGIN + bed.get_center()).is_empty(), "其餘床位可走上床面")
	_walk_to(Room.MIRROR_STEP + Vector2(0, 16), House.BEDROOM)
	_check(not room._near_mirror(), "離鏡子 16 像素不顯示提示")
	_walk_to(Room.MIRROR_STEP + Vector2(0, 15), House.BEDROOM)
	_check(room._near_mirror(), "距離 15 像素可操作鏡子")
	_walk_to(Room.BEDSIDE, House.BEDROOM)
	var wall := Vector2(Room.MIRROR_STEP.x, Room.HOME_ORIGIN.y + House.WALL_BASE - House.HEEL)
	_walk_to(wall, House.BEDROOM)
	_press_e()
	_check(room._grooming.visible, "緊貼牆面可以按 E 照鏡子")
	room._grooming._finish(false)
	room._player = Vector2(Room.MIRROR.end.x + 5, wall.y)
	_check(room._near_mirror(), "貼牆與鏡框重疊時可操作")
	room._player = wall
	_click(Room.MIRROR.get_center())
	_check(room._grooming.visible and room._player == wall, "貼牆點擊鏡子原地開啟")
	room._grooming._finish(false)
	_walk_to(Room.BEDSIDE, House.BEDROOM)
	var mirror := room._rooms[House.BEDROOM].mirror
	_click(Room.MIRROR.get_center())
	_walk_route()
	_check(room._player == Room.MIRROR_STEP and room._gait.facing == Vector2.UP, "點鏡子會走到鏡前並轉身")
	_check(mirror.reflection.visible and mirror._pose.facing == Vector2.DOWN, "面向鏡子時能看見正面")
	_check(not room._sleep.visible and not room._dialogue.visible, "照鏡子不會叫出對話或睡覺選項")
	var editor := room._grooming
	var look = preload("res://主角造型.gd")
	_check(editor.visible and not room._active, "點鏡子走近後開啟整理儀容")
	editor._activate(1)
	editor._activate(9)
	_check(look.build == 0 and look.hair == 0, "預覽不會先改造型")
	editor._finish(false)
	_check(room._active and look.build == 0 and look.hair == 0, "取消維持原造型")
	_press_e()
	_check(editor.visible, "可從鏡前再次使用")
	editor._activate(1)
	editor._activate(9)
	editor._activate(11)
	_check(room._active and look.build == 1 and look.hair == 7, "確認更新體型與髮型")
	_click(Room.MIRROR.get_center())
	_check(editor.visible and editor.build == 1 and editor.hair == 7, "重開保留已選外觀")
	editor._activate(0)
	var cancel := InputEventKey.new()
	cancel.keycode = KEY_ESCAPE
	cancel.pressed = true
	editor._input(cancel)
	_check(not editor.visible and look.build == 1 and look.hair == 7, "Esc 取消保留已確認的體型與髮型")
	_check(look.PORTRAITS.get_size() == Vector2(1280,384) and look.SPRITES.get_size() == Vector2(256,240), "兩種體型、八款髮型與正背面圖集")
	_walk_to(Room.BEDSIDE, House.BEDROOM)
	_check(not mirror.reflection.visible or mirror.reflection.modulate.a < .05, "離開後倒影淡出")


func _check_closed_bedrooms() -> void:
	_check(room._closed_doors.size() == House.CLOSED_ROOMS.size() + 2, "兩間封閉臥室、院長室東門與餐廳西門")
	var east := room._trim.get_node("院長室東門") as Room.SideDoor
	_walk_to(east.position - Vector2(32,0), House.OFFICE)
	_press_e()
	_check(east.locked and east._rattle > 0 and not east.open_requested, "院長室東門按 E 試鎖")
	east._process(.5)
	_click(east.position)
	_check(east._rattle > 0 and room._waypoints.is_empty(), "院長室門可以點擊試鎖")
	_check(room._path_to(east.position + Vector2(30,0)).is_empty(), "東門不能通往場景外")
	for index in House.CLOSED_ROOMS.size():
		var area: Rect2 = House.CLOSED_ROOMS[index]
		var door: Room.Door = room._closed_doors[index]
		for plan: Dictionary in House.PLANS.values():
			_check(not area.intersects(plan.area), "封閉房間沒有任何室內圖層")
		var south := area.position.y >= House.CROSS_HALL.end.y
		var approach_y := door.gap.position.y - 22 if south else door.gap.end.y + 19
		_walk_to(Vector2(door.position.x, approach_y), House.HALL)
		_check(room._path_to(area.get_center()).is_empty(), "不能尋路到封閉臥室")
		_click(door.position)
		_check(door._rattle > 0, "點上鎖臥室有門閂回饋")
		door._process(.5)
		_check(not door.is_processing(), "門閂靜止時不再更新")
		_press_e()
		_check(door._rattle > 0, "上鎖臥室門前按 E 有回饋")
		_check(room._waypoints.is_empty() and room._active, "點門或按 E 不能穿入，也不會誤入院長室")
		for i in 18:
			room._walk((Vector2.DOWN if south else Vector2.UP) * 4.4)
			door.advance(.025)
		_check(House.location(room._player) == House.HALL and room._house.walkable.has_point(room._player), "鍵盤不能穿過門面")
		_check(door.locked and door.amount == 0.0, "貼著門仍維持關閉")


func _check_narrow_passages() -> void:
	var saved := room._player
	for section: String in House.OPENINGS:
		var gap: Rect2 = House.OPENINGS[section]
		if section == House.KITCHEN: continue
		_check(not room._path_to(gap.get_center()).is_empty(), section + "下床後可尋路至可見門心")
		var door := room._doors[section]
		var side_door := section != House.CLASSROOM
		_check((door is Room.SideDoor) == side_door, section + "門面套用範圍")
		if side_door:
			_check(room._door_hit(section, gap.get_center() + Vector2(24 if section == House.OFFICE else -24,-36)), section + "新門板上緣可點選")
		var approach := gap.position - Vector2(8, 0)
		door.toggle(approach)
		door.advance(1.0)
		var center := House.passage_center(section)
		var extent := 95.0 if section == House.CLASSROOM else 36.0
		for side: float in [-1.0, 1.0]:
			var axis: Vector2 = House.ENTRY_DIRECTION[section] * side
			_check(room._door_hit(section, gap.get_center() + axis.orthogonal() * 34.0), section + "保留原有點選範圍")
			for offset: float in [-20.0, 20.0]:
				room._player = center - axis * extent + axis.orthogonal() * offset
				for i in 65:
					var prev := room._player
					room._walk(axis * 4.4)
					_check(prev.distance_to(room._player) <= 4.401, section + "貼門框時不加速")
					if (room._player - center).dot(axis) >= extent - 5:
						break
				_check((room._player - center).dot(axis) >= extent - 5, section + "擦著門框可以穿過")
			if section != House.CLASSROOM:
				room._player = center - axis * 34 - axis.orthogonal() * 12
				for i in 17:
					room._walk(axis * 4.0 + axis.orthogonal() * 1.4)
				_check((room._player - center).dot(axis) > 32, section + "斜走通過側門")
		door.toggle(approach)
		door.advance(2.0)
	room._player = saved


func _check_edges_and_doors() -> void:
	_check_narrow_passages()
	var home_back := House.HOME.position.y + House.WALL_BASE - House.HEEL
	var near_wall := Vector2(Room.MIRROR_STEP.x, home_back)
	_check(room._clear_walk(near_wall + Vector2.DOWN * 60, near_wall), "能貼近後牆")
	_check(not room._clear_walk(near_wall, near_wall + Vector2.UP), "不能穿過後牆")
	var left := House.HOME.position.x + House.OUTER_EDGE + House.HALF_WIDTH
	var before := room._player
	room._player = Vector2(left + 3, 240)
	room._walk(Vector2(-7, 5))
	_check(absf(room._player.x - left) < .15 and room._player.y == 245, "斜向碰牆能貼牆滑動")
	room._player = before
	for section: String in House.OPENINGS:
		var gap: Rect2 = House.OPENINGS[section]
		var door: Room.Door = room._doors[section]
		if section == House.KITCHEN:
			_check(door.locked and not room._rooms[section].visible,"未接任務廚房上鎖且隱藏")
			continue
		var axis: Vector2 = House.ENTRY_DIRECTION[section]
		for side: float in [-1, 1]:
			_check(door.amount == 0.0, section + "門平常關閉")
			var edge := gap.get_center() + axis * side * absf(gap.size.dot(axis)) * .5
			var nearby := edge + axis * side * 24.0
			door.toggle(edge + axis * side * 25.0)
			door.advance(1.0)
			_check(door.amount == 0.0, section + "距離 25 像素不能開門")
			door.toggle(nearby)
			door.advance(Room.Door.OPEN_TIME * .5)
			_check(door.amount > 0 and door.amount < 1 and door.blocks(nearby, gap.get_center()), section + "門未開完不能穿越")
			_check(door.prompt_anchor().y + 19 < door.position.y - (44 if door is Room.SideDoor else door.depth * .5), section + "提示不擋門面")
			door.advance(1.0)
			_check(door.amount == 1.0, section + "距離 24 像素可以開門")
			door.toggle(gap.get_center())
			door.advance(10.0)
			_check(door.amount == 1.0, section + "站在門洞內不會被夾住")
			door.toggle(nearby)
			_check(door.blocks(nearby, gap.get_center()), section + "開始關閉便停止通行")
			door.advance(1.0)
			_check(door.amount == 0.0, section + "按第二次才關閉")
	_check(room._doors.has("大門"), "大門有門板")
	for section: String in House.PLANS:
		var plan: Dictionary = House.PLANS[section]
		if plan.has("plant"):
			var plant: Vector2 = plan.area.position + plan.plant
			_check(not room._clear_walk(plant + Vector2.DOWN * 30, plant - Vector2.DOWN * 11), section + "盆栽有碰撞")
	var office: Dictionary = House.PLANS[House.OFFICE]
	var bureau: Vector2 = office.area.position + office.fixtures[0][1].position
	_check(room._clear_walk(bureau + Vector2(-24, -12), bureau + Vector2(30, -12)), "能沿院長室桌側繞到椅旁")
	_check(not room._clear_walk(bureau + Vector2(30, -12), bureau + Vector2(85, -12)), "椅背擋住後方通道")
	_check(room._clear_walk(bureau + Vector2(5, 79), bureau + Vector2(165, 79)), "腳底能貼近書桌正面")
	_check(not room._clear_walk(bureau + Vector2(55, 79), bureau + Vector2(55, 75)), "書桌正面不穿透")


func _check_gait() -> void:
	var pose := Room.Gait.new()
	const DT := 1.0 / 60.0
	const Look = Room.Gait.Appearance
	for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2(1,1).normalized(), Vector2(-1,-1).normalized()]:
		_check(Look.is_profile(dir), "橫向、斜向使用同向鞋尖")
	_check(not Look.is_profile(Vector2.UP) and not Look.is_profile(Vector2.DOWN), "直走保留正背面")
	for side in [-1.0, 1.0]:
		var before := Look.ankle(side, side, 0.0, 0.0)
		var after := Look.ankle(side, -side, 0.0, 0.0)
		var raised := Look.ankle(side, 0.0, side, 0.0)
		var planted := Look.ankle(-side, 0.0, side, 0.0)
		_check(before.x < planted.x and after.x > planted.x, "兩腳輪流跨過支撐腳")
		_check(absf(raised.x - planted.x) < 1.0 and raised.y < planted.y - 2.0, "交錯時屈膝抬腳")
	_check(Look.ankle(1,0,0,0).distance_to(Look.ankle(-1,0,0,0)) < 3.0, "停穩時收腳")
	var reverse := Room.Gait.new()
	for i in 40: reverse.advance(Vector2.RIGHT * 3.0, DT)
	for i in 3:
		reverse.advance(Vector2.LEFT * 3.0, DT)
		_check(Look.is_profile(reverse.facing), "水平折返不閃出正背面")
	_check(reverse.facing == Vector2.LEFT, "折返後確實面向左側")
	for i in 8:
		pose.advance(Vector2.RIGHT * 3.0, DT)
	_check(pose.weight > 0 and pose.weight < .3, "起步不到一步時擺幅保持輕微")
	var peak := 0.0
	for i in 24:
		pose.advance(Vector2.RIGHT * 3.0, DT)
		peak = maxf(peak, -pose.body_shift().y)
	_check(is_equal_approx(pose.weight, 1.0) and peak >= .5 and peak <= 1.0, "第二步後充分抬身")
	for i in 12:
		if pose.advance(Vector2.RIGHT * 3.0, DT): break
	_check(pose.compression > .0 and pose.body_shift().y > .0, "接地時靴底與身體略微下沉")
	for i in 3: pose.advance(Vector2.RIGHT * 3.0, DT)
	_check(is_zero_approx(pose.compression), "落腳緩衝在下一步前收回")
	pose.advance(Vector2.DOWN * 3.0, DT)
	_check(pose.motion == Vector2.DOWN and pose.facing == Vector2.RIGHT, "轉向腳先行，肩膀延遲")
	pose.advance(Vector2.DOWN * 3.0, DT)
	_check(pose.facing.y > 0, "肩膀第二幀開始跟隨")
	pose.advance(Vector2.ZERO, .06)
	_check(pose.lean > 0.0, "停步短暫前傾")
	pose.advance(Vector2.ZERO, .20)
	_check(pose.body_shift().is_zero_approx() and is_zero_approx(pose.lean), "停穩後回正")
	for start: float in [0.0, PI]:
		var early := absf(Room.Gait.foot_lift(start + PI * .25))
		var late := absf(Room.Gait.foot_lift(start + PI * .75))
		_check(early > late and is_zero_approx(Room.Gait.foot_lift(start)), "雙腳提早抬起，接地點不變")
	for frames in [40, 80, 120]:
		var gait := Room.Gait.new()
		var contacts := 0
		var expected := 22.5
		var step := Room.MOVE_SPEED / float(frames)
		var dt := step / Room.MOVE_SPEED
		for i in ceili(450.0 / step):
			if gait.advance(Vector2.UP * step, dt):
				contacts += 1
				var error := (i + 1) * step - expected
				_check(error >= -.001 and error <= step + .001, "音效對應落腳時機")
				expected += Room.Gait.STRIDES[contacts % Room.Gait.STRIDES.size()]
		_check(contacts == 10 and gait.facing.is_equal_approx(Vector2.UP), "不同幀率下步數一致，往上走顯示背影")
		gait.advance(Vector2.DOWN * step, dt)
		_check(gait.weight < 1.0, "急轉時收小步幅")
		for i in frames / 2:
			gait.advance(Vector2.DOWN * step, dt)
		_check(is_equal_approx(gait.weight, 1.0), "轉身後恢復步幅")
		gait.advance(Vector2.ZERO, .025)
		_check(gait.weight > .9 and gait.weight < 1, "剛停步仍保留少量慣性")
		for i in 15:
			_check(not gait.advance(Vector2.ZERO, .016), "撞牆或靜止時不發出腳步聲")
		_check(gait.weight == 0.0, "停止後雙腳著地")
		gait.advance(Vector2.LEFT * step, dt)
		_check(gait.facing.x < 0 and gait.facing.y > 0, "轉向經過斜側身")


func _check_walk_speed() -> void:
	var walker := WalkRoom.new()
	var game := Game.new()
	walker.theme = game._make_theme()
	game.free()
	walker.size = Vector2(1280, 720)
	root.add_child(walker)
	walker.set_active(true)
	walker._seated = false
	walker._dismount = 1.0
	walker._walk_released = true
	var start := Vector2(910, 565)
	walker._player = start
	walker.input = Vector2.RIGHT
	walker._waypoints.append(start + Vector2(50, 0))
	walker._dizzy.countdown = .01
	walker._process(.1)
	_check(walker._dizzy.visible and walker._waypoints.is_empty(), "暈眩取消點地路線")
	walker._process(2.4)
	_check(walker._player == start, "暈眩時按住方向也不能移動")
	walker._process(.25)
	_check(not walker._dizzy.visible and walker._player.x > start.x, "暈眩結束後恢復移動")
	walker._dizzy.countdown = INF
	var gear := walker.people.loadout
	gear.life.started = true
	gear.receive_gifts({"bread": 6})
	for fps in [5, 10, 15, 20, 30, 60]:
		var dt := 1.0 / float(fps)
		walker._player = start
		walker.input = Vector2.RIGHT
		for i in fps:
			walker._process(dt)
		var walked := walker._player.x - start.x
		_check(absf(walked - Room.MOVE_SPEED) < .02, "鍵盤走速 %d FPS %f" % [fps, walked])
		walker.input = Vector2.ZERO
		walker._player = start
		walker._waypoints = PackedVector2Array([start, start + Vector2(31, 0), start + Vector2(31, 27), start + Vector2(200, 27)])
		for i in fps:
			walker._process(dt)
		_check(walker._player.distance_to(start + Vector2(149, 27)) < .02, "點擊轉彎不丟距離 %d FPS" % fps)
		walker._waypoints.clear()
		walker.input = Vector2.RIGHT
		walker._player = start
		_check(gear.life.begin(walker._bag_model, gear.BAG_START), "開始進食")
		gear.life.meal_time = 1.55
		for i in fps:
			walker._process(dt)
		_check(absf(walker._player.x - start.x - Room.MOVE_SPEED * .775) < .02, "進食剩 0.45 秒 %d FPS" % fps)
		print("FPS ", fps, " walk ", walked, " meal ", walker._player.x - start.x)
		walker._player = Room.DOOR.get_center() - Vector2(70, 0)
		for i in fps:
			walker._process(dt)
		_check(House.location(walker._player) == House.BEDROOM, "不可穿過關門 %d FPS" % fps)
	walker.free()


func _wait_for_door() -> void:
	for frame in 20:
		room._process(.025)


func _walk_to(point: Vector2, expected: String) -> void:
	crossed.clear()
	for attempt in 3:
		_click(point)
		_walk_route()
		if room._player.distance_to(point) < .1:
			break
		_press_e()
		_wait_for_door()
	_check(room._player.distance_to(point) < .1 and House.location(room._player) == expected, "抵達" + expected + str(point))


func _click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = room._cabin.transform * point
	event.pressed = true
	room._gui_input(event)


func _press_e() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_E
	event.pressed = true
	room._unhandled_key_input(event)


func _walk_route() -> void:
	for i in 600:
		if room._waypoints.is_empty() or not room._active:
			break
		var from := room._player
		var before := room._cabin.position
		room._process(.025)
		if not crossed.has(House.location(room._player)):
			crossed.append(House.location(room._player))
		_check(room._clear_walk(from, room._player), "路徑不穿牆")
		for section: String in House.OPENINGS:
			var threshold: Rect2 = House.OPENINGS[section]
			if threshold.has_point(room._player):
				_check(room._doors[section].amount == 1.0, section + "通過時門板已完全打開")
		_check(from.distance_to(room._player) < Room.MOVE_SPEED * .025 + .01, "沒有傳送")
		_check(room._cabin.modulate.a == 1 and before.distance_to(room._cabin.position) < 16, "鏡頭沒有黑屏或跳接")
	_check(room._waypoints.is_empty(), "走完指定路徑")


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		if failures < 10:
			push_error(detail)
