extends Control

const Arena = preload("res://戰場座標與路徑.gd")
const Encounter = preload("res://戰鬥與讀條.gd")
const Field = preload("res://林地探索.gd")
const Title = preload("res://主畫面.gd")
const Creation = preload("res://創角與武器選擇.gd")
const Tutorial = preload("res://武器教學.gd")
const DeathOverlay = preload("res://死亡畫面.gd")
const StoryFont = preload("res://素材/字型/芫荽.ttf")
const PAPER := Color("#eeeeee")
const QUIET := Color("#a6a6a6")
const GOLD := Color("#f5f5f5")
const GREEN := Color("#e4e4e4")
const MANA := Color("#c7c7c7")
const RUST := Color("#cccccc")
const BG := Color("#080808")
const PANEL := Color("#101010")
const INSET := Color("#0d0d0d")
const RULE := Color("#333333")
const BRASS := Color("#666666")
const STEPS := ["creation", "lesson", "forest", "report"]
const DESIGN_SIZE := Vector2(1280, 720)

var screen := ""
var session_name := "旅人"
var selected_weapon := Encounter.Weapon.GREATSWORD
var encounter: Encounter
var view: Control
var field: Field
var action_buttons: Array[Button] = []
var actions: Array[String] = ["", "", "", "", "", ""]
var objective: Label
var player_line: Label
var charge_line: Label
var mana_line: Label
var phase_line: Label
var choice_time: Label
var guide: Label
var notice: Label
var previous_notice: Label
var field_controls: Label
var player_bar: ProgressBar
var charge_bar: ProgressBar
var mana_bar: ProgressBar
var choice_bar: ProgressBar
var death_overlay: DeathOverlay


func _ready() -> void:
	theme = _make_theme()
	resized.connect(queue_redraw)
	show_title()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)


func _physics_process(delta: float) -> void:
	if screen != "forest":
		return
	if encounter.defeated:
		if not is_instance_valid(death_overlay):
			_sync_field()
		return
	var direction := Vector2(
		float(_held(KEY_D, KEY_RIGHT)) - float(_held(KEY_A, KEY_LEFT)),
		float(_held(KEY_S, KEY_DOWN)) - float(_held(KEY_W, KEY_UP))
	)
	if encounter.phase == Encounter.Phase.PLACE and direction != Vector2.ZERO:
		if field.keyboard_destination == Vector2.INF:
			field.keyboard_destination = encounter.player
		field.keyboard_destination = field.clamp_preview_destination(
			field.keyboard_destination + direction.normalized() * 150.0 * delta
		)
	elif direction != Vector2.ZERO:
		encounter.walk_free(direction, delta)
	encounter.step(delta)
	_sync_field()


func _input(event: InputEvent) -> void:
	if screen == "forest" and not encounter.defeated and event is InputEventMouseButton and event.pressed \
		and event.button_index == MOUSE_BUTTON_RIGHT and (encounter.choosing() or encounter.counter_left > 0.0):
		_cancel_action()
		_sync_field()
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var pressed_key := event as InputEventKey
	var key := pressed_key.physical_keycode if pressed_key.physical_keycode != 0 else pressed_key.keycode
	var body_keys := [KEY_Z, KEY_X, KEY_C]
	if screen != "forest" or encounter.defeated:
		return
	match key:
		KEY_1, KEY_2, KEY_3, KEY_4:
			_trigger_shortcut(["move", "normal", "heavy", "guard"][key - KEY_1])
		KEY_5:
			_trigger_shortcut("dodge")
		KEY_Z, KEY_X, KEY_C:
			_trigger_shortcut("part%d" % body_keys.find(key))
		KEY_R:
			_trigger_shortcut("counter")
		KEY_F:
			if encounter.can_sheath():
				encounter.sheath()
			elif not encounter.in_battle and not encounter.draw_weapon():
				_announce("在看得見野狼的位置靠近牠，再舉起武器。")
		KEY_E:
			_try_report()
		KEY_SPACE, KEY_ENTER:
			if encounter.phase == Encounter.Phase.PLACE:
				var destination := field.preview_destination()
				if destination.is_finite() and Arena.BOUNDS.has_point(destination):
					_terrain_clicked(destination)
			elif encounter.phase == Encounter.Phase.AIM:
				encounter.finish_attack()
		KEY_ESCAPE:
			_cancel_action()
		_:
			return
	get_viewport().set_input_as_handled()
	_sync_field()


