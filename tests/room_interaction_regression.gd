extends SceneTree

const Room = preload("res://序章木屋.gd")
const Game = preload("res://遊戲流程.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var room := Room.new()
	var game := Game.new()
	room.theme = game._make_theme()
	game.free()
	room.size = Vector2(1280, 720)
	root.add_child(room)
	var start := room._player
	for section in Room.Wing.MATS:
		var mat: Rect2 = Room.Wing.MATS[section]
		room._player = Room.House.PLANS[section].area.position + mat.get_center() - Vector2(0,16)
		room._play_step(-45)
		_check(room._footfall.stream in Room.RugSteps, section+"踏上地毯")
		room._player.x += mat.size.x*.5 + 1.
		room._play_step(-45)
		_check(room._footfall.stream in Room.Footfalls, section+"離開地毯")
	room._player = start
	var npc = room._roster.actors["001"]
	_check(npc.SHEET.get_size() == Vector2(640, 60), "崔絲動作圖集包含二十格")
	for frame_index in 8:
		_check(npc.frame_for((frame_index + .5) / 12.0) == 12 + frame_index, "快步八格依序播放")
	for step in 3:
		var progress := .16 + step / 3.0
		_check(npc.frame_for(progress) == [14, 18, 14][step], "快步左右腳交替落地")
	room.sit_up(2.0)
	_check(npc.facing == Vector2.LEFT and npc.frame_for(npc.approach) == 6, "到床邊停步並看向主角")
	var wide := room._cabin.transform
	room.greet_after_waking("林夜")
	var chat := room._dialogue
	var frame := chat._frame.get_rect()
	_check(not room._sleep.visible and room._seated, "醒來時只出現對話")
	room._camera_tween.custom_step(.6)
	var mid := room._cabin.scale.x
	_check(mid > wide.x.length() and mid < wide.x.length() * Room.TALK_ZOOM, "交談時逐步推近")
	chat._close()
	room._camera_tween.custom_step(.04)
	var returning := room._cabin.scale.x
	room._speak(npc, npc.talk)
	_check(is_equal_approx(returning, room._cabin.scale.x), "回拉中重開對話，鏡頭不跳動")
	room._camera_tween.custom_step(2.0)
	_check(chat._frame.get_rect() == frame, "鏡頭不縮放文字框")
	_check(is_equal_approx(room._cabin.scale.x, wide.x.length() * Room.TALK_ZOOM), "到達交談鏡位")
	for point in [room._player, npc.at]:
		var pixel: Vector2 = room._cabin.transform * point
		_check(pixel.y > 45 and pixel.y < frame.position.y - 80 and absf(pixel.x - 640) < 180, "兩人都在框上方")
	var anim = chat._portrait._motion
	_check(anim != null and anim.is_processing(), "立繪可見才啟用動作")
	_check(anim._image.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "胸像保留像素色塊")
	_check(anim._image.get_rect() == Rect2(6, 4, 160, 192), "標準框內的原尺寸胸像與留白")
	var lifted := false
	for mood in room._roster.actors["001"].profile.portraits:
		var face := room._roster.actors["001"].profile.portrait(mood) as AtlasTexture
		chat._portrait.present(face, room._roster.actors["001"].profile.portrait_motion, mood)
		_check(anim._ink.get_shader_parameter("origin_px") == face.region.position, "髮尾定位：" + mood)
		_check(anim._target_period == anim.BREATH_SECONDS[mood] and anim._blink == 0, "表情呼吸週期：" + mood)
		var air: float = anim._air
		anim._next_blink = .03
		anim._process(.06)
		_check(anim._ink.get_shader_parameter("blink_offset_px") == 192.0, "半閉眼：" + mood)
		anim._process(.05)
		_check(anim._air > air, "髮絲持續擺動：" + mood)
		_check(anim._blink > .99 and anim._ink.get_shader_parameter("blink_offset_px") == 384.0, "閉眼：" + mood)
		anim._process(.17)
		_check(anim._blink == 0 and anim._ink.get_shader_parameter("blink_offset_px") == 0.0, "睜眼：" + mood)
		var y: float = anim._image.position.y
		_check(y == roundf(y) and y >= 2 and y <= 4, "呼吸在兩像素內以整格移動：" + mood)
		lifted = lifted or y < 4
	_check(lifted, "呼吸確實帶動胸像")
	var portrait_size := chat._portrait.size
	chat._portrait.size = portrait_size * .5
	_check(anim._image.size == Vector2(80, 96), "縮小框時維持比例")
	_check(Rect2(Vector2.ZERO, chat._portrait.size).encloses(anim._image.get_rect()), "小框內不溢出")
	chat._portrait.size = portrait_size
	_check(anim._image.size == Vector2(160, 192), "恢復原尺寸")
	chat._toggle_history()
	_check(not anim.is_processing(), "回顧紀錄暫停立繪")
	chat._toggle_history()
	chat._close()
	_check(not anim.is_processing(), "對話結束停止立繪")
	room._camera_tween.custom_step(1.5)
	_check(room._cabin.transform.is_equal_approx(wide), "恢復原有全景")
	_check(room._seated and not room._sleep.visible, "結束時仍坐在床上")
	_check_shared_moods(room)
	_check(room._path_to(npc.at).is_empty(), "崔絲仍有碰撞")
	_check(room._near_npc() == null, "坐在床上超過一般交談距離")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = room._cabin.transform * npc.at
	click.pressed = true
	room._gui_input(click)
	_check(room._seated and room._waypoints.is_empty() and not chat.visible, "在床上點崔絲不會下床或交談")
	room._leave_bed()
	room._step_off_bed(1.0)
	click.position = room._cabin.transform * npc.at
	room._gui_input(click)
	_check(room._near_npc() == npc and chat.visible and room._player == Room.BEDSIDE, "近距離點崔絲原地再聊")
	chat._close()
	_walk_to(room, npc.at + Vector2(0, 41))
	var interact := InputEventKey.new()
	interact.keycode = KEY_E
	interact.pressed = true
	room._unhandled_key_input(interact)
	_check(room._near_npc() == null and not chat.visible, "超過四十像素不能交談")
	var stop := room._player
	room._waypoints = room._path_to(Room.BEDSIDE)
	_check(not room._waypoints.is_empty(), "遠處點擊前已有移動路線")
	click.position = room._cabin.transform * npc.at
	room._gui_input(click)
	room._process(.025)
	_check(room._player == stop and room._waypoints.is_empty() and not chat.visible, "點擊時停在原地，不靠近也不交談")
	_walk_to(room, npc.at + Vector2(0, 40))
	room._unhandled_key_input(interact)
	_check(room._near_npc() == npc and chat.visible and npc.facing == Vector2.LEFT, "走到身前可交談，崔絲保持面向床邊")
	chat._close()
	_walk_to(room, npc.at + Vector2(32, 0))
	_check(room._near_npc() == npc and npc.facing == Vector2.LEFT, "繞到另一側仍不跟轉")
	_walk_to(room, Room.BEDSIDE)
	# 刻意走回與醒來相同的精確座標，確認不會又被視為坐在床上。
	_walk_to(room, Room.BED_SEAT)
	var prompt := room._sleep
	_check(prompt.visible and not room._active, "首次踏入床面會暫停移動並詢問")
	prompt._answer(0)
	_check(prompt.visible and prompt._notice and not room._active, "選是只顯示太早")
	prompt._answer(1)
	_walk_to(room, Room.BED_SEAT)
	_check(room._active and not prompt.visible and not room._seated and room._player == Room.BED_SEAT, "可站在枕頭處，不重複彈窗")
	_walk_to(room, Room.BED.position + Vector2(-12, 54))
	_check(not prompt.visible and not Room.BED.has_point(room._player), "能穿過床走到另一側")
	_walk_to(room, Room.BED.get_center())
	_check(prompt.visible and not prompt._notice, "離開再進入時重新詢問")
	prompt._answer(1)
	_check(room._active and not prompt.visible and not prompt._notice, "選否直接恢復移動")
	for i in [1, 0]:
		var center: Vector2 = Room.HOME_ORIGIN + Room.House.OTHER_BEDS[i].get_center()
		_walk_to(room,center)
		_check(prompt.visible and not room._active,"走上額外床位會詢問")
		prompt._answer(0)
		_check(prompt._notice and prompt.visible, "三張床一樣顯示太早了")
		prompt._answer(1)
		_walk_to(room,center)
		_check(room._player.is_equal_approx(center) and not prompt.visible,"同床不重複詢問")
	room.queue_free()
	await create_timer(.65).timeout
	print("Room interaction regression: %d failed" % failures)
	quit(1 if failures else 0)


func _check_shared_moods(room: Room) -> void:
	var chat := room._dialogue
	var changes: Array[String] = []
	chat.expression_changed.connect(func(mood: String): changes.append(mood))
	room.greet_after_waking("林夜")
	chat._finish_line()
	chat._advance()
	var portrait := chat._portrait.texture
	var animation = chat._portrait._motion
	animation._next_blink = .03
	animation._process(.11)
	chat._finish_line()
	chat._advance()
	_check(chat._portrait.texture == portrait and changes == ["擔憂"], "同一情緒換句不重新觸發場景動作")
	_check(animation._blink > .99, "眨眼中換句不會把眼睛突然打開")
	for i in 2:
		chat._finish_line()
		chat._advance()
	chat._finish_line()
	chat._advance()
	_check(chat._choices.visible and chat._flow.options().size() == 1, "僅顯示唯一回答")
	chat._choose(0)
	_check(chat._body.text.contains("沒事的，我在……"), "保留安撫台詞")
	chat._process(6.0)
	_check(chat._portrait.texture == room._roster.actors["001"].profile.portrait("安撫") and room._roster.actors["001"].expression == "安撫",
		"整句和讀完後都保持安撫表情")
	chat._advance()
	_check(chat._speaker.text == "" and not chat._portrait.visible and chat._body.text == "……", "獨立的無署名停頓")
	chat._finish_line()
	chat._advance()
	_check(changes == ["擔憂", "安撫", "擔憂", "安撫", "", "平常"], "對話僅在情緒轉折時切換立繪")
	chat._close()


func _walk_to(room: Room, goal: Vector2) -> void:
	room._waypoints = room._path_to(goal)
	for i in 80:
		if not room._active or room._waypoints.is_empty():
			return
		room._process(.025)


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)
