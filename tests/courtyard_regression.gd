extends SceneTree

const Room = preload("res://序章木屋.gd")
const Yard = preload("res://孤兒院外庭.gd")
const SceneActor = preload("res://NPC/場景人物.gd")
const TreeShape = Yard.TreeShape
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
	# 長距離路網測試不觸發隨機停步，初遇的暈眩另測。
	room._dizzy.countdown = INF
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
	_check(yard.paths_ready() and yard._path_task == -1, "解鎖操作前已取回背景路網")
	_check(yard._air.visible, "院門可見落葉和炊煙")
	yard.camera(room.size, yard.shop_door, Room.WALK_ZOOM)
	_check(not yard._air.visible, "南街不重繪坡上的飄葉")
	yard.camera(room.size, room._player, Room.WALK_ZOOM)
	_check(yard._air.visible, "回院門恢復飄葉")
	_check(is_equal_approx(room._birds.volume_db, Room.OUTDOOR_BIRDS_DB), "出門後鳥鳴音量")
	for child in yard.find_children("*","",true,false):
		_check(not child is SceneActor, "村莊不載入活動村民 " + child.name)
	_check_layout(yard)
	_check_houses(yard)
	_check_smithy(yard)
	_check_pixel_art(yard)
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
	_check(is_equal_approx(room._birds.volume_db, Room.BIRDS_DB), "回屋後鳥鳴回到室內音量")
	room._play_step(-45)
	_check(room._footfall.playing and room._footfall.stream in Room.Footfalls, "回屋後仍有木地板腳步聲")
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
	# 按約每幀 3 單位穿過可遮擋區，透明度不能在邊界一幀跳變。
	for key in ["岩壁1","灌木2","溪石34","木牌"]:
		var prop := yard.layout.get_node("下坡村道/" + key) as Yard.Prop
		var point := prop.transform * prop.cover.get_center() - Vector2(0,14)
		var previous_alpha := 1.0
		var lowest := 1.0
		for x in range(-420,421,3):
			prop.follow(point + Vector2(x,0))
			_check(absf(prop.modulate.a - previous_alpha) < .05, key + "沿路平滑遮擋")
			previous_alpha = prop.modulate.a
			lowest = minf(lowest,previous_alpha)
		_check(lowest < .95 and is_equal_approx(previous_alpha,1.),key + "離開後恢復")
	var forms := {}
	for plant in yard.layout.find_children("老樹*", "Node2D", true, false):
		if not plant is TreeShape:
			continue
		var art := plant.get_node("外觀") as Polygon2D
		var shadow := plant.get_node("樹影") as Polygon2D
		_check(art.texture == shadow.texture and art.uv == shadow.uv and art.polygon.size() == shadow.polygon.size(), "樹冠與投影使用相同輪廓")
		var base := yard.layout.to_local((plant as TreeShape).global_position) * Yard.UNIT - Vector2(0,14)
		_check(not yard.grid.clear_path(base,base), "樹根阻擋 " + str(plant.get_path()))
		forms[(plant as TreeShape).form] = true
	_check(forms.size() == 5, "院樹與四種村道樹形皆已載入")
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
	# 井沿外角可貼近，井身及右側木桶不可穿越。
	for offset: Vector2 in [Vector2(-60,-73),Vector2(-59,-9)]:
		var p := yard.well_at + offset*Yard.UNIT
		_check(yard.grid.clear_path(p,p), "井沿外角可走 " + str(offset))
	for offset: Vector2 in [Vector2(0,-42),Vector2(54,-20)]:
		var p := yard.well_at + offset*Yard.UNIT
		_check(not yard.grid.clear_path(p,p), "水井及提桶阻擋 " + str(offset))
	var start := yard.well_at + Vector2(-100,-42)*Yard.UNIT
	var edge := yard.well_at + Vector2(-62,-42)*Yard.UNIT
	var route := yard.click_route(start,edge)
	_check(not yard.grid.clear_path(edge,edge) and not route.is_empty() and
			yard.grid.clear_path(start,route[-1]) and route[-1].distance_to(edge) <= Yard.Paths.HALF_WIDTH+.01,
			"點到井邊碰撞範圍時，停在來路一側且不繞往背面")