func _cancel_action() -> void:
	if encounter.counter_left > 0.0:
		encounter.end_counter()
	elif encounter.choosing():
		encounter.close_choice()
		_announce("已收手，從目前讀條繼續蓄。")


func _trigger_shortcut(action: String) -> void:
	var slot := actions.find(action)
	if slot >= 0:
		_trigger_button(slot)


func _held(primary: Key, secondary: Key) -> bool:
	return Input.is_physical_key_pressed(primary) or Input.is_physical_key_pressed(secondary)


func show_title() -> void:
	var title_view := Title.new()
	title_view.started.connect(_fade_from_title)
	_replace_view("title", title_view)


func _fade_from_title() -> void:
	var cover := ColorRect.new()
	cover.name = "StartTransition"
	cover.color = Color.BLACK
	cover.modulate.a = 0.0
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var transition := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	transition.tween_property(cover, "modulate:a", 1.0, 0.45)
	transition.tween_interval(0.10)
	transition.tween_callback(func():
		show_creation(true)
		cover.queue_free()
	)


func show_creation(animate: bool = false) -> void:
	var selection := Creation.new()
	selection.character_name = session_name
	selection.weapon = selected_weapon
	selection.play_intro = animate
	selection.back_requested.connect(show_title)
	selection.submitted.connect(_enter_lesson)
	_replace_view("creation", selection)


func _enter_lesson(character_name: String, weapon_id: int) -> void:
	if screen != "creation" or has_node("LessonTransition"):
		return
	session_name = "旅人" if character_name.is_empty() else character_name
	selected_weapon = weapon_id as Encounter.Weapon

	var selection := view
	selection.process_mode = Node.PROCESS_MODE_DISABLED
	var cover := ColorRect.new()
	cover.name = "LessonTransition"
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shader := Shader.new()
	shader.code = """
		shader_type canvas_item;
		render_mode unshaded;
		uniform float veil = 0.0;
		uniform vec2 focus_point = vec2(0.50, 0.83);

		void fragment() {
			vec2 offset = (UV - focus_point) * vec2(1.55, 1.0);
			float falloff = exp(-6.5 * length(offset));
			float opacity = 1.0 - pow(max(0.0, 1.0 - veil), mix(1.55, 0.52, falloff));
			COLOR = vec4(0.0, 0.0, 0.0, opacity);
		}
	"""
	var matte := ShaderMaterial.new()
	matte.shader = shader
	cover.material = matte
	var set_veil := func(value: float): matte.set_shader_parameter("veil", value)
	var transition := create_tween().bind_node(cover).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	transition.tween_method(set_veil, 0.0, 1.0, 0.54)
	transition.tween_interval(0.16)
	transition.tween_callback(func():
		if view != selection:
			cover.queue_free()
			return
		matte.set_shader_parameter("focus_point", Vector2(0.5, 0.54))
		show_lesson(true)
		move_child(cover, -1)
	)
	transition.tween_method(set_veil, 1.0, 0.0, 0.68)
	transition.tween_callback(_finish_lesson_transition.bind(cover))


func _finish_lesson_transition(cover: Control) -> void:
	var training := view as Tutorial
	while is_instance_valid(training) and view == training and (
		Input.is_action_pressed(&"ui_accept") or _held(KEY_W, KEY_UP) or _held(KEY_S, KEY_DOWN)
		or _held(KEY_A, KEY_LEFT) or _held(KEY_D, KEY_RIGHT)
	):
		await get_tree().process_frame
	if is_instance_valid(training) and view == training:
		training.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(cover):
		cover.queue_free()


func show_lesson(reveal_pending: bool = false) -> void:
	var training := Tutorial.new()
	training.name = "TrainingGround"
	training.display_name = session_name
	training.weapon = selected_weapon
	if reveal_pending:
		training.process_mode = Node.PROCESS_MODE_DISABLED
	training.completed.connect(start_forest)
	training.back_requested.connect(show_creation)
	_replace_view("lesson", training)
	if not reveal_pending:
		training.modulate.a = 0.55
		training.create_tween().tween_property(training, "modulate:a", 1.0, 0.27).set_trans(Tween.TRANS_SINE)


