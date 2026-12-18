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


func _wait_for_gate(room: Room) -> void:
	# 首次出門包含背景載入，不用固定秒數推測輸入已解鎖。
	var deadline := Time.get_ticks_msec() + 5000
	while room._crossing and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(not room._crossing and room._active, "門口轉場結束且恢復操作")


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
	await _wait_for_gate(room)
	_check(room._outside and room._active and room._player == room._yard.entrance(), "出門落點")
	if not room._outside:
		quit(1)
		return
	var yard := room._yard
	_check_layout(yard)
	_check_houses(yard)
	_check_smithy(yard)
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
	await _wait_for_gate(room)
	_check(not room._outside and room._active and room._player == Room.House.GATE_STEP, "回屋落點")
	_check(not yard.is_processing() and room._actor.get_parent() == room._cabin, "外庭停止更新")
	_check(room._ground.nearby.is_empty() and gear.drops.size() == 1, "室內看不到外庭物品")
	_check(gear.quests.at_step(id,1) and gear.silver == 50 and gear.item_at(cell).amount == 2, "任務、錢包、背包保留")
	room._unhandled_key_input(key)
	await _wait_for_gate(room)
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
	var across := Vector2(210,0) * Yard.UNIT
	_check(yard.grid.clear_path(yard.bridge-across,yard.bridge+across), "木橋連接兩岸")
	# 從任一側點向對岸，路線必須穿過橋面，不能抄近路走入水中。
	var cross_path := yard.grid.route(yard.bridge-across-Vector2(0,100),yard.bridge+across-Vector2(0,100))
	_check(cross_path.size() > 1, "河岸尋路必須繞橋")
	var used_bridge := false
	for point in cross_path:
		if absf(point.y-yard.bridge.y) < 46:
			used_bridge = true
	_check(used_bridge, "河岸點地尋路使用橋面")
	var water := yard.bridge + Vector2(-130,-205)*Yard.UNIT
	_check(not yard.grid.clear_path(water,water), "溪水不可走入")
	var north := yard.well_at - Vector2(0,100)*Yard.UNIT
	var apron := yard.destination(yard.well_at)
	var fork := yard.destination(yard.fork_at)
	var east := Vector2(1590,3160)*Yard.UNIT
	var crossing := yard.bridge - Vector2(0,12)*Yard.UNIT
	var woods := Vector2(3230,3025)*Yard.UNIT
	var riverside := Vector2(1960,3470)*Yard.UNIT
	var store := yard.destination(yard.store_door-Vector2(0,45))
	var bend := Vector2(351,3610)*Yard.UNIT
	var street := Vector2(832,4470)*Yard.UNIT
	var door := yard.destination(yard.shop_door-Vector2(0,40))
	var forge := yard.destination(yard.forge_at-Vector2(0,80))
	var south := Vector2(970,5080)*Yard.UNIT
	_check(not yard.grid.clear_path(north,apron) and yard.on_stone(apron), "點井走到石板前，不能穿過井口")
	_check(not yard.grid.clear_path(Vector2(1310,2760)*Yard.UNIT,Vector2(1310,2580)*Yard.UNIT), "民宅未開放")
	for target in [yard.path_end, north, apron, fork, east, crossing, woods, riverside, store, forge, door, street, bend, south, yard.landing, start]:
		var path := yard.grid.route(room._player,target)
		_check(not path.is_empty(), "坡底、院門與出發點互相可達")
		room._waypoints = path
		for frame in 1050:
			if room._waypoints.is_empty():
				break
			var from := room._player
			room._process(.025)
			_check(yard.grid.clear_path(from, room._player), "坡道尋路不穿牆")
		_check(room._player.distance_to(target) < .1 and room._outside, "抵達指定點，仍在室外")
		if target == yard.path_end:
			_check(not yard.at_edge(room._player), "舊坡底可繼續走")
		elif target == north:
			_check(yard.layout.get_node("水井廣場/水井/外觀").z_index == 1, "井後人物可見")
		elif target == fork:
			_check(yard.near_sign(room._player), "靠近岔路木牌")
			room._notice.hide()
			room._unhandled_key_input(key)
			_check(room._notice.visible and room._notice.text.contains("木橋"), "按 E 顯示岔路方向")
			room._notice.hide()
			click.position = yard.transform * (yard.fork_at - Vector2(0,36))
			room._gui_input(click)
			_check(room._notice.visible and room._notice.text.contains("西南"), "點木牌顯示鐵匠鋪方向")
		elif target == east:
			_check(not yard.at_bridge(room._player) and not yard.at_east_end(room._player), "舊東路封鎖點已移除")
		elif target == crossing:
			_check(yard.at_bridge(room._player), "橋面切換木板腳步")
			room._play_step(-50)
			_check(room._footfall.stream in Room.Footfalls, "橋面腳步音效")
			for dir in [Vector2.UP,Vector2.DOWN]:
				_check(not yard.grid.clear_path(crossing, crossing+dir*95), "欄杆阻擋落水")
		elif target == woods:
			_check(yard.at_east_end(room._player), "過橋抵達林道邊界")
		elif target == riverside:
			click.position = yard.transform * (yard.store_door-Vector2(0,45))
			room._gui_input(click)
			_check(not room._waypoints.is_empty() and room._waypoints[-1].is_equal_approx(store), "點店門走到門外")
		elif target == store:
			_check(yard.at_store(room._player) and not yard.at_shop(room._player), "店門可達並與鐵匠鋪分開")
			room._unhandled_key_input(key)
			_check(not room._crossing and room.people.loadout.quests.at_step(room.people.loadout.quests.KNIVES,1), "店內尚未開放，保留刀具任務")
		elif target == bend:
			_check(not yard.at_edge(room._player), "原西南路封鎖點已移除")
		elif target == street:
			click.position = yard.transform * (yard.forge_at - Vector2(0,80))
			room._gui_input(click)
			_check(not room._waypoints.is_empty() and room._waypoints[-1].is_equal_approx(forge), "點擊鍛爐自動繞到鐵砧前")
		elif target == forge:
			_check(yard.at_forge(room._player) and not yard.at_shop(room._player), "爐前可達")
			click.position = yard.transform * (yard.shop_door-Vector2(0,40))
			room._gui_input(click)
			_check(not room._waypoints.is_empty() and room._waypoints[-1].is_equal_approx(door), "點門走到踏石")
		elif target == door:
			_check(yard.at_shop(room._player) and yard.on_stone(room._player), "踏石與鐵匠鋪門口判定")
			room._unhandled_key_input(key)
			var gear := room.people.loadout
			_check(not room._crossing and gear.quests.at_step(gear.quests.KNIVES,1), "未開放時不能進屋或推進任務")
			room._walk(Vector2.UP * 60)
			_check(room._player.y > yard.shop_door.y - 8.0, "不能從正門穿過建築")
		elif target == south:
			_check(yard.at_edge(room._player) and not yard.at_bridge(room._player), "南路顯示村外道路提示")
			room._walk(Vector2.DOWN * 60)
			_check(room._player.y < yard.grid.walkable.end.y, "南路止步")
	_check(not yard.at_edge(room._player) and not yard.near_sign(room._player), "返回院門不殘留村道提示")


