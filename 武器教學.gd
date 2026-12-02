extends Control

signal completed
signal back_requested

const Arena = preload("res://戰場座標與路徑.gd")
const Encounter = preload("res://戰鬥與讀條.gd")
const CombatFx = preload("res://戰鬥特效.gd")
const LineArt = preload("res://角色白描.gd")
const FIELD := Rect2(38, 108, 1204, 452)
const ACTION_BAR := Rect2(38, 578, 1204, 115)
const WALK_LIMITS := Rect2(105, 210, 1070, 283)
const SPAWN := Vector2(382, 388)
const GUARD_WINDUP := 1.45
const INK := Color("#080808")
const GROUND := Color("#0c0c0c")
const RULE := Color("#343434")
const MOSS := Color("#d9d9d9")
const GOLD := Color("#f8f8f8")
const MANA_TINT := Color("#cccccc")
const PAPER := Color("#eeeeee")
const QUIET := Color("#a4a4a4")
const LANDMARK := Color("#454545")
const TARGET_PART_Y := [-6.0, -44.0, 25.0]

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
	var title := _label("%s練習場" % _practice.weapon_name(), Vector2(47, 14), 550, 34)
	title.theme_type_variation = &"JourneyHeading"
	_instruction = _label("", Vector2(48, 64), 590, 22)
	_instruction.theme_type_variation = &"JourneyHeading"
	var names := ["移動", "走位", "攻擊", "防禦"]
	for i in range(4):
		var item := _label(names[i], Vector2(665 + i * 103, 34), 89, 17, Color.WHITE)
		item.theme_type_variation = &"JourneyHeading"
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_steps.append(item)

	_charge_label = _label("", Vector2(58, 601), 199, 17, MOSS)
	_meter = ProgressBar.new()
	_meter.position = Vector2(59, 636)
	_meter.show_percentage = false
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.add_theme_stylebox_override("background", _bar_style(Color("#303030")))
	_meter.add_theme_stylebox_override("fill", _bar_style(MOSS))
	add_child(_meter)
	_meter.size = Vector2(185, 5)
	if weapon == Encounter.Weapon.STAFF:
		_mana_label = _label("", Vector2(58, 654), 199, 16, MANA_TINT)
	_subtext = _label("", Vector2(270, 598), 599, 17, PAPER)
	_subtext.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result = _label("", Vector2(270, 652), 599, 16, QUIET)
	_result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var back := _button("LessonBack", "‹　返回創角", Vector2(1123, 25), Vector2(119, 40),
		func(): back_requested.emit())
	back.theme_type_variation = &"DockButton"
	back.focus_mode = Control.FOCUS_NONE
	_primary = _button("LessonMove", "", Vector2(892, 637), Vector2(329, 41), _activate)
	_primary.theme_type_variation = &"DockPrimary"
	_retry = _button("LessonRetry", "", Vector2(892, 637), Vector2(110, 41), _try_again)
	_retry.theme_type_variation = &"DockButton"
	_alternate = _button("LessonAlternate", "", Vector2(892, 590), Vector2(329, 35), _activate_alternate)
	_alternate.theme_type_variation = &"DockButton"
	for i in range(3):
		var keys := ["Z", "X", "C"]
		_parts.append(_button("LessonPart%d" % i, "%s [%s]" % [Encounter.part_name(i), keys[i]],
			Vector2(892 + 111 * i, 590), Vector2(107, 35), _pick_part.bind(i)))
	move_child(_retry, -1)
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
			if difference.x >= -37.0 and difference.x <= 94.0 and difference.y >= -66.0 and difference.y <= 41.0:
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
				_prepare_aim_lesson(weapon == Encounter.Weapon.STAFF)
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
	if phase == Phase.GUARD_TELL:
		_start_defense(true)


func _prepare_aim_lesson(signature: bool) -> void:
	_signature_required = signature
	_effects.clear()
	var range_steps := float(_practice.attack_range(signature))
	var distance := 75.0 if weapon == Encounter.Weapon.GREATSWORD else (range_steps - .65) * Arena.UNIT
	_dummy = _clamp(player + Vector2(distance, 0))
	_set_phase(Phase.AIM_READY)