func start_forest() -> void:
	encounter = Encounter.new(selected_weapon)
	var header := _page("forest", "林地委託", "")
	objective = _text(header, "", Vector2(40, 59), 720, 17, QUIET)
	field_controls = _text(header, "", Vector2(729, 22), 512, 16, QUIET)
	field_controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	field = Field.new()
	field.name = "Battlefield"
	field.model = encounter
	field.display_name = session_name
	field.terrain_clicked.connect(_terrain_clicked)
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field.offset_left = 38
	field.offset_right = -38
	field.offset_top = 89
	field.offset_bottom = -131
	view.add_child(field)

	var footer := _content_at(Control.PRESET_CENTER_BOTTOM, Rect2(-640, -131, 1280, 131))
	var feed := _card(footer, Vector2(38, 8), Vector2(1204, 28), INSET)
	_text(feed, "戰況", Vector2(14, 2), 62, 15, GOLD)
	notice = _text(feed, "沿著林地找到野狼。", Vector2(72, 2), 592, 15, PAPER)
	previous_notice = _text(feed, "", Vector2(677, 2), 511, 14, QUIET)

	var dock := _card(footer, Vector2(38, 44), Vector2(1204, 75), PANEL, BRASS)
	var separator := ColorRect.new()
	separator.color = RULE
	separator.position = Vector2(270, 11)
	separator.size = Vector2(1, 53)
	separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_child(separator)
	player_line = _text(dock, "", Vector2(14, 6), 244, 15, PAPER)
	player_bar = _bar(dock, Vector2(14, 29), GREEN, 241, 4)
	charge_line = _text(dock, "", Vector2(14, 37), 244, 15, GREEN)
	charge_bar = _bar(dock, Vector2(14, 61), GREEN, 241, 6)
	mana_line = _text(dock, "", Vector2(149, 37), 106, 15, MANA)
	mana_bar = _bar(dock, Vector2(149, 61), MANA, 106, 6)
	var uses_mana := encounter.weapon == Encounter.Weapon.STAFF
	mana_line.visible = uses_mana
	mana_bar.visible = uses_mana
	if uses_mana:
		charge_bar.size.x = 122.0

	phase_line = _heading(dock, "", Vector2(289, 5), 142, 19)
	guide = _text(dock, "", Vector2(435, 8), 548, 15, QUIET)
	guide.name = "ActionHint"
	choice_time = _text(dock, "", Vector2(1040, 7), 146, 15, GOLD)
	choice_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	choice_time.name = "ActionClock"
	choice_bar = _bar(dock, Vector2(1003, 29), GOLD, 183, 3)

	action_buttons.clear()
	for index in range(6):
		var button := _button(dock, "", Vector2(289, 34),
			Vector2(138, 34), func(): _trigger_button(index), "DockButton")
		button.name = "Action%d" % (index + 1)
		button.focus_mode = Control.FOCUS_NONE
		action_buttons.push_back(button)
	encounter.feedback.connect(_announce)
	_sync_field()


func _terrain_clicked(point: Vector2) -> void:
	if screen != "forest" or encounter.defeated:
		return
	if encounter.phase == Encounter.Phase.PLACE:
		if not encounter.commit_move(point):
			var route := encounter.plan_path(point)
			_announce("走不到這個落點。" if route.is_empty()
				else ("這段路超過剩餘讀條。" if encounter.cost_of(route) > encounter.charge else "選擇一個新的落點。"))
		else:
			field.keyboard_destination = Vector2.INF
	elif not encounter.in_battle:
		if encounter.quest_ready and point.distance_to(Arena.CAMP) <= 36.0:
			if _at_camp():
				_try_report()
			else:
				encounter.set_free_destination(Arena.CAMP)
		elif encounter.wolf_is_withdrawn() or point.distance_to(encounter.wolf) > 28.0 or not encounter.draw_weapon():
			encounter.set_free_destination(point)
	_sync_field()


func _announce(message: String) -> void:
	if message != notice.text:
		previous_notice.text = notice.text
		notice.text = message


func _at_camp() -> bool:
	return encounter.player.distance_to(Arena.CAMP) <= 0.95 * Arena.UNIT


func _try_report() -> void:
	if encounter.quest_ready and _at_camp() and not encounter.defeated:
		_show_report()
	elif encounter.quest_ready:
		_announce("走到營地標記旁，再按 E 交付狼牙。")


