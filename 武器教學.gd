extends Control

signal completed
signal back_requested

const Arena = preload("res://戰場座標與路徑.gd")
const Encounter = preload("res://戰鬥與讀條.gd")
const CombatFx = preload("res://戰鬥特效.gd")
const LineArt = preload("res://角色白描.gd")
const FIELD := Rect2(38, 111, 1204, 461)
const WALK_LIMITS := Rect2(105, 210, 1070, 283)
const SPAWN := Vector2(382, 388)
const GUARD_WINDUP := 1.45
const INK := Color("#080808")
const GROUND := Color("#0c0c0c")
const RULE := Color("#343434")
const MOSS := Color("#d9d9d9")
const GOLD := Color("#f8f8f8")
const MANA_TINT := Color("#cccccc")
const RUST := Color("#c5c5c5")
const PAPER := Color("#eeeeee")
const QUIET := Color("#a4a4a4")

enum Phase {
	FREE, MOVE_READY, MOVE_PICK, MOVE_WALK, MOVE_RESULT,
	AIM_READY, AIM_PICK, AIM_CONFIRM, AIM_RESULT,
	GUARD_READY, GUARD_TELL, GUARD_RESULT, DONE
}

var display_name := "旅人"
var weapon := Encounter.Weapon.GREATSWORD
var phase := Phase.FREE
var player := SPAWN
var walk_marker := Vector2(480, 355)
var move_marker := walk_marker + Vector2(Arena.UNIT, 0)
var charge := Encounter.MAX_CHARGE
var candidate := Vector2.INF
var selected_part := -1
var guard_success := false
var damage := 0.0

var _goal := Vector2.INF
var _dummy := Vector2(652, 355)
var _walk_amount := 0.0
var _cost := 0.0
var _practice: Encounter
var _signature_required := true
var _using_signature := true
var _sword_normal_available := true
var _strike_feedback := ""
var _strike_resolving := false
var _defense_checked := false
var _defense_kind := ""
var _effects: Array[Dictionary] = []
var _meter: ProgressBar
var _charge_label: Label
var _mana_label: Label
var _instruction: Label
var _subtext: Label
var _result: Label
var _primary: Button
var _retry: Button
var _alternate: Button
var _parts: Array[Button] = []
var _steps: Array[Label] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_practice = _new_practice()
	var title := _label("%s練習場" % _practice.weapon_name(), Vector2(44, 19), 550, 36)
	title.theme_type_variation = &"JourneyHeading"
	_result = _label("", Vector2(47, 67), 611, 17, QUIET)
	for i in range(4):
		var defense := "防禦" if weapon == Encounter.Weapon.STAFF else _practice.defense_name()
		var names := ["移動", "走位", "瞄準", defense]
		var item := _label(names[i], Vector2(682 + i * 106, 33), 98, 18, Color.WHITE)
		item.theme_type_variation = &"JourneyHeading"
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_steps.append(item)

	_charge_label = _label("", Vector2(59, 613), 205, 18, MOSS)
	_meter = ProgressBar.new()
	_meter.position = Vector2(59, 652)
	_meter.show_percentage = false
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.add_theme_stylebox_override("background", _bar_style(Color("#303030")))
	_meter.add_theme_stylebox_override("fill", _bar_style(MOSS))
	add_child(_meter)
	_meter.size = Vector2(192, 7)
	if weapon == Encounter.Weapon.STAFF:
		_mana_label = _label("", Vector2(59, 666), 205, 15, MANA_TINT)
	_instruction = _label("", Vector2(292, 602), 600, 24)
	_instruction.theme_type_variation = &"JourneyHeading"
	_subtext = _label("", Vector2(292, 638), 584, 16, QUIET)
	_subtext.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var back := _button("LessonBack", "‹　返回創角", Vector2(1123, 25), Vector2(119, 40),
		func(): back_requested.emit())
	back.theme_type_variation = &"DockButton"
	back.focus_mode = Control.FOCUS_NONE
	_primary = _button("LessonMove", "", Vector2(914, 632), Vector2(313, 44), _activate)
	_primary.theme_type_variation = &"DockPrimary"
	_retry = _button("LessonRetry", "重來 [Esc]", Vector2(1036, 592), Vector2(191, 32), _try_again)
	_retry.theme_type_variation = &"DockButton"
	_alternate = _button("LessonAlternate", "", Vector2(915, 590), Vector2(312, 35), _activate_alternate)
	_alternate.theme_type_variation = &"DockButton"
	for i in range(3):
		var keys := ["Z", "X", "C"]
		_parts.append(_button("LessonPart%d" % i, "%s [%s]" % [Encounter.part_name(i), keys[i]],
			Vector2(915 + 104 * i, 590), Vector2(99, 35), _pick_part.bind(i)))
	_refresh()