func _begin_aim(signature: bool) -> void:
	if signature != _signature_required:
		return
	_using_signature = signature
	selected_part = -1
	_set_phase(Phase.AIM_PICK)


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
	return _practice.windup <= _defense_duration(use_dodge) - .04 and _practice.can_guard(use_dodge)


func _defense_duration(use_dodge: bool) -> float:
	var duration := Encounter.BLOCK_DURATION
	if use_dodge or weapon == Encounter.Weapon.BOW:
		duration = Encounter.DODGE_DURATION
	elif weapon == Encounter.Weapon.STAFF:
		duration = Encounter.WARD_DURATION
	return duration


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
	var choosing_aim := phase in [Phase.AIM_PICK, Phase.AIM_CONFIRM]
	_retry.visible = phase == Phase.MOVE_PICK or (phase == Phase.MOVE_RESULT and _can_follow()) or choosing_aim
	_retry.text = "重走 [1]" if phase == Phase.MOVE_RESULT else "收手 [Esc]"
	_primary.visible = phase not in [Phase.FREE, Phase.MOVE_WALK, Phase.AIM_PICK, Phase.DONE]
	_primary.position.x = 1011.0 if _retry.visible else 892.0
	_primary.size.x = 1221.0 - _primary.position.x
	_alternate.visible = phase == Phase.GUARD_TELL and weapon == Encounter.Weapon.STAFF and _practice.guard_left <= 0.0
	for part_button in _parts:
		part_button.visible = choosing_aim
	for i in range(_parts.size()):
		_parts[i].theme_type_variation = &"DockPrimary" if selected_part == i else &"DockButton"
	var minimum := Encounter.fmt(Encounter.MIN_FOLLOW_CHARGE)
	var opening_attack := _practice.attack_name(weapon == Encounter.Weapon.STAFF)
	match phase:
		Phase.FREE:
			_help("走到白圈後，開始練習如何使用行動讀條。", "先走到練習起點",
				"用 WASD 或方向鍵移動，也可以左鍵點地。")
		Phase.MOVE_READY:
			_help("每走一身位會消耗 %s 點讀條。" % Encounter.fmt(Encounter.MOVE_COST),
				"用行動讀條走一身位", "按 1 開始走位，再選離你一身位的白圈。")
			_act("LessonMove", "選擇走位 [1]")
		Phase.MOVE_PICK:
			var amount := player.distance_to(candidate) / Arena.UNIT
			var cost := amount * Encounter.MOVE_COST
			var projected := charge - cost
			var next := "可接%s" % opening_attack if projected >= Encounter.MIN_FOLLOW_CHARGE - Encounter.EPS else \
				("讀條不足以走到這裡" if projected < -Encounter.EPS else "可走位，剩餘讀條不足以接招")
			_help("%s　｜　%s 身位・耗 %s・剩 %s" % [
				next, Encounter.fmt(amount), Encounter.fmt(cost), Encounter.fmt_charge(projected)
			], "選擇落點", "左鍵確認地點，或用方向鍵移動準星再按空白鍵。留下 %s 讀條才可接招。" % minimum)
			_act("LessonConfirmMove", "確認落點 [空白鍵]", cost > charge + Encounter.EPS or amount * Arena.UNIT < 1.0)
		Phase.MOVE_WALK:
			_help("已扣 %s 點讀條" % Encounter.fmt(_cost), "沿虛線走到落點",
				"移動期間，讀條停在扣除後的數值。抵達後再決定是否接招。")
		Phase.MOVE_RESULT:
			_help("走了 %s 身位    耗 %s    剩 %s" % [
				Encounter.fmt(_walk_amount), Encounter.fmt(_cost), Encounter.fmt_charge(charge)
			], "走位後接一招" if _can_follow() else "讀條不足，還不能接招",
				"你保留了至少 %s 讀條。按空白鍵，接著練習%s。" % [minimum, opening_attack] if _can_follow()
					else "按 1 回到起點。選近一點的落點，試著留至少 %s 讀條。" % minimum)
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
			var details := "按 2 後，從木靶的頭部、身體和腿部選一處瞄準。"
			if weapon == Encounter.Weapon.GREATSWORD and signature:
				details = "按 3 發動重擊。木靶在射程內時，重擊命中你指定的部位。"
			elif weapon == Encounter.Weapon.BOW and signature:
				details = "狙擊要站定且讀條全滿。這次已補滿讀條，出手後會冷卻 %s 秒。" % Encounter.fmt(Encounter.SNIPE_COOLDOWN)
			elif weapon == Encounter.Weapon.STAFF:
				details = "按 3 施放魔力彈，每發消耗 %s MP。實戰每 2 秒回復 1 MP。" % Encounter.fmt(Encounter.MAGIC_BOLT_COST)
			_help("木靶距離 %s 身位　｜　%s射程 %s 身位" % [
				Encounter.fmt(player.distance_to(_dummy) / Arena.UNIT), attack, range_steps,
			], "練習%s" % attack, details)
			_act("LessonHeavy" if signature else "LessonNormal", "%s [%d]" % [attack, 3 if signature else 2])
		Phase.AIM_PICK:
			_help("%s已準備。Esc 或右鍵收手時會保留讀條。" % attack,
				"選擇瞄準部位", "左鍵點木靶，或按 Z 選身體、X 選頭部、C 選腿部。")
		Phase.AIM_CONFIRM:
			var name := Encounter.part_name(selected_part)
			var details := "按空白鍵確認。你也可以再點其他部位。"
			if weapon != Encounter.Weapon.GREATSWORD:
				details = "按空白鍵出手。瞄準後仍可能偏到其他部位或落空。"
			_help("已選中%s。Esc 或右鍵可收手。" % name, "%s已瞄準%s" % [attack, name], details)
			_act("LessonConfirm", "出手 [空白鍵]")
		Phase.AIM_RESULT:
			var status := _strike_feedback if not _strike_feedback.is_empty() else "%s已出手。" % attack
			var next := _practice.defense_name() if signature else _practice.attack_name(true)
			var details := "出手後讀條會從零重新累積。下一項練習會先替你補滿讀條。"
			if weapon == Encounter.Weapon.STAFF:
				details = "這發消耗 %s MP，讀條也已用完。下一項練習會先補滿讀條。" % Encounter.fmt(Encounter.MAGIC_BOLT_COST)
			_help(status, "查看%s的結果" % attack, details)
			_act("LessonNext", "練習%s [空白鍵]" % next)


