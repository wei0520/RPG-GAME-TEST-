extends Control

const Copy = preload("res://文字/流程文字.gd")
const Words = preload("res://文字/共用文字.gd")
const Ui = preload("res://共用/介面主題.gd")
const Controls = preload("res://共用/操作輸入.gd")

const Arena = preload("res://戰場座標與路徑.gd")
const Encounter = preload("res://戰鬥與讀條.gd")
const Field = preload("res://林地探索.gd")
const LineArt = preload("res://角色白描.gd")
const Title = preload("res://主畫面.gd")
const People = preload("res://NPC/人物紀錄.gd")
const Creation = preload("res://創角與武器選擇.gd")
const Tutorial = preload("res://武器教學.gd")
const Ground = preload("res://共用/地面物品.gd")
const Inventory = preload("res://物品欄.gd")
const Pickups = preload("res://共用/取得通知.gd")
const DeathOverlay = preload("res://死亡畫面.gd")
const PauseMenu = preload("res://暫停選單.gd")
const STEPS := ["creation", "lesson", "forest", "report"]
const DESIGN_SIZE := Vector2(1280, 720)
const HUD_MARGIN := 24.0
const HUD_INSET := 10.0
const ACTION_BUTTON_SIZE := Vector2(108.0, 31.0)
const ACTION_GAP := 6.0
const ACTION_COLUMNS := 3
const ACTION_WIDTH := 2.0 * HUD_INSET + ACTION_COLUMNS * ACTION_BUTTON_SIZE.x + (ACTION_COLUMNS - 1) * ACTION_GAP
const ACTION_HINT_TOP := 34.0
const NOTICE_SECONDS := 2.3
const NOTICE_FADE := 0.45
const VITALS_X := 74.0
const VITALS_WIDTH := 189.0
const DISPLAY_SETTINGS := "user://display.cfg"

var screen := ""
var session_name := Words.HERO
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
var field_feed: Label
var guide: Label
var bleed_status: Label
var _notice_left := 0.0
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
var _pickups: Pickups
var _inventory_button: Button
const QuestBook = preload("res://任務本.gd")
var _journal: QuestBook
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
	draw_rect(Rect2(Vector2.ZERO, size), Ui.BACKDROP)


func _physics_process(delta: float) -> void:
	if _journal != null and _journal.visible: return
	if screen == "prologue_end" and not encounter.defeated:
		people.loadout.life.advance(encounter, delta)
		if encounter.defeated: _starvation_end()
	if screen != "forest":
		return
	_step_notice(delta)
	if encounter.defeated:
		if not is_instance_valid(death_overlay):
			_sync_field()
		return
	var before := encounter.player
	var direction := Vector2.ZERO
	if not _inventory.visible:
		direction = Controls.direction()
	if encounter.phase == Encounter.Phase.PLACE and direction != Vector2.ZERO:
		if field.keyboard_destination == Vector2.INF:
			field.keyboard_destination = encounter.player
		field.keyboard_destination = field.clamp_preview_destination(
			field.keyboard_destination + direction.normalized() * 150.0 * delta
		)
	elif direction != Vector2.ZERO:
		encounter.walk_free(direction, delta)
	encounter.step(delta)
	field.advance_gait(encounter.player - before, delta)
	_sync_field()


func _starvation_end() -> void:
	if is_instance_valid(death_overlay): return
	death_overlay = DeathOverlay.new()
	death_overlay.starved = true
	death_overlay.retry_requested.connect(_restart_prologue)
	death_overlay.title_requested.connect(show_title)
	view.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(death_overlay)
	death_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _restart_prologue() -> void:
	show_title()
	show_creation(true)