func _physics_process(delta: float) -> void:
	var direction := Vector2(
		float(_held(KEY_D, KEY_RIGHT)) - float(_held(KEY_A, KEY_LEFT)),
		float(_held(KEY_S, KEY_DOWN)) - float(_held(KEY_W, KEY_UP))
	)
	match phase:
		Phase.FREE:
			if direction != Vector2.ZERO:
				_goal = Vector2.INF
				player = _clamp(player + direction.normalized() * Encounter.PLAYER_MOVE_SPEED * delta)
			elif _goal.is_finite():
				player = player.move_toward(_goal, Encounter.PLAYER_MOVE_SPEED * delta)
			if player.distance_to(walk_marker) <= 0.26 * Arena.UNIT:
				player = walk_marker
				_goal = Vector2.INF
				_set_phase(Phase.MOVE_READY)
		Phase.MOVE_PICK:
			if direction != Vector2.ZERO:
				candidate = candidate if candidate.is_finite() else player
				candidate = _clamp(candidate + direction.normalized() * 150.0 * delta)
				_refresh()
		Phase.MOVE_WALK:
			player = player.move_toward(_goal, Encounter.PLAYER_MOVE_SPEED * delta)
			if player.is_equal_approx(_goal):
				_set_phase(Phase.MOVE_RESULT)
		Phase.GUARD_TELL:
			_practice.step(delta)
			if _practice.windup <= 0:
				charge = _practice.charge
				_set_phase(Phase.GUARD_RESULT)
			else:
				_refresh()


func _process(delta: float) -> void:
	for i in range(_effects.size() - 1, -1, -1):
		_effects[i].age += delta
		if _effects[i].age > CombatFx.MAX_AGE:
			_effects.remove_at(i)
	queue_redraw()


func _input(event: InputEvent) -> void:
	var viewport := get_viewport()
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if key == KEY_ENTER:
			var focused := viewport.gui_get_focus_owner() as Button
			if focused != null and is_ancestor_of(focused) and focused.is_visible_in_tree() and not focused.disabled:
				return
		if _shortcut(key):
			viewport.set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if phase in [Phase.MOVE_PICK, Phase.AIM_PICK, Phase.AIM_CONFIRM]:
			_try_again()
			viewport.set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and phase == Phase.MOVE_PICK and WALK_LIMITS.has_point(event.position):
		candidate = event.position
		_refresh()
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if not WALK_LIMITS.has_point(event.position):
		return
	match phase:
		Phase.FREE:
			_goal = event.position
		Phase.MOVE_PICK:
			candidate = event.position
			_commit_move()
		Phase.AIM_PICK, Phase.AIM_CONFIRM:
			var difference: Vector2 = event.position - _dummy
			if absf(difference.x) <= 37.0 and difference.y >= -66.0 and difference.y <= 41.0:
				_pick_part(Encounter.Parts.HEAD if difference.y < -26.0 else \
					Encounter.Parts.LEGS if difference.y >= 12.0 else Encounter.Parts.BODY)
	accept_event()


