extends ColorRect

const Copy = preload("res://文字/物品欄文字.gd")
const Words = preload("res://文字/共用文字.gd")
const Ui = preload("res://共用/介面主題.gd")
const Controls = preload("res://共用/操作輸入.gd")

signal close_requested
signal equipment_changed

const Encounter = preload("res://戰鬥與讀條.gd")
const Gear = preload("res://裝備配置.gd")
const LineArt = preload("res://角色白描.gd")

const PANEL_SIZE := Vector2(1280, 668)
const SLOT_SIZE := Vector2(58, 58)
const BAG_SIZE := Vector2(74, 70)
const BAG_COLUMNS := 5
const FIGURE_DROP := -2

var _scroll: ScrollContainer
var _grid: Control
var _card: Panel
var _preview := -1
var _sprite_pixels: Image
var _breath := 0.0
var _gear: Gear
var _model: Encounter
var _cells: Array[Button] = []
var _cell_names: Array[Label] = []
var _figure: Control
var _selected: int = Gear.Slot.WEAPON
var _bag_count: Label
const Hero = preload("res://主角造型.gd")
var _wallet: Array[Label] = []
var _weapon_name: Label
var _equipped: Label
var _character_name: Label
var _bonuses: Dictionary[StringName, Label] = {}
var _profile_values: Dictionary[StringName, Label] = {}
var _resource_meters: Dictionary[StringName, ProgressBar] = {}
var _equipment_health_bonus := 0.0
var _detail_icon: Control
var _detail_title: Label
var _detail_kind: Label
var _detail_stats: Label
var _flavor: Label
var _actions := preload("res://共用/物品操作.gd").new()
var _message: Label
var _message_left := 0.0
var ground: Control
const Life = preload("res://生存狀態.gd")
const EFFECTS := [
	"每 10 秒失去 3% 最大生命，並承受極度飢餓效果",
	"移動耗條增加 20%，傷害降低 10%",
	"移動耗條增加 10%", "尚無額外影響", "無額外影響",
	"非戰鬥時，每 10 秒恢復 1% 最大生命", "移動耗條增加 15%"
]
var _satiety := Control.new()
var _level: Label
var _legend := Panel.new()
var _ranges: Array[Label] = []
var _effect: Label
const EATING_HINT := "進食中，右鍵點食物取消"
var _meal_cell := -1
var _last_food := -1
var _resource_state: Array = []
var _in_combat := false
var _flash := 0.0
var _previous_hp := 0.0