func _input(event: InputEvent) -> void:
	if is_instance_valid(death_overlay): return
	if Controls.key_press(event):
		if Controls.matches(event, &"fullscreen"):
			_toggle_fullscreen()
			get_viewport().set_input_as_handled()
			return
		if _journal != null:
			if _journal.visible:
				get_viewport().set_input_as_handled()
				return
			if not _inventory.visible and Controls.matches(event, &"journal"):
				get_viewport().set_input_as_handled()
				_journal.open(people.loadout.quests)
				return
		if screen in ["forest", "prologue_end"] and (Controls.matches(event, &"inventory") or (Controls.matches(event, &"cancel") and _inventory.visible)):
			_toggle_inventory()
			get_viewport().set_input_as_handled()
			return
	if screen == "forest" and not _inventory.visible and not encounter.defeated \
		and Controls.secondary(event) and (encounter.choosing() or encounter.counter_left > 0.0):
		_cancel_action()
		_sync_field()
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if not Controls.key_press(event) or is_instance_valid(death_overlay):
		return
	if Controls.matches(event, &"cancel") and _can_pause():
		get_viewport().set_input_as_handled()
		_pause_game()
		return
	if screen != "forest" or encounter.defeated or _inventory.visible:
		return
	var command := Controls.combat_command(event)
	match command:
		&"arm":
			if encounter.weapon_drawn:
				encounter.sheath()
			else:
				_draw_weapon()
		&"interact":
			if encounter.quest_ready:
				_try_report()
			else:
				_try_engage_wolf()
		&"confirm":
			if encounter.phase == Encounter.Phase.PLACE:
				var destination := field.preview_destination()
				if destination.is_finite() and Arena.BOUNDS.has_point(destination):
					_terrain_clicked(destination)
			elif encounter.phase == Encounter.Phase.AIM:
				encounter.finish_attack()
		&"cancel":
			_cancel_action()
		&"":
			return
		_:
			_trigger_shortcut(command)
	get_viewport().set_input_as_handled()
	_sync_field()


func _can_pause() -> bool:
	if has_node("LessonTransition") or has_node("PauseMenu"):
		return false
	match screen:
		"creation":
			return view.has_node("OpeningStory")
		"lesson":
			return true
		"forest":
			return not encounter.defeated and not _inventory.visible and not encounter.choosing() and encounter.counter_left <= 0.0
	return false


func _pause_game() -> void:
	var menu := PauseMenu.new()
	menu.name = "PauseMenu"
	var focus := get_viewport().gui_get_focus_owner()
	menu.fullscreen_requested.connect(_toggle_fullscreen)
	menu.closed.connect(func(to_title: bool):
		get_tree().paused = false
		menu.hide()
		menu.queue_free()
		if to_title:
			show_title()
		elif is_instance_valid(focus) and focus.is_visible_in_tree():
			focus.grab_focus()
	, CONNECT_ONE_SHOT)
	get_tree().paused = true
	add_child(menu)


func _cancel_action() -> void:
	if encounter.counter_left > 0.0:
		encounter.end_counter()
	elif encounter.choosing():
		encounter.close_choice()


func _draw_weapon() -> void:
	if encounter.draw_weapon():
		_action_warning = ""
	else:
		_warn_action(Copy.DRAW_WAIT if encounter.has_weapon() else Copy.EQUIP_FIRST)


func _try_engage_wolf() -> void:
	if not encounter.engage_wolf() and encounter.can_engage_wolf():
		_warn_action(Controls.hint(Copy.DRAW_FIRST) if encounter.has_weapon() else Copy.EQUIP_FIRST)


func _draw_cooldown_text() -> String:
	var tenths := ceilf((encounter.weapon_draw_cooldown - Encounter.EPS) * 10.0)
	return Copy.DRAW_TIMER % (tenths / 10.0)


func _trigger_shortcut(action: String) -> void:
	var slot := actions.find(action)
	if slot >= 0:
		_trigger_button(slot)


func show_title() -> void:
	preload("res://主角造型.gd").select(0, 0)
	people = People.new()
	people.starved.connect(_starvation_end)
	encounter = null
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
	selection.submitted.connect(_finish_prologue)
	_replace_view("creation", selection)


# 試玩暫止於選定武器。恢復完整流程時，把 submitted 接回 _enter_lesson。
func _finish_prologue(character_name: String, weapon_id: int) -> void:
	if screen != "creation":
		return
	session_name = Words.HERO if character_name.is_empty() else character_name
	selected_weapon = weapon_id as Encounter.Weapon
	encounter = Encounter.new(selected_weapon, null, people.loadout)
	_replace_view("prologue_end", Control.new())
	_scenic_backdrop()
	var content := _content_at(Control.PRESET_CENTER_LEFT, Rect2(96, -149, 490, 298))
	_heading(content, Copy.PROLOGUE_END, Vector2.ZERO, 490, 44, Ui.HUD_ACCENT)
	_divider(content, Vector2(0, 79), 412)
	_text(content, Copy.PROLOGUE_WEAPON % encounter.weapon_name(), Vector2(0, 108), 480, 23)
	_text(content, Copy.PROLOGUE_RESET, Vector2(0, 158), 480, 17, Ui.MUTED)
	_inventory_button = _button(content, Controls.hint(Copy.INVENTORY), Vector2(0, 223),
		Vector2(196, 50), _toggle_inventory, "Primary")
	_button(content, Copy.RETURN_TITLE, Vector2(216, 223), Vector2(196, 50), show_title)
	_attach_inventory()
	encounter.player = Vector2(890, 480)
	var ground := Ground.new()
	view.add_child(ground)
	ground.setup(encounter, &"序章終點", view, _inventory, Callable())
	view.move_child(_inventory, -1)
	_inventory.visibility_changed.connect(func():
		content.visible = not _inventory.visible
		if content.is_visible_in_tree():
			_inventory_button.grab_focus()
	)
	_inventory_button.grab_focus()
	_attach_quests(ground, content)