func _show_report() -> void:
	var content := _page("report", "委託已交付", "%s把狼牙帶回營地。" % session_name)
	var report := _chapter_card(content, Vector2(38, 143), Vector2(730, 418))
	_heading(report, "交付物品", Vector2(30, 33), 660, 25)
	var trophy := _card(report, Vector2(30, 105), Vector2(670, 100), INSET)
	_text(trophy, "狼牙", Vector2(24, 29), 500, 29, PAPER)
	var count := _text(trophy, "× 1", Vector2(518, 29), 125, 29, GOLD)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var retry := _button(report, "再試一次", Vector2(30, 332), Vector2(174, 52), start_forest, "Primary")
	retry.name = "ReportRetry"
	var back := _button(report, "返回主畫面", Vector2(222, 332), Vector2(195, 52), show_title, "MenuBack")
	back.name = "ReportTitle"
	var stats := _chapter_card(content, Vector2(788, 143), Vector2(454, 418))
	_heading(stats, "戰後狀態", Vector2(30, 33), 380, 25)
	_text(stats, "剩餘生命", Vector2(30, 105), 390, 17, QUIET)
	_text(stats, "%s / 100" % Encounter.fmt(encounter.health), Vector2(30, 133), 388, 29, GREEN)
	_bar(stats, Vector2(30, 181), GREEN, 394, 8).value = encounter.health
	_divider(stats, Vector2(30, 223), 394)
	_text(stats, "%s耐久" % encounter.weapon_name(), Vector2(30, 248), 388, 17, QUIET)
	_text(stats, "%d / 50" % encounter.durability, Vector2(30, 275), 388, 29, GOLD)
	_bar(stats, Vector2(30, 323), GOLD, 394, 8).value = encounter.durability * 2.0
	if encounter.weapon == Encounter.Weapon.STAFF:
		_text(stats, "魔力　%s / %s" % [Encounter.fmt_charge(encounter.mana), Encounter.fmt(encounter.max_mana)],
			Vector2(30, 353), 390, 17, MANA)


