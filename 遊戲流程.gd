extends Control

const Arena = preload("res://戰場座標與路徑.gd")
const Encounter = preload("res://戰鬥與讀條.gd")
const Field = preload("res://林地探索.gd")
const LineArt = preload("res://角色白描.gd")
const Title = preload("res://主畫面.gd")
const People = preload("res://NPC/人物紀錄.gd")
const Creation = preload("res://創角與武器選擇.gd")
const Tutorial = preload("res://武器教學.gd")
const Inventory = preload("res://物品欄.gd")
const DeathOverlay = preload("res://死亡畫面.gd")
const StoryFont = preload("res://素材/字型/芫荽.ttf")
const StoryFontSupplement = preload("res://素材/字型/芫荽 補字.ttf")
const InterfaceFont = preload("res://素材/字型/Noto Sans TC.ttf")
const InterfaceFontSupplement = preload("res://素材/字型/Noto Sans TC 補字.ttf")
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
const HUD_MARGIN := 24.0
const HUD_INSET := 10.0
const HUD_FILL := Color("#100f0fed")
const HUD_EDGE := Color("#8a765eab")
const HUD_ACCENT := Color("#cbb99a")
const HUD_HEALTH := Color("#bf796f")
const HUD_MANA := Color("#84a0b6")
const HUD_CHARGE := Color("#d4bd91")
const ACTION_BUTTON_SIZE := Vector2(108.0, 31.0)
const ACTION_GAP := 6.0
const ACTION_COLUMNS := 3
const ACTION_WIDTH := 2.0 * HUD_INSET + ACTION_COLUMNS * ACTION_BUTTON_SIZE.x + (ACTION_COLUMNS - 1) * ACTION_GAP
const ACTION_HINT_TOP := 34.0
const VITALS_X := 74.0
const VITALS_WIDTH := 189.0
const DISPLAY_SETTINGS := "user://display.cfg"

var screen := ""
var session_name := "旅人"
var people := People.new()
var selected_weapon := Encounter.Weapon.GREATSWORD
var encounter: Encounter
var view: Control
var field: Field
var action_buttons: Array[Button] = []
var actions: Array[String] = ["", "", "", "", "", ""]
var player_line: Label
var durability_line: Label
var charge_line: Label
var mana_line: Label
var phase_line: Label
var choice_time: Label
var weapon_status: Label
var field_dock: Panel
var field_feed: Panel
var guide: Label
var notice: Label
var previous_notice: Label
var field_controls: Label
var player_bar: ProgressBar
var charge_bar: ProgressBar
var mana_bar: ProgressBar
var choice_bar: ProgressBar
var death_overlay: DeathOverlay
var _damage_details_open := false
var _action_warning := ""
var _warning_until := 0
var _inventory: Inventory
var _inventory_button: Button
var _player_profile: Panel
var _weapon_emblem: Panel
var _weapon_label: Label
var _mana_row: Control
var _charge_row: Control
var _windowed_bounds := Rect2i()
var _windowed_mode := Window.MODE_WINDOWED


