extends SceneTree

const Main = preload("res://遊戲主場景.tscn")
const Game = preload("res://遊戲流程.gd")
const Battle = preload("res://戰鬥與讀條.gd")
const Lesson = preload("res://武器教學.gd")
const Controls = preload("res://共用/操作輸入.gd")
const Bed = preload("res://床邊選項.gd")
const Dialogue = preload("res://對話訊息欄.gd")
const Flow = preload("res://NPC/對話流程.gd")
const Memory = preload("res://NPC/人物紀錄.gd")
const Triss = preload("res://NPC/001_崔絲/角色資料.tres")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _key(code: Key, physical := true) -> InputEventKey:
	var event := InputEventKey.new()
	event.pressed = true
	if physical:
		event.physical_keycode = code
	else:
		event.keycode = code
	return event


func _run() -> void:
	var game := Main.instantiate() as Game
	root.add_child(game)
	game.set_physics_process(false)
	_check(game.theme.default_font.has_char("旅".unicode_at(0)), "繁中字型可用")
	_check(game.theme.has_font("font", "JourneyHeading") and game.theme.has_font("font", "FieldNumber"), "標題與數字字型")
	_check(game.theme.has_stylebox("hover", "TitleStart") and game.theme.has_stylebox("normal", "FieldCommand"), "主選單與戰鬥按鈕")
	_check(Controls.matches(_key(KEY_E, false), &"interact"), "支援只帶邏輯鍵碼的事件")
	_check(Controls.matches(_key(KEY_F11), &"fullscreen"), "全螢幕")
	_check(Controls.confirms_dialogue(_key(KEY_KP_ENTER)), "數字鍵盤確認")
	var repeat := _key(KEY_1)
	repeat.echo = true
	_check(Controls.combat_command(repeat).is_empty(), "長按不連續出招")
	Input.action_press(&"move_left")
	Input.action_press(&"move_up")
	_check(Controls.direction().is_equal_approx(Vector2(-1, -1).normalized()), "斜向移動不加速")
	Input.action_release(&"move_left")
	Input.action_release(&"move_up")

	# 僅變更測試程序的 InputMap，確認戰鬥、教學、對話的操作範圍。
	var original := InputMap.action_get_events(&"move")
	InputMap.action_erase_events(&"move")
	var replacement := _key(KEY_Q)
	replacement.pressed = false
	InputMap.action_add_event(&"move", replacement)
	_check(Controls.combat_command(_key(KEY_1)).is_empty(), "舊走位鍵已解除")
	_check(Controls.choice(_key(KEY_1), 3) == 0 and Controls.choice(_key(KEY_Q), 3) == -1, "選項與走位互不影響")
	_check(Controls.hint("[{move}]") == "[Q]", "操作提示反映目前設定")
	_check_dialogue(game)
	_check_lesson(game)
	_check_forest(game)
	await _check_pause(game)
	InputMap.action_erase_events(&"move")
	for event in original:
		InputMap.action_add_event(&"move", event)
	game.queue_free()
	await process_frame
	print("Interface regression: %d failed" % failures)
	quit(1 if failures else 0)


func _check_dialogue(game: Game) -> void:
	var talk := Dialogue.new()
	game.add_child(talk)
	var story := Flow.new(Triss, Memory.new(), "小霧", "驚醒")
	for index in 4:
		story.advance()
	talk.show_dialogue(story)
	talk._input(_key(KEY_H))
	_check(talk._history.visible, "開啟對話紀錄")
	talk._input(_key(KEY_ESCAPE))
	_check(not talk._history.visible and talk.visible, "先關紀錄，保留對話")
	talk._finish_line()
	talk._input(_key(KEY_E))
	talk._input(_key(KEY_Q))
	_check(talk._choices.visible, "改綁的戰鬥鍵不會回答對話")
	talk._input(_key(KEY_1))
	_check(not talk._choices.visible and talk.visible, "第一個對話選項")
	talk._close()
	talk.queue_free()
	var bed := Bed.new()
	game.add_child(bed)
	bed.ask()
	bed._input(_key(KEY_1))
	_check(bed._notice, "床邊第一選項")
	bed._input(_key(KEY_ESCAPE))
	_check(not bed.visible, "關閉床邊提示")
	bed.queue_free()


func _check_lesson(game: Game) -> void:
	game.show_lesson()
	var lesson := game.view as Lesson
	lesson._goal = lesson.player + Vector2(50, 0)
	lesson._physics_process(.025)
	_check(lesson._gait.weight > 0, "教學實際走位時套用步態")
	lesson._set_phase(Lesson.Phase.MOVE_READY)
	_check(lesson._primary.text.ends_with("[Q]"), "教學按鍵提示")
	lesson._input(_key(KEY_1))
	_check(lesson.phase == Lesson.Phase.MOVE_READY, "舊走位鍵不進入選點")
	lesson._input(_key(KEY_Q))
	_check(lesson.phase == Lesson.Phase.MOVE_PICK, "新走位鍵進入選點")
	lesson._input(_key(KEY_ESCAPE))
	_check(lesson.phase == Lesson.Phase.MOVE_READY, "教學取消選點")


func _check_forest(game: Game) -> void:
	game.start_forest()
	var battle := game.encounter
	Input.action_press(&"move_right")
	game._physics_process(.025)
	Input.action_release(&"move_right")
	_check(game.field._gait.weight > 0, "林地自由移動帶動步態")
	battle.wolf = battle.player + Vector2(Battle.Arena.UNIT, 0)
	game._input(_key(KEY_B))
	game._unhandled_key_input(_key(KEY_F))
	_check(game._inventory.visible and not battle.weapon_drawn, "背包攔截戰鬥輸入")
	game._input(_key(KEY_ESCAPE))
	game._unhandled_key_input(_key(KEY_F))
	game._unhandled_key_input(_key(KEY_E))
	_check(battle.in_battle and battle.weapon_drawn, "備武與接戰")
	_check(game.action_buttons[0].text.ends_with("[Q]"), "林地走位提示")
	game._unhandled_key_input(_key(KEY_Q))
	_check(battle.phase == Battle.Phase.PLACE, "戰鬥改鍵")
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_RIGHT
	game._input(click)
	_check(battle.phase == Battle.Phase.IDLE, "右鍵取消")
	game._unhandled_key_input(_key(KEY_3))
	game._unhandled_key_input(_key(KEY_X))
	_check(battle.phase == Battle.Phase.AIM and battle.part == Battle.Parts.HEAD, "重擊與部位")
	game._unhandled_key_input(_key(KEY_SPACE))
	_check(battle.wolf_health < Battle.WOLF_MAX_HP and battle.charge == 0, "空白鍵出手")


func _check_pause(game: Game) -> void:
	game.set_physics_process(true)
	game._unhandled_key_input(_key(KEY_ESCAPE))
	var menu := game.get_node_or_null("PauseMenu") as Game.PauseMenu
	_check(paused and menu != null and not game.can_process(), "暫停時停止戰鬥")
	if menu == null:
		return
	var before := game.encounter.wolf_charge
	await physics_frame
	await physics_frame
	_check(game.encounter.wolf_charge == before, "暫停時敵方讀條保持原值")
	menu._title.pressed.emit()
	_check(paused and menu._confirming and game.screen == "forest", "回主畫面要先確認")
	menu._input(_key(KEY_ESCAPE))
	_check(paused and not menu._confirming, "取消確認後仍暫停")
	menu._input(_key(KEY_ESCAPE))
	_check(not paused and game.can_process(), "再次按 Esc 繼續")
