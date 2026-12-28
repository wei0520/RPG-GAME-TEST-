extends SceneTree
const Room = preload("res://序章木屋.gd")
const Gear = preload("res://裝備配置.gd")
var failures := 0


func _initialize(): run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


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
	_check(gear.quests.accept(id,gear), "smith_regression.gd:20")
	room._unhandled_key_input(key)
	while room._crossing: await process_frame
	var yard := room._yard
	room._player = yard.forge_at
	room._focus = room._player
	yard.camera(room.size,room._player,Room.WALK_ZOOM)
	yard.follow(room._player)
	var chat := room._dialogue
	room._unhandled_key_input(key)
	_check(chat.visible and chat._flow.options().size()==5, "smith_regression.gd:30")
	chat._choose(1)
	_check(chat._flow.event=="購買", "smith_regression.gd:32")
	chat._close()
	room._talk_smith()
	chat._choose(4)
	_check(room._active, "smith_regression.gd:36")

	room._talk_smith()
	_check(chat._flow.options().size()==5, "smith_regression.gd:39")
	chat._choose(0)
	_check(chat._flow.event=="缺刀", "smith_regression.gd:41")
	chat._close()
	_check(gear.receive_gifts({Gear.Icons.KNIVES:1}) and gear.quests.advance(id,0), "smith_regression.gd:43")
	for slot in range(gear.bag_capacity()-1):
		gear.store(Gear.Item.new("測試裝備",Gear.Slot.HEAD))
	_check(gear.bag_used()==gear.bag_capacity(), "smith_regression.gd:46")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = yard.transform*(yard.forge_at-Vector2(0,80))
	room._gui_input(click)
	_check(chat.visible, "smith_regression.gd:52")
	chat._finish_line()
	chat._advance()
	_check(chat._choices.visible, "smith_regression.gd:55")
	chat._choose(0)
	for i in 4: chat._next_line()
	_check(chat.advance_locked and gear.has_old_knife(), "smith_regression.gd:58")
	chat._close()
	_check(gear.has_old_knife() and room._active, "smith_regression.gd:60")
	room._talk_smith()
	chat._choose(0)
	for i in 4: chat._next_line()
	await create_timer(2.4).timeout
	_check(not chat.advance_locked, "smith_regression.gd:65")
	chat._next_line()
	await create_timer(.8).timeout
	chat._next_line()
	_check(gear.quests.entries[id].state=="已完成" and not gear.has_old_knife(), "smith_regression.gd:69")
	_check(gear.item_at(Gear.BAG_START).item_id==Gear.Icons.CLEAN_KNIVES, "smith_regression.gd:70")
	_check(not gear.sharpen_knife(), "smith_regression.gd:71")
	_check(gear.bag_used()==gear.bag_capacity() and gear.silver==0, "smith_regression.gd:72")
	_check(not gear.item_at(Gear.BAG_START).can_drop, "smith_regression.gd:73")
	_check(not room._tracker.visible, "smith_regression.gd:74")
	chat._next_line()
	chat._next_line()
	room._talk_smith()
	_check(chat._flow.options().size()==4, "smith_regression.gd:78")
	chat._close()
	room.queue_free()
	await create_timer(1).timeout
	print("Smith regression: %d failed" % failures)
	quit(1 if failures else 0)