func _ready() -> void:
	color = Color("#07090a55")
	mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := preload("res://共用/物品欄底圖.gd").new()
	frame.name = "InventoryPanel"
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -PANEL_SIZE.x * .5
	frame.offset_top = -PANEL_SIZE.y * .5
	frame.offset_right = PANEL_SIZE.x * .5
	frame.offset_bottom = PANEL_SIZE.y * .5
	_heading(frame, "物 品 欄", 490, 44, 300, 32)
	var close := Button.new()
	close.flat = true
	close.name = "CloseInventory"
	close.text = Controls.hint(Copy.CLOSE)
	close.theme_type_variation = &"FieldCommand"
	close.position = Vector2(1088, 48)
	close.size = Vector2(116, 32)
	close.pressed.connect(func(): close_requested.emit())
	frame.add_child(close)

	_label(frame, Copy.CHARACTER, Vector2(269, 122), 50, 15, Ui.BAG_ACCENT)
	_character_name = _label(frame, "", Vector2(86, 111), 175, 28)
	_character_name.theme_type_variation = &"JourneyHeading"
	_character_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_character_name.mouse_filter = Control.MOUSE_FILTER_PASS
	_add_profile_row(frame, &"strength", Words.STRENGTH, 306)
	_add_profile_row(frame, &"vitality", Copy.VITALITY, 329)
	_add_profile_row(frame, &"agility", Copy.AGILITY, 352)
	_add_profile_row(frame, &"intelligence", Words.INTELLIGENCE, 375)
	_add_profile_row(frame, &"spirit", Copy.SPIRIT, 398)
	for key in [&"vitality", &"spirit"]:
		_profile_values[key].text = Encounter.fmt_skill_value(Encounter.STARTING_ATTRIBUTE)
	_add_profile_row(frame, &"health", Words.HEALTH, 165)
	_add_profile_meter(frame, &"health", 191, Ui.BAG_HEALTH)
	_add_profile_row(frame, &"mana", Words.MANA, 199)
	_add_profile_meter(frame, &"mana", 225, Ui.BAG_MANA)
	_add_profile_row(frame, &"charge", Words.CHARGE, 233)
	_add_profile_meter(frame, &"charge", 259, Ui.BAG_CHARGE)
	_add_profile_row(frame, &"durability", Copy.DURABILITY, 490)
	_add_profile_row(frame, &"physical", Copy.PHYSICAL, 432)
	_add_profile_row(frame, &"magic", Copy.MAGIC, 461)
	_add_profile_row(frame, &"move_speed", Copy.SPEED, 519)
	_add_profile_row(frame, &"move_cost", Copy.COST, 548)
	_add_profile_row(frame, &"dodge", Copy.DODGE, 577)

	_heading(frame, Copy.EQUIPMENT, 439, 114, 200, 23)
	_weapon_name = _heading(frame, "", 439, 543, 200, 20)
	_equipped = _label(frame, "", Vector2(439, 578), 200, 15, Ui.BAG_MUTED)
	_equipped.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(frame, Copy.BACKPACK, Vector2(771, 114), 210, 23, Ui.BAG_TEXT).theme_type_variation = &"JourneyHeading"
	_bag_count = _label(frame, "", Vector2(1054, 120), 144, 15, Ui.BAG_MUTED)
	_bag_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in 3:
		var x := 783 + i * 145
		_label(frame, ["金幣", "銀幣", "銅幣"][i], Vector2(x + 37, 580), 37, 15, frame.COINS[i])
		var value := _label(frame, "", Vector2(x + 72, 577), 46, 18)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		value.mouse_filter = Control.MOUSE_FILTER_PASS
		_wallet.append(value)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(772, 162)
	_scroll.size = Vector2(441, 382)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	frame.add_child(_scroll)
	_grid = Control.new()
	_scroll.add_child(_grid)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_value): _card.hide())

	_cells.resize(Gear.BAG_START)
	_cell_names.resize(Gear.BAG_START)
	_figure = Control.new()
	_figure.name = "EquipmentFigure"
	_figure.position = Vector2(439, 210)
	_figure.size = Vector2(200, 320)
	_figure.pivot_offset = Vector2(100, 300)
	_figure.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_figure.mouse_filter = Control.MOUSE_FILTER_STOP
	_figure.draw.connect(_draw_figure)
	_figure.set_drag_forwarding(Callable(), _can_drop.bind(FIGURE_DROP), _drop.bind(FIGURE_DROP))
	frame.add_child(_figure)

	var left := [Gear.Slot.HEAD, Gear.Slot.TORSO, Gear.Slot.HANDS, Gear.Slot.WAIST, Gear.Slot.WEAPON]
	var right := [Gear.Slot.NECK, Gear.Slot.RING_ONE, Gear.Slot.RING_TWO, Gear.Slot.LEGS, Gear.Slot.FEET]
	for row in range(left.size()):
		_create_cell(frame, left[row], Vector2(364, 162 + row * 94))
		_create_cell(frame, right[row], Vector2(656, 162 + row * 94))
	_card = Panel.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("121414fc")
	surface.border_color = Color("938972")
	surface.set_border_width_all(1)
	_card.add_theme_stylebox_override("panel", surface)
	frame.add_child(_card)
	_detail_icon = Control.new()
	_detail_icon.position = Vector2(12, 10)
	_detail_icon.size = Vector2(52, 52)
	_detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_icon.draw.connect(_draw_detail_icon)
	_card.add_child(_detail_icon)
	_detail_title = _label(_card, "", Vector2(75, 9), 190, 21)
	_detail_title.theme_type_variation = &"JourneyHeading"
	_detail_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_detail_kind = _label(_card, "", Vector2(75, 39), 220, 14, Ui.BAG_MUTED)
	_detail_stats = _label(_card, "", Vector2(19, 81), 304, 16)
	_detail_stats.tab_stops = PackedFloat32Array([120.0])
	var slant := Node2D.new()
	var row := Control.new()
	slant.add_child(row)
	_card.add_child(slant)
	slant.transform = Transform2D(Vector2.RIGHT, Vector2(-.20, 1), Vector2(22,188))
	_flavor = _label(row, Copy.BREAD_DESCRIPTION, Vector2.ZERO, 304, 15, Ui.BAG_MUTED)
	# 整行共用基線，避免逐字變形時補字字型的傾角不同。
	_flavor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_flavor.hide()
	_card.draw.connect(_draw_card_edges)
	_card.hide()
	_message = _label(frame, "", Vector2(838, 120), 242, 15, Ui.BAG_ACCENT)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.hide()
	_build_satiety(frame)
	add_child(_actions)
	_actions.requested.connect(_perform_action)
	_actions.dismissed.connect(func(cell: int):
		if is_visible_in_tree() and cell < _cells.size():
			_cells[cell].grab_focus()
	)
	visibility_changed.connect(func():
		if not visible:
			_actions.dismiss()
			_message.hide()
			color = Color("#07090a55")
			_flash = 0.0
	)
	hide()


