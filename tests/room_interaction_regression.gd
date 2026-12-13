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
	room.sit_up(2.0)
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
	room._chat_again()
	_check(is_equal_approx(returning, room._cabin.scale.x), "回拉中重開對話，鏡頭不跳動")
	room._camera_tween.custom_step(2.0)
	_check(chat._frame.get_rect() == frame, "鏡頭不縮放文字框")
	_check(is_equal_approx(room._cabin.scale.x, wide.x.length() * Room.TALK_ZOOM), "到達交談鏡位")
	for point in [room._player, room._triss_pos]:
		var pixel: Vector2 = room._cabin.transform * point
		_check(pixel.y > 45 and pixel.y < frame.position.y - 80 and absf(pixel.x - 640) < 180, "兩人都在框上方")
	var anim = chat._portrait._motion
	_check(anim != null and anim.is_processing(), "立繪可見才啟用動作")
	for mood in Room.Triss.portraits:
		chat._portrait.present(Room.Triss.portrait(mood), Room.Triss.portrait_motion, mood)
		_check(anim._pose.size() == 3 and anim._blink == 0, "眼位和呼吸資料：" + mood)
		var air: float = anim._air
		anim._next_blink = .03
		anim._process(.11)
		_check(anim._air > air, "髮絲持續擺動：" + mood)
		_check(anim._blink > .99, "閉眼：" + mood)
		anim._process(.17)
		_check(anim._blink == 0 and anim._image.position.y < 0, "睜眼與呼吸：" + mood)
	chat._toggle_history()
	_check(not anim.is_processing(), "回顧紀錄暫停立繪")
	chat._toggle_history()
	chat._close()
	_check(not anim.is_processing(), "對話結束停止立繪")
	room._camera_tween.custom_step(1.5)
	_check(room._cabin.transform.is_equal_approx(wide), "恢復原有全景")
	_check(room._seated and not room._sleep.visible, "結束時仍坐在床上")
	_check_shared_moods(room)
	_check(room._path_to(Room.TRISS).is_empty(), "崔絲仍有碰撞")
	room._leave_bed()
	room._step_off_bed(1.0)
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
	_check(chat._portrait.texture == portrait and changes == ["驚慌"], "同一情緒換句不重新觸發場景動作")
	_check(animation._blink > .99, "眨眼中換句不會把眼睛突然打開")
	for i in 2:
		chat._finish_line()
		chat._advance()
	chat._finish_line()
	chat._advance()
	chat._choose(1)
	_check(chat._body.text.contains("慢慢吸一口氣"), "保留安撫台詞")
	chat._process(6.0)
	_check(chat._portrait.texture == Room.Triss.portrait("安撫") and room._triss_motion.expression == "安撫",
		"整句和讀完後都保持安撫表情")
	chat._advance()
	chat._finish_line()
	chat._advance()
	_check(changes == ["驚慌", "安撫", "擔憂", "安撫", "平常"], "對話僅在情緒轉折時切換立繪")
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