func _check_slope(room: Room, key: InputEventKey) -> void:
	var yard := room._yard
	var start := room._player
	_check(not yard.near_sign(start), "外庭看不到路牌提示")
	_check(yard.grid.clear_path(yard.steps,Vector2(792,1090)*Yard.UNIT), "石階上下貫通")
	_check(not yard.grid.clear_path(Vector2(650,720)*Yard.UNIT,Vector2(650,1110)*Yard.UNIT), "不能從院牆直下山坡")
	for at: Vector2 in [yard.steps,Vector2(735,546)*Yard.UNIT, yard.well_at, yard.bridge]:
		room._player = at
		room._play_step(-40)
		_check(not room._footfall.playing, "戶外石階、草地、井邊及橋面無腳步聲 " + str(at))
	# 模擬連續往下按，實際走過舊版封鎖點。
	# 木牌邊擦過時會側移，正面往前仍須停下。
	room._player = yard.sign_at + Vector2(14,8)
	for i in 20:
		room._walk(Vector2(0,-2))
	_check(room._player.y < yard.sign_at.y - 25, "直走可擦過木牌邊角")
	room._player = yard.sign_at + Vector2(0,8)
	for i in 20:
		room._walk(Vector2(0,-2))
	_check(room._player.x == yard.sign_at.x and room._player.y > yard.sign_at.y, "正面不穿過木牌")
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
	_check_routes(yard)
	_check_farm(room)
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
	_check(not yard.grid.clear_path(north,apron) and yard.grid.clear_path(apron,apron), "點井走到石板前，不能穿過井口")
	_check(not yard.grid.clear_path(Vector2(1310,2760)*Yard.UNIT,Vector2(1310,2580)*Yard.UNIT), "民宅未開放")
	for target in [yard.path_end, north, apron, fork, east, yard.destination(yard.bridge_sign), crossing, woods, riverside, store, forge, door, street, bend, south, yard.landing, start]:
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
		elif target == yard.destination(yard.bridge_sign):
			_check(yard.near_sign(room._player), "橋頭路牌可走近")
			room._notice.hide()
			room._unhandled_key_input(key)
			_check(room._notice.visible and room._notice.text.contains("雜貨店"), "按 E 顯示溪畔小路方向")
			room._notice.hide()
			click.position = yard.transform * (yard.bridge_sign - Vector2(0,36))
			room._gui_input(click)
			_check(room._notice.visible and room._notice.text.contains("過橋"), "點橋頭木牌顯示林道方向")
			room._notice.hide()
		elif target == crossing:
			_check(yard.at_bridge(room._player), "到達木橋")
			room._play_step(-50)
			_check(not room._footfall.playing, "過橋時保持無腳步聲")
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
			_check(yard.at_shop(room._player), "鐵匠鋪門口判定")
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


func _check_pixel_art(yard: Yard) -> void:
	_check(yard.layout.y_sort_enabled, "各區的地面不能覆蓋鄰區的樹冠")
	var measured := {}
	var shadows := 0
	var kinds := ["老樹.tscn", "岩壁.tscn", "苔岩.tscn", "灌木.tscn", "溪石.tscn", "小石.tscn", "長椅.tscn", "雨水桶.tscn"]
	var landmarks := [&"西屋", &"東屋", &"水井", &"井畔老樹", &"石階", &"坡石"]
	var to_grid := yard.layout.global_transform.affine_inverse()
	for group: Node2D in [yard.layout, yard._hill, yard._square, yard._street, yard._east, yard._farm]:
		for prop in group.get_children():
			var kind := prop.scene_file_path.get_file()
			if kind in kinds or prop.name in landmarks or prop.name in [&"鐵匠鋪", &"農舍", &"雜貨店"]:
				for layer in prop.get_children():
					if not layer is Polygon2D or layer.name not in [&"落影", &"樹影", &"投影", &"貼地影", &"窗下暗影", &"屋影", &"牆腳"]:
						continue
					var grid := to_grid * (layer as Polygon2D).global_transform
					var label := String(layer.get_path())
					_check(grid.x.abs().is_equal_approx(Vector2.RIGHT) and grid.y.abs().is_equal_approx(Vector2.DOWN), label + " 影子格距")
					_check(grid.origin.distance_to(grid.origin.round()) < .002, label + " 影子起點")
					if layer.texture:
						_check(layer.material != null and layer.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, label + " 投影取樣")
					shadows += 1
			if kind not in kinds and prop.name not in landmarks:
				continue
			var detail := String(prop.get_path())
			var part := "外觀"
			if kind in ["溪石.tscn", "小石.tscn"]:
				part = "草間石頭"
			elif prop.name == &"石階":
				part = "踏面"
			var art := prop.get_node(part) as Node2D
			var local := to_grid * art.global_transform
			var span := Vector2.ONE
			var size := Vector2(local.x.length(), local.y.length())
			if art is Polygon2D:
				var quad := art as Polygon2D
				span = (quad.uv[2] - quad.uv[0]).abs()
				size = local.basis_xform(quad.polygon[2] - quad.polygon[0]).abs()
			_check(size.is_equal_approx(span), "%s 的格距不符 %s / %s" % [detail, size, span])
			_check(is_zero_approx(local.x.y) and is_zero_approx(local.y.x), detail + " 偏離像素軸")
			_check(art.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, detail + " 需要最近鄰取樣")
			var key := String(prop.name) if prop.name in landmarks else kind
			measured[key] = measured.get(key, 0) + 1
	for entry in kinds + landmarks:
		_check(measured.has(String(entry)), "未驗收 " + String(entry))
	_check(shadows > 0, "未找到投影")
	print("shadow grid: ", shadows)
	print("pixel grid: ", measured)