func _shortcut(key: Key) -> bool:
	if key == KEY_1 and phase in [Phase.MOVE_READY, Phase.MOVE_RESULT]:
		if phase == Phase.MOVE_RESULT:
			_try_again()
		else:
			_activate()
	elif key in [KEY_2, KEY_3] and phase == Phase.AIM_READY:
		_begin_aim(key == KEY_3)
	elif key in [KEY_4, KEY_5] and phase == Phase.GUARD_TELL:
		_start_defense(key == KEY_5)
	elif key in [KEY_SPACE, KEY_ENTER] and phase not in [Phase.FREE, Phase.MOVE_WALK, Phase.GUARD_TELL, Phase.DONE]:
		_activate()
	elif key == KEY_ESCAPE and phase in [Phase.MOVE_PICK, Phase.MOVE_RESULT, Phase.AIM_PICK, Phase.AIM_CONFIRM, Phase.GUARD_RESULT]:
		_try_again()
	elif key in [KEY_Z, KEY_X, KEY_C] and phase in [Phase.AIM_PICK, Phase.AIM_CONFIRM]:
		_pick_part([KEY_Z, KEY_X, KEY_C].find(key))
	else:
		return false
	return true


func _activate() -> void:
	match phase:
		Phase.MOVE_READY:
			candidate = move_marker
			_set_phase(Phase.MOVE_PICK)
		Phase.MOVE_PICK:
			_commit_move()
		Phase.MOVE_RESULT:
			if _can_follow():
				_prepare_aim_lesson(weapon != Encounter.Weapon.BOW)
			else:
				_try_again()
		Phase.AIM_READY:
			_begin_aim(_signature_required)
		Phase.AIM_CONFIRM:
			_do_strike()
		Phase.AIM_RESULT:
			if _using_signature:
				_begin_guard_lesson()
			else:
				_sword_normal_available = false
				charge = Encounter.MAX_CHARGE
				_prepare_aim_lesson(true)
		Phase.GUARD_READY:
			_practice = _new_practice()
			_practice._start_windup(false)
			_practice.windup = GUARD_WINDUP
			_set_phase(Phase.GUARD_TELL)
		Phase.GUARD_TELL:
			_start_defense(false)
		Phase.GUARD_RESULT:
			if _defense_checked:
				_set_phase(Phase.DONE)
				completed.emit()
			else:
				_try_again()


func _activate_alternate() -> void:
	if phase == Phase.AIM_READY:
		_begin_aim(false)
	elif phase == Phase.GUARD_TELL:
		_start_defense(true)


func _prepare_aim_lesson(signature: bool) -> void:
	_signature_required = signature
	var range_steps := float(_practice.attack_range(signature))
	var distance := 75.0 if weapon == Encounter.Weapon.GREATSWORD else (range_steps - .65) * Arena.UNIT
	_dummy = _clamp(player + Vector2(distance, 0))
	_set_phase(Phase.AIM_READY)


func _begin_aim(signature: bool) -> void:
	if signature != _signature_required and not _offers_sword_normal():
		return
	_using_signature = signature
	selected_part = -1
	_set_phase(Phase.AIM_PICK)


func _offers_sword_normal() -> bool:
	return weapon == Encounter.Weapon.GREATSWORD and _sword_normal_available


func _commit_move() -> void:
	if not candidate.is_finite():
		_refresh()
		return
	var length := player.distance_to(candidate)
	var cost := length / Arena.UNIT * Encounter.MOVE_COST
	if length < 1.0 or cost > charge + Encounter.EPS:
		_refresh()
		return
	_walk_amount = length / Arena.UNIT
	_cost = cost
	charge = maxf(0.0, charge - cost)
	_goal = candidate
	_set_phase(Phase.MOVE_WALK)


func _can_follow() -> bool:
	return charge >= Encounter.MIN_FOLLOW_CHARGE - Encounter.EPS


func _pick_part(index: int) -> void:
	selected_part = index
	_set_phase(Phase.AIM_CONFIRM)


func _new_practice() -> Encounter:
	var model := Encounter.new(weapon)
	if _practice != null:
		model.mana = _practice.mana
	model.player = player
	model.wolf = _dummy
	model.wolf_state = Encounter.Wolf.HOSTILE
	model.in_battle = true
	model._rng.seed = 51
	model.charge = charge
	model.impact.connect(_record_impact)
	model.feedback.connect(_record_feedback)
	return model


