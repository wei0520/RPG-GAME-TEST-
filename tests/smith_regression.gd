extends SceneTree
const Room = preload("res://序章木屋.gd")
const Gear = preload("res://裝備配置.gd")
func _initialize(): run.call_deferred()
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
	assert(gear.quests.accept(id,gear))
	room._unhandled_key_input(key)
	while room._crossing: await process_frame
	var yard := room._yard
	room._player = yard.forge_at
	room._focus = room._player
	yard.camera(room.size,room._player,Room.WALK_ZOOM)
	yard.follow(room._player)
	var chat := room._dialogue
	room._unhandled_key_input(key)
	assert(chat.visible and chat._flow.options().size()==5)
	chat._choose(1)
	assert(chat._flow.event=="購買")
	chat._close()
	room._talk_smith()
	chat._choose(4)
	assert(room._active)

	room._talk_smith()
	assert(chat._flow.options().size()==5)
	chat._choose(0)
	assert(chat._flow.event=="缺刀")
	chat._close()
	assert(gear.receive_gifts({Gear.Icons.KNIVES:1}) and gear.quests.advance(id,0))
	for slot in range(gear.bag_capacity()-1):
		gear.store(Gear.Item.new("測試裝備",Gear.Slot.HEAD))
	assert(gear.bag_used()==gear.bag_capacity())
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = yard.transform*(yard.forge_at-Vector2(0,80))
	room._gui_input(click)
	assert(chat.visible)
	chat._finish_line()
	chat._advance()
	assert(chat._choices.visible)
	chat._choose(0)
	for i in 4: chat._next_line()
	assert(chat.advance_locked and gear.has_old_knife())
	chat._close()
	assert(gear.has_old_knife() and room._active)
	room._talk_smith()
	chat._choose(0)
	for i in 4: chat._next_line()
	await create_timer(2.4).timeout
	assert(not chat.advance_locked)
	chat._next_line()
	await create_timer(.8).timeout
	chat._next_line()
	assert(gear.quests.entries[id].state=="已完成" and not gear.has_old_knife())
	assert(gear.item_at(Gear.BAG_START).item_id==Gear.Icons.CLEAN_KNIVES)
	assert(not gear.sharpen_knife())
	assert(gear.bag_used()==gear.bag_capacity() and gear.silver==0)
	assert(not gear.item_at(Gear.BAG_START).can_drop)
	assert(not room._tracker.visible)
	chat._next_line()
	chat._next_line()
	room._talk_smith()
	assert(chat._flow.options().size()==4)
	chat._close()
	room.queue_free()
	await create_timer(1).timeout
	print("smith OK")
	quit()