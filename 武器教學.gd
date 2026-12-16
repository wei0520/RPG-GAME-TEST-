extends Control

const Copy = preload("res://文字/教學文字.gd")
const Words = preload("res://文字/共用文字.gd")
const Ui = preload("res://共用/介面主題.gd")
const Controls = preload("res://共用/操作輸入.gd")

signal completed
signal back_requested

const Arena = preload("res://戰場座標與路徑.gd")
const Encounter = preload("res://戰鬥與讀條.gd")
const CombatFx = preload("res://戰鬥特效.gd")
const LineArt = preload("res://角色白描.gd")
const SlowMotion = preload("res://行動慢鏡.gd")
const FIELD := Rect2(38, 108, 1204, 452)
const REVIEW := Rect2(738, 171, 463, 324)
const ACTION_BAR := Rect2(38, 578, 1204, 121)
const WALK_LIMITS := Rect2(105, 210, 1070, 283)
const SPAWN := Vector2(382, 388)
const GUARD_WINDUP := Encounter.Rules.PRACTICE_WINDUP
const TARGET_PART_Y := [-6.0, -44.0, 25.0]

enum Phase {
	FREE, MOVE_READY, MOVE_PICK, MOVE_WALK, MOVE_RESULT, MOVE_RECOVER,
	AIM_READY, AIM_PICK, AIM_CONFIRM, AIM_RESULT,
	GUARD_READY, GUARD_TELL, GUARD_RESULT, DONE
}