func _refresh_defense() -> void:
	var defense := _practice.defense_name()
	match phase:
		Phase.GUARD_READY:
			var details := "按空白鍵開始。木靶上方會顯示倒數，指令亮起就按 4。"
			if weapon == Encounter.Weapon.STAFF:
				details = "按 4 用 %s MP 展開防禦，也可以等閃避指令亮起後按 5。" % Encounter.fmt(Encounter.WARD_COST)
			_help("這場練習可以重試。", "練習%s" % defense, details)
			_act("LessonTestGuard", "開始練習 [空白鍵]")
		Phase.GUARD_TELL:
			var raised := _practice.guard_left > 0.0
			var available := _can_start_defense(false)
			var instruction := "防禦中" if raised else "現在按 4 %s" % defense if available else "等防禦指令亮起"
			var details := "在木靶倒數結束前發動%s。" % defense if available else "太早發動的話，防禦可能在攻擊到達前結束。"
			if raised:
				details = "已發動%s，等木靶出手後查看結果。" % _practice.defense_name(_practice.guard_mode == Encounter.Defense.DODGE)
			elif weapon == Encounter.Weapon.STAFF:
				_alternate.text = "%s [5]" % _practice.defense_name(true)
				_alternate.disabled = not _can_start_defense(true)
			_help("木靶將在 %.1f 秒後出手。" % _practice.windup, instruction, details)
			_act("LessonGuard", "%s [4]" % defense, not available)
		Phase.GUARD_RESULT:
			var instruction := "這次沒有防住"
			var details := "按空白鍵重試。下次等防禦指令亮起後再按。"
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
	draw_rect(FIELD, GROUND)
	draw_rect(FIELD, RULE, false, 1.0)
	draw_rect(ACTION_BAR, Color("#111111"))
	draw_line(ACTION_BAR.position, Vector2(ACTION_BAR.end.x, ACTION_BAR.position.y), RULE)
	for x: float in [253.0, 880.0]:
		draw_line(Vector2(x, 599), Vector2(x, 677), RULE)
	_draw_clearing()
	for i in range(_steps.size()):
		var center := Vector2(709.5 + i * 103, 68)
		var active := _steps[i].modulate == GOLD
		draw_line(center - Vector2(42, 0), center + Vector2(42, 0),
			GOLD if active else RULE, 2.0 if active else 1.0)

	if phase == Phase.FREE:
		_marker(walk_marker, GOLD, "練習起點")
		if _goal.is_finite():
			draw_dashed_line(player, _goal, Color(GOLD, .45), 1.5, 7.0, true, true)
	elif phase in [Phase.MOVE_READY, Phase.MOVE_PICK, Phase.MOVE_WALK]:
		if phase != Phase.MOVE_WALK:
			draw_arc(player, Arena.UNIT, 0.0, TAU, 64, Color(MOSS, .35), 1.15, true)
			_marker(move_marker, GOLD, "一身位")
			_draw_measure(player, move_marker)
		if phase == Phase.MOVE_PICK and candidate.is_finite():
			_draw_move_preview()
		elif phase == Phase.MOVE_WALK:
			draw_dashed_line(player, _goal, MOSS, 1.5, 6.0, true, true)
			_marker(_goal, MOSS, "落點")
	if phase >= Phase.AIM_READY:
		if phase in [Phase.AIM_READY, Phase.AIM_PICK, Phase.AIM_CONFIRM]:
			_draw_attack_reach(_signature_required if phase == Phase.AIM_READY else _using_signature)
		_draw_dummy()
	if phase == Phase.GUARD_TELL and _practice != null:
		_draw_guard_clock()
	if _practice != null and phase == Phase.GUARD_TELL and _practice.guard_left > 0.0:
		draw_arc(player, 28.0, 0.0, TAU, 55, GOLD, 2.0, true)
	draw_arc(player, 23.0, .21, TAU - .21, 36, LANDMARK, 1.15, true)
	var toward := walk_marker if phase == Phase.FREE else move_marker if phase <= Phase.MOVE_RESULT else _dummy
	LineArt.traveler(self, player, weapon, PAPER, -1.0 if toward.x < player.x else 1.0)
	_caption(player + Vector2(-26, 37), display_name, PAPER, 16)
	for effect in _effects:
		CombatFx.draw_effect(self, effect, FIELD.grow(-15))