func _ready() -> void:
	theme = _make_theme()
	resized.connect(queue_redraw)
	var preferences := ConfigFile.new()
	if preferences.load(DISPLAY_SETTINGS) == OK and preferences.get_value("display", "fullscreen", false) == true:
		_set_fullscreen(true)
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
	var direction := Vector2.ZERO
	if not _inventory.visible:
		direction = Vector2(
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
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if key == KEY_F11:
			_toggle_fullscreen()
			get_viewport().set_input_as_handled()
			return
		if screen == "forest" and (key == KEY_B or (key == KEY_ESCAPE and _inventory.visible)):
			_toggle_inventory()
			get_viewport().set_input_as_handled()
			return
	if screen == "forest" and not _inventory.visible and not encounter.defeated \
		and event is InputEventMouseButton and event.pressed \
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
	if screen != "forest" or encounter.defeated or _inventory.visible:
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
		KEY_I:
			_trigger_shortcut("damage_details")
		KEY_F:
			if encounter.weapon_drawn:
				encounter.sheath()
			else:
				_draw_weapon()
		KEY_E:
			if encounter.quest_ready:
				_try_report()
			else:
				_try_engage_wolf()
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


func _draw_weapon() -> void:
	if encounter.draw_weapon():
		_action_warning = ""
	else:
		_warn_action("武器還在冷卻中。" if encounter.has_weapon() else "先到物品欄裝備武器。")


func _try_engage_wolf() -> void:
	if not encounter.engage_wolf() and encounter.can_engage_wolf():
		_warn_action("先按 F 備好武器。" if encounter.has_weapon() else "先到物品欄裝備武器。")


func _draw_cooldown_text() -> String:
	var tenths := ceilf((encounter.weapon_draw_cooldown - Encounter.EPS) * 10.0)
	return "拔武器冷卻 %.1f 秒" % (tenths / 10.0)


func _trigger_shortcut(action: String) -> void:
	var slot := actions.find(action)
	if slot >= 0:
		_trigger_button(slot)


func _held(primary: Key, secondary: Key) -> bool:
	return Input.is_physical_key_pressed(primary) or Input.is_physical_key_pressed(secondary)


func show_title() -> void:
	people = People.new()
	var title_view := Title.new()
	title_view.started.connect(_fade_from_title)
	title_view.fullscreen_requested.connect(_toggle_fullscreen)
	_replace_view("title", title_view)


func _is_fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


func _toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_set_fullscreen(not _is_fullscreen())
	var preferences := ConfigFile.new()
	preferences.set_value("display", "fullscreen", _is_fullscreen())
	preferences.save(DISPLAY_SETTINGS)
	if screen == "title":
		(view as Title).set_fullscreen_label(_is_fullscreen())


func _set_fullscreen(enabled: bool) -> void:
	if DisplayServer.get_name() == "headless" or _is_fullscreen() == enabled:
		return
	var window := get_window()
	if enabled:
		_windowed_mode = window.mode
		_windowed_bounds = Rect2i(window.position, window.size)
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = _windowed_mode
		if _windowed_mode == Window.MODE_WINDOWED and _windowed_bounds.has_area():
			window.size = _windowed_bounds.size
			window.position = _windowed_bounds.position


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
	selection.people = people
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
	_replace_view("forest", Control.new())
	field = Field.new()
	field.name = "Battlefield"
	field.model = encounter
	field.display_name = session_name
	field.terrain_clicked.connect(_terrain_clicked)
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.add_child(field)
	_backdrop_gradient(Vector2(.5, 0), Vector2(.5, 1),
		PackedFloat32Array([0.0, .13, .28, .69, .89, 1.0]), PackedColorArray([
			Color("#0a0a0aa6"), Color("#0a0a0a38"), Color.TRANSPARENT,
			Color.TRANSPARENT, Color("#0a0a0a71"), Color("#080808e8"),
		]))
	_build_combat_vitals()
	_build_field_feed()
	_build_field_actions()
	_build_inventory()
	encounter.feedback.connect(_announce)
	encounter.action_blocked.connect(_warn_action)
	_action_warning = ""
	_sync_field()


func _build_combat_vitals() -> void:
	var profile_size := Vector2(274.0, 114.0)
	var profile := _card(view, Vector2.ZERO, profile_size, HUD_FILL, HUD_EDGE)
	_player_profile = profile
	profile.name = "PlayerStatus"
	_place_layout(profile, Control.PRESET_TOP_LEFT, Rect2(Vector2.ZERO, profile_size))
	var frame := profile.get_theme_stylebox("panel") as StyleBoxFlat
	frame.set_corner_radius_all(0)
	frame.corner_radius_bottom_right = 3
	frame.border_width_top = 0
	frame.border_width_left = 0
	var emblem := _card(profile, Vector2(10, 9), Vector2(54, 54), Color("#211e1a"), HUD_EDGE)
	emblem.name = "CurrentWeapon"
	_weapon_emblem = emblem
	emblem.draw.connect(func():
		var inset := Rect2(Vector2(3, 3), emblem.size - Vector2(6, 6))
		emblem.draw_rect(inset, Color("#635644"), false, 1.0)
		LineArt.weapon_icon(emblem, encounter.weapon, emblem.size * .5, .34,
			Color("#eee3cf"), Color("#695a47"), Color("#b9a584"))
	)
	_weapon_label = _heading(profile, "", Vector2(8, 64), 58, 14)
	_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	durability_line = _text(profile, "", Vector2(7, 82), 60, 11, QUIET)
	durability_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hp_y := 5.0
	player_line = _vital_value(profile, "生命", hp_y)
	player_bar = _bar(profile, Vector2(VITALS_X, hp_y + 20.0), HUD_HEALTH, VITALS_WIDTH, 6, 1)
	player_bar.step = 0.0
	_mana_row = Control.new()
	_mana_row.position.y = 33.0
	_mana_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile.add_child(_mana_row)
	mana_line = _vital_value(_mana_row, "魔力", 0.0)
	mana_bar = _bar(_mana_row, Vector2(VITALS_X, 20.0), HUD_MANA, VITALS_WIDTH, 5, 1)
	mana_bar.step = 0.0
	_charge_row = Control.new()
	_charge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile.add_child(_charge_row)
	charge_line = _vital_value(_charge_row, "行動讀條", 0.0)
	charge_bar = _bar(_charge_row, Vector2(VITALS_X, 20.0), HUD_CHARGE, VITALS_WIDTH, 5, 1)
	charge_bar.max_value = Encounter.MAX_CHARGE
	weapon_status = _text(profile, "", Vector2(VITALS_X, 90.0), VITALS_WIDTH, 12, QUIET)
	weapon_status.name = "WeaponStatus"
	_update_equipment_hud()


func _update_equipment_hud() -> void:
	var uses_mana := encounter.weapon == Encounter.Weapon.STAFF
	_player_profile.size.y = 114.0 if uses_mana else 101.0
	_mana_row.visible = uses_mana
	var charge_y := 61.0 if uses_mana else 33.0
	_charge_row.position.y = charge_y
	weapon_status.position.y = charge_y + 29.0
	_weapon_label.text = encounter.weapon_name()
	_weapon_emblem.queue_redraw()


func _vital_value(parent: Control, caption: String, top: float) -> Label:
	_text(parent, caption, Vector2(VITALS_X, top), 90, 13, PAPER)
	var value := _text(parent, "", Vector2(VITALS_X + 92.0, top), VITALS_WIDTH - 92.0, 13, PAPER)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return value


func _build_inventory() -> void:
	_inventory_button = _button(view, "物品欄 [B]", Vector2.ZERO, Vector2(122, 34), _toggle_inventory, "FieldCommand")
	_inventory_button.name = "InventoryShortcut"
	_inventory_button.focus_mode = Control.FOCUS_NONE
	_inventory_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_place_layout(_inventory_button, Control.PRESET_CENTER_BOTTOM, Rect2(-61, -50, 122, 34))
	_inventory = Inventory.new()
	_inventory.name = "InventoryOverlay"
	_inventory.close_requested.connect(_inventory.hide)
	_inventory.equipment_changed.connect(func():
		_update_equipment_hud()
		_sync_field()
	)
	view.add_child(_inventory)
	_inventory.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _toggle_inventory() -> void:
	if _inventory.visible:
		_inventory.hide()
	elif not encounter.in_battle and not encounter.defeated:
		encounter.set_free_destination(encounter.player)
		_inventory.show_items(encounter, session_name)


func _build_field_feed() -> void:
	const FEED_WIDTH := 410.0
	field_feed = _card(view, Vector2.ZERO, Vector2(FEED_WIDTH, 36), Color("#100f0fce"), HUD_EDGE)
	field_feed.name = "FieldLog"
	_place_layout(field_feed, Control.PRESET_BOTTOM_LEFT, Rect2(HUD_MARGIN, -HUD_MARGIN - 36, FEED_WIDTH, 36))
	_text(field_feed, "戰況", Vector2(11, 6), 45, 14, HUD_ACCENT)
	notice = _text(field_feed, "", Vector2(54, 6), FEED_WIDTH - 66, 14, PAPER)
	previous_notice = _text(field_feed, "", Vector2(54, 28), FEED_WIDTH - 66, 13, QUIET)


func _build_field_actions() -> void:
	field_dock = _card(view, Vector2.ZERO, Vector2(ACTION_WIDTH, 105), HUD_FILL, HUD_EDGE)
	field_dock.name = "FieldActions"
	_place_layout(field_dock, Control.PRESET_BOTTOM_RIGHT,
		Rect2(-ACTION_WIDTH, -105, ACTION_WIDTH, 105))
	var frame := field_dock.get_theme_stylebox("panel") as StyleBoxFlat
	frame.set_corner_radius_all(0)
	frame.corner_radius_top_left = 3
	frame.border_width_bottom = 0
	frame.border_width_right = 0
	phase_line = _heading(field_dock, "", Vector2(HUD_INSET, 5), 192, 19)
	guide = _text(field_dock, "", Vector2(HUD_INSET, ACTION_HINT_TOP), ACTION_WIDTH - 2.0 * HUD_INSET, 14, PAPER)
	guide.name = "ActionHint"
	field_controls = _text(field_dock, "", Vector2(HUD_INSET, 55), ACTION_WIDTH - 2.0 * HUD_INSET, 13, QUIET)
	const CLOCK_WIDTH := 133.0
	choice_time = _text(field_dock, "", Vector2(ACTION_WIDTH - HUD_INSET - CLOCK_WIDTH, 6), CLOCK_WIDTH, 14, HUD_ACCENT)
	choice_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	choice_time.name = "ActionClock"
	choice_bar = _bar(field_dock, Vector2(choice_time.position.x, 27), HUD_ACCENT, CLOCK_WIDTH, 2, 1)

	action_buttons.clear()
	for index in range(6):
		var button := _button(field_dock, "", Vector2.ZERO, ACTION_BUTTON_SIZE,
			func(): _trigger_button(index), "FieldCommand")
		button.name = "Action%d" % (index + 1)
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		action_buttons.push_back(button)


func _terrain_clicked(point: Vector2) -> void:
	if screen != "forest" or encounter.defeated or _inventory.visible:
		return
	if encounter.phase == Encounter.Phase.PLACE:
		if not encounter.commit_move(point):
			var route := encounter.plan_path(point)
			_warn_action("走不到這個落點。" if route.is_empty()
				else ("這段路超過剩餘讀條。" if encounter.cost_of(route) > encounter.charge else "選擇一個新的落點。"))
		else:
			field.keyboard_destination = Vector2.INF
	elif not encounter.in_battle:
		if encounter.quest_ready and point.distance_to(Arena.CAMP) <= 36.0:
			if _at_camp():
				_try_report()
			else:
				encounter.set_free_destination(Arena.CAMP)
		elif point.distance_to(encounter.wolf) > 28.0 or not encounter.can_engage_wolf():
			encounter.set_free_destination(point)
		else:
			_try_engage_wolf()
	_sync_field()


func _warn_action(reason: String) -> void:
	# 操作受阻只在指令區短暫提示，保留前兩筆戰鬥結果。
	_action_warning = reason
	_warning_until = Time.get_ticks_msec() + 2000


func _announce(message: String) -> void:
	if message != notice.text:
		previous_notice.text = notice.text
		notice.text = message


func _at_camp() -> bool:
	return encounter.player.distance_to(Arena.CAMP) <= Encounter.Rules.CAMP_REACH * Arena.UNIT


func _try_report() -> void:
	if encounter.quest_ready and _at_camp() and not encounter.defeated:
		encounter.quest_ready = false
		_show_report()
	elif encounter.quest_ready:
		_warn_action("請先靠近營地。")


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
	_text(stats, "%s / %s" % [Encounter.fmt(encounter.health), Encounter.fmt(encounter.max_health)],
		Vector2(30, 133), 388, 29, GREEN)
	var health_bar := _bar(stats, Vector2(30, 181), GREEN, 394, 8)
	health_bar.step = 0.0
	_sync_resource_bar(health_bar, encounter.health, encounter.max_health)
	_divider(stats, Vector2(30, 223), 394)
	_text(stats, "%s耐久" % encounter.weapon_name(), Vector2(30, 248), 388, 17, QUIET)
	_text(stats, "%d / %d" % [encounter.durability, Encounter.MAX_DURABILITY], Vector2(30, 275), 388, 29, GOLD)
	_sync_resource_bar(_bar(stats, Vector2(30, 323), GOLD, 394, 8), encounter.durability, Encounter.MAX_DURABILITY)
	if encounter.weapon == Encounter.Weapon.STAFF:
		_text(stats, "魔力　%s / %s" % [Encounter.fmt_available_points(encounter.mana), Encounter.fmt(encounter.max_mana)],
			Vector2(30, 353), 390, 17, MANA)


func _sync_field() -> void:
	if screen != "forest":
		return
	var game := encounter
	_inventory_button.visible = not game.defeated
	_inventory_button.disabled = game.in_battle or game.defeated
	_inventory_button.tooltip_text = "脫戰後可查看物品欄" if game.in_battle else "查看裝備和任務物品"
	if _inventory.visible:
		if _inventory_button.disabled:
			_inventory.hide()
		else:
			_inventory.refresh_resources()
	if game.phase != Encounter.Phase.PLACE:
		field.keyboard_destination = Vector2.INF
	if game.phase != Encounter.Phase.AIM:
		_damage_details_open = false
	player_line.text = "%s / %s" % [Encounter.fmt(game.health), Encounter.fmt(game.max_health)]
	_sync_resource_bar(player_bar, game.health, game.max_health)
	durability_line.text = "耐久 %d/%d" % [game.durability, Encounter.MAX_DURABILITY] if game.has_weapon() else ""
	charge_line.text = "%s / %s" % [Encounter.fmt_charge(game.charge), Encounter.fmt(Encounter.MAX_CHARGE)]
	charge_bar.value = game.charge
	if _mana_row.visible:
		mana_line.text = "%s/%s" % [Encounter.fmt_available_points(game.mana), Encounter.fmt(game.max_mana)]
		_sync_resource_bar(mana_bar, game.mana, game.max_mana)
	var draw_cooldown := _draw_cooldown_text() if game.weapon_draw_cooldown > Encounter.EPS else ""
	weapon_status.visible = not game.defeated
	weapon_status.text = "%s已備好" % game.weapon_name() if game.weapon_drawn else "武器已收起"
	if not game.has_weapon():
		weapon_status.text = "武器欄空置"
	if not draw_cooldown.is_empty():
		weapon_status.text += " · " + draw_cooldown
	actions.fill("")
	var disengage_left := game.disengage_time_left()
	var slow_label := "慢速 %d%%　" % roundi(100.0 * Encounter.CHOICE_RATE)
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
		var at_camp := _at_camp()
		if at_camp:
			_phase("交付委託", "也可點選營地標記。", "")
		else:
			_phase("回營地交付", "點選營地標記前往。", "移動　WASD／方向鍵／點地")
		_action(0, "report", "交付狼牙 [E]", at_camp, true)
	elif disengage_left > 0.0:
		_phase("脫戰中", "", "", GREEN)
		_show_clock(disengage_left, Encounter.DISENGAGE_SECONDS)
	elif not game.in_battle:
		var hint := "在林地尋找野狼。"
		if not game.has_weapon():
			hint = "按 B 開啟物品欄裝備武器。"
		elif game.can_engage_wolf():
			if game.weapon_drawn:
				hint = "點選野狼也能接戰。"
				_action(1, "engage", "主動接戰 [E]", true, true)
			else:
				hint = "先按 F 備武，再按 E 或點野狼接戰。"
		if game.charge < Encounter.MAX_CHARGE - Encounter.EPS:
			hint += "　讀條回復中。"
		_phase("自由探索", hint, "移動　WASD／方向鍵／點地")
	elif game.counter_left > 0.0:
		var can_counter := game.durability >= Encounter.Rules.DURABILITY_COST and game.can_counter_reach()
		var hint := "暫時無法反擊，可保留防禦。" if game.durability >= Encounter.Rules.DURABILITY_COST else "耐久不足，無法反擊。"
		if can_counter:
			hint = "命中預估　%s 點。反擊會結束防禦。" % Encounter.fmt_skill_value(game.counter_damage())
		_phase("反擊機會", hint, "右鍵也可收手", GOLD)
		_show_clock(game.counter_left, Encounter.Rules.COUNTER_SECONDS)
		_action(0, "counter", "反擊 [R]", can_counter, true)
		_action(1, "no_counter", "收手 [Esc]")
	elif game.phase == Encounter.Phase.PLACE:
		var hint := "圓圈顯示落點射程，以野狼當前位置預估。" if game.weapon_drawn \
			else "先選落點，備武後即可接招。"
		_phase("選擇落點", hint,
			"左鍵／空白鍵確認　方向鍵移準星　右鍵取消", HUD_ACCENT)
		_show_clock(game.remaining, Encounter.CHOICE_SECONDS, slow_label)
		_action(5, "cancel", "取消 [Esc]")
	elif game.phase == Encounter.Phase.WALK:
		_phase("走位中", "野狼照原速行動。", "", GREEN)
		_show_clock(game.remaining, Encounter.CHOICE_SECONDS, "暫停　")
	elif game.phase == Encounter.Phase.FOLLOW:
		var blocker := game.attack_block_reason()
		var next := "可接招" if blocker.is_empty() else blocker
		_phase("走位到達", next, "右鍵也可收手", GOLD)
		_show_clock(game.remaining, Encounter.CHOICE_SECONDS, slow_label)
		_attack_options(true, true)
		_action(5, "cancel", "收手 [Esc]", true, game.charge < Encounter.MIN_FOLLOW_CHARGE - Encounter.EPS)
	elif game.phase == Encounter.Phase.AIM:
		var blocker := game.attack_block_reason()
		var distance := game.find_distance()
		var target := "距離 %s 身位" % Encounter.fmt_skill_value(distance)
		if not blocker.is_empty():
			target = "%s。" % blocker
		else:
			var damage := game.attack_damage_at(distance, game.charge, game.heavy)
			var damage_type := "魔法" if game.weapon == Encounter.Weapon.STAFF else "物理"
			target += "\n命中預估・防禦前　%s 點%s傷害" % [Encounter.fmt_skill_value(damage), damage_type]
			if _damage_details_open:
				target += "\n" + game.attack_damage_details(distance, game.charge, game.heavy)
			_action(4, "damage_details", "收起明細 [I]" if _damage_details_open else "傷害明細 [I]")
		_phase("瞄準・" + game.attack_name(game.heavy), target,
			"右鍵也可收手", GOLD)
		_show_clock(game.remaining, Encounter.CHOICE_SECONDS, slow_label)
		for index in range(3):
			_action(index, "part%d" % index, "%s [%s]" % [Encounter.part_name(index), ["Z", "X", "C"][index]],
				true, index == game.part)
		_action(3, "strike", "出手 [空白鍵]", game.part >= 0 and blocker.is_empty(), true)
		_action(5, "cancel", "收手 [Esc]")
	else:
		var can_act := game.ready()
		var heading := "可行動" if can_act else "重新蓄條"
		if game.guard_left > 0.0:
			heading = game.defense_name(game.guard_mode == Encounter.Defense.DODGE) + "中"
		_phase(heading, _idle_hint(), "", GREEN)
		_action(0, "move", "走位 [1]", can_act, can_act and not (game.can_attack(false) or game.can_attack(true)))
		_attack_options(can_act)
		if game.weapon_drawn:
			_action(3, "guard", "%s [4]" % game.defense_name(), game.can_guard())
			if game.weapon == Encounter.Weapon.STAFF:
				_action(4, "dodge", "%s [5]" % game.defense_name(true), game.can_guard(true))
	if game.can_sheath():
		_action(5, "sheath", "收起武器 [F]")
	elif game.has_weapon() and not game.weapon_drawn and not game.defeated:
		var can_draw := game.can_draw_weapon()
		var label := "拔出大劍 [F]" if game.weapon == Encounter.Weapon.GREATSWORD else "備好%s [F]" % game.weapon_name()
		var slot := 4 if game.in_battle or game.quest_ready else 0
		_action(slot, "draw", label, can_draw, can_draw, draw_cooldown)
	_layout_field_hud()


func _layout_field_hud() -> void:
	guide.visible = not guide.text.is_empty()
	field_controls.visible = not field_controls.text.is_empty()
	var buttons_top := _stack_hud_text(guide, ACTION_HINT_TOP)
	buttons_top = _stack_hud_text(field_controls, buttons_top + 2.0)
	var available: Array[Button] = []
	for index in range(actions.size()):
		var button := action_buttons[index]
		button.visible = not actions[index].is_empty()
		if button.visible:
			available.append(button)
	var rows := ceili(float(available.size()) / ACTION_COLUMNS)
	if rows > 0:
		buttons_top += ACTION_GAP
		for index in range(available.size()):
			var row := floori(float(index) / ACTION_COLUMNS)
			var count_in_row := mini(ACTION_COLUMNS, available.size() - row * ACTION_COLUMNS)
			var column := ACTION_COLUMNS - count_in_row + index % ACTION_COLUMNS
			available[index].position = Vector2(HUD_INSET + column * (ACTION_BUTTON_SIZE.x + ACTION_GAP),
				buttons_top + row * (ACTION_BUTTON_SIZE.y + ACTION_GAP))
	var controls_height := rows * ACTION_BUTTON_SIZE.y + maxi(0, rows - 1) * ACTION_GAP
	field_dock.offset_top = -buttons_top - controls_height - HUD_INSET

	field_feed.visible = not notice.text.is_empty()
	if not field_feed.visible:
		return
	previous_notice.visible = (encounter.in_battle or encounter.quest_ready) and not previous_notice.text.is_empty()
	var feed_bottom := _stack_hud_text(notice, 6.0)
	feed_bottom = _stack_hud_text(previous_notice, feed_bottom + 3.0)
	field_feed.offset_top = -HUD_MARGIN - feed_bottom - 6.0


func _stack_hud_text(label: Label, top: float) -> float:
	if not label.visible:
		return top
	label.position.y = top
	label.size.y = label.get_combined_minimum_size().y
	return top + label.size.y


func _phase(heading: String, hint: String, controls: String, color: Color = PAPER) -> void:
	if not _action_warning.is_empty() and (phase_line.text != heading or Time.get_ticks_msec() >= _warning_until):
		_action_warning = ""
	phase_line.text = heading
	_set_label_tint(phase_line, color)
	guide.text = hint if _action_warning.is_empty() else _action_warning
	field_controls.text = controls


func _show_clock(left: float, full: float, prefix := "") -> void:
	choice_time.text = prefix + "%.1f 秒" % left
	choice_bar.value = 100.0 * left / full


func _set_label_tint(label: Label, tint: Color) -> void:
	if label.get_theme_color("font_color") != tint:
		label.add_theme_color_override("font_color", tint)


func _idle_hint() -> String:
	var game := encounter
	if game.guard_left > 0.0:
		return "剩餘 %.1f 秒" % game.guard_left
	if game.ready():
		if not game.has_weapon():
			return "可走位拉開距離，脫戰後可裝備武器。"
		if not game.weapon_drawn:
			return "可以走位。攻擊或防禦前，先按 F 備好武器。"
		var special := game.attack_skill(true)
		if special != null and game.cooldown_left(special) > Encounter.EPS:
			return "%s冷卻 %.1f 秒。%s" % [special.label, game.cooldown_left(special),
				"可%s。" % game.attack_name(false) if game.can_attack(false) else game.attack_block_reason(false) + "。"]
		return "" if game.can_attack(false) or game.can_attack(true) else "%s。仍可走位或防禦。" % game.attack_block_reason()
	return ""


func _attack_options(can_act: bool, after_walk := false) -> void:
	if not encounter.weapon_drawn:
		return
	for special: bool in [false, true]:
		if not encounter.has_attack(special):
			continue
		var slot := 2 if special else 1
		var blocked := encounter.attack_block_reason(special)
		var hint := _attack_tooltip(special, blocked)
		_action(slot, "heavy" if special else "normal", "%s [%d]" % [encounter.attack_name(special), slot + 1],
			can_act and blocked.is_empty(), after_walk and special, hint)


func _attack_tooltip(special: bool, blocked: String) -> String:
	var skill := encounter.attack_skill(special)
	var reach := Encounter.fmt(skill.reach)
	var text: String
	if skill.magic:
		text = "%s\n消耗 %s MP、%d 耐久　｜　射程 %s 身位\n出手後 %s 戰鬥秒回滿讀條。\n走位後至少剩 %s 讀條可接招。讀條與距離會影響傷害。" % [
			encounter.magic_bolt_description(), Encounter.fmt(skill.mana_cost), Encounter.Rules.DURABILITY_COST, reach,
			Encounter.fmt(skill.recharge), Encounter.fmt(Encounter.MIN_FOLLOW_CHARGE)]
	else:
		text = "基礎物理傷害 %s 點　｜　射程 %s 身位" % [
			Encounter.fmt_skill_value(encounter.attack_base_damage(special)), reach]
	if not blocked.is_empty():
		text += "\n" + blocked
	return text


func _action(index: int, action: String, label: String, enabled: bool = true, primary: bool = false, hint := "") -> void:
	var button := action_buttons[index]
	actions[index] = action
	button.text = label
	button.disabled = not enabled
	button.tooltip_text = hint
	button.theme_type_variation = &"FieldPrimary" if primary and enabled else &"FieldCommand"


func _trigger_button(index: int) -> void:
	if screen != "forest" or encounter.defeated or _inventory.visible \
		or index >= actions.size() or action_buttons[index].disabled:
		return
	_action_warning = ""
	match actions[index]:
		"report": _try_report()
		"draw": _draw_weapon()
		"sheath": encounter.sheath()
		"engage": _try_engage_wolf()
		"move": encounter.choose_move()
		"normal": encounter.choose_attack(false)
		"heavy": encounter.choose_attack(true)
		"guard": encounter.begin_guard()
		"dodge": encounter.begin_guard(true)
		"counter": encounter.counterattack()
		"no_counter": encounter.end_counter()
		"strike": encounter.finish_attack()
		"damage_details": _damage_details_open = not _damage_details_open
		"cancel": _cancel_action()
		"part0": encounter.choose_part(0)
		"part1": encounter.choose_part(1)
		"part2": encounter.choose_part(2)
	_sync_field()


func _page(key: String, title: String, subtitle: String) -> Control:
	_replace_view(key, Control.new())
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
	_inventory = null
	_inventory_button = null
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


func _bar(parent: Control, at: Vector2, tint: Color, width: float, height: float, radius := 4) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = at
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.value = 0
	var track := _box(Color("#292929"))
	var fill := _box(tint)
	for style in [track, fill]:
		style.set_content_margin_all(0)
		style.set_corner_radius_all(radius)
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	bar.size = Vector2(width, height)
	return bar


func _sync_resource_bar(bar: ProgressBar, current: float, maximum: float) -> void:
	# Keep an empty pool's bar at zero fill when its maximum is zero.
	bar.max_value = maximum if maximum > 0.0 else 1.0
	bar.value = minf(current, maximum)


func _box(fill: Color, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_border_width_all(1 if border.a > 0.0 else 0)
	style.border_color = border
	style.set_corner_radius_all(5)
	style.content_margin_left = 9.0
	style.content_margin_right = 9.0
	return style


func _field_command_surface(fill: Color, border: Color) -> StyleBoxFlat:
	var style := _box(fill, border)
	style.set_corner_radius_all(2)
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	return style


func _make_theme() -> Theme:
	var interface := Theme.new()
	var text_server := TextServerManager.get_primary_interface()
	var weight := text_server.name_to_tag("wght")
	var font := FontVariation.new()
	font.base_font = InterfaceFont
	font.variation_opentype = {weight: 450}
	var interface_fallback := font.duplicate() as FontVariation
	interface_fallback.base_font = InterfaceFontSupplement
	font.fallbacks = [interface_fallback]
	interface.default_font = font
	interface.default_font_size = 17
	var number_font := FontVariation.new()
	number_font.base_font = InterfaceFont
	number_font.variation_opentype = {weight: 500}
	number_font.opentype_features = {text_server.name_to_tag("tnum"): 1}
	var number_fallback := number_font.duplicate() as FontVariation
	number_fallback.base_font = InterfaceFontSupplement
	number_font.fallbacks = [number_fallback]
	interface.set_type_variation("FieldNumber", "Label")
	interface.set_font("font", "FieldNumber", number_font)
	var display_font := FontVariation.new()
	display_font.base_font = StoryFont
	display_font.variation_embolden = 0.25
	var display_fallback := display_font.duplicate() as FontVariation
	display_fallback.base_font = StoryFontSupplement
	display_font.fallbacks = [display_fallback, font]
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
	interface.set_font("font", "DockButton", font)
	interface.set_stylebox("normal", "DockButton", _box(Color("#111111"), Color("#5d5d5d")))
	interface.set_stylebox("hover", "DockButton", _box(Color("#242424"), GOLD))
	interface.set_stylebox("pressed", "DockButton", _box(Color("#1b1b1b"), BRASS))
	interface.set_type_variation("DockPrimary", "DockButton")
	interface.set_stylebox("normal", "DockPrimary", _box(Color("#191919"), Color("#e7e7e7")))
	interface.set_stylebox("hover", "DockPrimary", _box(Color("#303030"), Color.WHITE))
	interface.set_stylebox("pressed", "DockPrimary", _box(Color("#282828"), Color.WHITE))
	interface.set_type_variation("FieldCommand", "JourneyCommand")
	interface.set_font("font", "FieldCommand", font)
	interface.set_font_size("font_size", "FieldCommand", 15)
	interface.set_color("font_color", "FieldCommand", Color("#e8e0d3"))
	interface.set_stylebox("normal", "FieldCommand", _field_command_surface(Color("#191714"), Color("#625445")))
	interface.set_stylebox("hover", "FieldCommand", _field_command_surface(Color("#2c261d"), HUD_ACCENT))
	interface.set_stylebox("pressed", "FieldCommand", _field_command_surface(Color("#211c16"), Color("#ab9679")))
	interface.set_stylebox("disabled", "FieldCommand", _field_command_surface(Color("#141310"), Color("#3f3830")))
	interface.set_type_variation("FieldPrimary", "FieldCommand")
	interface.set_stylebox("normal", "FieldPrimary", _field_command_surface(Color("#282015"), Color("#ad9272")))
	interface.set_stylebox("hover", "FieldPrimary", _field_command_surface(Color("#352a1d"), HUD_ACCENT))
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