func _attach_quests(ground: Ground, content: Control = null) -> void:
	var tracker := preload("res://任務追蹤.gd").new()
	view.add_child(tracker)
	tracker.setup(people.loadout.quests)
	if screen == "forest": _pickups.tracker = tracker
	tracker.set_exploring(true)
	_inventory.visibility_changed.connect(func(): tracker.set_exploring(not _inventory.visible))
	var journal := QuestBook.new()
	_journal = journal
	journal.name = "Journal"
	view.add_child(journal)
	journal.visibility_changed.connect(func():
		ground.visible = not journal.visible
		var exploring := not journal.visible and not _inventory.visible
		tracker.set_exploring(exploring)
		if content != null:
			content.visible = exploring
			if content.is_visible_in_tree(): _inventory_button.grab_focus()
		elif is_instance_valid(_pickups):
			_pickups.visible = not journal.visible
	)


func _enter_lesson(character_name: String, weapon_id: int) -> void:
	if screen != "creation" or has_node("LessonTransition"):
		return
	session_name = Words.HERO if character_name.is_empty() else character_name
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
		Input.is_action_pressed(&"ui_accept") or Input.is_action_pressed(&"confirm") or Controls.movement_held()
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
	if encounter != null and encounter.defeated:
		people.loadout.life.health_ratio = 1.0
		if encounter.starved:
			people.loadout.life.satiety = 100
	encounter = Encounter.new(selected_weapon, null, people.loadout)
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
	_pickups = Pickups.new()
	view.add_child(_pickups)
	encounter.received.connect(_pickups.push)
	_build_field_actions()
	_build_inventory()
	var ground := Ground.new()
	view.add_child(ground)
	ground.setup(encounter, &"林地", field._world, _inventory, func(a: Vector2, b: Vector2):
		return Arena.BOUNDS.has_point(b) and Arena.segment_clear(a, b))
	view.move_child(_inventory, -1)
	_attach_quests(ground)
	encounter.field_notice.connect(_announce)
	encounter.action_blocked.connect(_warn_action)
	_action_warning = ""
	_sync_field()


func _build_combat_vitals() -> void:
	var profile_size := Vector2(274.0, 114.0)
	var profile := _card(view, Vector2.ZERO, profile_size, Ui.HUD_FILL, Ui.HUD_EDGE)
	_player_profile = profile
	profile.name = "PlayerStatus"
	_place_layout(profile, Control.PRESET_TOP_LEFT, Rect2(Vector2.ZERO, profile_size))
	var frame := profile.get_theme_stylebox("panel") as StyleBoxFlat
	frame.set_corner_radius_all(0)
	frame.corner_radius_bottom_right = 3
	frame.border_width_top = 0
	frame.border_width_left = 0
	var emblem := _card(profile, Vector2(10, 9), Vector2(54, 54), Color("#211e1a"), Ui.HUD_EDGE)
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
	durability_line = _text(profile, "", Vector2(7, 82), 60, 11, Ui.MUTED)
	durability_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hp_y := 5.0
	player_line = _vital_value(profile, Words.HEALTH, hp_y)
	bleed_status = Ui.label(profile, "", Vector2(VITALS_X + 34, hp_y), 58, 12, Ui.HUD_ACCENT)
	player_bar = _bar(profile, Vector2(VITALS_X, hp_y + 20.0), Ui.HUD_HEALTH, VITALS_WIDTH, 6, 1)
	player_bar.step = 0.0
	_mana_row = Control.new()
	_mana_row.position.y = 33.0
	_mana_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile.add_child(_mana_row)
	mana_line = _vital_value(_mana_row, Words.MANA, 0.0)
	mana_bar = _bar(_mana_row, Vector2(VITALS_X, 20.0), Ui.HUD_MANA, VITALS_WIDTH, 5, 1)
	mana_bar.step = 0.0
	_charge_row = Control.new()
	_charge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile.add_child(_charge_row)
	charge_line = _vital_value(_charge_row, Words.CHARGE, 0.0)
	charge_bar = _bar(_charge_row, Vector2(VITALS_X, 20.0), Ui.HUD_CHARGE, VITALS_WIDTH, 5, 1)
	charge_bar.max_value = Encounter.MAX_CHARGE
	weapon_status = _text(profile, "", Vector2(VITALS_X, 90.0), VITALS_WIDTH, 12, Ui.MUTED)
	weapon_status.name = "WeaponStatus"
	_update_equipment_hud()