func _do_strike() -> void:
	_practice = _new_practice()
	if charge < Encounter.MAX_CHARGE - Encounter.EPS:
		_practice.phase = Encounter.Phase.FOLLOW
	if not _practice.choose_attack(_using_signature):
		_set_phase(Phase.AIM_READY)
		_result.text = _practice.attack_block_reason(_using_signature)
		return
	_practice.choose_part(selected_part)
	_strike_feedback = ""
	_strike_resolving = true
	var fired := _practice.finish_attack()
	_strike_resolving = false
	if not fired:
		return
	charge = _practice.charge
	_dummy = _practice.wolf
	_set_phase(Phase.AIM_RESULT)


func _begin_guard_lesson() -> void:
	_dummy = player + Vector2(Arena.UNIT, 0)
	charge = Encounter.MAX_CHARGE
	guard_success = false
	_defense_checked = false
	_defense_kind = ""
	damage = 0.0
	_effects.clear()
	_set_phase(Phase.GUARD_READY)


func _can_start_defense(use_dodge: bool) -> bool:
	if use_dodge and weapon != Encounter.Weapon.STAFF:
		return false
	var duration := Encounter.BLOCK_DURATION
	if use_dodge or weapon == Encounter.Weapon.BOW:
		duration = Encounter.DODGE_DURATION
	elif weapon == Encounter.Weapon.STAFF:
		duration = Encounter.WARD_DURATION
	return _practice.windup <= duration - .04 and _practice.can_guard(use_dodge)


func _start_defense(use_dodge: bool) -> void:
	if _can_start_defense(use_dodge):
		_practice.begin_guard(use_dodge)
		_refresh()


func _record_feedback(message: String) -> void:
	if _strike_resolving:
		_strike_feedback = message


func _record_impact(kind: String, from: Vector2, to: Vector2, amount: float) -> void:
	_effects.push_back({"kind": kind, "from": from, "to": to, "amount": amount, "age": 0.0})
	if _strike_resolving or kind in ["blocked", "bite", "dodge", "dodge_fail", "ward_hit"]:
		damage = amount
	if phase == Phase.GUARD_TELL and kind in ["blocked", "dodge", "dodge_fail", "ward_hit"]:
		_defense_checked = true
		_defense_kind = kind
	if kind in ["blocked", "dodge", "ward_hit"]:
		guard_success = true


func _try_again() -> void:
	match phase:
		Phase.MOVE_PICK:
			candidate = Vector2.INF
			_set_phase(Phase.MOVE_READY)
		Phase.MOVE_RESULT:
			player = walk_marker
			charge = Encounter.MAX_CHARGE
			candidate = Vector2.INF
			_set_phase(Phase.MOVE_READY)
		Phase.AIM_PICK, Phase.AIM_CONFIRM:
			selected_part = -1
			_set_phase(Phase.AIM_READY)
		Phase.GUARD_RESULT:
			_begin_guard_lesson()


func _set_phase(next: Phase) -> void:
	phase = next
	_refresh()


