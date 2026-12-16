extends SceneTree

const Room = preload("res://序章木屋.gd")
const Ui = preload("res://共用/介面主題.gd")
const Profile = preload("res://NPC/角色資料.gd")
const Triss = preload("res://NPC/001_崔絲/角色資料.tres")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


# 僅供本次測試的記憶體副本，沿用既有劇本，不寫入正式名冊。
func _fixture(key: String, section: String, point: Vector2) -> Profile:
	var person := Triss.duplicate() as Profile
	person.id = key
	person.routine = {"序章清晨": {"場景": "孤兒院", "區域": section,
		"停留": point, "首次交談": "驚醒", "交談": "再聊"}}
	return person


func _run() -> void:
	var room := Room.new()
	room.theme = Ui.build()
	room.size = Vector2(1280, 720)
	var second := _fixture("test-2", "臥室", Vector2(322, 222))
	var third := _fixture("test-3", "教室", Vector2(201, 220))
	var incomplete := Profile.new()
	incomplete.id = "test-empty"
	var absent := _fixture("test-other", "臥室", Vector2(300, 150))
	absent.routine = {}
	var no_script := _fixture("test-silent", "教室", Vector2(280, 220))
	no_script.dialogue_file = ""
	room.profiles = [Triss, second, third, incomplete, absent, second, no_script]
	root.add_child(room)
	room.sit_up(2.0)
	room.set_active(true)
	room._seated = false
	room._dismount = 1
	room._place_camera(Vector3.ZERO)
	var cast := room._roster
	_check(cast.actors.size() == 4 and cast.opening_actor.profile == Triss, "略過重複 ID、未填行程和不在場的人物")
	var other := cast.actors[second.id]
	var remote := cast.actors[third.id]
	var silent := cast.actors[no_script.id]
	_check(not silent.can_talk(silent.at, silent.section, room.people), "未提供劇本不顯示交談提示")
	_check(not other.can_talk(other.at, remote.section, room.people), "不同房間不隔牆交談")
	_check(not room._clear_walk(other.at, other.at), "第二個人物也會阻擋路徑")
	room._player = other.at - Vector2(0, 36)
	_check(room._near_npc() == cast.opening_actor, "兩人在範圍內按鍵優先選最近的角色")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = room._cabin.transform * other.at
	room._gui_input(click)
	_check(room._speaker == other and room._dialogue._flow.event == "驚醒", "點選指定人物，使用該角色首次交談")
	room._on_expression("擔憂")
	_check(other.get("expression") == "擔憂" and cast.opening_actor.get("expression") == "", "表情僅影響說話者")
	room._dialogue._close()
	_check(other.talk_event(room.people) == "驚醒", "中途離開未完成首次交談")
	room.people.complete(second.id, "驚醒", 1)
	_check(other.talk_event(room.people) == "再聊" and room.people.affinity(Triss.id) == 0, "完成後切換事件，角色好感分開")
	room._player = remote.at + Vector2(0, 30)
	room._focus = room._player
	room._camera_tween.custom_step(2.0)
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	room._unhandled_key_input(key)
	_check(room._speaker == remote, "按鍵對話使用同房角色")
	room._camera_tween.custom_step(2.0)
	var screen_pos := room._cabin.transform * remote.at
	_check(remote.is_visible_in_tree() and room.get_rect().has_point(screen_pos), "鏡頭和光影跟隨交談房間")
	room._dialogue._close()
	room.queue_free()
	await create_timer(.65).timeout
	print("NPC scene regression: %d failed" % failures)
	quit(1 if failures else 0)