func _draw_clearing() -> void:
	var fence := PackedVector2Array([
		Vector2(98, 188), Vector2(192, 175), Vector2(275, 178), Vector2(352, 163), Vector2(405, 166),
	])
	draw_polyline(fence, LANDMARK, 1.0, true)
	for post in fence:
		draw_line(post + Vector2(-2, -10), post + Vector2(2, 10), LANDMARK, 1.2, true)
	draw_polyline(PackedVector2Array([
		Vector2(781, 193), Vector2(842, 178), Vector2(918, 175), Vector2(1007, 163), Vector2(1114, 174),
	]), RULE, 1.1, true)
	draw_polyline(PackedVector2Array([
		Vector2(67, 469), Vector2(145, 465), Vector2(214, 484), Vector2(281, 518),
		Vector2(361, 528), Vector2(454, 516), Vector2(541, 536), Vector2(620, 538),
	]), LANDMARK, 1.1, true)
	draw_polyline(PackedVector2Array([
		Vector2(861, 539), Vector2(954, 510), Vector2(1037, 519), Vector2(1128, 496), Vector2(1189, 498),
	]), RULE, 1.1, true)
	for tuft: Vector2 in [Vector2(139, 213), Vector2(322, 188), Vector2(885, 198),
			Vector2(1071, 184), Vector2(194, 494), Vector2(480, 531), Vector2(1150, 508)]:
		draw_polyline(PackedVector2Array([
			tuft + Vector2(-6, -4), tuft, tuft + Vector2(2, -8), tuft + Vector2(4, -1), tuft + Vector2(10, -5),
		]), LANDMARK, 1.0, true)


