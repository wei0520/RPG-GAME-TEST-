extends RefCounted
## 鍵盤綁定在 project.godot 的 InputMap。依目前畫面解讀，避免選項與戰鬥共用同一個動作。
const PARTS := [&"part0", &"part1", &"part2"]
const COMMANDS := [&"move", &"normal", &"heavy", &"guard", &"dodge", &"counter", &"damage_details"]


static func key_press(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo


static func matches(event: InputEvent, action: StringName) -> bool:
	if not key_press(event):
		return false
	# 測試與部分虛擬鍵盤只傳邏輯鍵碼。不改寫原事件，避免干擾輸入框。
	if event.physical_keycode == 0 and event.keycode != 0:
		var physical := event.duplicate() as InputEventKey
		physical.physical_keycode = event.keycode
		return physical.is_action_pressed(action)
	return event.is_action_pressed(action)


# Enter 留給聚焦的 Godot 按鈕處理，空白鍵則沿用教學的目前步驟。
static func button_submit(event: InputEventKey) -> bool:
	return event.is_action_pressed(&"ui_accept") and event.keycode in [KEY_ENTER, KEY_KP_ENTER]


static func direction() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


static func movement_held() -> bool:
	return Input.is_action_pressed(&"move_left") or Input.is_action_pressed(&"move_right") \
		or Input.is_action_pressed(&"move_up") or Input.is_action_pressed(&"move_down")


static func primary(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT


static func secondary(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT


static func combat_command(event: InputEvent) -> StringName:
	for action: StringName in COMMANDS:
		if matches(event, action):
			return action
	for action: StringName in PARTS:
		if matches(event, action):
			return action
	for action: StringName in [&"arm", &"interact", &"confirm", &"cancel"]:
		if matches(event, action):
			return action
	return &""


static func choice(event: InputEvent, count: int) -> int:
	for index in mini(count, 9):
		if matches(event, "choice_%d" % (index + 1)):
			return index
	return -1


static func confirms_dialogue(event: InputEvent) -> bool:
	return matches(event, &"interact") or matches(event, &"confirm")


static func key_label(action: StringName, index := 0) -> String:
	var keys := InputMap.action_get_events(action)
	if keys.size() <= index or not keys[index] is InputEventKey:
		return "—"
	var binding := keys[index] as InputEventKey
	var code := binding.physical_keycode if binding.physical_keycode != 0 else binding.keycode
	match code:
		KEY_ESCAPE: return "Esc"
		KEY_SPACE: return "空白鍵"
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
	return OS.get_keycode_string(code)


static func button(title: String, action: StringName) -> String:
	return "%s [%s]" % [title, key_label(action)]


static func hint(template: String) -> String:
	var start := template.find("{")
	while start >= 0:
		var end := template.find("}", start + 1)
		if end < 0:
			break
		var action := template.substr(start + 1, end - start - 1)
		var caption := ""
		if action == "choices":
			for move: StringName in [&"move_up", &"move_down"]:
				var arrow := key_label(move, 1)
				caption += key_label(move) if arrow == "—" else arrow
		elif action == "movement":
			for move: StringName in [&"move_up", &"move_left", &"move_down", &"move_right"]:
				caption += key_label(move)
		else:
			caption = key_label(action)
		template = template.left(start) + caption + template.substr(end + 1)
		start = template.find("{", start + caption.length())
	return template