func _sync_field() -> void:
	if screen != "forest":
		return
	var game := encounter
	if game.phase != Encounter.Phase.PLACE:
		field.keyboard_destination = Vector2.INF
	player_line.text = "生命 %s / 100　　耐久 %d / 50" % [Encounter.fmt(game.health), game.durability]
	player_bar.value = game.health
	var uses_mana := game.weapon == Encounter.Weapon.STAFF
	charge_line.text = "%s　%s / 100" % ["讀條" if uses_mana else "行動讀條", Encounter.fmt_charge(game.charge)]
	charge_bar.value = game.charge
	if uses_mana:
		mana_line.text = "魔力 %s/%s" % [Encounter.fmt_charge(game.mana), Encounter.fmt(game.max_mana)]
		mana_bar.value = game.mana / game.max_mana * 100.0
	objective.text = "目標　帶著狼牙回營地" if game.quest_ready else "目標　擊倒野狼，帶狼牙回營地"
	actions.fill("")
	var disengage_left := game.disengage_time_left()
	var has_clock := game.in_battle and not game.defeated and (
		disengage_left > 0.0 or game.counter_left > 0.0 or game.choosing() or game.phase == Encounter.Phase.WALK
	)
	choice_bar.visible = has_clock
	if not has_clock:
		choice_time.text = ""
	if game.defeated:
		_phase("戰鬥結束", "", "", RUST)
		if not is_instance_valid(death_overlay):
			death_overlay = DeathOverlay.new()
			death_overlay.name = "DeathOverlay"
			death_overlay.retry_requested.connect(start_forest)
			death_overlay.title_requested.connect(show_title)
			view.add_child(death_overlay)
			death_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	elif game.quest_ready:
		_phase("回營地交付", "可以點地圖上的營地標記。抵達後再點一次，或按 E。",
			"移動　WASD／方向鍵／點地")
		_action(0, "report", "交付狼牙 [E]", _at_camp(), true)
	elif disengage_left > 0.0:
		var result := "野狼倒下了。" if game.wolf_state == Encounter.Wolf.DOWN else "野狼已退出戰鬥。"
		_phase("脫戰中", result + "倒數結束後可自由移動。", "", GREEN)
		_show_clock(disengage_left, Encounter.DISENGAGE_SECONDS)
	elif not game.in_battle:
		var can_draw := game.can_draw_weapon()
		var hint := "先靠近野狼，走到看得見牠的位置。"
		if game.wolf_is_withdrawn():
			hint = "野狼已退開，可繼續探索。按 F 可再次接戰。" if can_draw else "野狼已退開，可繼續探索。"
		elif can_draw:
			hint = "點野狼或按 F 舉起%s。" % game.weapon_name()
		_phase("自由探索", hint, "移動　WASD／方向鍵／點地")
		_action(0, "draw", "拔出大劍 [F]" if game.weapon == Encounter.Weapon.GREATSWORD else "接戰 [F]", can_draw, can_draw)
	elif game.counter_left > 0.0:
		_phase("反擊機會", "反擊會解除格擋。" if game.durability > 0 else "耐久不足，無法反擊。",
			"收手　右鍵／Esc", GOLD)
		_show_clock(game.counter_left, 1.0)
		_action(0, "counter", "反擊 [R]", game.durability > 0 and game.can_counter_reach(), true)
		_action(1, "no_counter", "收手 [Esc]")
	elif game.phase == Encounter.Phase.PLACE:
		_phase("選擇落點", "落點的圓圈是接招射程。預覽依野狼當下位置計算。",
			"左鍵／空白鍵確認　｜　方向鍵移動準星\n右鍵／Esc 取消", GOLD)
		_show_clock(game.remaining, Encounter.CHOICE_SECONDS)
		_action(5, "cancel", "取消 [Esc]")
	elif game.phase == Encounter.Phase.WALK:
		_phase("走位中", "已走 %.1f / %.1f 身位　｜　剩 %s 讀條" % [
			maxf(0.0, game.last_move_distance - game.move_distance_left()),
			game.last_move_distance, Encounter.fmt_charge(game.charge)
		], "走位時倒數暫停，野狼照原速行動", GREEN)
		_show_clock(game.remaining, Encounter.CHOICE_SECONDS, true)
	elif game.phase == Encounter.Phase.FOLLOW:
		var blocker := game.attack_block_reason()
		var next := "可接招" if blocker.is_empty() else blocker
		var trip := "%.1f 身位　｜　耗 %s　｜　剩 %s" % [
			game.last_move_distance, Encounter.fmt(game.last_move_cost), Encounter.fmt_charge(game.charge)
		]
		_phase("走位到達", "%s　｜　%s" % [trip, next], "收手　右鍵／Esc", GOLD)
		_show_clock(game.remaining, Encounter.CHOICE_SECONDS)
		_attack_options(true, true)
		_action(5, "cancel", "收手 [Esc]", true, game.charge < Encounter.MIN_FOLLOW_CHARGE - Encounter.EPS)
	elif game.phase == Encounter.Phase.AIM:
		var blocker := game.attack_block_reason()
		var target := "選擇命中部位。" if game.part < 0 else \
			"瞄準%s　｜　距離 %.1f 身位" % [Encounter.part_name(game.part), game.find_distance()]
		if not blocker.is_empty():
			target = "%s。" % blocker
		_phase("瞄準・" + game.attack_name(game.heavy), target,
			"空白鍵出手　右鍵／Esc 收手", GOLD)
		_show_clock(game.remaining, Encounter.CHOICE_SECONDS)
		for index in range(3):
			_action(index, "part%d" % index, "%s [%s]" % [Encounter.part_name(index), ["Z", "X", "C"][index]],
				true, index == game.part)
		_action(3, "strike", "出手 [空白鍵]", game.part >= 0 and blocker.is_empty(), true)
		_action(5, "cancel", "收手 [Esc]")
	else:
		var can_act := game.ready()
		var heading := "可行動" if can_act else "重新蓄條"
		if game.wolf_state == Encounter.Wolf.DOWN:
			heading = "等待脫戰"
		elif game.guard_left > 0.0:
			heading = game.defense_name(game.guard_mode == Encounter.Defense.DODGE) + "中"
		_phase(heading, _idle_hint(), "", GREEN)
		_action(0, "move", "走位 [1]", can_act, can_act and not (game.can_attack(false) or game.can_attack(true)))
		_attack_options(can_act)
		_action(3, "guard", "%s [4]" % game.defense_name(), game.can_guard())
		if uses_mana:
			_action(4, "dodge", "%s [5]" % game.defense_name(true), game.can_guard(true))
		if game.can_sheath():
			_action(5, "sheath", "收起武器 [F]")
	var column := 0
	for index in range(actions.size()):
		var button := action_buttons[index]
		button.visible = not actions[index].is_empty()
		if button.visible:
			button.position.x = 289 + column * 148
			column += 1