func _draw_measure(from: Vector2, to: Vector2) -> void:
	var pad := Vector2(0, 56)
	var left := from + pad
	var right := to + pad
	draw_line(left, right, QUIET, 1, true)
	for edge: Vector2 in [left, right]:
		draw_line(edge - Vector2(0, 4), edge + Vector2(0, 4), QUIET, 1, true)


func _draw_move_preview() -> void:
	var distance := player.distance_to(candidate) / Arena.UNIT
	var projected := charge - distance * Encounter.MOVE_COST
	var reachable := projected >= -Encounter.EPS and distance * Arena.UNIT >= 1.0
	var tint := PAPER if projected >= Encounter.MIN_FOLLOW_CHARGE - Encounter.EPS else QUIET
	draw_dashed_line(player, candidate, Color(tint, .78 if reachable else .42), 1.45, 7.0, true, true)
	if reachable:
		draw_circle(candidate, 7.0, tint, false, 1.6, true)
	else:
		draw_line(candidate + Vector2(-4, -4), candidate + Vector2(4, 4), QUIET, 1.3, true)
		draw_line(candidate + Vector2(-4, 4), candidate + Vector2(4, -4), QUIET, 1.3, true)
	var note := "%s 身位  ·  剩 %s" % [Encounter.fmt(distance), Encounter.fmt_charge(projected)] \
		if reachable else ("超出走位距離" if projected < -Encounter.EPS else "選擇另一個落點")
	var at := (candidate + Vector2(13, 33)).clamp(FIELD.position + Vector2(10, 24), FIELD.end - Vector2(182, 8))
	draw_rect(Rect2(at + Vector2(-5, -17), Vector2(175, 25)), GROUND)
	_caption(at, note, tint if reachable else QUIET, 15)


func _draw_guard_clock() -> void:
	var fraction := clampf(_practice.windup / GUARD_WINDUP, 0.0, 1.0)
	var active := _practice.guard_left > 0.0 or _can_start_defense(false)
	var tint := PAPER if active else QUIET
	var left := _dummy + Vector2(-54, -80)
	var bar := Rect2(left, Vector2(108, 3))
	draw_rect(Rect2(left + Vector2(-6, -24), Vector2(120, 32)), GROUND)
	draw_rect(bar, RULE)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fraction, bar.size.y)), tint)
	var opening := clampf((_defense_duration(false) - .04) / GUARD_WINDUP, 0.0, 1.0)
	if opening < 1.0:
		var mark := left + Vector2(bar.size.x * opening, 0.0)
		draw_line(mark - Vector2(0, 4), mark + Vector2(0, 6), PAPER, 1.1, true)
	_caption(left + Vector2(5, -8), "出手 %.1f 秒" % _practice.windup, tint, 15)
	var direction := _dummy.direction_to(player)
	draw_line(_dummy + direction * 27.0, player - direction * 25.0, Color(tint, .48), 1.55, true)