func _update_equipment_hud() -> void:
	_player_profile.size.y = 114.0
	var charge_y := 61.0
	_charge_row.position.y = charge_y
	weapon_status.position.y = charge_y + 29.0
	_weapon_label.text = encounter.weapon_name()
	_weapon_emblem.queue_redraw()


func _vital_value(parent: Control, caption: String, top: float) -> Label:
	_text(parent, caption, Vector2(VITALS_X, top), 90, 13, Ui.TEXT)
	var value := _text(parent, "", Vector2(VITALS_X + 92.0, top), VITALS_WIDTH - 92.0, 13, Ui.TEXT)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return value


func _build_inventory() -> void:
	_inventory_button = _button(view, Controls.hint(Copy.INVENTORY), Vector2.ZERO, Vector2(122, 34), _toggle_inventory, "FieldCommand")
	_inventory_button.name = "InventoryShortcut"
	_inventory_button.focus_mode = Control.FOCUS_NONE
	_inventory_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_place_layout(_inventory_button, Control.PRESET_CENTER_BOTTOM, Rect2(-61, -50, 122, 34))
	_attach_inventory()
	_inventory.equipment_changed.connect(func():
		_update_equipment_hud()
		_sync_field()
	)
	_inventory.visibility_changed.connect(_sync_inventory_hud)


func _attach_inventory() -> void:
	_inventory = Inventory.new()
	_inventory.name = "InventoryOverlay"
	_inventory.close_requested.connect(_inventory.hide)
	view.add_child(_inventory)
	_inventory.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _sync_inventory_hud() -> void:
	if screen != "forest" or not is_instance_valid(_inventory):
		return
	_player_profile.visible = not _inventory.visible
	field_dock.visible = not _inventory.visible
	_inventory_button.visible = not _inventory.visible and not encounter.defeated


func _toggle_inventory() -> void:
	if _inventory.visible:
		_inventory.hide()
	elif not encounter.defeated:
		encounter.set_free_destination(encounter.player)
		_inventory.show_items(encounter, session_name)


func _build_field_feed() -> void:
	_notice_left = 0.0
	field_feed = Ui.label(view, "", Vector2.ZERO, 0, 14, Ui.TEXT)
	field_feed.name = "FieldNotice"
	field_feed.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var strip := Ui.box(Color("#100f0fce"), Ui.HUD_ACCENT)
	strip.set_border_width_all(0)
	strip.border_width_left = 2
	strip.set_corner_radius_all(1)
	field_feed.add_theme_stylebox_override("normal", strip)
	_place_layout(field_feed, Control.PRESET_BOTTOM_LEFT, Rect2(HUD_MARGIN, -HUD_MARGIN - 34, 0, 34))
	field_feed.hide()


func _build_field_actions() -> void:
	field_dock = _card(view, Vector2.ZERO, Vector2(ACTION_WIDTH, 105), Ui.HUD_FILL, Ui.HUD_EDGE)
	field_dock.name = "FieldActions"
	_place_layout(field_dock, Control.PRESET_BOTTOM_RIGHT,
		Rect2(-ACTION_WIDTH, -105, ACTION_WIDTH, 105))
	var frame := field_dock.get_theme_stylebox("panel") as StyleBoxFlat
	frame.set_corner_radius_all(0)
	frame.corner_radius_top_left = 3
	frame.border_width_bottom = 0
	frame.border_width_right = 0
	phase_line = _heading(field_dock, "", Vector2(HUD_INSET, 5), 192, 19)
	guide = _text(field_dock, "", Vector2(HUD_INSET, ACTION_HINT_TOP), ACTION_WIDTH - 2.0 * HUD_INSET, 14, Ui.TEXT)
	guide.name = "ActionHint"
	field_controls = _text(field_dock, "", Vector2(HUD_INSET, 55), ACTION_WIDTH - 2.0 * HUD_INSET, 13, Ui.MUTED)
	const CLOCK_WIDTH := 133.0
	choice_time = _text(field_dock, "", Vector2(ACTION_WIDTH - HUD_INSET - CLOCK_WIDTH, 6), CLOCK_WIDTH, 14, Ui.HUD_ACCENT)
	choice_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	choice_time.name = "ActionClock"
	choice_bar = _bar(field_dock, Vector2(choice_time.position.x, 27), Ui.HUD_ACCENT, CLOCK_WIDTH, 2, 1)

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
			_warn_action(Copy.UNREACHABLE if route.is_empty()
				else (Copy.TOO_FAR if encounter.cost_of(route) > encounter.charge else Copy.NEW_DESTINATION))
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
	# 操作受阻只在指令區短暫提示。
	_action_warning = reason
	_warning_until = Time.get_ticks_msec() + 2000


