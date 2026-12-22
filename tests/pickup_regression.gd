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
	var full := Game.People.new()
	for i in full.loadout.bag_capacity():
		full.loadout.store(Gear.Item.new("測試", Gear.Slot.HEAD))
	var flow := Room.Flow.new(director.profile, full, "旅人", "送行")
	while not flow.line.has("贈禮"):
		if not flow.options().is_empty(): flow.answer(0)
		elif not flow.advance(): break
	_check(not flow.advance() and not flow.quest_notice.is_empty() and full.gifts.is_empty()
		and not full.completed("002", "送行"), "滿包不會漏發贈禮或完成送行")
	full.loadout.remove_from_bag(Gear.BAG_START, 1)
	_check(flow.advance() and full.loadout.silver == 50 and full.loadout.item_at(Gear.BAG_START).amount == 3, "騰出空間可領取整份贈禮")
	director.player_entered()
	director._process(2.0)
	room._seated = false
	room._dismount = 1.0
	room._player = director.at + Vector2(0, 32)
	room._focus = room._player - Vector2(0, 39)
	room._place_camera(Vector3.ZERO)
	room.set_active(true)
	var panel := room._pickups
	_check(panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "通知不可攔截操作")
	_check(room._near_npc() == director and not director.quest_marker, "首次送行前無任務驚嘆號")
	room._speak(director, director.talk_event(room.people))
	var chat := room._dialogue
	for i in 4:
		chat._finish_line()
		chat._advance()
	_check(chat._choices.visible and chat._flow.options().size() == 1, "保留唯一選項")
	chat._choose(0)
	for i in 4:
		chat._finish_line()
		chat._advance()
	chat._finish_line()
	_check(chat._body.text.contains("這個你收下吧") and game.people.gifts.is_empty(), "交付前不發獎")
	chat._advance()
	var gift := chat._gift
	_check(not game.people.loadout.life.started, "展示贈禮時尚未起算")
	_check(gift.visible and not chat.is_processing(), "收起對話，展示贈禮")
	gift._process(.42)
	chat._advance()
	_check(gift._shown == 1 and not gift._leaving and game.people.gifts.is_empty(), "提前確認不會誤領")
	gift._process(1.1)
	_check(gift._shown == 2 and panel.rows.is_empty(), "兩件物品展示完畢，尚未跳出側欄")
	chat._advance()
	chat._advance()
	gift._process(.4)
	_check(not gift.visible and chat._body.text.contains("真是辛苦你了"), "連按只收下一次，恢復原對話")
	chat._finish_line()
	_check(game.people.gifts.get(&"silver") == 50 and game.people.gifts.get(&"bread") == 3, "贈禮入帳")
	panel._process(.2)
	panel._process(.3)
	_check(panel.rows.size() == 2 and panel.rows[0].amount == 50 and panel.rows[1].amount == 3, "兩項依序出現")
	for i in 3:
		chat._finish_line()
		chat._advance()
	_check(room._active and not chat.visible and chat._flow.event == "送行", "送行結束恢復自由操作")
	_check(director.quest_marker and room._near_npc() == director and game.people.loadout.quests.entries.is_empty(), "只提示可接，未自動接取")
	var interact := InputEventKey.new()
	interact.keycode = KEY_E
	interact.pressed = true
	room._unhandled_key_input(interact)
	_check(chat.visible and chat._flow.event == "換刀" and not director.quest_marker, "再次主動交談才詢問委託")
	chat._finish_line()
	chat._advance()
	chat._choose(0)
	for i in 2:
		chat._finish_line()
		chat._advance()
	chat._choose(0)
	for i in 5:
		chat._finish_line()
		chat._advance()
	_check(room._near_npc() == null and room._active, "送行只出現一次")
	game.people.grant_once("002", "送行", 7, {"silver": 50, "bread": 3})
	_check(game.people.gifts[&"silver"] == 50 and game.people.gifts[&"bread"] == 3, "相同贈禮不可重領")
	_check(game.people.loadout.life.started and game.people.loadout.life.spent == 0, "院長對話結束才起算")
	_test_feed(panel)
	room._open_bag()
	var saved := game.people.loadout
	var first := Gear.BAG_START
	var moved := first + 7
	var bread := saved.item_at(first)
	_check(room._bag._gear == saved and saved.move(first, moved), "孤兒院調整物品位置")
	room._close_bag()
	# 模擬支出與消耗，不能從歷史贈禮倒推現有數量。
	bread.amount -= 1
	saved.silver -= 12
	game.people.grant_once("002", "另一次贈禮", 0, {"silver": 5, "bread": 1})
	game.people.grant_once("002", "另一次贈禮", 0, {"silver": 5, "bread": 1})
	room._open_bag()
	_check(room._bag._gear == saved and saved.silver == 43 and saved.item_at(moved) == bread
		and bread.amount == 3 and saved.item_at(first) == null, "新贈禮只增加一次，未重排或重置")
	room._close_bag()
	game.show_creation()
	var selection := game.view as Game.Creation
	selection._name.hide()
	selection._weapon_area.show()
	selection._enable_weapon_page()
	selection._show_weapon(Game.Encounter.Weapon.STAFF)
	selection._continue.pressed.emit()
	await process_frame
	_check(game.screen == "prologue_end" and not game.has_node("LessonTransition")
		and not game.view.has_node("Battlefield"), "確認武器後停在序章結尾")
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_B
	root.push_input(key, true)
	_check(game._inventory.visible and game._inventory._gear == saved and saved.silver == 43
		and saved.item_at(moved) == bread and bread.amount == 3, "跨場景按 B 查看餘額與原位置")
	key.physical_keycode = KEY_ESCAPE
	root.push_input(key, true)
	_check(not game._inventory.visible, "結尾可關閉物品欄")
	game._inventory_button.pressed.emit()
	_check(game._inventory.visible and game.encounter.weapon == Game.Encounter.Weapon.STAFF,
		"按鈕可開啟背包且已持杖")
	game._inventory.close_requested.emit()
	game.encounter.durability = 31
	game.start_forest()
	_check(game.encounter.loadout == saved and game.encounter.durability == 31
		and saved.bag_used() == 1, "重建場景不重發武器、不修復耐久")
	game.show_title()
	_check(game.people.loadout != saved and game.people.loadout.bag_used() == 0
		and game.people.loadout.silver == 0, "新旅程獨立")
	game.people.grant_once("002", "送行", 7, {"silver": 50, "bread": 3})
	game.start_forest()
	game._toggle_inventory()
	var gear := game.encounter.loadout
	var cell := Gear.BAG_START
	_check(gear.silver == 50 and gear.bag_used() == 1 and gear.item_at(cell).amount == 3, "贈禮保留到林地")
	_check(not gear.can_move(cell, Gear.Slot.WEAPON) and gear.can_move(cell, cell + 1), "麵包只能在背包間移動")
	var wallet = game._inventory._wallet
	_check([wallet[0].text, wallet[1].text, wallet[2].text] == ["0", "50", "0"], "錢包顯示正確")
	game._inventory._select(cell)
	_check(game._inventory._cell_names[cell].text == "3" and game._inventory._detail_title.text == "麵包", "背包顯示正確")
	var bag = game._inventory
	await process_frame
	_check(not game.field_dock.visible and not game._player_profile.visible, "開啟背包時隱藏戰鬥介面")
	_check(gear.resize_bag(32) and bag._cells.size() == cell + 32, "擴充含未滿列")
	await process_frame
	await process_frame
	var mouse := InputEventMouseMotion.new()
	mouse.position = bag._cells[cell].get_global_rect().get_center()
	mouse.global_position = mouse.position
	root.push_input(mouse, true)
	_check(bag._card.visible and bag._detail_kind.text == "食物" and bag._flavor.visible and bag._flavor.text.contains("麥香")
		and bag._detail_stats.text.ends_with("數量\t3") and not bag._detail_stats.text.contains("院長"), "麵包顯示通用食物說明與數量")
	var wheel := InputEventMouseButton.new()
	wheel.position = mouse.position
	wheel.global_position = mouse.position
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.factor = 1
	root.push_input(wheel, true)
	await process_frame
	_check(bag._scroll.scroll_vertical > 0, "滑鼠在物品上可捲動")
	var last := cell + 31
	bag._move_item(cell, last)
	await process_frame
	await process_frame
	bag._inspect(last)
	_check(bag._card.visible and bag._card.position.y < 450 and gear.item_at(last).amount == 3, "末列向上顯示")
	_check(gear.resize_bag(10) and gear.item_at(cell).amount == 3 and bag._cells.size() == cell + 10, "縮減時保留麵包")
	_check(gear.resize_bag(15), "再度擴充")
	for i in 10:
		gear.store(Gear.Item.new("測試", Gear.Slot.HEAD))
	_check(not gear.resize_bag(10) and gear.bag_capacity() == 15 and gear.bag_used() == 11, "物品過多拒絕縮減")
	game._toggle_inventory()
	_check(game.field_dock.visible and game._player_profile.visible, "關閉背包恢復介面")
	game.show_title()
	_check(game.people.gifts.is_empty(), "新旅程清空贈禮")
	game.queue_free()
	await create_timer(.8).timeout
	print("Pickup regression: %d failed" % failed)
	quit(int(failed > 0))


func _test_feed(panel: Pickups) -> void:
	panel.push(&"silver", 2)
	panel.push(&"wolf_fang", 1)
	panel.push(&"test", 1)
	panel.push(&"test", 2)
	panel.push(&"bread", 0)
	_check(panel.rows.size() == 3 and panel.rows[0].amount == 52 and panel.waiting.size() == 1, "合併與排隊")
	panel._process(4)
	_check(panel.rows.size() == 1 and panel.rows[0].amount == 3, "排隊期間合併")
	panel._process(4)
	_check(panel.rows.is_empty() and not panel.is_processing(), "結束後停止更新")