func _refresh() -> void:
	var stage := 0 if phase == Phase.FREE else 1 if phase <= Phase.MOVE_RESULT else \
		2 if phase <= Phase.AIM_RESULT else 3
	for i in range(_steps.size()):
		_steps[i].modulate = GOLD if i == stage else MOSS if i < stage else QUIET
	_charge_label.text = "行動讀條  %s／100" % Encounter.fmt_charge(charge)
	if _mana_label != null:
		_mana_label.text = "魔力  %s／%s MP" % [Encounter.fmt(_practice.mana), Encounter.fmt(_practice.max_mana)]
	_meter.value = charge
	_retry.visible = phase in [Phase.MOVE_PICK, Phase.MOVE_RESULT]
	_primary.visible = phase not in [Phase.FREE, Phase.MOVE_WALK, Phase.AIM_PICK, Phase.DONE]
	_alternate.visible = (phase == Phase.AIM_READY and _offers_sword_normal()) or \
		(phase == Phase.GUARD_TELL and weapon == Encounter.Weapon.STAFF and _practice.guard_left <= 0.0)
	for part_button in _parts:
		part_button.visible = phase in [Phase.AIM_PICK, Phase.AIM_CONFIRM]
	for i in range(_parts.size()):
		_parts[i].theme_type_variation = &"DockPrimary" if selected_part == i else &"DockButton"
	var minimum := Encounter.fmt(Encounter.MIN_FOLLOW_CHARGE)
	var opening_attack := _practice.attack_name(weapon != Encounter.Weapon.BOW)
	match phase:
		Phase.FREE:
			_help("去金色圓圈", "練習走到指定位置", "WASD、方向鍵或點地移動。")
		Phase.MOVE_READY:
			_help("走位練習可慢慢選落點", "讀條滿了，先選走位", "按 1 開始選落點。金圈離你一身位。")
			_act("LessonMove", "選擇走位 [1]")
		Phase.MOVE_PICK:
			var amount := player.distance_to(candidate) / Arena.UNIT
			var cost := amount * Encounter.MOVE_COST
			var projected := charge - cost
			var next := "可接%s" % opening_attack if projected >= Encounter.MIN_FOLLOW_CHARGE - Encounter.EPS else \
				("讀條不足以走到這裡" if projected < -Encounter.EPS else "可走位，剩餘讀條不足以接招")
			_help("%s　｜　%s 身位・耗 %s・剩 %s" % [
				next, Encounter.fmt(amount), Encounter.fmt(cost), Encounter.fmt_charge(projected)
			], "選擇落點", "點地或用方向鍵移游標。至少留 %s 讀條才能接招。" % minimum)
			_act("LessonConfirmMove", "確認落點 [空白鍵]", cost > charge + Encounter.EPS or amount * Arena.UNIT < 1.0)
		Phase.MOVE_WALK:
			_help("已扣 %s 讀條" % Encounter.fmt(_cost), "正在走向選定的落點", "行走時，實戰的操作倒數會暫停。")
		Phase.MOVE_RESULT:
			_help("走了 %s 身位    耗 %s    剩 %s" % [
				Encounter.fmt(_walk_amount), Encounter.fmt(_cost), Encounter.fmt_charge(charge)
			], "可以接%s" % opening_attack if _can_follow() else "讀條不足，還不能接%s" % opening_attack,
				"至少留 %s 讀條就能接一招。收手也能保留這些讀條。" % minimum if _can_follow()
					else "先回到起點，再用較短的距離試一次。")
			_act("LessonNext", "練習%s [空白鍵]" % opening_attack if _can_follow() else "回起點重試 [1]")
		Phase.AIM_READY, Phase.AIM_PICK, Phase.AIM_CONFIRM, Phase.AIM_RESULT:
			_refresh_aim()
		Phase.GUARD_READY, Phase.GUARD_TELL, Phase.GUARD_RESULT:
			_refresh_defense()