func _announce(message: String) -> void:
	field_feed.text = message
	field_feed.size.x = field_feed.get_combined_minimum_size().x
	field_feed.modulate.a = 1.0
	field_feed.show()
	_notice_left = NOTICE_SECONDS


func _step_notice(delta: float) -> void:
	if _notice_left <= 0.0:
		return
	_notice_left = maxf(0.0, _notice_left - delta)
	field_feed.modulate.a = minf(1.0, _notice_left / NOTICE_FADE)
	if _notice_left <= 0.0:
		_clear_notice()


func _clear_notice() -> void:
	_notice_left = 0.0
	field_feed.hide()
	field_feed.text = ""


func _at_camp() -> bool:
	return encounter.player.distance_to(Arena.CAMP) <= Encounter.Rules.CAMP_REACH * Arena.UNIT


func _try_report() -> void:
	if encounter.quest_ready and _at_camp() and not encounter.defeated:
		encounter.quest_ready = false
		_show_report()
	elif encounter.quest_ready:
		_warn_action(Copy.CAMP_REQUIRED)


func _show_report() -> void:
	var content := _page("report", Copy.REPORTED, Copy.REPORT_SUMMARY % session_name)
	var report := _chapter_card(content, Vector2(38, 143), Vector2(730, 418))
	_heading(report, Copy.DELIVERED, Vector2(30, 33), 660, 25)
	var trophy := _card(report, Vector2(30, 105), Vector2(670, 100), Ui.INSET)
	_text(trophy, Words.WOLF_FANG, Vector2(24, 29), 500, 29, Ui.TEXT)
	var count := _text(trophy, "× 1", Vector2(518, 29), 125, 29, Ui.EMPHASIS)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var retry := _button(report, Copy.RETRY, Vector2(30, 332), Vector2(174, 52), start_forest, "Primary")
	retry.name = "ReportRetry"
	var back := _button(report, Words.TITLE, Vector2(222, 332), Vector2(195, 52), show_title, "MenuBack")
	back.name = "ReportTitle"
	var stats := _chapter_card(content, Vector2(788, 143), Vector2(454, 418))
	_heading(stats, Copy.AFTER_BATTLE, Vector2(30, 33), 380, 25)
	_text(stats, Copy.LIFE_LEFT, Vector2(30, 105), 390, 17, Ui.MUTED)
	_text(stats, "%s / %s" % [Encounter.fmt(encounter.health), Encounter.fmt(encounter.max_health)],
		Vector2(30, 133), 388, 29, Ui.READY)
	var health_bar := _bar(stats, Vector2(30, 181), Ui.READY, 394, 8)
	health_bar.step = 0.0
	_sync_resource_bar(health_bar, encounter.health, encounter.max_health)
	_divider(stats, Vector2(30, 223), 394)
	_text(stats, Copy.DURABILITY_TITLE % encounter.weapon_name(), Vector2(30, 248), 388, 17, Ui.MUTED)
	_text(stats, "%d / %d" % [encounter.durability, Encounter.MAX_DURABILITY], Vector2(30, 275), 388, 29, Ui.EMPHASIS)
	_sync_resource_bar(_bar(stats, Vector2(30, 323), Ui.EMPHASIS, 394, 8), encounter.durability, Encounter.MAX_DURABILITY)
	_text(stats, Copy.MANA_LEFT % [Encounter.fmt_available_points(encounter.mana), Encounter.fmt(encounter.max_mana)],
		Vector2(30, 353), 390, 17, Ui.RESOURCE)


