extends SceneTree

const Room = preload("res://序章木屋.gd")
const Yard = preload("res://孤兒院外庭.gd")
const Gear = preload("res://裝備配置.gd")
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failed += 1
		push_error(detail)


func _run() -> void:
	Engine.time_scale = 3.0
	var room := Room.new()
	room.theme = Room.Ui.build()
	root.add_child(room)
	room.size = Vector2(1280,720)
	room._seated = false
	room._dismount = 1.0
	room._player = Room.House.GATE_STEP
	room.set_active(true)
	var gear := room.people.loadout
	var cell := gear.first_bag_space()
	var id := gear.quests.KNIVES
	_check(gear.receive_gifts({"bread":3, Gear.Icons.SILVER:50}), "贈禮")
	_check(gear.quests.accept(id, gear), "接取刀具")
	_check(gear.receive_gifts({Gear.Icons.KNIVES:1}) and gear.quests.advance(id,0), "取得刀具")
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	room._unhandled_key_input(key)
	room._unhandled_key_input(key)
	_check(room._crossing and not room._active, "轉場鎖定輸入")
	await create_timer(1.85).timeout
	_check(room._outside and room._active and room._player == room._yard.entrance(), "出門落點")
	if not room._outside:
		quit(1)
		return
	var yard := room._yard
	_check_layout(yard)
	_check_slope(room, key)
	var grid := yard.grid
	var before := Vector2(532,470) * Yard.UNIT
	var after := Vector2(532,622) * Yard.UNIT
	_check(not grid.clear_path(before,after) and grid.route(before,after).size() > 1, "繞行晾衣架")
	for p in [Vector2(178,565),Vector2(1530,460),Vector2(792,801)]:
		_check(not grid.route(yard.entrance(),p * Yard.UNIT).is_empty(), "院內可達 " + str(p))
	for p in [Vector2(1230,420),Vector2(184,701),Vector2(690,862)]:
		_check(grid.route(yard.entrance(),p * Yard.UNIT).is_empty(), "不能穿牆、穿樹或出界 " + str(p))
	_check(room._ground.discard(cell,1) and room._ground.nearby.size() == 1, "院子丟下麵包")
	room._open_bag()
	_check(room._bag.visible and not room._active, "戶外背包")
	room._close_bag()
	room._unhandled_key_input(key)
	_check(not room._crossing, "未到門口不進屋")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = yard.transform * (Vector2(834,314) * Yard.UNIT)
	room._gui_input(click)
	for i in 25:
		room._process(.025)
	_check(yard.at_door(room._player) and not room._crossing, "點門走近，等待互動")
	room._unhandled_key_input(key)
	await create_timer(1.85).timeout
	_check(not room._outside and room._active and room._player == Room.House.GATE_STEP, "回屋落點")
	_check(not yard.is_processing() and room._actor.get_parent() == room._cabin, "外庭停止更新")
	_check(room._ground.nearby.is_empty() and gear.drops.size() == 1, "室內看不到外庭物品")
	_check(gear.quests.at_step(id,1) and gear.silver == 50 and gear.item_at(cell).amount == 2, "任務、錢包、背包保留")
	room._unhandled_key_input(key)
	await create_timer(1.85).timeout
	_check(room._outside and room._yard == yard and room._ground.nearby.size() == 1, "再次出門重用外庭、找回地面物品")
	room.queue_free()
	await create_timer(.65).timeout
	print("courtyard failures: ", failed)
	quit(1 if failed else 0)


func _check_layout(yard: Yard) -> void:
	var tree := yard.layout.get_node("老樹") as Node2D
	var trunk := tree.position
	var shift := Vector2(445,-60)
	var old_base := (trunk - Vector2(0,28)) * Yard.UNIT
	var new_base := old_base + shift * Yard.UNIT
	tree.position += shift
	yard.rebuild_paths()
	_check(yard.grid.clear_path(old_base,old_base), "移走老樹後舊位置能通行")
	_check(not yard.grid.clear_path(new_base,new_base), "樹根擋住新位置")
	yard.follow(new_base - Vector2(0,80))
	_check(tree.get_node("外觀").z_index == 1, "新樹冠遮擋處會淡化")
	tree.position = trunk
	var house := yard.layout.get_node("孤兒院") as Node2D
	var gate := yard.landing
	house.position.x += 100
	yard.rebuild_paths()
	_check(yard.at_door(gate+Vector2(68,0)) and not yard.at_door(gate), "入口跟著建築移動")
	house.position.x -= 100
	yard.rebuild_paths()
	yard.follow(yard.entrance())
	var road := yard.layout.get_node("石板") as TileMapLayer
	var point := Vector2(830,496)
	var cell := road.local_to_map(point)
	var tile := road.get_cell_atlas_coords(cell)
	var at := (point-Vector2(0,22))*Yard.UNIT
	_check(yard.on_stone(at), "石板路音效")
	road.erase_cell(cell)
	_check(not yard.on_stone(at), "移除石板後改為草地腳步聲")
	road.set_cell(cell,0,tile)


func _check_slope(room: Room, key: InputEventKey) -> void:
	var yard := room._yard
	var start := room._player
	_check(not yard.near_sign(start), "外庭看不到路牌提示")
	_check(yard.grid.clear_path(yard.steps,Vector2(792,1090)*Yard.UNIT), "石階上下貫通")
	_check(not yard.grid.clear_path(Vector2(650,720)*Yard.UNIT,Vector2(650,1110)*Yard.UNIT), "不能從院牆直下山坡")
	_check(yard.on_stone(Vector2(790,969)*Yard.UNIT) and not yard.on_stone(Vector2(792,1080)*Yard.UNIT), "踏出石階切換腳步聲")
	# 模擬連續往下按，實際走過舊版封鎖點。
	room._player = yard.steps
	for i in 50:
		room._walk(Vector2(0,4))
	_check(room._player.y > 1070 * Yard.UNIT, "鍵盤能走到坡腳")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = yard.transform * (yard.sign_at - Vector2(0,36))
	room._gui_input(click)
	_check(not room._waypoints.is_empty(), "遠處點路牌會走到旁邊")
	for i in 32:
		room._process(.025)
	_check(yard.near_sign(room._player), "走近可讀路牌")
	room._unhandled_key_input(key)
	_check(room._notice.visible and room._notice.text.contains("鐵匠鋪"), "按 E 查看鐵匠鋪方向")
	room._notice.hide()
	click.position = yard.transform * (yard.sign_at - Vector2(0,36))
	room._gui_input(click)
	_check(room._notice.visible, "點擊也能閱讀路牌")
	_check(not yard.grid.clear_path(room._player,yard.sign_at), "路牌阻擋碰撞")
	for target in [yard.path_end, yard.landing, start]:
		var path := yard.grid.route(room._player,target)
		_check(not path.is_empty(), "坡底、院門與出發點互相可達")
		room._waypoints = path
		for frame in 550:
			if room._waypoints.is_empty():
				break
			var from := room._player
			room._process(.025)
			_check(yard.grid.clear_path(from, room._player), "坡道尋路不穿牆")
		_check(room._player.distance_to(target) < .1 and room._outside, "抵達指定點，仍在室外")
		if target == yard.path_end:
			_check(yard.at_edge(room._player), "村道盡頭才顯示暫未開放")
			room._walk(Vector2.DOWN * 60)
			_check(room._player.y < yard.grid.walkable.end.y, "坡底止步")
	_check(not yard.at_edge(room._player) and not yard.near_sign(room._player), "返回院門不殘留村道提示")
