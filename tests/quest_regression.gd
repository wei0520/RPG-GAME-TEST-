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
			for i in range(1 if full else 4):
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
	_check(book.at_step(id,0) and not director.quest_marker,"接取後驚嘆號消失")
	_check(book.definitions[id].kind == "主線" and room._tracker.visible and room._tracker.ids == [id],"常駐主線")
	_check(room._tracker.mouse_filter == Control.MOUSE_FILTER_IGNORE,"不阻擋場景")
	_check(room._notice.text.contains("接取主線"),"接取主線提示")
	var clean := Gear.Icons.icon(Gear.Icons.CLEAN_KNIVES)
	var worn := Gear.Icons.icon(Gear.Icons.KNIVES)
	_check(clean != null and worn != null and clean != worn and clean.get_size()==worn.get_size(),"新舊刀具圖示")
	_key(room,KEY_B)
	_check(not room._tracker.visible,"背包不疊追蹤")
	_key(room,KEY_B)
	_check(room._tracker.visible,"背包關閉恢復追蹤")
	room._player = Vector2(453,551)
	_check(room._near_knives() and room._clear_walk(room._player,Vector2(493,585)), "能沿餐桌右側取刀")
	gear.receive_gifts({"bread":1})
	room._take_knives()
	_check(book.at_step(id,0),"滿包保留進度")
	gear.remove_from_bag(cell,1)
	_key(room,KEY_E)
	room._take_knives()
	var item = gear.item_at(cell)
	_check(book.at_step(id,1) and item != null and item.amount == 1 and item.item_id == Gear.Icons.KNIVES,"只取一次")
	_check(gear.drop(cell,1,&"孤兒院",room._player,room._player)==null,"禁止丟棄")
	_key(room,KEY_J)
	_check(not room._tracker.visible and room._journal.visible and room._journal.selected == id and not room._active,"開啟任務本")
	room._journal._close()
	_check(room._active and room._tracker.visible,"關閉任務本恢復追蹤")
	book.definitions["test"] = {"kind":"支線","steps":[["a","b"]],"limit":2,"ends":5,"abandon":true,"retry":true}
	_check(book.accept("test",gear) and book.finish("test","放棄") and book.accept("test",gear),"可放棄重接")
	_check(room._tracker.ids.size() == 2 and room._pickups._start_y() > room._tracker.get_rect().end.y, "雙任務不遮住取得通知")
	book.tick(3)
	_check(book.entries.test.state == "逾期" and book.at_step(id,1),"限時與無期限分離")
	book.entries.erase("test")
	_check(not book.available("test",5),"未接取亦過期")
	_check(book.finish(id) and not room._tracker.visible, "完成後不再追蹤")
	game.queue_free()
	await process_frame
	print("Quest regression: %d failed" % failed)
	quit(int(failed > 0))

func _key(room, code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	room._input(event)