func _sync_field() -> void:
	if screen != "forest":
		return
	var game := encounter
	_inventory_button.visible = not game.defeated and not _inventory.visible
	_inventory_button.disabled = game.defeated
	_inventory_button.tooltip_text = Copy.INVENTORY_HINT
	if _inventory.visible:
		_inventory.refresh_resources()
	if game.phase != Encounter.Phase.PLACE:
		field.keyboard_destination = Vector2.INF
	if game.phase != Encounter.Phase.AIM:
		_damage_details_open = false
	player_line.text = "%s / %s" % [Encounter.fmt(game.health), Encounter.fmt(game.max_health)]
	_sync_resource_bar(player_bar, game.health, game.max_health)
	bleed_status.visible = game.bleed_stacks > 0 and not game.defeated
	bleed_status.text = Copy.BLEED_STATUS % game.bleed_stacks if bleed_status.visible else ""
	if field_feed.visible and (game.defeated or _inventory.visible):
		_clear_notice()
	if game.defeated and not _pickups.rows.is_empty():
		_pickups.clear()
	durability_line.text = Copy.DURABILITY % [game.durability, Encounter.MAX_DURABILITY] if game.has_weapon() else ""
	charge_line.text = "%s / %s" % [Encounter.fmt_charge(game.charge), Encounter.fmt(Encounter.MAX_CHARGE)]
	charge_bar.value = game.charge
	if _mana_row.visible:
		mana_line.text = "%s/%s" % [Encounter.fmt_available_points(game.mana), Encounter.fmt(game.max_mana)]
		_sync_resource_bar(mana_bar, game.mana, game.max_mana)
	var draw_cooldown := _draw_cooldown_text() if game.weapon_draw_cooldown > Encounter.EPS else ""
	weapon_status.visible = not game.defeated
	weapon_status.text = Copy.ARMED % game.weapon_name() if game.weapon_drawn else Copy.SHEATHED
	if not game.has_weapon():
		weapon_status.text = Copy.EMPTY_SLOT
	if not draw_cooldown.is_empty():
		weapon_status.text += " · " + draw_cooldown
	actions.fill("")
	var disengage_left := game.disengage_time_left()
	var slow_label := Copy.SLOW % roundi(100.0 * Encounter.CHOICE_RATE)
	var has_clock := game.in_battle and not game.defeated and (
		disengage_left > 0.0 or game.counter_left > 0.0 or game.choosing() or game.phase == Encounter.Phase.WALK
	)
	choice_bar.visible = has_clock
	if not has_clock:
		choice_time.text = ""
	if game.defeated:
		_phase(Copy.FINISHED, "", "", Ui.WARNING)
		if not is_instance_valid(death_overlay):
			death_overlay = DeathOverlay.new()
			death_overlay.starved = game.starved
			death_overlay.name = "DeathOverlay"
			death_overlay.retry_requested.connect(start_forest)
			death_overlay.title_requested.connect(show_title)
			view.add_child(death_overlay)
			death_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	elif game.quest_ready:
		var at_camp := _at_camp()
		if at_camp:
			_phase(Copy.REPORT, "", "")
		else:
			_phase(Copy.RETURN_TO_CAMP, Copy.CAMP_MOVE, Controls.hint(Copy.MOVEMENT))
		_action(0, "report", Controls.hint(Copy.GIVE_FANG), at_camp, true)
	elif disengage_left > 0.0:
		_phase(Copy.LEAVING, "", "", Ui.READY)
		_show_clock(disengage_left, Encounter.DISENGAGE_SECONDS)
	elif not game.in_battle:
		var hint := Copy.FIND_WOLF
		if not game.has_weapon():
			hint = Controls.hint(Copy.EQUIP_GUIDE)
		elif game.can_engage_wolf():
			if game.weapon_drawn:
				hint = Copy.CLICK_WOLF
				_action(1, "engage", Controls.hint(Copy.ENGAGE), true, true)
			else:
				hint = Controls.hint(Copy.ENGAGE_GUIDE)
		_phase(Copy.EXPLORE, hint, Controls.hint(Copy.MOVEMENT))
	elif game.counter_left > Encounter.EPS:
		var hint := game.counter_block_reason()
		var can_counter := hint.is_empty()
		if can_counter:
			hint = Copy.COUNTER_PREVIEW % Encounter.fmt_skill_value(game.counter_damage())
		_phase(Words.COUNTER_WINDOW if can_counter else Copy.COUNTER_BLOCKED, hint, Copy.CANCEL_HINT, Ui.EMPHASIS)
		_show_clock(game.counter_left, Encounter.Rules.COUNTER_SECONDS)
		_action(0, "counter", Controls.hint(Copy.COUNTER), can_counter, true)
		_action(1, "no_counter", Controls.hint(Words.END_ACTION))
	elif game.phase == Encounter.Phase.PLACE:
		var hint := Copy.PREVIEW_RANGE if game.weapon_drawn \
			else Copy.PREVIEW_UNARMED
		_phase(Copy.PLACE, hint,
			Controls.hint(Copy.PLACE_HINT), Ui.HUD_ACCENT)
		_show_clock(game.remaining, Encounter.CHOICE_SECONDS, slow_label)
		_action(5, "cancel", Controls.hint(Copy.CANCEL))
	elif game.phase == Encounter.Phase.WALK:
		_phase(Copy.WALK, "", "", Ui.READY)
		_show_clock(game.remaining, Encounter.CHOICE_SECONDS, Copy.PAUSED)
	elif game.phase == Encounter.Phase.FOLLOW:
		var blocker := game.attack_block_reason()
		var next := Words.FOLLOW if blocker.is_empty() else blocker
		_phase(Copy.ARRIVED, next, Copy.CANCEL_HINT, Ui.EMPHASIS)
		_show_clock(game.remaining, Encounter.CHOICE_SECONDS, slow_label)
		_attack_options(true, true)
		_action(5, "cancel", Controls.hint(Words.END_ACTION), true, game.charge < Encounter.MIN_FOLLOW_CHARGE - Encounter.EPS)
	elif game.phase == Encounter.Phase.AIM:
		var blocker := game.attack_block_reason()
		var distance := game.find_distance()
		var target := Copy.DISTANCE % Encounter.fmt_skill_value(distance)
		if not blocker.is_empty():
			target = "%s。" % blocker
		else:
			var damage := game.attack_damage_at(distance, game.charge, game.heavy)
			var damage_type := Copy.MAGIC if game.weapon == Encounter.Weapon.STAFF else Copy.PHYSICAL
			target += Copy.PREVIEW % [Encounter.fmt_skill_value(damage), damage_type]
			if _damage_details_open:
				target += "\n" + game.attack_damage_details(distance, game.charge, game.heavy)
			_action(4, "damage_details", Controls.hint(Copy.HIDE_DETAILS) if _damage_details_open else Controls.hint(Copy.SHOW_DETAILS))
		_phase(Copy.AIM + game.attack_name(game.heavy), target,
			Copy.CANCEL_HINT, Ui.EMPHASIS)
		_show_clock(game.remaining, Encounter.CHOICE_SECONDS, slow_label)
		for index in range(3):
			_action(index, "part%d" % index, "%s [%s]" % [Encounter.part_name(index), Controls.key_label(Controls.PARTS[index])],
				true, index == game.part)
		_action(3, "strike", Controls.hint(Words.STRIKE), game.part >= 0 and blocker.is_empty(), true)
		_action(5, "cancel", Controls.hint(Words.END_ACTION))
	else:
		var can_act := game.ready()
		var heading := Copy.READY if can_act else Copy.RECHARGE
		if game.guard_left > 0.0:
			heading = game.defense_name(game.guard_mode == Encounter.Defense.DODGE) + Copy.ACTIVE
		_phase(heading, _idle_hint(), "", Ui.READY)
		_action(0, "move", Controls.hint(Copy.MOVE), can_act, can_act and not (game.can_attack(false) or game.can_attack(true)))
		_attack_options(can_act)
		if game.weapon_drawn:
			_action(3, "guard", Controls.button(game.defense_name(), &"guard"), game.can_guard())
			if game.weapon == Encounter.Weapon.STAFF:
				_action(4, "dodge", Controls.button(game.defense_name(true), &"dodge"), game.can_guard(true))
	if game.can_sheath():
		_action(5, "sheath", Controls.hint(Copy.SHEATHE))
	elif game.has_weapon() and not game.weapon_drawn and not game.defeated:
		var can_draw := game.can_draw_weapon()
		var label := Controls.hint(Copy.DRAW_SWORD) if game.weapon == Encounter.Weapon.GREATSWORD else Controls.hint(Copy.DRAW) % game.weapon_name()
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


