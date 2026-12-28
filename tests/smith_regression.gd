extends SceneTree
const Room = preload("res://序章木屋.gd")
const Gear = preload("res://裝備配置.gd")
var failures := 0


func _initialize(): run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


# 後續操作依賴的前置條件失敗時，必須同步停止測試流程。
func _require(ok: bool, detail: String) -> bool:
	if not ok:
		push_error(detail)
		quit(1)
	return ok


func run():
	Engine.time_scale = 3.0
	var room := Room.new()
	room.theme = Room.Ui.build()
	root.add_child(room)
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room._seated = false
	room._dismount = 1.0
	room._player = Room.House.GATE_STEP
	room.set_active(true)
	var gear := room.people.loadout
	var id := gear.quests.KNIVES
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	if not _require(gear.quests.accept(id,gear), "無法接取老舊的刀具"):
		return
	room._unhandled_key_input(key)
	var deadline := Time.get_ticks_msec() + 15000
	while room._crossing:
		if not _require(Time.get_ticks_msec() < deadline, "離開孤兒院逾時"):
			return
		await process_frame
	if not _require(room._outside and is_instance_valid(room._yard), "未進入村莊"):
		return
	var yard := room._yard
	room._player = yard.forge_at
	room._focus = room._player
	yard.camera(room.size,room._player,Room.WALK_ZOOM)
	yard.follow(room._player)
	var chat := room._dialogue
	room._unhandled_key_input(key)
	if not _require(chat.visible and chat._flow != null and chat._flow.options().size()==5, "首次交談應有五個選項"):
		return
	chat._choose(1)
	_check(chat._flow != null and chat._flow.event=="購買", "選購裝備未進入購買對話")
	chat._close()
	room._talk_smith()
	if not _require(chat._flow != null and chat._flow.options().size() == 5, "無法選擇離開"):
		return
	chat._choose(4)
	_check(room._active, "離開對話後操作未恢復")

	room._talk_smith()
	if not _require(chat._flow != null and chat._flow.options().size()==5, "未帶菜刀時缺少主線選項"):
		return
	chat._choose(0)
	_check(chat._flow != null and chat._flow.event=="缺刀", "未帶菜刀時未提示取刀")
	chat._close()
	if not _require(gear.receive_gifts({Gear.Icons.KNIVES:1}) and gear.quests.advance(id,0), "未能取得舊菜刀或推進任務"):
		return
	for slot in range(gear.bag_capacity()-1):
		gear.store(Gear.Item.new("測試裝備",Gear.Slot.HEAD))
	if not _require(gear.bag_used()==gear.bag_capacity(), "未建立背包已滿的測試條件"):
		return
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = yard.transform*(yard.forge_at-Vector2(0,80))
	room._gui_input(click)
	if not _require(chat.visible, "點擊鐵匠未開啟對話"):
		return
	chat._finish_line()
	chat._advance()
	if not _require(chat._choices.visible, "未顯示交談選項"):
		return
	chat._choose(0)
	for i in 4: chat._next_line()
	if not _require(chat.advance_locked and gear.has_old_knife(), "磨刀期間應鎖定對話並保留舊刀"):
		return
	chat._close()
	if not _require(gear.has_old_knife() and room._active, "中途關閉對話應保留舊刀並恢復操作"):
		return
	room._talk_smith()
	if not _require(chat._flow != null and chat._flow.options().size() == 5, "無法重新交刀"):
		return
	chat._choose(0)
	for i in 4: chat._next_line()
	await create_timer(2.4).timeout
	if not _require(not chat.advance_locked, "磨刀完成後未解除鎖定"):
		return
	chat._next_line()
	await create_timer(.8).timeout
	chat._next_line()
	if not _require(gear.quests.entries.has(id) and gear.quests.entries[id].state=="已完成" and not gear.has_old_knife(), "任務未完成或舊菜刀仍在背包"):
		return
	if not _require(gear.item_at(Gear.BAG_START) != null and gear.item_at(Gear.BAG_START).item_id==Gear.Icons.CLEAN_KNIVES, "首格未換成全新菜刀"):
		return
	_check(not gear.sharpen_knife(), "不應重複磨刀")
	_check(gear.bag_used()==gear.bag_capacity() and gear.silver==0, "換刀後背包數量或銀幣有誤")
	_check(not gear.item_at(Gear.BAG_START).can_drop, "新菜刀不應允許丟棄")
	_check(not room._tracker.visible, "任務完成後追蹤仍顯示")
	chat._next_line()
	chat._next_line()
	room._talk_smith()
	_check(chat._flow != null and chat._flow.options().size()==4, "完成後應只剩四個選項")
	chat._close()
	room.queue_free()
	await create_timer(1).timeout
	print("Smith regression: %d failed" % failures)
	quit(1 if failures else 0)