func _refresh_aim() -> void:
	var signature := _signature_required if phase == Phase.AIM_READY else _using_signature
	var attack := _practice.attack_name(signature)
	match phase:
		Phase.AIM_READY:
			var range_steps := Encounter.fmt(_practice.attack_range(signature))
			var details := "先選攻擊，再指定木靶部位。"
			if _offers_sword_normal():
				details = "普通攻擊和重擊都可指定部位。"
				_alternate.text = "%s [2]" % _practice.attack_name(false)
				_alternate.disabled = false
			elif weapon == Encounter.Weapon.BOW and signature:
				details = "狙擊要站定並等讀條全滿，出手後有 %s 秒獨立冷卻。" % Encounter.fmt(Encounter.SNIPE_COOLDOWN)
			elif weapon == Encounter.Weapon.STAFF:
				details = "每次出手消耗 %s MP，戰鬥中每 2 秒回復 1 MP。" % Encounter.fmt(Encounter.MAGIC_BOLT_COST)
			_help("木靶距離 %s 身位　｜　%s射程 %s 身位" % [
				Encounter.fmt(player.distance_to(_dummy) / Arena.UNIT), attack, range_steps,
			], "使用%s" % attack, details)
			_act("LessonHeavy" if signature else "LessonNormal", "%s [%d]" % [attack, 3 if signature else 2])
		Phase.AIM_PICK:
			_help("%s　｜　選身體、頭部或腿部" % attack,
				"選你想打的位置", "點木靶或按 Z 選身體、X 選頭部、C 選腿部。")
		Phase.AIM_CONFIRM:
			var name := Encounter.part_name(selected_part)
			var details := "按空白鍵確認。你也可以再點其他部位。"
			if weapon != Encounter.Weapon.GREATSWORD:
				details = "按空白鍵出手。瞄準後仍可能偏到其他部位或落空。"
			_help("%s瞄準木靶的%s" % [attack, name], "現在可以出手", details)
			_act("LessonConfirm", "出手 [空白鍵]")
		Phase.AIM_RESULT:
			var status := _strike_feedback if not _strike_feedback.is_empty() else "%s已出手。" % attack
			var next := _practice.defense_name() if signature else _practice.attack_name(true)
			var details := "接下來會補滿讀條，練習%s。" % next
			if weapon == Encounter.Weapon.STAFF:
				details = "本次扣除 %s MP。接著練習能消耗 MP 的防禦。" % Encounter.fmt(Encounter.MAGIC_BOLT_COST)
			_help(status, "%s已出手，讀條歸零" % attack, details)
			_act("LessonNext", "練習%s [空白鍵]" % next)


func _refresh_defense() -> void:
	var defense := _practice.defense_name()
	match phase:
		Phase.GUARD_READY:
			var details := "按空白鍵開始。待指令亮起時，按 4 發動%s。" % defense
			if weapon == Encounter.Weapon.STAFF:
				details = "按 4 發動防禦，消耗 %s MP。也可等閃避時機按 5。" % Encounter.fmt(Encounter.WARD_COST)
			_help("木靶攻擊前會顯示紅圈", "練習%s" % defense, details)
			_act("LessonTestGuard", "開始練習 [空白鍵]")
		Phase.GUARD_TELL:
			var raised := _practice.guard_left > 0.0
			var available := _can_start_defense(false)
			var instruction := "防禦中" if raised else "現在按 4 %s" % defense if available else "等紅圈縮小"
			var details := "在紅圈消失前發動。" if available else "指令亮起時，進入有效的防禦時機。"
			if raised:
				details = "等待木靶出手。"
			elif weapon == Encounter.Weapon.STAFF:
				_alternate.text = "%s [5]" % _practice.defense_name(true)
				_alternate.disabled = not _can_start_defense(true)
			_help("木靶準備攻擊", instruction, details)
			_act("LessonGuard", "%s [4]" % defense, not available)
		Phase.GUARD_RESULT:
			var instruction := "這次沒接到攻擊"
			var details := "重試會補滿讀條。等防禦指令亮起，再發動。"
			match _defense_kind:
				"blocked":
					instruction = "格擋成功"
					details = "原本 8 點傷害，格擋後減為 %s 點。" % Encounter.fmt(damage)
				"ward_hit":
					instruction = "魔力防禦成功"
					details = "消耗 MP 展開防禦，本次傷害減為 %s 點。" % Encounter.fmt(damage)
				"dodge":
					instruction = "閃避成功"
					details = "在攻擊命中時進入閃避判定，這次完全避開了。"
				"dodge_fail":
					instruction = "閃避時機正確"
					details = "這次閃避判定失敗，時機正確時也有機會被打中。"
			_help("承受 %s 點傷害" % Encounter.fmt(damage), instruction, details)
			_act("LessonContinue" if _defense_checked else "LessonRetryGuard",
				"進入林地 [空白鍵]" if _defense_checked else "重試防禦 [空白鍵]")