var display_name := Words.HERO
var weapon := Encounter.Weapon.GREATSWORD
var phase := Phase.FREE
var player := SPAWN
var _gait := preload("res://主角步態.gd").new()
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
var _walk_cost_per_unit := 0.0
var _practice: Encounter
var _signature_required := true
var _using_signature := true
var _continuing_move := false
var _strike_feedback := ""
var _strike_resolving := false
var _defense_checked := false
var _defense_kind := ""
var _defense_started_at := 0.0
var _early_defense_key := &""
var _defense_rng := RandomNumberGenerator.new()
var _effects: Array[Dictionary] = []
var _slow_motion := SlowMotion.new()
var _stage_clip := Control.new()
var _stage_world := Node2D.new()
var _review := Panel.new()
var _review_title: Label
var _review_summary: Label
var _review_context: Label
var _review_outcome: Label
var _meter: ProgressBar
var _charge_label: Label
var _mana_label: Label
var _time_label: Label
var _instruction: Label
var _subtext: Label
var _detail: Label
var _result: Label
var _primary: Button
var _retry: Button
var _alternate: Button
var _parts: Array[Button] = []
var _steps: Array[Label] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_practice = _new_practice()
	_defense_rng.seed = 51
	_stage_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_clip.clip_contents = true
	add_child(_stage_clip)
	_stage_clip.position = FIELD.position
	_stage_clip.size = FIELD.size
	_stage_clip.add_child(_stage_world)
	_stage_world.position = -FIELD.position
	_stage_world.draw.connect(_draw_stage)
	_stage_world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_slow_motion)
	_slow_motion.position = FIELD.position
	_slow_motion.size = FIELD.size
	_build_review()
	var title := _label(Copy.TRAINING % _practice.weapon_name(), Vector2(47, 14), 550, 34)
	title.theme_type_variation = &"JourneyHeading"
	_instruction = _label("", Vector2(48, 62), 590, 24)
	_instruction.name = "LessonInstruction"
	_instruction.theme_type_variation = &"JourneyHeading"
	var names := [Copy.TITLE_WALK, Copy.TITLE_MOVE, Copy.TITLE_ATTACK, Copy.TITLE_GUARD]
	for i in range(4):
		var item := _label(names[i], Vector2(665 + i * 103, 34), 89, 17, Color.WHITE)
		item.theme_type_variation = &"JourneyHeading"
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_steps.append(item)

	_charge_label = _label("", Vector2(58, 593), 193, 17, Ui.TRAINING_MARK)
	_meter = ProgressBar.new()
	_meter.position = Vector2(59, 624)
	_meter.max_value = Encounter.MAX_CHARGE
	_meter.show_percentage = false
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.add_theme_stylebox_override("background", _bar_style(Color("#303030")))
	_meter.add_theme_stylebox_override("fill", _bar_style(Ui.TRAINING_MARK))
	add_child(_meter)
	_meter.size = Vector2(185, 5)
	_meter.draw.connect(func():
		if phase >= Phase.MOVE_READY and phase <= Phase.MOVE_RECOVER:
			var x := _meter.size.x * Encounter.MIN_FOLLOW_CHARGE / Encounter.MAX_CHARGE
			_meter.draw_line(Vector2(x, -3), Vector2(x, 8), Ui.GUIDE_ACCENT, 1.0)
	)
	_mana_label = _label("", Vector2(58, 637), 193, 16, Ui.RESOURCE)
	_time_label = _label("", Vector2(58, 666), 193, 15, Ui.MUTED)
	_subtext = _label("", Vector2(270, 622), 599, 17, Ui.TEXT)
	_subtext.name = "LessonControls"
	_subtext.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail = _label("", Vector2(270, 651), 599, 15, Color("#bdb8ad"))
	_detail.name = "LessonRule"
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result = _label("", Vector2(270, 590), 599, 20, Ui.GUIDE_ACCENT)
	_result.name = "LessonStatus"
	_result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var back := _button("LessonBack", Copy.BACK, Vector2(1123, 25), Vector2(119, 40),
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
		_parts.append(_button("LessonPart%d" % i, "%s [%s]" % [Encounter.part_name(i), Controls.key_label(Controls.PARTS[i])],
			Vector2(892 + 111 * i, 590), Vector2(107, 35), _pick_part.bind(i)))
	move_child(_retry, -1)
	_refresh()


func _physics_process(delta: float) -> void:
	var before := player
	var direction := Controls.direction()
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
			var next := player.move_toward(_goal, Encounter.PLAYER_MOVE_SPEED * delta)
			var spent := player.distance_to(next) / Arena.UNIT * _walk_cost_per_unit
			_cost += spent
			charge = maxf(0.0, charge - spent)
			player = next
			if player.is_equal_approx(_goal):
				_set_phase(Phase.MOVE_RESULT)
			else:
				_refresh_charge()
				_show_walk_cost()
		Phase.MOVE_RECOVER:
			if charge < Encounter.MAX_CHARGE:
				charge = move_toward(charge, Encounter.MAX_CHARGE,
					delta * Encounter.MAX_CHARGE / Encounter.BASE_RECHARGE_SECONDS)
				_refresh()
		Phase.GUARD_TELL:
			_practice.step(delta)
			if _practice.windup <= 0:
				charge = _practice.charge
				_set_phase(Phase.GUARD_RESULT)
			else:
				_refresh()
	_gait.advance(player - before, delta)


func _process(delta: float) -> void:
	var slowed := _choosing()
	var world_delta := delta * Encounter.CHOICE_RATE if slowed else delta
	var reviewing_impact := phase in [Phase.AIM_RESULT, Phase.GUARD_RESULT]
	for i in range(_effects.size() - 1, -1, -1):
		_effects[i].age += world_delta
		if reviewing_impact:
			_effects[i].age = minf(_effects[i].age, .36)
		if _effects[i].age > CombatFx.MAX_AGE:
			_effects.remove_at(i)
	_update_closeup(delta)
	_slow_motion.update_focus(slowed and not _review.visible, _stage_world.transform * player, delta, world_delta)
	_stage_world.queue_redraw()


func _update_closeup(delta: float) -> void:
	var zoom := 1.0
	var origin := -FIELD.position
	if _review.visible:
		zoom = 2.30 if phase == Phase.GUARD_RESULT else 1.56 if phase == Phase.AIM_RESULT else 1.46
		var center := player if phase == Phase.MOVE_RESULT else player.lerp(_dummy, .48) - Vector2(0, 13)
		origin = Vector2(351, 233) - center * zoom
		_review.modulate.a = move_toward(_review.modulate.a, 1.0, delta * 4.0)
	var ease := 1.0 - exp(-10.0 * delta)
	_stage_world.scale = _stage_world.scale.lerp(Vector2.ONE * zoom, ease)
	_stage_world.position = _stage_world.position.lerp(origin, ease)


func _choosing() -> bool:
	return phase in [Phase.MOVE_PICK, Phase.MOVE_RESULT, Phase.AIM_PICK, Phase.AIM_CONFIRM] \
		or (phase == Phase.AIM_READY and _continuing_move)


func _input(event: InputEvent) -> void:
	var viewport := get_viewport()
	if Controls.key_press(event):
		var command := Controls.combat_command(event)
		if command == &"confirm" and Controls.button_submit(event):
			var focused := viewport.gui_get_focus_owner() as Button
			if focused != null and is_ancestor_of(focused) and focused.is_visible_in_tree() and not focused.disabled:
				return
		if _shortcut(command):
			viewport.set_input_as_handled()
	elif Controls.secondary(event):
		if phase == Phase.MOVE_RESULT:
			_activate_alternate()
			viewport.set_input_as_handled()
		elif phase in [Phase.MOVE_PICK, Phase.AIM_PICK, Phase.AIM_CONFIRM]:
			_try_again()
			viewport.set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse or not FIELD.has_point(event.position):
		return
	var point: Vector2 = _stage_world.transform.affine_inverse() * (event.position - FIELD.position)
	if event is InputEventMouseMotion and phase == Phase.MOVE_PICK and WALK_LIMITS.has_point(point):
		candidate = point
		_refresh()
	if not Controls.primary(event):
		return
	if not WALK_LIMITS.has_point(point):
		return
	match phase:
		Phase.FREE:
			_goal = point
		Phase.MOVE_PICK:
			candidate = point
			_commit_move()
		Phase.AIM_PICK, Phase.AIM_CONFIRM:
			var difference: Vector2 = point - _dummy
			if difference.x >= -37.0 and difference.x <= 94.0 and difference.y >= -66.0 and difference.y <= 41.0:
				_pick_part(Encounter.Parts.HEAD if difference.y < -26.0 else \
					Encounter.Parts.LEGS if difference.y >= 12.0 else Encounter.Parts.BODY)
	accept_event()


func _shortcut(command: StringName) -> bool:
	if command == &"move" and phase in [Phase.MOVE_READY, Phase.MOVE_RESULT, Phase.MOVE_RECOVER, Phase.GUARD_RESULT]:
		if phase == Phase.MOVE_READY:
			_activate()
		else:
			_try_again()
	elif command in [&"normal", &"heavy"] and phase == Phase.AIM_READY:
		_begin_aim(command == &"heavy")
	elif command in [&"guard", &"dodge"] and phase == Phase.GUARD_TELL:
		_start_defense(command == &"dodge")
	elif command == &"confirm" and phase not in [Phase.FREE, Phase.MOVE_WALK, Phase.GUARD_TELL, Phase.DONE]:
		_activate()
	elif command == &"cancel" and phase == Phase.MOVE_RESULT:
		_activate_alternate()
	elif command == &"cancel" and phase in [Phase.MOVE_PICK, Phase.AIM_PICK, Phase.AIM_CONFIRM, Phase.GUARD_RESULT]:
		_try_again()
	elif command in Controls.PARTS and phase in [Phase.AIM_PICK, Phase.AIM_CONFIRM]:
		_pick_part(Controls.PARTS.find(command))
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
				_activate_alternate()
		Phase.MOVE_RECOVER:
			if charge >= Encounter.MAX_CHARGE:
				_prepare_aim_lesson(weapon == Encounter.Weapon.STAFF)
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
			_practice._rng = _defense_rng
			_practice.enemy.start_windup(_practice.enemy.data.close_attack)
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
	match phase:
		Phase.MOVE_RESULT:
			_set_phase(Phase.MOVE_RECOVER)
		Phase.GUARD_TELL:
			_start_defense(true)


func _prepare_aim_lesson(signature: bool) -> void:
	_signature_required = signature
	_continuing_move = phase == Phase.MOVE_RESULT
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
	var rate := _practice.player_move_cost_per_unit()
	var cost := length / Arena.UNIT * rate
	if length < 1.0 or cost > charge + Encounter.EPS:
		_refresh()
		return
	_walk_amount = length / Arena.UNIT
	_cost = 0.0
	_walk_cost_per_unit = rate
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
	model.weapon_drawn = true
	model._rng.seed = 51
	model.charge = charge
	model.impact.connect(_record_impact)
	model.strike_summary.connect(_record_feedback)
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
	_defense_started_at = 0.0
	_early_defense_key = &""
	damage = 0.0
	_effects.clear()
	_set_phase(Phase.GUARD_READY)


func _can_start_defense(use_dodge: bool) -> bool:
	if use_dodge and weapon != Encounter.Weapon.STAFF:
		return false
	return _practice.windup <= _guard_window(use_dodge) and _practice.can_guard(use_dodge)


func _guard_window(use_dodge: bool) -> float:
	return _defense_duration(use_dodge) - Encounter.Rules.PRACTICE_GUARD_MARGIN


func _defense_duration(use_dodge: bool) -> float:
	return _practice.guard_skill(_practice.defense_mode(use_dodge)).duration


func _start_defense(use_dodge: bool) -> void:
	if use_dodge and weapon != Encounter.Weapon.STAFF:
		return
	if _can_start_defense(use_dodge):
		if _practice.begin_guard(use_dodge):
			_defense_started_at = _practice.windup
		_refresh()
	elif _practice.can_guard(use_dodge) and _practice.windup > _guard_window(use_dodge):
		_early_defense_key = &"dodge" if use_dodge else &"guard"
		_refresh()


func _record_feedback(message: String) -> void:
	if _strike_resolving:
		_strike_feedback = message


func _record_impact(kind: String, from: Vector2, to: Vector2, amount: float) -> void:
	if phase == Phase.GUARD_TELL and kind in ["blocked", "bite", "dodge", "dodge_fail", "ward_hit"]:
		_effects.clear()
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
		Phase.MOVE_RESULT, Phase.MOVE_RECOVER:
			player = walk_marker
			_gait.rest(Vector2.RIGHT)
			charge = Encounter.MAX_CHARGE
			candidate = Vector2.INF
			_set_phase(Phase.MOVE_READY)
		Phase.AIM_PICK, Phase.AIM_CONFIRM:
			selected_part = -1
			_continuing_move = false
			_set_phase(Phase.AIM_READY)
		Phase.GUARD_RESULT:
			_begin_guard_lesson()


func _set_phase(next: Phase) -> void:
	phase = next
	_review.visible = phase in [Phase.MOVE_RESULT, Phase.AIM_RESULT, Phase.GUARD_RESULT]
	if _review.visible:
		_review.modulate.a = 0.0
	_refresh()
	queue_redraw()


func _refresh_charge() -> void:
	_charge_label.text = Copy.CHARGE % [Encounter.fmt_charge(charge), Encounter.fmt(Encounter.MAX_CHARGE)]
	_meter.value = charge


func _show_walk_cost() -> void:
	_result.text = Copy.COST % Encounter.fmt(_cost)


func _refresh() -> void:
	var stage := 0 if phase == Phase.FREE else 1 if phase <= Phase.MOVE_RECOVER else \
		2 if phase <= Phase.AIM_RESULT else 3
	for i in range(_steps.size()):
		_steps[i].modulate = Ui.GUIDE_ACCENT if i == stage else Ui.TRAINING_MARK if i < stage else Ui.MUTED
	_refresh_charge()
	_meter.queue_redraw()
	if _mana_label != null:
		_mana_label.text = Copy.MANA % [
			Encounter.fmt_available_points(_practice.mana), Encounter.fmt(_practice.max_mana)
		]
	_time_label.text = ""
	if _choosing():
		_time_label.text = Copy.SLOW % roundi(100.0 * Encounter.CHOICE_RATE)
	elif phase == Phase.MOVE_WALK:
		_time_label.text = Copy.WALKING
	var choosing_aim := phase in [Phase.AIM_PICK, Phase.AIM_CONFIRM]
	var can_rewalk := phase in [Phase.MOVE_RESULT, Phase.MOVE_RECOVER]
	var can_retry_defense := phase == Phase.GUARD_RESULT and _defense_checked
	_retry.visible = phase == Phase.MOVE_PICK or can_rewalk or choosing_aim or can_retry_defense
	_retry.text = Controls.hint(Copy.RETRY_MOVE) if can_rewalk else Controls.hint(Copy.RETRY_GUARD) if can_retry_defense else Controls.hint(Words.END_ACTION)
	_primary.visible = phase not in [Phase.FREE, Phase.MOVE_WALK, Phase.AIM_PICK, Phase.DONE]
	_primary.position.x = 1011.0 if _retry.visible else 892.0
	_primary.size.x = 1221.0 - _primary.position.x
	_alternate.visible = (phase == Phase.MOVE_RESULT and _can_follow()) or (phase == Phase.GUARD_TELL \
		and weapon == Encounter.Weapon.STAFF and _practice.guard_left <= 0.0)
	for part_button in _parts:
		part_button.visible = choosing_aim
	for i in range(_parts.size()):
		_parts[i].theme_type_variation = &"DockPrimary" if selected_part == i else &"DockButton"
	var minimum := Encounter.fmt(Encounter.MIN_FOLLOW_CHARGE)
	var opening_attack := _practice.attack_name(weapon == Encounter.Weapon.STAFF)
	match phase:
		Phase.FREE:
			_help(Copy.START_HINT, Copy.START_TITLE,
				Controls.hint(Copy.START_CONTROLS),
				Copy.START_INFO % Encounter.fmt(Encounter.MAX_CHARGE))
		Phase.MOVE_READY:
			var remaining_charge := Encounter.MAX_CHARGE - _practice.player_move_cost_per_unit()
			_help(Copy.STEP_PREVIEW % [Encounter.fmt(Encounter.MAX_CHARGE), Encounter.fmt(remaining_charge)],
				Copy.MOVE_TITLE, Controls.hint(Copy.MOVE_KEYS),
				Copy.MOVE_CLOCK % [
					roundi(100.0 * Encounter.CHOICE_RATE), Encounter.fmt(Encounter.CHOICE_SECONDS)])
			_act("LessonMove", Controls.hint(Copy.SELECT_MOVE))
		Phase.MOVE_PICK:
			var amount := player.distance_to(candidate) / Arena.UNIT
			var cost := amount * _practice.player_move_cost_per_unit()
			var projected := charge - cost
			var too_close := amount * Arena.UNIT < 1.0
			var next := Copy.NO_FOLLOW
			if too_close:
				next = Copy.PICK_ANOTHER
			elif projected < -Encounter.EPS:
				next = Copy.TOO_FAR
			elif projected >= Encounter.MIN_FOLLOW_CHARGE - Encounter.EPS:
				next = Words.CAN_FOLLOW % opening_attack
			_help(Copy.ROUTE_COST % [
				next, Encounter.fmt(amount), Encounter.fmt(cost), Encounter.fmt_charge(projected)
			], Copy.PICK_TITLE, Controls.hint(Copy.PICK_KEYS),
				Controls.hint(Copy.PICK_LIMIT) % minimum)
			_act("LessonConfirmMove", Controls.hint(Copy.CONFIRM_DESTINATION), cost > charge + Encounter.EPS or too_close)
		Phase.MOVE_WALK:
			_help("", Copy.WALK_TITLE, Copy.WALK_COST,
				Copy.WALK_TIME)
			_show_walk_cost()
		Phase.MOVE_RESULT:
			_help(Copy.ARRIVAL % [
				Encounter.fmt(_walk_amount), Encounter.fmt(_cost), Encounter.fmt_charge(charge)
			], Copy.FOLLOW_TITLE if _can_follow() else Copy.LOW_CHARGE,
				Controls.hint(Copy.FOLLOW_KEYS) % opening_attack if _can_follow()
					else Controls.hint(Copy.STOP_KEYS),
				Copy.FOLLOW_INFO % minimum)
			_act("LessonNext", Controls.hint(Copy.FOLLOW_ATTACK) % opening_attack if _can_follow() else Controls.hint(Copy.REST))
			_alternate.text = Controls.hint(Copy.REST_CANCEL)
			_alternate.disabled = false
			_show_review(Copy.MOVED, Copy.REMAINING % Encounter.fmt_charge(charge),
				Copy.MOVE_SUMMARY % [Encounter.fmt(_walk_amount), Encounter.fmt(_cost)],
				Copy.MOVE_NEXT % minimum)
		Phase.MOVE_RECOVER:
			var full := charge >= Encounter.MAX_CHARGE
			var saved := Encounter.fmt_charge(Encounter.MAX_CHARGE - _cost)
			_help(Copy.RECHARGE_PROGRESS % [saved, Encounter.fmt(Encounter.MAX_CHARGE)], Copy.RECHARGE_TITLE,
				Controls.hint(Copy.FULL) if full else Copy.WAIT,
				Copy.SAVE_CHARGE)
			_act("LessonNext", Controls.hint(Copy.ATTACK_PRACTICE), not full)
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
			var details := Controls.hint(Copy.NORMAL_KEYS)
			var note := Copy.RANGE_INFO % attack
			if weapon == Encounter.Weapon.GREATSWORD and signature:
				details = Controls.hint(Copy.HEAVY_KEYS)
				note = Copy.HEAVY_INFO
			elif weapon == Encounter.Weapon.BOW and signature:
				details = Controls.hint(Copy.SNIPE_KEYS) % Encounter.fmt(Encounter.MAX_CHARGE)
				note = Copy.SNIPE_INFO % Encounter.fmt(_practice.skills.bow.special.cooldown)
			elif weapon == Encounter.Weapon.STAFF:
				details = _practice.magic_bolt_description()
				note = Controls.hint(Copy.BOLT_KEYS) % Encounter.fmt(_practice.skills.staff.special.mana_cost)
			_help(Copy.DUMMY_RANGE % [
				Encounter.fmt(player.distance_to(_dummy) / Arena.UNIT), attack, range_steps,
			], Copy.PRACTICE % attack, details, note)
			_act("LessonHeavy" if signature else "LessonNormal", Controls.button(attack, &"heavy" if signature else &"normal"))
		Phase.AIM_PICK:
			_help(Copy.PICK_PART_STATUS % attack,
				Copy.PICK_PART_TITLE, Controls.hint(Copy.PART_KEYS),
				Controls.hint(Copy.FOLLOW_TIMER))
		Phase.AIM_CONFIRM:
			var name := Encounter.part_name(selected_part)
			var distance := player.distance_to(_dummy) / Arena.UNIT
			var expected_damage := Encounter.fmt_skill_value(_practice.attack_damage_at(distance, charge, signature))
			var note := Copy.TIMEOUT
			if weapon != Encounter.Weapon.GREATSWORD:
				note = Copy.DEVIATION
			_help(Copy.PREVIEW % [name, expected_damage], Copy.AIMED % [attack, name],
				Controls.hint(Copy.STRIKE_KEYS), note)
			_act("LessonConfirm", Controls.hint(Words.STRIKE))
		Phase.AIM_RESULT:
			var status := _strike_feedback if not _strike_feedback.is_empty() else Copy.FIRED % attack
			var next := _practice.defense_name() if signature else _practice.attack_name(true)
			var details := Copy.RECHARGE_INFO
			if weapon == Encounter.Weapon.STAFF:
				details = Copy.MP_COST % Encounter.fmt(_practice.skills.staff.special.mana_cost)
			_help(status, Copy.RESULT_TITLE, details,
				Copy.RESULT_INFO % Encounter.fmt(Encounter.MAX_CHARGE))
			_act("LessonNext", Controls.hint(Copy.PRACTICE_GUARD) % next)
			_show_review(attack + (Copy.HIT if damage > 0.0 else Words.MISS),
				Copy.TARGET % Encounter.part_name(selected_part), Copy.RESULT_PREFIX + status,
				Copy.AFTER_ATTACK)


func _refresh_defense() -> void:
	var defense := _practice.defense_name()
	match phase:
		Phase.GUARD_READY:
			var details := Controls.hint(Copy.GUARD_KEYS)
			var note := Copy.GUARD_DURATION % [
				defense, Encounter.fmt(_defense_duration(false))]
			if weapon == Encounter.Weapon.STAFF:
				note = Controls.hint(Copy.WARD_INFO) % [
					Encounter.fmt(_practice.skills.ward.mana_cost), Encounter.fmt(_practice.skills.ward.duration),
					Encounter.fmt(_practice.skills.dodge.duration)]
			_help(Copy.GUARD_COST % Encounter.fmt(Encounter.MAX_CHARGE), Copy.GUARD_TITLE, details, note)
			_act("LessonTestGuard", Controls.hint(Copy.BEGIN_GUARD))
		Phase.GUARD_TELL:
			var raised := _practice.guard_left > 0.0
			var available := _can_start_defense(false)
			var instruction := Copy.GUARDING if raised else Controls.hint(Copy.GUARD_NOW) % defense if available else Copy.GUARD_WAIT
			var details := Copy.GUARD_TIMING % defense if available \
				else Copy.GUARD_EARLY
			if raised:
				details = Copy.GUARD_RAISED % _practice.defense_name(_practice.guard_mode == Encounter.Defense.DODGE)
			elif weapon == Encounter.Weapon.STAFF:
				_alternate.text = Controls.button(_practice.defense_name(true), &"dodge")
				_alternate.disabled = not _can_start_defense(true)
			if not raised and not _early_defense_key.is_empty() and not _can_start_defense(_early_defense_key == &"dodge"):
				details = Copy.GUARD_RETRY_KEY % Controls.key_label(_early_defense_key)
			var status := Copy.GUARD_TIMERS % [_practice.windup, _practice.guard_left] \
				if raised else Copy.GUARD_COUNTDOWN % _practice.windup
			_help(status, instruction, details, Copy.GUARD_CHECK)
			_act("LessonGuard", Controls.button(defense, &"guard"), not available)
		Phase.GUARD_RESULT:
			_show_defense_result()


func _show_defense_result() -> void:
	var damage_text := Copy.DAMAGE % Encounter.fmt_skill_value(damage)
	var heading := Copy.NO_GUARD
	var timing := Copy.NOT_STARTED
	if not _early_defense_key.is_empty():
		timing = Copy.EARLY
	var outcome := Copy.DIRECT_HIT
	var note := Controls.hint(Copy.RETRY_TIMING)
	if _defense_checked:
		var used_dodge := _practice.guard_mode == Encounter.Defense.DODGE and weapon == Encounter.Weapon.STAFF
		timing = Copy.TIMING_OK % [
			Encounter.fmt(_defense_started_at), Encounter.fmt(_defense_duration(used_dodge))]
		match _defense_kind:
			"blocked":
				heading = Copy.BLOCK_OK
				outcome = Copy.BLOCK_INFO
				note = Controls.hint(Copy.BLOCK_COUNTER)
			"ward_hit":
				heading = Copy.WARD_OK
				outcome = Copy.WARD_RESULT % Encounter.fmt(_practice.skills.ward.mana_cost)
				note = Copy.WARD_HINT
			"dodge":
				heading = Copy.DODGE_OK
				outcome = Copy.DODGE_RESULT
				note = Controls.hint(Copy.DODGE_COUNTER)
			"dodge_fail":
				heading = Copy.DODGE_FAIL
				outcome = Copy.DODGE_ODDS % roundi(Encounter.DODGE_CHANCE * 100.0)
				note = Copy.DODGE_HINT
	var details := Controls.hint(Copy.LEAVE_KEYS) if _defense_checked else Copy.WAIT_FOR_GUARD
	_help("", Copy.REVIEW, details, note)
	_show_review(heading, damage_text, timing, outcome)
	_act("LessonContinue" if _defense_checked else "LessonRetryGuard",
		Controls.hint(Copy.ENTER_FOREST) if _defense_checked else Controls.hint(Copy.RETRY_DEFENSE))


func _build_review() -> void:
	_review.name = "LessonCloseup"
	_review.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("#181614f5")
	plate.border_color = Ui.GUIDE_EDGE
	plate.set_corner_radius_all(4)
	plate.set_border_width_all(1)
	_review.add_theme_stylebox_override("panel", plate)
	add_child(_review)
	_review.position = REVIEW.position
	_review.size = REVIEW.size
	_review_title = _label("", Vector2(25, 19), 413, 31, Ui.TEXT, _review)
	_review_title.theme_type_variation = &"JourneyHeading"
	_review_summary = _label("", Vector2(26, 65), 411, 23, Ui.GUIDE_ACCENT, _review)
	_review_context = _label("", Vector2(26, 121), 411, 18, Color("#d7d7d7"), _review)
	_review_outcome = _label("", Vector2(26, 217), 411, 18, Color("#e6e6e6"), _review)
	_review_context.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_review_outcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_review.draw.connect(func():
		_review.draw_line(Vector2(25, 10), Vector2(138, 10), Ui.GUIDE_ACCENT, 2.0)
		for y: float in [110.0, 205.0]:
			_review.draw_line(Vector2(26, y), Vector2(437, y), Ui.DIVIDER))
	_review.hide()


func _show_review(heading: String, summary: String, context: String, outcome: String) -> void:
	_review_title.text = heading
	_review_summary.text = summary
	_review_context.text = context
	_review_outcome.text = outcome


func _help(status: String, instruction: String, details: String, note: String) -> void:
	_result.text = status
	_instruction.text = instruction
	_subtext.position.y = 601.0 if status.is_empty() else 622.0
	_detail.position.y = 635.0 if status.is_empty() else 651.0
	_subtext.text = details
	_detail.text = note


func _act(id: String, text: String, disabled: bool = false) -> void:
	_primary.name = id
	_primary.text = text
	_primary.disabled = disabled


func _clamp(point: Vector2) -> Vector2:
	return point.clamp(WALK_LIMITS.position, WALK_LIMITS.end - Vector2(0.01, 0.01))


func _label(value: String, position_: Vector2, width_: float, font_size: int, color := Ui.TEXT,
		parent: Control = null) -> Label:
	var label := Ui.label(self if parent == null else parent, value, position_, width_, font_size, color)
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
	draw_rect(Rect2(Vector2.ZERO, size), Ui.BACKDROP)
	draw_rect(FIELD, Ui.TRAINING_GROUND)
	draw_rect(FIELD, Ui.DIVIDER, false, 1.0)
	draw_rect(ACTION_BAR, Color("#151412"))
	draw_line(ACTION_BAR.position, Vector2(ACTION_BAR.end.x, ACTION_BAR.position.y), Ui.GUIDE_EDGE)
	for x: float in [253.0, 880.0]:
		draw_line(Vector2(x, 592), Vector2(x, 686), Ui.DIVIDER)
	for i in range(_steps.size()):
		var center := Vector2(709.5 + i * 103, 68)
		var active := _steps[i].modulate == Ui.GUIDE_ACCENT
		if active:
			draw_rect(Rect2(center + Vector2(-44, -42), Vector2(88, 42)), Color("#211d17"))
		draw_line(center - Vector2(42, 0), center + Vector2(42, 0),
			Ui.GUIDE_ACCENT if active else Ui.DIVIDER, 2.0 if active else 1.0)


func _draw_stage() -> void:
	_draw_clearing()
	if phase == Phase.FREE:
		_marker(walk_marker, Ui.GUIDE_ACCENT, Copy.START_MARK)
		if _goal.is_finite():
			_stage_world.draw_dashed_line(player, _goal, Color(Ui.EMPHASIS, .45), 1.5, 7.0, true, true)
	elif phase in [Phase.MOVE_READY, Phase.MOVE_PICK, Phase.MOVE_WALK]:
		if phase != Phase.MOVE_WALK:
			_stage_world.draw_arc(player, Arena.UNIT, 0.0, TAU, 64, Color(Ui.TRAINING_MARK, .35), 1.15, true)
			_marker(move_marker, Ui.GUIDE_ACCENT, Copy.UNIT)
			_draw_measure(player, move_marker)
		if phase == Phase.MOVE_PICK and candidate.is_finite():
			_draw_move_preview()
		elif phase == Phase.MOVE_WALK:
			_stage_world.draw_dashed_line(player, _goal, Ui.TRAINING_MARK, 1.5, 6.0, true, true)
			_marker(_goal, Ui.TRAINING_MARK, Copy.DESTINATION)
	if phase >= Phase.AIM_READY:
		if phase in [Phase.AIM_READY, Phase.AIM_PICK, Phase.AIM_CONFIRM]:
			_draw_attack_reach(_signature_required if phase == Phase.AIM_READY else _using_signature)
		_draw_dummy()
	if phase == Phase.GUARD_TELL and _practice != null:
		_draw_guard_clock()
	if _practice != null and phase == Phase.GUARD_TELL and _practice.guard_left > 0.0:
		_stage_world.draw_arc(player, 28.0, 0.0, TAU, 55, Ui.EMPHASIS, 2.0, true)
	if phase == Phase.GUARD_RESULT:
		_stage_world.draw_arc(player, 27.0, -.24, 1.27, 20, Color(Ui.TEXT, .56), 1.1, true)
		_stage_world.draw_arc(player, 27.0, 2.91, 4.42, 20, Color(Ui.TEXT, .56), 1.1, true)
	_stage_world.draw_arc(player, 23.0, .21, TAU - .21, 36, Ui.LANDMARK, 1.15, true)
	var toward := walk_marker if phase == Phase.FREE else move_marker if phase <= Phase.MOVE_RECOVER else _dummy
	LineArt.walking_traveler(_stage_world, player, weapon, Ui.TEXT, _gait, -1.0 if toward.x < player.x else 1.0)
	_caption(player + Vector2(-26, 37), display_name, Ui.TEXT, 16)
	for effect in _effects:
		CombatFx.draw_effect(_stage_world, effect, FIELD.grow(-15), get_theme_default_font())


func _draw_clearing() -> void:
	var fence := PackedVector2Array([
		Vector2(98, 188), Vector2(192, 175), Vector2(275, 178), Vector2(352, 163), Vector2(405, 166),
	])
	_stage_world.draw_polyline(fence, Ui.LANDMARK, 1.0, true)
	for post in fence:
		_stage_world.draw_line(post + Vector2(-2, -10), post + Vector2(2, 10), Ui.LANDMARK, 1.2, true)
	_stage_world.draw_polyline(PackedVector2Array([
		Vector2(781, 193), Vector2(842, 178), Vector2(918, 175), Vector2(1007, 163), Vector2(1114, 174),
	]), Ui.DIVIDER, 1.1, true)
	_stage_world.draw_polyline(PackedVector2Array([
		Vector2(67, 469), Vector2(145, 465), Vector2(214, 484), Vector2(281, 518),
		Vector2(361, 528), Vector2(454, 516), Vector2(541, 536), Vector2(620, 538),
	]), Ui.LANDMARK, 1.1, true)
	_stage_world.draw_polyline(PackedVector2Array([
		Vector2(861, 539), Vector2(954, 510), Vector2(1037, 519), Vector2(1128, 496), Vector2(1189, 498),
	]), Ui.DIVIDER, 1.1, true)
	for tuft: Vector2 in [Vector2(139, 213), Vector2(322, 188), Vector2(885, 198),
			Vector2(1071, 184), Vector2(194, 494), Vector2(480, 531), Vector2(1150, 508)]:
		_stage_world.draw_polyline(PackedVector2Array([
			tuft + Vector2(-6, -4), tuft, tuft + Vector2(2, -8), tuft + Vector2(4, -1), tuft + Vector2(10, -5),
		]), Ui.LANDMARK, 1.0, true)


func _draw_measure(from: Vector2, to: Vector2) -> void:
	var pad := Vector2(0, 56)
	var left := from + pad
	var right := to + pad
	_stage_world.draw_line(left, right, Ui.MUTED, 1, true)
	for edge: Vector2 in [left, right]:
		_stage_world.draw_line(edge - Vector2(0, 4), edge + Vector2(0, 4), Ui.MUTED, 1, true)


func _draw_move_preview() -> void:
	var distance := player.distance_to(candidate) / Arena.UNIT
	var projected := charge - distance * _practice.player_move_cost_per_unit()
	var reachable := projected >= -Encounter.EPS and distance * Arena.UNIT >= 1.0
	var can_follow := projected >= Encounter.MIN_FOLLOW_CHARGE - Encounter.EPS
	var tint := Ui.GUIDE_ACCENT if can_follow else Ui.TEXT
	_stage_world.draw_dashed_line(player, candidate, Color(tint, .78 if reachable else .42), 1.45, 7.0, true, true)
	if reachable:
		_stage_world.draw_circle(candidate, 7.0, tint, false, 1.6, true)
	else:
		_stage_world.draw_line(candidate + Vector2(-4, -4), candidate + Vector2(4, 4), Ui.MUTED, 1.3, true)
		_stage_world.draw_line(candidate + Vector2(-4, 4), candidate + Vector2(4, -4), Ui.MUTED, 1.3, true)
	var note := Copy.LEFT % [Words.FOLLOW if can_follow else Copy.CAN_WALK, Encounter.fmt_charge(projected)] \
		if reachable else (Copy.OUTSIDE if projected < -Encounter.EPS else Copy.INVALID)
	var at := (candidate + Vector2(13, 33)).clamp(FIELD.position + Vector2(10, 24), FIELD.end - Vector2(182, 8))
	var readout := Rect2(at + Vector2(-7, -18), Vector2(158, 26))
	_stage_world.draw_rect(readout, Color("#171512"))
	_stage_world.draw_rect(readout, Ui.GUIDE_EDGE if reachable else Ui.DIVIDER, false, 1.0)
	_caption(at, note, tint if reachable else Ui.MUTED, 15)


func _draw_guard_clock() -> void:
	var fraction := clampf(_practice.windup / GUARD_WINDUP, 0.0, 1.0)
	var raised := _practice.guard_left > 0.0
	var main_ready := _can_start_defense(false)
	var alternate_ready := _can_start_defense(true)
	var active := raised or main_ready or alternate_ready
	var tint := Ui.GUIDE_ACCENT if active else Ui.MUTED
	var left := _dummy + Vector2(-102, -85)
	var bar := Rect2(left, Vector2(204, 6))
	var readout := Rect2(left + Vector2(-9, -57), Vector2(222, 72))
	_stage_world.draw_rect(readout, Color("#181613"))
	_stage_world.draw_rect(readout, tint if active else Ui.DIVIDER, false, 1.0)
	_stage_world.draw_rect(bar, Ui.DIVIDER)
	var opening := clampf(_guard_window(weapon == Encounter.Weapon.STAFF) / GUARD_WINDUP, 0.0, 1.0)
	_stage_world.draw_rect(Rect2(bar.position, Vector2(bar.size.x * opening, bar.size.y)), Color("#574a35"))
	_stage_world.draw_rect(Rect2(bar.position, Vector2(bar.size.x * fraction, bar.size.y)), tint)
	if opening < 1.0:
		var mark := left + Vector2(bar.size.x * opening, 0.0)
		_stage_world.draw_line(mark - Vector2(0, 4), mark + Vector2(0, 6), Ui.TEXT, 1.1, true)
	var prompt := Copy.WAIT_HINT
	if raised:
		prompt = Copy.ACTIVE
	elif alternate_ready:
		prompt = Controls.hint(Copy.BOTH_GUARDS)
	elif main_ready:
		prompt = Controls.hint(Copy.GUARD_COMMAND) % _practice.defense_name()
	_caption(left + Vector2(2, -31), prompt, tint, 19)
	_caption(left + Vector2(2, -8), Copy.TIMER % _practice.windup, Ui.TEXT, 15)
	var direction := _dummy.direction_to(player)
	_stage_world.draw_line(_dummy + direction * 27.0, player - direction * 25.0, Color(tint, .48), 1.55, true)


func _draw_attack_reach(signature: bool) -> void:
	const SEGMENTS := 96
	var radius := float(_practice.attack_range(signature)) * Arena.UNIT
	var bounds := FIELD.grow(-14)
	var previous := player + Vector2(radius, 0)
	for index in range(1, SEGMENTS + 1):
		var point := player + Vector2.from_angle(TAU * float(index) / SEGMENTS) * radius
		if index % 3 != 0 and bounds.has_point(previous) and bounds.has_point(point):
			_stage_world.draw_line(previous, point, Color(Ui.TRAINING_MARK, .38), 1.0, true)
		previous = point
	if weapon != Encounter.Weapon.GREATSWORD:
		var direction := player.direction_to(_dummy)
		_stage_world.draw_dashed_line(player + direction * 22.0, _dummy - direction * 28.0, Color(Ui.EMPHASIS, .46), 1.2, 7.0, true, true)


func _draw_dummy() -> void:
	var aiming := phase in [Phase.AIM_PICK, Phase.AIM_CONFIRM]
	var selected := selected_part if aiming else -1
	var bands := [Ui.GUIDE_ACCENT if selected == 0 else Ui.MUTED, Ui.GUIDE_ACCENT if selected == 1 else Ui.MUTED,
		Ui.GUIDE_ACCENT if selected == 2 else Ui.MUTED]
	_stage_world.draw_set_transform(_dummy)
	_stage_world.draw_polyline(PackedVector2Array([
		Vector2(-29, 37), Vector2(-19, 35), Vector2(-6, 36), Vector2(11, 35), Vector2(26, 37),
	]), Ui.LANDMARK, 1.25, true)
	_stage_world.draw_polyline(PackedVector2Array([
		Vector2(-12, 5), Vector2(-18, 26), Vector2(-21, 32), Vector2(-9, 31), Vector2(-3, 12),
	]), bands[2], 1.5, true)
	_stage_world.draw_polyline(PackedVector2Array([
		Vector2(9, 8), Vector2(15, 27), Vector2(20, 32), Vector2(8, 33), Vector2(2, 13),
	]), bands[2], 1.5, true)
	var torso := PackedVector2Array([
		Vector2(-24, -19), Vector2(-15, -24), Vector2(-4, -23), Vector2(12, -25), Vector2(22, -19),
		Vector2(19, -5), Vector2(15, 13), Vector2(-6, 14), Vector2(-17, 10),
	])
	_stage_world.draw_colored_polygon(torso, Ui.TRAINING_GROUND)
	torso.append(torso[0])
	_stage_world.draw_polyline(torso, bands[0], 1.45, true)
	_stage_world.draw_line(Vector2(-31, -18), Vector2(-24, -18), Ui.MUTED, 1.4, true)
	_stage_world.draw_line(Vector2(22, -20), Vector2(31, -22), Ui.MUTED, 1.4, true)
	_stage_world.draw_line(Vector2(-3, -24), Vector2(-3, -31), Ui.MUTED, 1.6, true)
	_stage_world.draw_polyline(PackedVector2Array([
		Vector2(-11, -46), Vector2(-9, -52), Vector2(-4, -55), Vector2(5, -54),
		Vector2(10, -50), Vector2(12, -42), Vector2(7, -34), Vector2(-3, -32),
		Vector2(-10, -35), Vector2(-11, -46),
	]), bands[1], 1.5, true)
	for i in range(4):
		var x := -12.0 + i * 7.0
		_stage_world.draw_line(Vector2(x, -15 + i % 2), Vector2(x + 3, -3), Ui.LANDMARK, 1.05, true)
	_stage_world.draw_line(Vector2(-16, 2), Vector2(16, -1), Ui.MUTED, 1.0, true)
	_stage_world.draw_set_transform(Vector2.ZERO)
	if aiming:
		for i in range(3):
			var point := _dummy + Vector2(0, TARGET_PART_Y[i])
			var tint: Color = bands[i]
			_stage_world.draw_circle(point, 4.0 if selected == i else 2.3, tint, true, -1, true)
			_stage_world.draw_line(point + Vector2(27, 0), point + Vector2(37, 0), tint, 1, true)
			_caption(point + Vector2(43, 5), "%s [%s]" % [Encounter.part_name(i), Controls.key_label(Controls.PARTS[i])], tint, 15)
	else:
		_caption(_dummy + Vector2(-20, 60), Copy.DUMMY, Ui.MUTED, 15)


func _marker(point: Vector2, tint: Color, word: String) -> void:
	_stage_world.draw_circle(point, 19, Color(tint, .10), true, -1, true)
	_stage_world.draw_arc(point, 20, .25, TAU - .25, 36, Color(tint, .36), 1.0, true)
	_stage_world.draw_arc(point, 15, .25, TAU - .25, 32, tint, 1.5, true)
	_stage_world.draw_circle(point, 2.4, tint, true, -1, true)
	var width := get_theme_default_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	_caption(point + Vector2(-width * .5, -24), word, tint, 15)


func _caption(at: Vector2, value: String, tint: Color, font_size: int) -> void:
	_stage_world.draw_string(get_theme_default_font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
