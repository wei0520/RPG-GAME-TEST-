extends SceneTree

const Game = preload("res://遊戲流程.gd")
const Room = preload("res://序章木屋.gd")
const Gear = preload("res://裝備配置.gd")
const Pickups = preload("res://共用/取得通知.gd")
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failed += 1
		push_error(detail)


func _run() -> void:
	var game := Game.new()
	root.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var room := Room.new()
	room.people = game.people
	game._replace_view("creation", room)
	var director = room._roster.actors["002"]
	director.player_entered()
	director._process(2.0)
	room._seated = false
	room._dismount = 1.0
	room._player = director.at + Vector2(0, 32)
	room._focus = room._player - Vector2(0, 39)
	room._place_camera(Vector3.ZERO)
	room.set_active(true)
	var gear = game.people.loadout
	var book = gear.quests
	var id = book.KNIVES
	game.people.complete("002","送行",0)
	room._refresh_offers()
	for i in gear.bag_capacity() - 1:
		gear.store(Gear.Item.new("test",Gear.Slot.BAG_ONLY))
	var cell = gear.first_bag_space()
	var chat = room._dialogue
	for choice in [2,1,0,0]:
		_check(room._doors[Room.House.KITCHEN].locked and not room._rooms[Room.House.KITCHEN].visible, "正式接取前廚房保持上鎖")
		_check(room._near_npc() == director and director.quest_marker, "婉拒或滿包保留驚嘆號")
		_check(room._roster.clicked(director.at + Vector2(0,-39)) == director, "可點選驚嘆號")
		room._speak(director,director.talk_event(game.people))
		chat._finish_line()
		chat._advance()
		_check(chat._flow.options()[0]["文字"] == "主線任務：老舊的刀具","第一層主線")
		if choice == 2:
			chat._choose(1)
			_check(not chat.visible and room._active and book.entries.is_empty(),"沒什麼事直接離開")
			continue
		chat._choose(0)
		for i in 2:
			chat._finish_line()
			chat._advance()
		chat._choose(choice)
		if choice == 0:
			var full: bool = gear.first_bag_space() < 0
			if full: _check(chat._body.text.contains("騰個空位"),"滿包時院長提醒")
			for i in range(1 if full else 5):
				if i == 2: _check(chat._body.text.contains("廚房的砧板"),"院長說明正確的取刀地點")
				_check(book.entries.is_empty() and chat.visible,"說明結束才接取")
				chat._finish_line()
				chat._advance()
		_check(not chat.visible and room._active,"恢復操作")
		if choice == 1:
			_check(book.entries.is_empty(),"婉拒不接取")
			gear.receive_gifts({"bread":1})
		elif gear.first_bag_space() < 0:
			_check(book.entries.is_empty(),"滿包不接取")
			gear.remove_from_bag(cell,1)
	var west = room._doors[Room.House.KITCHEN]
	_check(not west.locked and west.open_requested and room._rooms[Room.House.KITCHEN].visible,"廚房開放")
	west.advance(.4)
	room._player = Vector2(40,537)
	_check(room._clear_walk(room._player,Vector2(-50,537)) and not room._path_to(Vector2(-84,537)).is_empty(),"可走入廚房")
	_check(not room._clear_walk(Vector2(40,500),Vector2(-50,500)),"不能穿牆")
	_check(book.at_step(id,0) and not director.quest_marker,"接取後驚嘆號消失")
	_check(book.definitions[id].kind == "主線" and room._tracker.visible and room._tracker.ids == [id],"常駐主線")
	var tracker := room._tracker
	_check(tracker._goal(id).contains("廚房") and not tracker.is_processing(), "初次接取直接顯示廚房，不播放完成提示")
	_check(room._tracker.mouse_filter == Control.MOUSE_FILTER_IGNORE,"不阻擋場景")
	_check(room._notice.text.contains("接取主線"),"接取主線提示")
	var clean := Gear.Icons.icon(Gear.Icons.CLEAN_KNIVES)
	var worn := Gear.Icons.icon(Gear.Icons.KNIVES)
	_check(clean != null and worn != null and clean != worn and clean.get_size()==worn.get_size(),"新舊刀具圖示")
	_key(room,KEY_B)
	_check(not room._tracker.visible,"背包不疊追蹤")
	_key(room,KEY_B)
	_check(room._tracker.visible,"背包關閉恢復追蹤")
	room._player = room.KNIFE_POS + Vector2(63,0)
	room._take_knives()
	_check(not room._near_knives() and book.at_step(id,0),"距離超過 62 不顯示提示或拾取")
	room._player = Vector2(453,551)
	_key(room,KEY_E)
	_check(not room._near_knives() and book.at_step(id,0),"餐桌舊位置已不能取刀")
	_check(book.definitions[id].steps[0][0].contains("廚房"),"追蹤欄指向廚房")
	# 從餐桌右側出發，繞過餐桌、走過西門，再到砧板旁，不切換場景。
	var destination := Room.KNIFE_POS + Vector2(54,0)
	room._waypoints = room._path_to(destination)
	_check(not room._waypoints.is_empty(), "能從餐廳尋路到備餐檯")
	for frame in 260:
		if room._waypoints.is_empty(): break
		var before := room._player
		room._process(.025)
		_check(room._clear_walk(before,room._player), "進廚房時不穿牆或穿過家具")
	_check(room._player.distance_to(destination) < 1.0 and room._near_knives(),"走到廚房砧板旁能取刀")
	_check(not room._clear_walk(destination,Room.KNIFE_POS),"工作檯阻擋移動")
	gear.receive_gifts({"bread":1})
	var click := InputEventMouseButton.new()
	click.position = room._cabin.transform * Room.KNIFE_POS
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	room._gui_input(click)
	_check(room._notice.text.contains("背包已滿") and book.at_step(id,0),"點擊菜刀時滿包保留進度")
	_check(tracker._goal(id).contains("廚房") and not tracker.is_processing(), "取刀失敗不閃光")
	gear.remove_from_bag(cell,1)
	_key(room,KEY_E)
	room._take_knives()
	_check(not room._near_knives() and book.definitions[id].steps[1][0].contains("鐵匠鋪"),"取刀後移除提示，改追蹤鐵匠鋪")
	var item = gear.item_at(cell)
	_check(book.at_step(id,1) and item != null and item.amount == 1 and item.item_id == Gear.Icons.KNIVES,"只取一次")
	_check(tracker.is_processing() and tracker._goal(id).contains("廚房"), "取刀入袋後，完成演出保留上一個目標")
	for pulse in 2:
		tracker._process(tracker.PULSE_TIME)
		_check(tracker._goal(id).contains("廚房") and room._active, "兩次亮起期間仍可移動，沒有提前換字")
	tracker._process(tracker.SWITCH_AT - 2 * tracker.PULSE_TIME + .01)
	_check(tracker._goal(id).contains("鐵匠鋪"), "完成後轉為鐵匠鋪目標")
	tracker._process(.35)
	_check(not tracker.is_processing() and tracker._goal(id).contains("鐵匠鋪"), "淡入後停止重繪")
	_check(room._bag._item_kind(item) == "任務道具","菜刀分類")
	_check(gear.drop(cell,1,&"孤兒院",room._player,room._player)==null,"禁止丟棄")
	_key(room,KEY_J)
	_check(not room._tracker.visible and room._journal.visible and room._journal.selected == id and not room._active,"開啟任務本")
	room._journal._close()
	_check(room._active and room._tracker.visible,"關閉任務本恢復追蹤")
	var start_time: float = gear.life.now
	book.definitions["test"] = {"kind":"支線","steps":[["a","b"]],"limit":2,"ends":start_time + 5,"abandon":true,"retry":true}
	_check(book.accept("test",gear) and book.finish("test","放棄") and book.accept("test",gear),"可放棄重接")
	_check(room._tracker.ids.size() == 2 and room._pickups._start_y() > room._tracker.get_rect().end.y, "雙任務不遮住取得通知")
	book.definitions.test.steps.append(["c", "d"])
	_check(book.advance("test",0) and tracker._goal("test") == "a" and tracker._goal(id).contains("鐵匠鋪"), "雙任務只讓更新的一列閃光")
	_key(room,KEY_J)
	room._journal._close()
	_check(tracker._goal("test") == "c" and not tracker.is_processing(), "中途查閱任務本後不重播舊目標")
	book.tick(start_time + 3)
	_check(book.entries.test.state == "逾期" and book.at_step(id,1),"限時與無期限分離")
	book.entries.erase("test")
	_check(not book.available("test",start_time + 5),"未接取亦過期")
	_check(book.finish(id) and not room._tracker.visible, "完成後不再追蹤")
	game.queue_free()
	# 等待音訊執行緒回收走路測試播放的腳步聲。
	await create_timer(.35).timeout
	print("Quest regression: %d failed" % failed)
	quit(int(failed > 0))

func _key(room, code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	room._input(event)