func _check_smithy(yard: Yard) -> void:
	var shop := yard.layout.get_node("鐵匠鋪前街/鐵匠鋪") as Yard.Prop
	var facade := shop.get_node("外觀") as Polygon2D
	var anvil := shop.get_node("鐵砧前景") as Polygon2D
	for layer: Polygon2D in [facade, anvil]:
		_check(layer.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "鐵匠鋪保留像素取樣")
		_check(layer.polygon[2] - layer.polygon[0] == layer.texture.get_size(), "原圖與場景格線等大")
	_check(anvil.position == Vector2.ZERO and anvil.material == facade.material, "砧台與爐火共用落槌座標")
	var street := shop.get_parent()
	var paving := street.get_node("鋪前石徑") as Sprite2D
	_check(paving.position == shop.position + shop.building.entrance and paving.material != null, "地面受光與門檻定位一致")
	var elm := street.get_node("老樹4/外觀") as Polygon2D
	var span := elm.global_transform.basis_xform(elm.polygon[2] - elm.polygon[0]).abs()
	var local_size := span / yard.layout.global_transform.get_scale().abs()
	_check(local_size.is_equal_approx(elm.texture.get_size()), "榆樹與建築像素等大")
	var hedges := {}
	for plant in street.find_children("灌木*", "Node2D", false, false):
		var ink := plant.get_node("外觀") as Sprite2D
		hedges[ink.texture] = true
		_check(ink.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "前街灌木保留像素取樣")
	_check(hedges.size() >= 3, "前街有高低不同的灌木")
	var panel_scale := yard.get_viewport().get_screen_transform().get_scale().x
	for expected: float in [1., 2., 3.]:
		var wanted := (expected + .09) / (panel_scale * Yard.UNIT)
		var actual := yard.walk_zoom(wanted) * panel_scale * Yard.UNIT
		_check(is_equal_approx(actual, expected), "外庭步行倍率對齊螢幕像素")
	var middle := 1.45 / (panel_scale * Yard.UNIT)
	_check(is_equal_approx(yard.walk_zoom(middle), middle), "非標準視窗維持可見範圍")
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
	for part in ["班伯特","鐵砧前景","爐火與炊煙"]:
		_check(shop.get_node(part).z_index == 1, part + "仍在外牆前方")
	yard.follow(yard.forge_at)
	for part in ["外觀","班伯特","鐵砧前景","爐火與炊煙"]:
		_check(shop.get_node(part).z_index == 0, part + "回復一般層次")
	yard.camera(Vector2(1280,720),yard.entrance(),1.6)
	_check(not shop.is_visible_in_tree(), "回到外庭不繪製鐵匠鋪")


func _check_farm(room: Room) -> void:
	var yard := room._yard
	var farmhouse := yard.layout.get_node("西北農田/農舍") as Yard.Prop
	var plan := farmhouse.building
	var home := plan.indoor_sections(2)[0]
	var shed := plan.covered_sections(2)[0]
	_check(shed.end.x == home.position.x and shed.position.y > home.position.y, "柴棚接西牆，不屬於室內")
	_check(plan.windows[0].x < plan.entrance.x and plan.windows[1].x > plan.entrance.x, "農舍正門在兩窗之間")
	_check(plan.chimney_axes[0] == farmhouse.get_node("煙囪").position.x, "主屋煙囪軸線一致")
	var behind := yard.farm_door - Vector2(0,240)*Yard.UNIT
	yard.camera(room.size,behind,1.6)
	yard.follow(behind)
	_check(yard.grid.clear_path(behind,behind) and farmhouse.get_node("外觀").z_index == 1, "農舍後方可通行，角色透出屋頂")
	yard.follow(room._player)
	var doorstep := yard.destination(yard.farm_door-Vector2(0,41))
	_check(yard.at_farm(doorstep) and not yard.grid.clear_path(doorstep,yard.farm_door-Vector2(0,55)), "點農舍正門停在門外")
	for p: Vector2 in [Vector2(-1830,1800),Vector2(-1120,1838),Vector2(-100,554),Vector2(-368,3780)]:
		_check(not yard.grid.clear_path(p*Yard.UNIT,p*Yard.UNIT), "田畦與西側邊界不可穿越")
	var from := room._player
	for p: Vector2 in [Vector2(1002,1490),Vector2(643,1456),Vector2(201,1524),Vector2(-244,1465),
			Vector2(-704,1515),Vector2(-1098,1466),Vector2(-1478,1455),Vector2(-1490,1350),
			Vector2(-1526,1620),Vector2(-1516,1945),Vector2(-1530,2260),Vector2(-1485,2521),
			Vector2(-1220,2634),Vector2(-843,2615),Vector2(-580,2616),Vector2(-200,2760),
			Vector2(106,2825),Vector2(416,2841),Vector2(716,2825),Vector2(805,2855)]:
		var target := p*Yard.UNIT
		var route := yard.grid.route(from,target)
		_check(not route.is_empty() and route[-1].distance_to(target) < .1, "可走通農舍環線 %s" % p)
		for step in route:
			_check(yard.grid.clear_path(from,step), "田間路不穿牆 %s" % step)
			from = step
		yard.camera(room.size,target,1.6)
		_check(Rect2(Vector2.ZERO,room.size).has_point(yard.transform*target), "西側鏡頭跟隨角色")
	_check(not yard.grid.route(from,yard.landing).is_empty(), "可從井邊回到孤兒院")
	yard.camera(room.size,yard.store_door,1.6)
	_check(not farmhouse.is_visible_in_tree(), "到東村不繪製農田")
	yard.camera(room.size,room._player,1.6)