func _phase(heading: String, hint: String, controls: String, color: Color = PAPER) -> void:
	phase_line.text = heading
	_set_label_tint(phase_line, color)
	guide.text = hint
	field_controls.text = controls


func _show_clock(left: float, full: float, held: bool = false) -> void:
	choice_time.text = ("暫停 " if held else "") + "%.1f 秒" % left
	choice_bar.value = 100.0 * left / full


func _set_label_tint(label: Label, tint: Color) -> void:
	if label.get_theme_color("font_color") != tint:
		label.add_theme_color_override("font_color", tint)


func _idle_hint() -> String:
	var game := encounter
	if game.wolf_state == Encounter.Wolf.DOWN:
		return "野狼已倒下，等待脫離戰鬥。"
	if game.guard_left > 0.0:
		return "%s還剩 %.1f 戰鬥秒。" % [game.defense_name(game.guard_mode == Encounter.Defense.DODGE), game.guard_left]
	if game.ready():
		if game.weapon == Encounter.Weapon.BOW and game.snipe_cooldown > Encounter.EPS:
			return "狙擊冷卻 %.1f 秒。%s" % [game.snipe_cooldown,
				"可普通射擊。" if game.can_attack(false) else game.attack_block_reason(false) + "。"]
		return "可走位、攻擊或防禦。" if game.can_attack(false) or game.can_attack(true) else "%s。仍可走位或防禦。" % game.attack_block_reason()
	return "讀條蓄滿後可以再次行動。"


func _attack_options(can_act: bool, after_walk := false) -> void:
	for special: bool in [false, true]:
		if not encounter.has_attack(special):
			continue
		var slot := 2 if special else 1
		var blocked := encounter.attack_block_reason(special)
		_action(slot, "heavy" if special else "normal", "%s [%d]" % [encounter.attack_name(special), slot + 1],
			can_act and blocked.is_empty(), after_walk and special, blocked)


func _action(index: int, action: String, label: String, enabled: bool = true, primary: bool = false, hint := "") -> void:
	var button := action_buttons[index]
	actions[index] = action
	button.text = label
	button.disabled = not enabled
	button.tooltip_text = hint
	button.theme_type_variation = &"DockPrimary" if primary and enabled else &"DockButton"


func _trigger_button(index: int) -> void:
	if screen != "forest" or encounter.defeated or index >= actions.size() or action_buttons[index].disabled:
		return
	match actions[index]:
		"report": _try_report()
		"draw": encounter.draw_weapon()
		"sheath": encounter.sheath()
		"move": encounter.choose_move()
		"normal": encounter.choose_attack(false)
		"heavy": encounter.choose_attack(true)
		"guard": encounter.begin_guard()
		"dodge": encounter.begin_guard(true)
		"counter": encounter.counterattack()
		"no_counter": encounter.end_counter()
		"strike": encounter.finish_attack()
		"cancel": _cancel_action()
		"part0": encounter.choose_part(0)
		"part1": encounter.choose_part(1)
		"part2": encounter.choose_part(2)
	_sync_field()


func _page(key: String, title: String, subtitle: String) -> Control:
	_replace_view(key, Control.new())
	if key == "forest":
		var header := _content_at(Control.PRESET_CENTER_TOP, Rect2(-640, 0, 1280, 89))
		_heading(header, title, Vector2(38, 9), 680, 34)
		_divider(header, Vector2(38, 82), 1204)
		return header
	_scenic_backdrop()
	var content := _content_at(Control.PRESET_CENTER, Rect2(-DESIGN_SIZE * .5, DESIGN_SIZE))
	_heading(content, title, Vector2(38, 16), 752, 37)
	_text(content, subtitle, Vector2(40, 70), 753, 18, PAPER)
	_divider(content, Vector2(38, 104), 1204)
	_journey_progress(content, STEPS.find(key))
	return content