func _process(delta: float) -> void:
	if not visible:
		return
	if _message.visible:
		_message_left -= delta
		if _message_left <= 0.0:
			_message.hide()
	if _gear != null:
		if _gear.life.meal_cell >= 0:
			_cells[_gear.life.meal_cell].queue_redraw()
		if _model.in_battle != _in_combat:
			_in_combat = _model.in_battle
			_actions.dismiss()
			_refresh_profile()
			if _in_combat: _notice("進入戰鬥，無法使用道具或換裝")
		if _model.health < _previous_hp:
			_flash = .45
		_previous_hp = _model.health
		if _flash > 0:
			_flash = maxf(0, _flash - delta)
			color = Color("#07090a55").lerp(Color("#9b271680"), _flash * 1.9)
		refresh_resources()
	_breath += delta
	_figure.scale.y = 1.0 + .005 * sin(_breath * 1.8)


func _sync_capacity() -> void:
	_actions.dismiss()
	var count := Gear.BAG_START + _gear.bag_capacity()
	while _cells.size() > count:
		var button: Button = _cells.pop_back()
		_cell_names.pop_back()
		_grid.remove_child(button)
		button.queue_free()
	var start := _cells.size()
	_cells.resize(count)
	_cell_names.resize(count)
	for cell in range(start, count):
		var index := cell - Gear.BAG_START
		_create_cell(_grid, cell, Vector2(index % BAG_COLUMNS * 86, floori(float(index) / BAG_COLUMNS) * 78))
	_grid.custom_minimum_size = Vector2(418, ceili(float(_gear.bag_capacity()) / BAG_COLUMNS) * 78 - 8)
	if _selected >= count:
		_selected = Gear.Slot.WEAPON
	_card.hide()
	_refresh()


func _heading(frame: Control, title: String, x: int, y: int, width: int, points: int) -> Label:
	var label := _label(frame, title, Vector2(x, y), width, points, Ui.BAG_TEXT)
	label.theme_type_variation = &"JourneyHeading"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _add_profile_row(frame: Control, key: StringName, caption: String, top: float) -> void:
	_label(frame, caption, Vector2(107 if top >= 273 and top < 423 else 86, top), 90, 16, Ui.BAG_MUTED)
	var value := _label(frame, "", Vector2(170, top), 142, 15)
	value.theme_type_variation = &"FieldNumber"
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_profile_values[key] = value
	if key in [&"strength", &"intelligence", &"physical", &"magic", &"health"]:
		var extra := _label(frame, "", Vector2(170, top), 142, 15, Color("aaa99e"))
		extra.theme_type_variation = &"FieldNumber"
		extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_bonuses[key] = extra


func _add_profile_meter(frame: Control, key: StringName, top: float, tint: Color) -> void:
	var meter := ProgressBar.new()
	var track := StyleBoxFlat.new()
	track.bg_color = Ui.BAG_TRACK
	track.set_corner_radius_all(1)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = tint
	meter.add_theme_stylebox_override("background", track)
	meter.add_theme_stylebox_override("fill", fill)
	meter.position = Vector2(86, top)
	meter.show_percentage = false
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.max_value = 1.0
	meter.step = 0.0
	frame.add_child(meter)
	meter.size = Vector2(226, 4)
	_resource_meters[key] = meter


func show_items(model: Encounter, character_name := Words.HERO) -> void:
	if _gear != null:
		_gear.capacity_changed.disconnect(_sync_capacity)
		_gear.life.changed.disconnect(_food_changed)
	_model = model
	_gear = model.loadout
	_previous_hp = model.health
	_in_combat = model.in_battle
	_gear.life.changed.connect(_food_changed)
	_gear.capacity_changed.connect(_sync_capacity)
	_scroll.scroll_vertical = 0
	_character_name.text = character_name
	_character_name.tooltip_text = character_name
	_selected = Gear.Slot.WEAPON
	_sync_capacity()
	show()
	_cells[_selected].grab_focus()


func figure_head() -> Vector2:
	return _figure.get_global_transform_with_canvas() * Vector2(100, 8)


func _build_satiety(frame: Control) -> void:
	_satiety.position = Vector2(86, 267)
	_satiety.size = Vector2(226, 37)
	frame.add_child(_satiety)
	_label(_satiety, "飽食度", Vector2.ZERO, 68, 16, Ui.BAG_MUTED)
	_level = _label(_satiety, "", Vector2(65, 0), 161, 15)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_satiety.draw.connect(_draw_segments)
	_legend.position = Vector2(322, 204)
	_legend.size = Vector2(310, 284)
	_legend.mouse_filter = MOUSE_FILTER_IGNORE
	_legend.z_index = 6
	_legend.add_theme_stylebox_override("panel", Ui.box(Color("111312fc"), Color("787266")))
	frame.add_child(_legend)
	_label(_legend, "飽食度", Vector2(19, 11), 250, 18, Ui.BAG_ACCENT)
	for i in Life.STAGES.size():
		var end: int = Life.LIMIT if i == 6 else Life.STARTS[i + 1] - 1
		var span := "0" if i == 0 else "%d ～ %d" % [Life.STARTS[i], end]
		var top := 44 + (6 - i) * 25
		_ranges.append(_label(_legend, "", Vector2(19, top), 145, 15))
		var numbers := _label(_legend, span, Vector2(164, top), 125, 15)
		numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_ranges.append(numbers)
	_effect = _label(_legend, "", Vector2(19, 229), 272, 14, Ui.BAG_ACCENT)
	_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legend.hide()
	_satiety.mouse_entered.connect(_legend.show)
	_satiety.mouse_exited.connect(_legend.hide)
	visibility_changed.connect(_legend.hide)