func _stack_hud_text(label: Label, top: float) -> float:
	if not label.visible:
		return top
	label.position.y = top
	label.size.y = label.get_combined_minimum_size().y
	return top + label.size.y


func _phase(heading: String, hint: String, controls: String, color: Color = Ui.TEXT) -> void:
	if not _action_warning.is_empty() and (phase_line.text != heading or Time.get_ticks_msec() >= _warning_until):
		_action_warning = ""
	phase_line.text = heading
	_set_label_tint(phase_line, color)
	guide.text = hint if _action_warning.is_empty() else _action_warning
	field_controls.text = controls


func _show_clock(left: float, full: float, prefix := "") -> void:
	choice_time.text = prefix + Copy.SECONDS % left
	choice_bar.value = 100.0 * left / full


func _set_label_tint(label: Label, tint: Color) -> void:
	if label.get_theme_color("font_color") != tint:
		label.add_theme_color_override("font_color", tint)


func _idle_hint() -> String:
	var game := encounter
	if game.guard_left > 0.0:
		return Copy.TIME_LEFT % game.guard_left
	if game.ready():
		if not game.has_weapon():
			return Copy.UNARMED_HINT
		if not game.weapon_drawn:
			return Controls.hint(Copy.DRAW_HINT)
		var special := game.attack_skill(true)
		if special != null and game.cooldown_left(special) > Encounter.EPS:
			return Copy.COOLDOWN % [special.label, game.cooldown_left(special),
				Copy.CAN_USE % game.attack_name(false) if game.can_attack(false) else game.attack_block_reason(false) + "。"]
		return "" if game.can_attack(false) or game.can_attack(true) else Copy.CAN_MOVE % game.attack_block_reason()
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
		_action(slot, "heavy" if special else "normal", Controls.button(encounter.attack_name(special), &"heavy" if special else &"normal"),
			can_act and blocked.is_empty(), after_walk and special, hint)