func _journey_progress(parent: Control, step_index: int) -> void:
	var path := Control.new()
	path.position = Vector2(870, 54)
	path.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(path)
	var steps := ["創角", "教學", "首戰", "回報"]
	var gap := 105.0
	for index in range(steps.size()):
		var active := index == step_index
		var tint := GOLD if active else (GREEN if index < step_index else PAPER)
		var label := _heading(path, steps[index], Vector2(index * gap - 45.0, 12), 90, 17, tint)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_outline_color", BG)
		label.add_theme_constant_override("outline_size", 2)
	path.draw.connect(func():
		var end := Vector2(gap * (steps.size() - 1), 0)
		path.draw_line(Vector2.ZERO, end, Color("#1a202a"), 4.0, true)
		path.draw_line(Vector2.ZERO, end, Color("#bfaa8497"), 1.2, true)
		for index in range(steps.size()):
			var point := Vector2(index * gap, 0)
			var is_current := index == step_index
			var radius := 6.0 if is_current else 4.5
			var diamond := PackedVector2Array([
				point - Vector2(radius, 0), point - Vector2(0, radius),
				point + Vector2(radius, 0), point + Vector2(0, radius),
				point - Vector2(radius, 0),
			])
			var tint := GOLD if is_current else (GREEN if index < step_index else QUIET)
			path.draw_colored_polygon(diamond, tint if index <= step_index else BG)
			path.draw_polyline(diamond, tint, 1.0, true)
	)


func _scenic_backdrop() -> void:
	_background_layer(Title.Land)
	_backdrop_gradient(Vector2(0, .5), Vector2(1, .5),
		PackedFloat32Array([0.0, .42, 1.0]), PackedColorArray([Color("#101823fa"), Color("#13212ce6"), Color("#18243240")]))
	_backdrop_gradient(Vector2(.5, 0), Vector2(.5, 1),
		PackedFloat32Array([0.0, .28, .62, 1.0]), PackedColorArray([
			Color("#15202c81"), Color("#15202c21"), Color("#121e2a74"), Color("#101823fb"),
		]))


func _background_layer(texture: Texture2D) -> void:
	var layer := TextureRect.new()
	layer.texture = texture
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _backdrop_gradient(start: Vector2, finish: Vector2, stops: PackedFloat32Array, colors: PackedColorArray) -> void:
	var gradient := Gradient.new()
	gradient.offsets = stops
	gradient.colors = colors
	var wash := GradientTexture2D.new()
	wash.gradient = gradient
	wash.width = 256
	wash.height = 256
	wash.fill_from = start
	wash.fill_to = finish
	_background_layer(wash)


func _chapter_card(parent: Control, at: Vector2, dimensions: Vector2) -> Control:
	var card := _card(parent, at, dimensions, Color("#142331ee"), BRASS)
	card.draw.connect(func():
		card.draw_rect(Rect2(Vector2(7, 7), dimensions - Vector2(14, 14)), Color("#a4875736"), false, 1.0)
		var corner := Vector2(1, 1)
		var far := dimensions - corner
		var offset := Vector2(0, 23)
		card.draw_polyline(PackedVector2Array([corner + offset, corner, corner + Vector2(40, 0)]), GOLD, 1.0, true)
		card.draw_polyline(PackedVector2Array([far - offset, far, far - Vector2(40, 0)]), GOLD, 1.0, true)
	)
	return card


func _content_at(preset: Control.LayoutPreset, rect: Rect2) -> Control:
	var content := Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(content)
	_place_layout(content, preset, rect)
	return content


func _place_layout(control: Control, preset: Control.LayoutPreset, rect: Rect2) -> void:
	control.set_anchors_and_offsets_preset(preset)
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y


func _replace_view(key: String, next: Control) -> void:
	death_overlay = null
	if view != null:
		remove_child(view)
		view.queue_free()
	screen = key
	view = next
	if key == "lesson":
		_place_layout(view, Control.PRESET_CENTER, Rect2(-DESIGN_SIZE * .5, DESIGN_SIZE))
	else:
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(view)


func _text(parent: Control, value: String, at: Vector2, width: float, font_size: int,
		color: Color = PAPER) -> Label:
	var label := Label.new()
	label.text = value
	label.position = at
	label.size.x = width
	label.custom_minimum_size.x = width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _heading(parent: Control, value: String, at: Vector2, width: float, font_size: int, tint := PAPER) -> Label:
	var label := _text(parent, value, at, width, font_size, tint)
	label.theme_type_variation = &"JourneyHeading"
	return label


func _button(parent: Control, label: String, at: Vector2, dimensions: Vector2,
		callback: Callable, variant: String = "") -> Button:
	var button := Button.new()
	button.text = label
	button.position = at
	button.size = dimensions
	button.theme_type_variation = variant
	parent.add_child(button)
	button.pressed.connect(callback)
	return button


func _card(parent: Control, at: Vector2, dimensions: Vector2,
		color: Color = PANEL, border: Color = RULE) -> Control:
	var card := Panel.new()
	card.position = at
	card.size = dimensions
	card.add_theme_stylebox_override("panel", _box(color, border))
	parent.add_child(card)
	return card