func _draw_segments() -> void:
	if _gear == null: return
	var current := _gear.life.stage_index()
	for i in Life.STAGES.size():
		var ink := Color("484845")
		if i == current:
			ink = Color("ce8874") if i < 3 or i == 6 else Ui.BAG_ACCENT
		_satiety.draw_rect(Rect2(i * 33, 26, 28, 6), ink)
		if i == current:
			_satiety.draw_rect(Rect2(i * 33 + 12, 24, 4, 10), Ui.BAG_TEXT)


func _refresh_satiety() -> void:
	var life := _gear.life
	_satiety.visible = life.started
	if not life.started or life.satiety == _last_food: return
	_last_food = life.satiety
	var current := life.stage_index()
	_level.text = "%d / %d　%s" % [life.satiety, Life.LIMIT, life.stage()]
	_effect.text = EFFECTS[current]
	for i in Life.STAGES.size():
		var tint := Ui.BAG_ACCENT if i == current else Ui.BAG_MUTED
		_ranges[2 * i].text = ("◆ " if i == current else "　 ") + Life.STAGES[i]
		for j in 2:
			_ranges[2 * i + j].add_theme_color_override("font_color", tint)
	_satiety.queue_redraw()


func _food_changed() -> void:
	if not visible: return
	var previous := _meal_cell
	_meal_cell = _gear.life.meal_cell
	if previous >= 0 and _meal_cell < 0 and _message.text == EATING_HINT:
		_message.hide()
	if previous >= 0 and previous < _cells.size():
		_refresh_cell(previous)
		_refresh_count()
		if _preview == previous:
			_card.hide()
			_select(previous)
	if _meal_cell >= 0:
		_refresh_cell(_meal_cell)
	_actions.update_menu(_model)
	_refresh_profile()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_DRAG_BEGIN or what == NOTIFICATION_DRAG_END) and is_node_ready() and visible:
		_card.hide()
		for cell in _cells:
			cell.queue_redraw()
		_figure.queue_redraw()