func _draw_attack_reach(signature: bool) -> void:
	const SEGMENTS := 96
	var radius := float(_practice.attack_range(signature)) * Arena.UNIT
	var bounds := FIELD.grow(-14)
	var previous := player + Vector2(radius, 0)
	for index in range(1, SEGMENTS + 1):
		var point := player + Vector2.from_angle(TAU * float(index) / SEGMENTS) * radius
		if index % 3 != 0 and bounds.has_point(previous) and bounds.has_point(point):
			draw_line(previous, point, Color(MOSS, .38), 1.0, true)
		previous = point
	if weapon != Encounter.Weapon.GREATSWORD:
		var direction := player.direction_to(_dummy)
		draw_dashed_line(player + direction * 22.0, _dummy - direction * 28.0, Color(GOLD, .46), 1.2, 7.0, true, true)


func _draw_dummy() -> void:
	var aiming := phase in [Phase.AIM_PICK, Phase.AIM_CONFIRM]
	var selected := selected_part if aiming else -1
	var bands := [PAPER if selected == 0 else QUIET, PAPER if selected == 1 else QUIET,
		PAPER if selected == 2 else QUIET]
	draw_set_transform(_dummy)
	draw_polyline(PackedVector2Array([
		Vector2(-29, 37), Vector2(-19, 35), Vector2(-6, 36), Vector2(11, 35), Vector2(26, 37),
	]), LANDMARK, 1.25, true)
	draw_polyline(PackedVector2Array([
		Vector2(-12, 5), Vector2(-18, 26), Vector2(-21, 32), Vector2(-9, 31), Vector2(-3, 12),
	]), bands[2], 1.5, true)
	draw_polyline(PackedVector2Array([
		Vector2(9, 8), Vector2(15, 27), Vector2(20, 32), Vector2(8, 33), Vector2(2, 13),
	]), bands[2], 1.5, true)
	var torso := PackedVector2Array([
		Vector2(-24, -19), Vector2(-15, -24), Vector2(-4, -23), Vector2(12, -25), Vector2(22, -19),
		Vector2(19, -5), Vector2(15, 13), Vector2(-6, 14), Vector2(-17, 10),
	])
	draw_colored_polygon(torso, GROUND)
	torso.append(torso[0])
	draw_polyline(torso, bands[0], 1.45, true)
	draw_line(Vector2(-31, -18), Vector2(-24, -18), QUIET, 1.4, true)
	draw_line(Vector2(22, -20), Vector2(31, -22), QUIET, 1.4, true)
	draw_line(Vector2(-3, -24), Vector2(-3, -31), QUIET, 1.6, true)
	draw_polyline(PackedVector2Array([
		Vector2(-11, -46), Vector2(-9, -52), Vector2(-4, -55), Vector2(5, -54),
		Vector2(10, -50), Vector2(12, -42), Vector2(7, -34), Vector2(-3, -32),
		Vector2(-10, -35), Vector2(-11, -46),
	]), bands[1], 1.5, true)
	for i in range(4):
		var x := -12.0 + i * 7.0
		draw_line(Vector2(x, -15 + i % 2), Vector2(x + 3, -3), LANDMARK, 1.05, true)
	draw_line(Vector2(-16, 2), Vector2(16, -1), QUIET, 1.0, true)
	draw_set_transform(Vector2.ZERO)
	if aiming:
		for i in range(3):
			var point := _dummy + Vector2(0, TARGET_PART_Y[i])
			var tint: Color = bands[i]
			draw_circle(point, 4.0 if selected == i else 2.3, tint, true, -1, true)
			draw_line(point + Vector2(27, 0), point + Vector2(37, 0), tint, 1, true)
			_caption(point + Vector2(43, 5), Encounter.part_name(i), tint, 15)
	else:
		_caption(_dummy + Vector2(-20, 60), "木靶", QUIET, 15)


func _marker(point: Vector2, tint: Color, word: String) -> void:
	draw_arc(point, 15, .25, TAU - .25, 32, tint, 1.5, true)
	draw_circle(point, 2.4, tint, true, -1, true)
	var width := get_theme_default_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	_caption(point + Vector2(-width * .5, -24), word, tint, 15)


func _caption(at: Vector2, value: String, tint: Color, font_size: int) -> void:
	draw_string(get_theme_default_font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