func _help(status: String, instruction: String, details: String) -> void:
	_result.text = status
	_instruction.text = instruction
	_subtext.text = details


func _act(id: String, text: String, disabled: bool = false) -> void:
	_primary.name = id
	_primary.text = text
	_primary.disabled = disabled


func _held(primary: Key, secondary: Key) -> bool:
	return Input.is_physical_key_pressed(primary) or Input.is_physical_key_pressed(secondary)


func _clamp(point: Vector2) -> Vector2:
	return point.clamp(WALK_LIMITS.position, WALK_LIMITS.end - Vector2(0.01, 0.01))


func _label(value: String, position_: Vector2, width_: float, font_size: int, color := PAPER) -> Label:
	var label := Label.new()
	label.position = position_
	label.size.x = width_
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func _button(id: String, value: String, at: Vector2, dimensions: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.position = at
	button.size = dimensions
	button.text = value
	button.pressed.connect(action)
	add_child(button)
	return button


func _bar_style(color: Color) -> StyleBoxFlat:
	var theme_box := StyleBoxFlat.new()
	theme_box.bg_color = color
	theme_box.set_corner_radius_all(4)
	theme_box.set_content_margin_all(0)
	return theme_box


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var frame := get_theme_stylebox("journey_frame", "Panel")
	draw_style_box(frame, FIELD)
	draw_rect(FIELD.grow(-5.0), GROUND)
	draw_rect(FIELD.grow(-10.0), Color("#73737345"), false, 1.0)
	draw_style_box(frame, Rect2(38, 583, 1204, 111))
	draw_line(Vector2(271, 602), Vector2(271, 675), RULE)
	draw_line(Vector2(51, 590), Vector2(196, 590), Color("#c7c7c758"), 1.0)
	_caption(Vector2(1028, 146), "一身位", QUIET, 15)
	var scale_start := Vector2(1107, 140)
	var scale_end := scale_start + Vector2(Arena.UNIT, 0)
	draw_line(scale_start, scale_end, MOSS, 1.4, true)
	draw_line(scale_start - Vector2(0, 4), scale_start + Vector2(0, 4), MOSS, 1.4, true)
	draw_line(scale_end - Vector2(0, 4), scale_end + Vector2(0, 4), MOSS, 1.4, true)
	var grid_tint := Color("#68686843") if phase in [Phase.MOVE_PICK, Phase.MOVE_READY] else Color("#62626227")
	for x in range(83, 1220, 58):
		draw_line(Vector2(x, 167), Vector2(x, 548), grid_tint)
	for y in range(167, 556, 58):
		draw_line(Vector2(64, y), Vector2(1216, y), grid_tint)
	for i in range(_steps.size()):
		var center := Vector2(731 + i * 106, 67)
		var active := _steps[i].modulate == GOLD
		draw_line(center - Vector2(42, 0), center + Vector2(42, 0),
			GOLD if active else RULE, 2.0 if active else 1.0)

	if phase == Phase.FREE:
		_marker(walk_marker, GOLD, "練習起點")
		if _goal.is_finite():
			draw_dashed_line(player, _goal, Color(GOLD, .45), 1.5, 7.0, true, true)
	elif phase in [Phase.MOVE_READY, Phase.MOVE_PICK, Phase.MOVE_WALK]:
		if phase != Phase.MOVE_WALK:
			draw_arc(player, Arena.UNIT, 0.0, TAU, 64, Color(MOSS, .61), 1.5, true)
			_marker(move_marker, GOLD, "一身位")
		if phase == Phase.MOVE_PICK and candidate.is_finite():
			var cost := player.distance_to(candidate) / Arena.UNIT * Encounter.MOVE_COST
			var tint := MOSS if cost <= charge - Encounter.MIN_FOLLOW_CHARGE + Encounter.EPS else \
				GOLD if cost <= charge + Encounter.EPS else RUST
			draw_dashed_line(player, candidate, tint, 2.0, 7.0, true, true)
			draw_circle(candidate, 7.0, tint, false, 2.0, true)
		elif phase == Phase.MOVE_WALK:
			draw_dashed_line(player, _goal, MOSS, 1.5, 6.0, true, true)
			_marker(_goal, MOSS, "落點")
	if phase >= Phase.AIM_READY:
		if phase in [Phase.AIM_READY, Phase.AIM_PICK, Phase.AIM_CONFIRM]:
			_draw_attack_reach(_signature_required if phase == Phase.AIM_READY else _using_signature)
		_draw_dummy()
	if phase == Phase.GUARD_TELL and _practice != null:
		var fraction := clampf(_practice.windup / GUARD_WINDUP, 0.0, 1.0)
		draw_circle(_dummy, Arena.UNIT * 1.1, Color(RUST, .095))
		draw_arc(_dummy, Arena.UNIT * 1.1, -PI / 2.0, -PI / 2.0 + TAU * fraction, 76, RUST, 2.0, true)
		_caption(_dummy + Vector2(-47, -83), "即將攻擊", RUST, 17)
	if _practice != null and phase == Phase.GUARD_TELL and _practice.guard_left > 0.0:
		draw_arc(player, 28.0, 0.0, TAU, 55, GOLD, 2.0, true)
	draw_circle(player, 23.0, INK)
	draw_circle(player, 23.0, Color("#666666"), false, 1.2, true)
	var toward := walk_marker if phase == Phase.FREE else move_marker if phase <= Phase.MOVE_RESULT else _dummy
	LineArt.traveler(self, player, weapon, PAPER, -1.0 if toward.x < player.x else 1.0)
	_caption(player + Vector2(-26, 37), display_name, PAPER, 16)
	for effect in _effects:
		CombatFx.draw_effect(self, effect, FIELD.grow(-15))


func _draw_attack_reach(signature: bool) -> void:
	const SEGMENTS := 96
	var radius := float(_practice.attack_range(signature)) * Arena.UNIT
	var bounds := FIELD.grow(-14)
	var previous := player + Vector2(radius, 0)
	for index in range(1, SEGMENTS + 1):
		var point := player + Vector2.from_angle(TAU * float(index) / SEGMENTS) * radius
		if bounds.has_point(previous) and bounds.has_point(point):
			draw_line(previous, point, Color(MOSS, .38), 1.0, true)
		previous = point
	if weapon != Encounter.Weapon.GREATSWORD:
		var direction := player.direction_to(_dummy)
		draw_dashed_line(player + direction * 22.0, _dummy - direction * 28.0, Color(GOLD, .46), 1.2, 7.0, true, true)


func _draw_dummy() -> void:
	draw_line(_dummy + Vector2(0, -33), _dummy + Vector2(0, 37), QUIET, 4.0, true)
	draw_line(_dummy + Vector2(-25, -16), _dummy + Vector2(25, -16), QUIET, 3.0, true)
	draw_line(_dummy + Vector2(-23, 37), _dummy + Vector2(23, 37), QUIET, 3.0, true)
	draw_circle(_dummy + Vector2(0, -44), 13.0, QUIET, false, 2.0, true)
	var aiming := phase in [Phase.AIM_PICK, Phase.AIM_CONFIRM]
	if aiming:
		var positions := [-6, -44, 25]
		for i in range(3):
			var point := _dummy + Vector2(0, positions[i])
			draw_circle(point, 10 if selected_part == i else 5,
				GOLD if selected_part == i else MOSS, false, 1.6, true)
			_caption(point + Vector2(35, 5), Encounter.part_name(i), GOLD if selected_part == i else MOSS, 15)
	else:
		_caption(_dummy + Vector2(-20, 60), "木靶", QUIET, 15)


func _marker(point: Vector2, tint: Color, word: String) -> void:
	draw_circle(point, 16, Color(tint, .1))
	draw_circle(point, 16, tint, false, 1.5, true)
	draw_circle(point, 6, tint, false, 1.2, true)
	_caption(point + Vector2(-22, -24), word, tint, 15)


func _caption(at: Vector2, value: String, tint: Color, font_size: int) -> void:
	draw_string(get_theme_default_font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