func _create_cell(parent: Control, cell: int, at: Vector2) -> void:
	var in_bag := cell >= Gear.BAG_START
	var button := Button.new()
	button.mouse_filter = Control.MOUSE_FILTER_PASS if in_bag else Control.MOUSE_FILTER_STOP
	button.name = "Bag%d" % (cell - Gear.BAG_START + 1) if in_bag else "Equipment%d" % cell
	button.theme_type_variation = &"FieldCommand"
	button.position = at
	button.size = BAG_SIZE if in_bag else SLOT_SIZE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(button)
	_cells[cell] = button

	var flat := StyleBoxEmpty.new()
	for style in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		button.add_theme_stylebox_override(style, flat)
	var label_at := Vector2(0, 46) if in_bag else Vector2(0, 60)
	var title := _label(button, "", label_at, BAG_SIZE.x - 6 if in_bag else SLOT_SIZE.x, 14 if in_bag else 13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if in_bag else HORIZONTAL_ALIGNMENT_CENTER
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cell_names[cell] = title
	button.mouse_entered.connect(_inspect.bind(cell))
	button.mouse_exited.connect(_leave_cell.bind(cell))
	button.pressed.connect(_inspect.bind(cell))
	button.focus_entered.connect(func():
		if Input.is_action_pressed("ui_left") or Input.is_action_pressed("ui_right") or Input.is_action_pressed("ui_up") or Input.is_action_pressed("ui_down"):
			_inspect.call_deferred(cell)
	)
	button.gui_input.connect(_cell_input.bind(cell))
	button.draw.connect(_draw_cell.bind(cell))
	button.set_drag_forwarding(_drag.bind(cell), _can_drop.bind(cell), _drop.bind(cell))


func _refresh_cell(cell: int) -> void:
	var item := _gear.item_at(cell)
	_cell_names[cell].text = Gear.SLOT_NAMES[cell] if cell < Gear.BAG_START else (
		str(item.amount) if item != null and item.amount > 1 else "")
	_cell_names[cell].modulate = Color.WHITE if item != null else Ui.BAG_MUTED
	_cells[cell].queue_redraw()


func _refresh_count() -> void:
	_bag_count.text = "%d / %d" % [_gear.bag_used(), _gear.bag_capacity()]


func _refresh() -> void:
	var gear := _model.loadout
	_meal_cell = gear.life.meal_cell
	for cell in _cells.size():
		_refresh_cell(cell)
	_refresh_count()
	var balances := [gear.gold, gear.silver, gear.copper]
	for i in _wallet.size():
		_wallet[i].text = str(balances[i])
		_wallet[i].tooltip_text = _wallet[i].text
	var weapon := gear.item_at(Gear.Slot.WEAPON)
	_weapon_name.text = weapon.title if weapon else ""
	_equipped.text = Copy.EQUIPPED if weapon else ""
	_refresh_profile()
	_figure.queue_redraw()
	_select(_selected)


func _refresh_profile() -> void:
	var strength := Encounter.STARTING_ATTRIBUTE + Encounter.effective_investment(_model.strength_points)
	var intelligence := Encounter.STARTING_ATTRIBUTE + Encounter.effective_investment(_model.intelligence_points)
	_set_stat(&"strength", Encounter.fmt_skill_value(strength), _model.equipment_strength_bonus + _gear.life.bonus(&"strength"))
	_profile_values[&"agility"].text = Encounter.fmt_skill_value(_model.effective_agility())
	_set_stat(&"intelligence", Encounter.fmt_skill_value(intelligence), _model.equipment_intelligence_bonus + _gear.life.bonus(&"intelligence"))
	var physical := _model.base_physical_attack()
	var magic := _model.base_magic_attack()
	_set_stat(&"physical", Encounter.fmt_skill_value(physical), _model.panel_physical_attack() - physical)
	_set_stat(&"magic", Encounter.fmt_skill_value(magic), _model.panel_magic_attack() - magic)
	_profile_values[&"move_speed"].text = Copy.UNITS % Encounter.fmt_skill_value(Encounter.PLAYER_MOVE_SPEED * _gear.life.speed_rate() / Encounter.Arena.UNIT)
	_profile_values[&"move_cost"].text = Encounter.fmt_skill_value(_model.player_move_cost_per_unit())
	_equipment_health_bonus = _model.loadout.equipped_stats().get(Gear.Stat.MAX_HEALTH, 0.0)
	refresh_resources()


func refresh_resources() -> void:
	_refresh_satiety()
	# 背包開啟時世界仍在運行，數值沒變就略過格式化和介面寫入。
	var chance := _model.dodge_chance()
	var state := [_model.health, _model.max_health, _equipment_health_bonus, _model.mana,
		_model.max_mana, _model.charge, _model.durability,
		_model.weapon, _model.dodge_unbalanced, chance]
	if state == _resource_state: return
	_resource_state = state
	var can_dodge := _model.weapon in [Encounter.Weapon.BOW, Encounter.Weapon.STAFF]
	_profile_values[&"dodge"].text = Encounter.fmt_skill_value(chance * 100.0) + ("％ ↓" if _model.dodge_unbalanced else "%") if can_dodge else "—"
	var health := "%s / %s" % [Encounter.fmt(_model.health), Encounter.fmt(_model.max_health)]
	_set_stat(&"health", health, _equipment_health_bonus)
	_profile_values[&"mana"].text = "%s / %s" % [Encounter.fmt_available_points(_model.mana), Encounter.fmt(_model.max_mana)]
	_profile_values[&"charge"].text = "%s / %s" % [Encounter.fmt_charge(_model.charge), Encounter.fmt(Encounter.MAX_CHARGE)]
	_profile_values[&"durability"].text = "%d / %d" % [_model.durability, Encounter.MAX_DURABILITY] if _model.has_weapon() else "—"
	_resource_meters[&"health"].value = _model.health / _model.max_health if _model.max_health > 0.0 else 0.0
	_resource_meters[&"mana"].value = _model.mana / _model.max_mana if _model.max_mana > 0.0 else 0.0
	_resource_meters[&"charge"].value = _model.charge / Encounter.MAX_CHARGE


func _set_stat(key: StringName, value: String, bonus: float) -> void:
	var base := _profile_values[key]
	var extra := _bonuses[key]
	base.text = value
	var amount := Encounter.fmt_skill_value(absf(bonus))
	var suffix := "" if amount == "0" else "（%s%s）" % ["+" if bonus > 0.0 else "-", amount]
	if extra.text != suffix:
		extra.text = suffix
		base.size.x = extra.size.x - extra.get_minimum_size().x


func _draw_card_edges() -> void:
	var w := _card.size.x
	var h := _card.size.y
	_card.draw_colored_polygon(PackedVector2Array([
		Vector2(w, 5), Vector2(w + 5, 6), Vector2(w + 4, h * .45),
		Vector2(w + 6, h + 7), Vector2(w * .66, h + 6), Vector2(w * .24, h + 8),
		Vector2(6, h + 6), Vector2(5, h), Vector2(w, h)
	]), Color("030303a0"))
	_card.draw_line(Vector2(18, 70), Vector2(w - 18, 70), Color("56544e"))


func _leave_cell(cell: int) -> void:
	if _preview == cell:
		_card.hide()


func _inspect(cell: int) -> void:
	if not visible or _actions.visible or cell >= _cells.size() or get_viewport().gui_is_dragging():
		return
	_select(cell)
	if _gear.item_at(cell) == null:
		_card.hide()
		return
	var button := _cells[cell]
	var pos := button.global_position - _card.get_parent_control().global_position
	var lines := _detail_stats.text.count("\n") + 1
	_card.size = Vector2(342, 100 + 26 * lines + (25 if _flavor.visible else 0))
	var y := pos.y + button.size.y + 8
	if y + _card.size.y > 621:
		y = pos.y - _card.size.y - 8
	_card.position = Vector2(clampf(pos.x, 65, 867), y)
	_card.show()


func _select(cell: int) -> void:
	if _model == null:
		return
	_cells[_selected].queue_redraw()
	_selected = cell
	_preview = cell
	_cells[cell].queue_redraw()
	_detail_icon.queue_redraw()
	var item := _model.loadout.item_at(cell)
	var in_bag := cell >= Gear.BAG_START
	if item == null:
		_flavor.hide()
		_detail_title.text = Copy.EMPTY_BAG if in_bag else Gear.SLOT_NAMES[cell]
		_detail_kind.text = "" if in_bag else Copy.SLOT
		_detail_stats.text = "" if in_bag else Copy.SLOT_HINT
		return
	_flavor.visible = item.item_id == Gear.Icons.BREAD
	_detail_title.text = item.title
	_detail_kind.text = _item_kind(item) if in_bag else Copy.WORN + Gear.SLOT_NAMES[cell]
	_detail_stats.text = _item_stats(item).replace("　", "\t")


func _notice(value: String) -> void:
	_message.text = value
	_message_left = 2.4
	_message.show()


func _cell_input(event: InputEvent, cell: int) -> void:
	if _actions.visible or not (Controls.secondary(event) or (Controls.primary(event) and event.double_click)):
		return
	_cells[cell].accept_event()
	var item := _gear.item_at(cell)
	if item == null:
		return
	_card.hide()
	_message.hide()
	_select(cell)
	if cell == _gear.life.meal_cell:
		if Controls.secondary(event):
			_gear.life.cancel()
			_notice("已取消進食")
		return
	if _model.defeated:
		_notice(Copy.LOCKED)
		return
	if Controls.secondary(event):
		var anchor := _cells[cell].get_global_rect()
		anchor.position -= global_position
		_actions.open_menu(cell, item, anchor, _model)
	else:
		_perform_action(&"use", cell, item, 1)


func _perform_action(action: StringName, cell: int, item: Gear.Item, amount: int) -> void:
	if not visible or _gear.item_at(cell) != item:
		return
	var reason := _actions.blocked_reason(_model, action, cell)
	if not reason.is_empty():
		_notice(reason)
		return
	match action:
		&"use":
			if item.slot != Gear.Slot.BAG_ONLY:
				var target := _gear.equip_target(item) if cell >= Gear.BAG_START else _gear.first_bag_space()
				_move_item(cell, target)
				return
			if not _model.use_item(cell):
				_notice(Copy.NOT_USABLE)
				return
			if item.eat_seconds > 0:
				_notice(EATING_HINT)
				return
			_notice(Copy.USED % item.title)
		&"split":
			var target := _gear.split_stack(cell, amount)
			if target < 0:
				_notice(Copy.BAG_FULL if _gear.first_bag_space() < 0 else Copy.INVALID_AMOUNT)
				return
			_focus_change(cell, target)
			return
		&"discard":
			if not is_instance_valid(ground) or not ground.discard(cell, amount):
				_notice("此處沒有空間可放下物品")
				return
			_notice(Copy.DISCARDED % [item.title, amount])
		_:
			return
	_card.hide()
	if action == &"use":
		_refresh()
		equipment_changed.emit()
	else:
		_refresh_cell(cell)
		_refresh_count()
		_select(cell)


func _drag(_at: Vector2, cell: int) -> Variant:
	if _actions.visible or _model.defeated or cell == _gear.life.meal_cell or (_model.in_battle and cell < Gear.BAG_START):
		return null
	var item := _model.loadout.item_at(cell)
	if item == null:
		return null
	_select(cell)
	var preview := Panel.new()
	preview.size = Vector2(165, 48)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#29231dec")
	surface.border_color = Ui.BAG_ACCENT
	surface.set_border_width_all(1)
	preview.add_theme_stylebox_override("panel", surface)
	_label(preview, item.title, Vector2(43, 14), 115, 15)
	preview.draw.connect(_draw_item_icon.bind(preview, item, Vector2(23, 23)))
	_cells[cell].set_drag_preview(preview)
	return {"inventory": self, "cell": cell, "item": item}


func _drop_target(data: Variant, target: int) -> int:
	if not visible or _actions.visible or not data is Dictionary or data.get("inventory") != self:
		return -1
	var source: int = data.get("cell", -1)
	var item := _model.loadout.item_at(source)
	if item == null or item != data.get("item"):
		return -1
	if target == FIGURE_DROP:
		return _model.loadout.equip_target(item) if source >= Gear.BAG_START else -1
	return target


func _can_drop(_at: Vector2, data: Variant, target: int) -> bool:
	var destination := _drop_target(data, target)
	return destination >= 0 and _model.can_move_equipment(data.cell, destination)


func _drop(_at: Vector2, data: Variant, target: int) -> void:
	var destination := _drop_target(data, target)
	if destination >= 0:
		_move_item(data.cell, destination)


func _move_item(source: int, target: int) -> void:
	if not _model.move_equipment(source, target):
		return
	_focus_change(source, target)


func _focus_change(source: int, target: int) -> void:
	_card.hide()
	if source < Gear.BAG_START or target < Gear.BAG_START:
		_selected = target
		_refresh()
		equipment_changed.emit()
	else:
		_refresh_cell(source)
		_refresh_cell(target)
		_refresh_count()
		_select(target)
	_cells[target].grab_focus()
	if target >= Gear.BAG_START:
		_scroll.ensure_control_visible(_cells[target])


func _item_kind(item: Gear.Item) -> String:
	if item.slot == Gear.Slot.BAG_ONLY:
		if item.item_id in [Gear.Icons.KNIVES,Gear.Icons.CLEAN_KNIVES]: return "任務道具"
		return Copy.FOOD if item.item_id == Gear.Icons.BREAD else Copy.ITEM
	return Copy.RING if item.slot == Gear.Slot.RING_ONE else Gear.SLOT_NAMES[item.slot]


func _item_stats(item: Gear.Item) -> String:
	if item.slot == Gear.Slot.BAG_ONLY:
		if item.item_id == Gear.Icons.CLEAN_KNIVES: return "刀刃平整，木柄上鉚著兩顆銅釘。"
		if item.item_id == Gear.Icons.KNIVES: return "刀刃上缺了幾個口。\n替院長帶去鐵匠鋪磨利。"
		var count := "數量　%d" % item.amount
		if item.item_id == Gear.Icons.BREAD:
			return "品質　普通\n飽食度恢復　＋%d\n食用時間　%s 秒\n%s" % [
				item.nutrition, Encounter.fmt(item.eat_seconds), count]
		return count
	var properties := PackedStringArray()
	for stat in item.stats:
		properties.append("%s　+%s" % [Gear.STAT_NAMES[stat], Encounter.fmt_skill_value(item.stats[stat])])
	if item.slot == Gear.Slot.WEAPON:
		properties.append(Copy.WEAPON_DURABILITY % [item.durability, Encounter.MAX_DURABILITY])
	return Copy.CLOTHES if properties.is_empty() else "\n".join(properties)


func _draw_cell(cell: int) -> void:
	if _model == null:
		return
	var button := _cells[cell]
	var item := _model.loadout.item_at(cell)
	var in_bag := cell >= Gear.BAG_START
	var active := _selected == cell and (_card.visible or _actions.visible or button.has_focus())
	var can_equip := _can_drop(Vector2.ZERO, get_viewport().gui_get_drag_data(), cell)
	var border := Color("9a988d41") if item == null else Color("8e887b")
	var fill := Color("07090a50") if item == null else Color("292a27c0")
	if button.is_hovered() or active or can_equip:
		fill = Color("393a35d0")
		border = Ui.BAG_ACCENT if can_equip or item != null else Color("a7a49b")
	button.draw_rect(Rect2(Vector2.ZERO, button.size), fill)
	button.draw_rect(Rect2(Vector2(.5, .5), button.size - Vector2.ONE), border, false, 1.0 if item == null else 2.0)
	var center := button.size * .5
	if item != null:
		_draw_item_icon(button, item, center, 1.5 if in_bag else 1.2)
		if cell == _gear.life.meal_cell:
			button.draw_circle(center, 27, Color("#100f0b80"))
			button.draw_arc(center, 27, -PI / 2, TAU * _gear.life.progress() - PI / 2, 68, Color("#f3d79e"), 3, true)
	elif not in_bag:
		_draw_slot_icon(button, cell, center, Color("686966"), Color("83827a"), .9)
	else:
		var mark := button.size * .5
		button.draw_rect(Rect2(mark - Vector2(1.5, 1.5), Vector2(3, 3)), Color("9a988d44"), false)


func _draw_detail_icon() -> void:
	var item := _model.loadout.item_at(_preview) if _model != null else null
	if item != null:
		_draw_item_icon(_detail_icon, item, _detail_icon.size * .5, 1.5 if item.slot == Gear.Slot.BAG_ONLY else 1.3)


func _draw_figure() -> void:
	var region := Hero.region(Hero.build, Hero.hair)
	_figure.draw_texture_rect_region(Hero.SPRITES, Rect2(20, 9, 160, 300), region)
	# 在兩側髮尾和袖口錯開一格延伸輪廓，保留原圖的色盤。
	if _sprite_pixels == null:
		_sprite_pixels = Hero.SPRITES.get_image()
	for edge in [Vector2i(-1, 12), Vector2i(1, 15), Vector2i(-1, 33), Vector2i(1, 32)]:
		for i in 16:
			var x := i if edge.x < 0 else 31 - i
			var pixel := Vector2i(region.position) + Vector2i(x, edge.y)
			var ink := _sprite_pixels.get_pixelv(pixel)
			if ink.a > .5:
				_figure.draw_rect(Rect2(20 + (x + edge.x) * 5, 9 + edge.y * 5, 5, 5), ink)
				break
	if _can_drop(Vector2.ZERO, get_viewport().gui_get_drag_data(), FIGURE_DROP):
		_figure.draw_rect(Rect2(Vector2.ZERO, _figure.size), Ui.BAG_ACCENT, false, 2)


func _draw_item_icon(canvas: CanvasItem, item: Gear.Item, center: Vector2, scale := 1.0) -> void:
	if item.slot == Gear.Slot.BAG_ONLY:
		var side := Vector2.ONE * roundf(32 * scale)
		canvas.draw_texture_rect(Gear.Icons.icon(item.item_id), Rect2(center - side * .5, side), false)
		return
	if item.slot == Gear.Slot.WEAPON:
		LineArt.weapon_icon(canvas, item.weapon_id, center, .26 * scale, Ui.BAG_TEXT, Ui.BAG_EDGE, Ui.BAG_ACCENT)
		return
	_draw_slot_icon(canvas, item.slot, center, Ui.BAG_TEXT, Ui.BAG_ACCENT, scale)


func _draw_slot_icon(canvas: CanvasItem, slot: int, center: Vector2, ink: Color, accent: Color, scale: float) -> void:
	if slot == Gear.Slot.WEAPON:
		LineArt.weapon_icon(canvas, Encounter.Weapon.GREATSWORD, center, .25 * scale, ink, Color("#3c352d"), accent)
		return
	canvas.draw_set_transform(center, 0.0, Vector2.ONE * scale)
	var outline := PackedVector2Array()
	match slot:
		Gear.Slot.HEAD:
			outline = PackedVector2Array([Vector2(-13, 10), Vector2(-12, -5), Vector2(-5, -15),
				Vector2(6, -16), Vector2(13, -4), Vector2(10, 10), Vector2(-13, 10)])
			canvas.draw_line(Vector2(-8, 4), Vector2(7, 4), accent, 1.3, true)
		Gear.Slot.TORSO:
			outline = PackedVector2Array([Vector2(-7, -14), Vector2(-16, -10), Vector2(-13, 1),
				Vector2(-10, 1), Vector2(-11, 14), Vector2(11, 14), Vector2(10, 1), Vector2(13, 1),
				Vector2(16, -10), Vector2(7, -14), Vector2(0, -8), Vector2(-7, -14)])
		Gear.Slot.HANDS:
			outline = PackedVector2Array([Vector2(-11, 13), Vector2(-13, -1), Vector2(-9, -5),
				Vector2(-5, -2), Vector2(-4, -14), Vector2(6, -15), Vector2(12, -7),
				Vector2(11, 9), Vector2(7, 13), Vector2(-11, 13)])
		Gear.Slot.WAIST:
			canvas.draw_rect(Rect2(-16, -5, 32, 10), Color(ink, .73), false, 1.4)
			canvas.draw_rect(Rect2(-4, -7, 8, 14), accent, false, 1.5)
		Gear.Slot.LEGS:
			outline = PackedVector2Array([Vector2(-12, -15), Vector2(12, -15), Vector2(13, 15),
				Vector2(3, 15), Vector2(0, -1), Vector2(-3, 15), Vector2(-13, 15), Vector2(-12, -15)])
		Gear.Slot.FEET:
			outline = PackedVector2Array([Vector2(-12, -14), Vector2(2, -14), Vector2(2, 2),
				Vector2(13, 4), Vector2(16, 9), Vector2(15, 13), Vector2(-12, 13), Vector2(-12, -14)])
		Gear.Slot.NECK:
			canvas.draw_arc(Vector2(0, -7), 13, .17, PI - .17, 23, ink, 1.3, true)
			outline = PackedVector2Array([Vector2(0, 4), Vector2(5, 9), Vector2(0, 15),
				Vector2(-5, 9), Vector2(0, 4)])
		Gear.Slot.RING_ONE, Gear.Slot.RING_TWO:
			canvas.draw_arc(Vector2(0, 3), 10, 0, TAU, 34, ink, 1.5, true)
			outline = PackedVector2Array([Vector2(-6, -7), Vector2(0, -14), Vector2(6, -7), Vector2(-6, -7)])
	if not outline.is_empty():
		canvas.draw_polyline(outline, ink, 1.4, true)
	canvas.draw_set_transform(Vector2.ZERO)


func _label(parent: Control, value: String, at: Vector2, width: float, points: int,
		tint: Color = Ui.BAG_TEXT) -> Label:
	return Ui.label(parent, value, at, width, points, tint)