func _attack_tooltip(special: bool, blocked: String) -> String:
	var skill := encounter.attack_skill(special)
	var reach := Encounter.fmt(skill.reach)
	var text: String
	if skill.magic:
		text = Copy.SPELL_TOOLTIP % [
			encounter.magic_bolt_description(), Encounter.fmt(skill.mana_cost), Encounter.Rules.DURABILITY_COST, reach,
			Encounter.fmt(skill.recharge), Encounter.fmt(Encounter.MIN_FOLLOW_CHARGE)]
	else:
		text = Copy.PHYSICAL_TOOLTIP % [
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
	_text(content, subtitle, Vector2(40, 70), 753, 18, Ui.TEXT)
	_divider(content, Vector2(38, 104), 1204)
	_journey_progress(content, STEPS.find(key))
	return content


func _journey_progress(parent: Control, step_index: int) -> void:
	var path := Control.new()
	path.position = Vector2(870, 54)
	path.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(path)
	var steps := [Copy.CREATE, Copy.TRAIN, Copy.BATTLE, Copy.RETURN]
	var gap := 105.0
	for index in range(steps.size()):
		var active := index == step_index
		var tint := Ui.EMPHASIS if active else (Ui.READY if index < step_index else Ui.TEXT)
		var label := _heading(path, steps[index], Vector2(index * gap - 45.0, 12), 90, 17, tint)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_outline_color", Ui.BACKDROP)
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
			var tint := Ui.EMPHASIS if is_current else (Ui.READY if index < step_index else Ui.MUTED)
			path.draw_colored_polygon(diamond, tint if index <= step_index else Ui.BACKDROP)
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
	var card := _card(parent, at, dimensions, Color("#142331ee"), Ui.BORDER)
	card.draw.connect(func():
		card.draw_rect(Rect2(Vector2(7, 7), dimensions - Vector2(14, 14)), Color("#a4875736"), false, 1.0)
		var corner := Vector2(1, 1)
		var far := dimensions - corner
		var offset := Vector2(0, 23)
		card.draw_polyline(PackedVector2Array([corner + offset, corner, corner + Vector2(40, 0)]), Ui.EMPHASIS, 1.0, true)
		card.draw_polyline(PackedVector2Array([far - offset, far, far - Vector2(40, 0)]), Ui.EMPHASIS, 1.0, true)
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
	if is_instance_valid(death_overlay) and death_overlay.get_parent() == self:
		death_overlay.queue_free()
	death_overlay = null
	_journal = null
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
		color: Color = Ui.TEXT) -> Label:
	var label := Ui.label(parent, value, at, width, font_size, color)
	label.custom_minimum_size.x = width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _heading(parent: Control, value: String, at: Vector2, width: float, font_size: int, tint := Ui.TEXT) -> Label:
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
		color: Color = Ui.PANEL, border: Color = Ui.DIVIDER) -> Control:
	var card := Panel.new()
	card.position = at
	card.size = dimensions
	card.add_theme_stylebox_override("panel", Ui.box(color, border))
	parent.add_child(card)
	return card


func _divider(parent: Control, at: Vector2, width: float) -> void:
	var rule := ColorRect.new()
	rule.color = Ui.DIVIDER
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
	var track := Ui.box(Color("#292929"))
	var fill := Ui.box(tint)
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


func _make_theme() -> Theme:
	return Ui.build()