# 依場景中的路徑逐段取樣。兩端接進牆腳的鋪面與地圖邊界外的延伸線不屬於通道。
func _check_routes(yard: Yard) -> void:
	var roads := 0
	var probes := 0
	var crowns: Array[Rect2] = []
	var targets := [yard.forge_at, yard.landing, yard.sign_at, yard.fork_at, yard.bridge_sign,
			yard.shop_door, yard.farm_door, yard.store_door, yard.hood_crossing, yard.well_at]
	for tree in yard._occluders:
		if tree is TreeShape:
			var area: Rect2 = (yard.global_transform.affine_inverse() * tree.global_transform) * tree.cover
			crowns.append(area)
			_check(tree.fade_radius > 0. and tree.has_node("外觀"), "%s 保留玩家周圍的樹冠淡化" % tree.name)
			for anchor: Vector2 in targets:
				_check(not area.has_point(anchor), "%s 樹冠遮住互動點 %s" % [tree.name,anchor])
	var under_canopy := 0
	for region in yard.layout.get_children():
		for line in region.get_children():
			if not line is Line2D or line.points.size() < 3:
				continue
			roads += 1
			if line.has_node("碎石"):
				_check(line.width_curve != null and is_equal_approx(line.width_curve.sample(0.),1.) and is_equal_approx(line.width_curve.sample(1.),1.), "%s 路口銜接" % line.name)
			var trail := Curve2D.new()
			for p in line.points:
				trail.add_point(yard.to_local(line.to_global(p)))
			var length := trail.get_baked_length()
			for along in range(24,int(length)-24,5):
				var p := trail.sample_baked(along)
				if not yard.grid.walkable.grow(-18).has_point(p):
					continue
				for area in crowns:
					if area.has_point(p):
						under_canopy += 1
						break
				var n := trail.sample_baked_with_rotation(along).y*18.
				_check(yard.grid.clear_path(p-n,p+n), "%s 路肩受阻 %s" % [line.name,p/Yard.UNIT])
				probes += 1
	# 木橋是單獨繪製的橋面，連接兩段東行道路，另驗左右橋頭。
	var reach := int((Yard.Bridge.WIDTH+14.)*Yard.UNIT)
	for dx in range(-reach,reach+1,5):
		var p := yard.bridge + Vector2(dx,0)
		_check(yard.grid.clear_path(p-Vector2(0,18),p+Vector2(0,18)), "橋面淨寬不足")
		probes += 1
	print("canopy bounds: ",under_canopy," / trees: ",crowns.size())
	print("village roads: ",roads," + bridge, samples: ",probes)
	_check(roads >= 12 and probes > 2000, "涵蓋村莊各區道路")
	for viewport: Vector2 in [Vector2(1280,720),Vector2(1920,810),Vector2(1024,768)]:
		var zoom := minf(viewport.x/Room.VIEW_SIZE.x,viewport.y/Room.VIEW_SIZE.y)*Room.WALK_ZOOM
		for y in range(350,5109,93):
			for x in range(-2438,3270,89):
				var p := Vector2(x,y)*Yard.UNIT
				if not yard.grid.clear_path(p,p):
					continue
				yard.camera(viewport,p-Vector2(0,39),zoom)
				var feet := yard.transform*p
				var screen := Rect2(Vector2.ZERO,viewport).grow(-10.*zoom)
				_check(screen.has_point(feet) and screen.has_point(feet-Vector2(0,40)*zoom), "鏡頭裁到角色 %s %s" % [viewport,p])