func _divider(parent: Control, at: Vector2, width: float) -> void:
	var rule := ColorRect.new()
	rule.color = RULE
	rule.position = at
	rule.size = Vector2(width, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)


func _bar(parent: Control, at: Vector2, tint: Color, width: float, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = at
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.value = 0
	var track := _box(Color("#292929"))
	var fill := _box(tint)
	for style in [track, fill]:
		style.set_content_margin_all(0)
		style.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	bar.size = Vector2(width, height)
	return bar


func _box(fill: Color, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_border_width_all(1 if border.a > 0.0 else 0)
	style.border_color = border
	style.set_corner_radius_all(5)
	style.content_margin_left = 9.0
	style.content_margin_right = 9.0
	return style


func _make_theme() -> Theme:
	var interface := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray([
		"Microsoft JhengHei UI", "Microsoft JhengHei", "Noto Sans CJK TC", "PingFang TC"
	])
	interface.default_font = font
	interface.default_font_size = 17
	var display_font := FontVariation.new()
	display_font.base_font = StoryFont
	display_font.variation_embolden = 0.25
	display_font.fallbacks = [font]
	interface.set_type_variation("JourneyHeading", "Label")
	interface.set_font("font", "JourneyHeading", display_font)
	interface.set_type_variation("JourneyCommand", "Button")
	interface.set_font("font", "JourneyCommand", display_font)
	interface.set_stylebox("journey_frame", "Panel", _box(PANEL, BRASS))
	interface.set_stylebox("normal", "Button", _box(Color("#181818"), Color("#5a5a5a")))
	interface.set_stylebox("hover", "Button", _box(Color("#252525"), GREEN))
	interface.set_stylebox("pressed", "Button", _box(Color("#202020"), GREEN))
	interface.set_stylebox("disabled", "Button", _box(Color("#151515"), RULE))
	interface.set_type_variation("MenuBack", "JourneyCommand")
	interface.set_stylebox("normal", "MenuBack", _box(Color("#152331"), Color("#546978")))
	interface.set_stylebox("hover", "MenuBack", _box(Color("#243744"), GOLD))
	interface.set_stylebox("pressed", "MenuBack", _box(Color("#101b25"), BRASS))
	interface.set_type_variation("Primary", "JourneyCommand")
	interface.set_stylebox("normal", "Primary", _box(Color("#d1ae73"), Color("#f0d599")))
	interface.set_stylebox("hover", "Primary", _box(Color("#e8c88f"), Color("#fff0c6")))
	interface.set_stylebox("pressed", "Primary", _box(Color("#b89357"), Color("#e8c88f")))
	interface.set_color("font_color", "Primary", BG)
	interface.set_color("font_hover_color", "Primary", BG)
	interface.set_color("font_pressed_color", "Primary", BG)
	interface.set_color("font_focus_color", "Primary", BG)
	interface.set_type_variation("DockButton", "JourneyCommand")
	interface.set_stylebox("normal", "DockButton", _box(Color("#111111"), Color("#5d5d5d")))
	interface.set_stylebox("hover", "DockButton", _box(Color("#242424"), GOLD))
	interface.set_stylebox("pressed", "DockButton", _box(Color("#1b1b1b"), BRASS))
	interface.set_type_variation("DockPrimary", "DockButton")
	interface.set_stylebox("normal", "DockPrimary", _box(Color("#191919"), Color("#e7e7e7")))
	interface.set_stylebox("hover", "DockPrimary", _box(Color("#303030"), Color.WHITE))
	interface.set_stylebox("pressed", "DockPrimary", _box(Color("#282828"), Color.WHITE))
	var ring := _box(Color.TRANSPARENT, GOLD)
	ring.draw_center = false
	interface.set_stylebox("focus", "Button", ring)
	interface.set_color("font_color", "Button", PAPER)
	interface.set_color("font_hover_color", "Button", Color.WHITE)
	interface.set_color("font_disabled_color", "Button", Color("#898989"))
	interface.set_stylebox("normal", "LineEdit", _box(Color("#0f1b27"), Color("#647887")))
	interface.set_stylebox("focus", "LineEdit", ring)
	interface.set_color("font_color", "LineEdit", PAPER)
	interface.set_color("font_placeholder_color", "LineEdit", QUIET)
	return interface