func _check_houses(yard: Yard) -> void:
	var shop := yard.layout.get_node("東村溪岸/雜貨店") as Yard.Prop
	var rooms := shop.building.indoor_sections(2)
	_check(rooms.size() == 2 and rooms[0].position.x == rooms[1].end.x and rooms[1].position.y > rooms[0].position.y, "保留雜貨店西側較淺的側屋")
	_check(rooms[0].has_point(Vector2.UP) and shop.building.windows.size() == 2, "雜貨店門與兩扇窗")
	_check(not yard.grid.clear_path(yard.store_door,yard.store_door+Vector2.UP*35), "店面碰撞")
	for side in ["西屋","東屋"]:
		var house := yard.layout.get_node("水井廣場/" + side) as Yard.Prop
		var plan := house.building
		var entry := (house.position + plan.entrance) * Yard.UNIT
		var outside := entry + Vector2.DOWN * 30
		var inside := entry + Vector2.UP * 30
		_check(yard.grid.clear_path(outside, outside) and not yard.grid.clear_path(outside, inside), side+"正門前可站立，禁止穿牆")
		var floor_area := plan.indoor_sections(2.0)
		_check(floor_area.size() == 1 and floor_area[0].end.y == 0 and floor_area[0].has_point(Vector2.UP), side+"室內正門在南牆")
		var window := plan.indoor_point(plan.windows[0], 2.0)
		_check(window.y == 0 and floor_area[0].has_point(window+Vector2.UP), side+"窗戶位於同一面牆")
		var left := -1 if side == "西屋" else 1
		_check(window.x * left > 0 and (plan.chimney_axes[0]-plan.entrance.x)*left > 0,side+"窗與煙囪的左右方向符合立面")
	# T 形格局的凹角不能被室內的矩形包圍盒填平。
	var sample := Yard.Prop.BuildingPlan.new()
	sample.sections = [Rect2(-90,-100,180,50),Rect2(-25,-50,50,50)]
	sample.entrance = Vector2(5,0)
	var parts := sample.indoor_sections(2.0)
	_check(parts.size() == 2 and parts[1].has_point(Vector2.UP), "保留突出翼")
	for part in parts:
		_check(not part.has_point(Vector2(100,-30)), "保留 T 形凹角")
	var home := yard.layout.get_node("孤兒院") as Yard.Prop
	var wing: Rect2 = Room.House.CLOSED_ROOMS[1]
	_check(wing.position.x > Room.House.GATE.end.x and wing.end.y > Room.House.CROSS_HALL.end.y and home.footprints[1].position.x > 0 and home.footprints[1].end.y > home.footprints[0].end.y, "孤兒院大門東側有向南突出的臥室")
	_check(Room.House.PANTRY.end.x < Room.House.GATE.position.x and home.get_node("煙囪").position.x < 0, "孤兒院西側廚房對應煙囪")


func _check_smithy(yard: Yard) -> void:
	var shop := yard.layout.get_node("鐵匠鋪前街/鐵匠鋪") as Yard.Prop
	var plan := shop.building
	var house := plan.indoor_sections(2.0)[0]
	var shed := plan.covered_sections(2.0)[0]
	_check(house.end.x == shed.position.x and shed.position.y > house.position.y, "東側爐棚與石屋相連，北牆保留內凹")
	_check(house.has_point(Vector2.UP) and plan.windows[0].x < plan.entrance.x, "南門與西窗對位")
	var chimney := shop.get_node("煙囪") as Marker2D
	_check(plan.chimney_axes[0] == chimney.position.x and shed.has_point(plan.indoor_point(Vector2(chimney.position.x,-1),2)), "煙囪在爐棚上方")
	_check(not yard.grid.clear_path(yard.forge_at,yard.forge_at+Vector2.UP*80), "爐膛阻擋通行")
	var behind := (shop.position+Vector2(0,-250))*Yard.UNIT
	_check(yard.grid.clear_path(behind,behind), "可繞至店後")
	yard.camera(Vector2(1280,720),behind,1.6)
	yard.follow(behind)
	_check(shop.get_node("外觀").z_index == 1, "屋後角色不被屋頂擋住")
	yard.camera(Vector2(1280,720),yard.entrance(),1.6)
	_check(not shop.is_visible_in_tree(), "回到外庭不繪製鐵匠鋪")
