extends ColorRect

signal close_requested
signal equipment_changed

const Encounter = preload("res://戰鬥與讀條.gd")
const Gear = preload("res://裝備配置.gd")
const LineArt = preload("res://角色白描.gd")

const PANEL_SIZE := Vector2(1184, 592)
const SLOT_SIZE := Vector2(64, 56)
const BAG_SIZE := Vector2(80, 80)
const BAG_COLUMNS := 5
const FIGURE_DROP := -2
const PAPER := Color("#eee7db")
const QUIET := Color("#b5a99b")
const ACCENT := Color("#d9bf99")
const EDGE := Color("#655647")
const INSTRUCTIONS := "雙擊裝備或卸下，也可拖曳物品換裝。"

var _model: Encounter
var _cells: Array[Button] = []
var _cell_names: Array[Label] = []
var _figure: Control
var _selected: int = Gear.Slot.WEAPON
var _bag_count: Label
var _character_name: Label
var _profile_values: Dictionary[StringName, Label] = {}
var _resource_meters: Dictionary[StringName, ProgressBar] = {}
var _equipment_health_bonus := 0.0
var _detail_icon: Control
var _detail_title: Label
var _detail_kind: Label
var _detail_stats: Label
var _quest: Label
var _hint: Label


func _ready() -> void:
	color = Color("#080707b5")
	mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := Panel.new()
	frame.name = "InventoryPanel"
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#171513")
	surface.border_color = EDGE
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(5)
	surface.shadow_color = Color("#00000080")
	surface.shadow_size = 18
	frame.add_theme_stylebox_override("panel", surface)
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -PANEL_SIZE.x * .5
	frame.offset_top = -PANEL_SIZE.y * .5
	frame.offset_right = PANEL_SIZE.x * .5
	frame.offset_bottom = PANEL_SIZE.y * .5
	frame.draw.connect(func():
		frame.draw_line(Vector2(26, 67), Vector2(1158, 67), EDGE)
		_draw_column(frame, Rect2(26, 82, 260, 437), Color("#211c18"))
		_draw_column(frame, Rect2(300, 82, 382, 437), Color("#141311"))
		_draw_column(frame, Rect2(696, 82, 462, 437), Color("#1d1916"))
		_draw_column(frame, Rect2(712, 336, 430, 166), Color("#191613"))
		for top: float in [153.0, 274.0, 389.0]:
			frame.draw_line(Vector2(44, top), Vector2(267, top), Color("#4d4237"))
		frame.draw_line(Vector2(728, 409), Vector2(1126, 409), Color("#4d4237"))
		frame.draw_line(Vector2(26, 536), Vector2(1158, 536), EDGE)
	)

	_label(frame, "物品欄", Vector2(28, 15), 700, 32).theme_type_variation = &"JourneyHeading"
	var close := Button.new()
	close.name = "CloseInventory"
	close.text = "關閉 [Esc]"
	close.theme_type_variation = &"FieldCommand"
	close.position = Vector2(1042, 20)
	close.size = Vector2(116, 32)
	close.pressed.connect(func(): close_requested.emit())
	frame.add_child(close)

	_label(frame, "角色", Vector2(44, 93), 140, 15, ACCENT)
	_character_name = _label(frame, "", Vector2(44, 115), 222, 26)
	_character_name.theme_type_variation = &"JourneyHeading"
	_character_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_character_name.mouse_filter = Control.MOUSE_FILTER_PASS
	_add_profile_row(frame, &"strength", "力量", 158)
	_add_profile_row(frame, &"vitality", "體質", 180)
	_add_profile_row(frame, &"agility", "敏捷", 202)
	_add_profile_row(frame, &"intelligence", "智力", 224)
	_add_profile_row(frame, &"spirit", "精神", 246)
	for key in [&"vitality", &"spirit"]:
		var value := _profile_values[key]
		value.text = Encounter.fmt_skill_value(Encounter.STARTING_ATTRIBUTE)
		value.tooltip_text = "企劃起始值，屬性效果待接入。"
		value.mouse_filter = Control.MOUSE_FILTER_PASS
	_add_profile_row(frame, &"health", "生命", 281)
	_add_profile_meter(frame, &"health", 302, Color("#a46b65"))
	_add_profile_row(frame, &"mana", "魔力", 308)
	_add_profile_meter(frame, &"mana", 329, Color("#7692aa"))
	_add_profile_row(frame, &"charge", "行動讀條", 335)
	_add_profile_meter(frame, &"charge", 356, Color("#bb9b6e"))
	_add_profile_row(frame, &"durability", "武器耐久", 365)
	_add_profile_row(frame, &"physical", "物理攻擊", 395)
	_add_profile_row(frame, &"magic", "魔法攻擊", 417)
	_add_profile_row(frame, &"move_speed", "移動速度", 439)
	_add_profile_row(frame, &"move_cost", "每身位耗條", 461)
	_add_profile_row(frame, &"dodge", "基礎閃避率", 483)

	_label(frame, "裝備", Vector2(318, 93), 210, 22, ACCENT).theme_type_variation = &"JourneyHeading"
	_label(frame, "背包", Vector2(712, 93), 210, 22, ACCENT).theme_type_variation = &"JourneyHeading"
	_bag_count = _label(frame, "", Vector2(997, 99), 145, 15, QUIET)
	_bag_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bag_count.theme_type_variation = &"FieldNumber"
	_detail_icon = Control.new()
	_detail_icon.position = Vector2(728, 347)
	_detail_icon.size = Vector2(50, 50)
	_detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_icon.draw.connect(_draw_detail_icon)
	frame.add_child(_detail_icon)
	_detail_title = _label(frame, "", Vector2(792, 346), 334, 22)
	_detail_title.theme_type_variation = &"JourneyHeading"
	_detail_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_detail_kind = _label(frame, "", Vector2(792, 376), 334, 14, QUIET)
	_detail_stats = _label(frame, "", Vector2(728, 420), 398, 16)
	_quest = _label(frame, "", Vector2(27, 551), 653, 15, ACCENT)
	_hint = _label(frame, INSTRUCTIONS, Vector2(712, 551), 430, 15, QUIET)

	_cells.resize(Gear.CELL_COUNT)
	_cell_names.resize(Gear.CELL_COUNT)
	_figure = Control.new()
	_figure.name = "EquipmentFigure"
	_figure.position = Vector2(386, 129)
	_figure.size = Vector2(210, 350)
	_figure.mouse_filter = Control.MOUSE_FILTER_STOP
	_figure.draw.connect(_draw_figure)
	_figure.set_drag_forwarding(Callable(), _can_drop.bind(FIGURE_DROP), _drop.bind(FIGURE_DROP))
	frame.add_child(_figure)

	var left := [Gear.Slot.HEAD, Gear.Slot.TORSO, Gear.Slot.HANDS, Gear.Slot.WAIST, Gear.Slot.WEAPON]
	var right := [Gear.Slot.NECK, Gear.Slot.RING_ONE, Gear.Slot.RING_TWO, Gear.Slot.LEGS, Gear.Slot.FEET]
	for row in range(left.size()):
		_create_cell(frame, left[row], Vector2(318, 140 + row * 68))
		_create_cell(frame, right[row], Vector2(600, 140 + row * 68))
	for index in range(Gear.BAG_CAPACITY):
		var row := floori(float(index) / BAG_COLUMNS)
		_create_cell(frame, Gear.BAG_START + index, Vector2(712 + (index % BAG_COLUMNS) * 87, 134 + row * 87))
	hide()


func _draw_column(frame: Panel, rect: Rect2, fill: Color) -> void:
	frame.draw_rect(rect, fill)
	frame.draw_rect(rect, Color("#493f34"), false, 1.0)


func _add_profile_row(frame: Control, key: StringName, caption: String, top: float) -> void:
	_label(frame, caption, Vector2(44, top), 84, 15, QUIET)
	var value := _label(frame, "", Vector2(128, top), 139, 15)
	value.theme_type_variation = &"FieldNumber"
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_profile_values[key] = value


func _add_profile_meter(frame: Control, key: StringName, top: float, tint: Color) -> void:
	var meter := ProgressBar.new()
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#3c332b")
	track.set_corner_radius_all(1)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = tint
	meter.add_theme_stylebox_override("background", track)
	meter.add_theme_stylebox_override("fill", fill)
	meter.position = Vector2(44, top)
	meter.show_percentage = false
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.max_value = 1.0
	meter.step = 0.0
	frame.add_child(meter)
	meter.size = Vector2(223, 3)
	_resource_meters[key] = meter


func show_items(model: Encounter, character_name := "旅人") -> void:
	_model = model
	_character_name.text = character_name
	_character_name.tooltip_text = character_name
	_selected = Gear.Slot.WEAPON
	_hint.text = INSTRUCTIONS
	_refresh()
	show()
	_cells[_selected].grab_focus()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_DRAG_BEGIN or what == NOTIFICATION_DRAG_END) and is_node_ready() and visible:
		for cell in _cells:
			cell.queue_redraw()
		_figure.queue_redraw()


func _create_cell(parent: Control, cell: int, at: Vector2) -> void:
	var in_bag := cell >= Gear.BAG_START
	var button := Button.new()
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
	var label_at := Vector2(3, 57) if in_bag else Vector2(0, 35)
	var title := _label(button, "", label_at, BAG_SIZE.x - 6 if in_bag else SLOT_SIZE.x, 14 if in_bag else 13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cell_names[cell] = title
	button.pressed.connect(_select.bind(cell))
	button.gui_input.connect(_cell_input.bind(cell))
	button.draw.connect(_draw_cell.bind(cell))
	button.set_drag_forwarding(_drag.bind(cell), _can_drop.bind(cell), _drop.bind(cell))


func _refresh() -> void:
	var gear := _model.loadout
	for cell in range(Gear.CELL_COUNT):
		var item := gear.item_at(cell)
		var in_bag := cell >= Gear.BAG_START
		_cell_names[cell].text = (item.title if item != null else "") if in_bag else Gear.SLOT_NAMES[cell]
		_cell_names[cell].modulate = Color.WHITE if item != null else QUIET
		_cells[cell].tooltip_text = _item_tooltip(item) if item != null else (
			"空的背包格" if in_bag else Gear.SLOT_NAMES[cell] + "裝備欄")
		_cells[cell].queue_redraw()
	_bag_count.text = "%d / %d" % [gear.bag_used(), Gear.BAG_CAPACITY]
	_refresh_profile()
	_quest.text = "委託　狼牙 ×1　回營地交付" if _model.quest_ready else "委託　擊倒野狼，取得狼牙"
	_figure.queue_redraw()
	_select(_selected)


func _refresh_profile() -> void:
	var strength := Encounter.STARTING_ATTRIBUTE + Encounter.effective_investment(_model.strength_points)
	var intelligence := Encounter.STARTING_ATTRIBUTE + Encounter.effective_investment(_model.intelligence_points)
	_profile_values[&"strength"].text = _with_equipment(Encounter.fmt_skill_value(strength), _model.equipment_strength_bonus)
	_profile_values[&"agility"].text = Encounter.fmt_skill_value(_model.agility)
	_profile_values[&"intelligence"].text = _with_equipment(Encounter.fmt_skill_value(intelligence), _model.equipment_intelligence_bonus)
	var physical := _model.base_physical_attack()
	var magic := _model.base_magic_attack()
	_profile_values[&"physical"].text = _with_equipment(Encounter.fmt_skill_value(physical), _model.panel_physical_attack() - physical)
	_profile_values[&"magic"].text = _with_equipment(Encounter.fmt_skill_value(magic), _model.panel_magic_attack() - magic)
	_profile_values[&"move_speed"].text = "%s 身位／秒" % Encounter.fmt_skill_value(Encounter.PLAYER_MOVE_SPEED / Encounter.Arena.UNIT)
	_profile_values[&"move_cost"].text = Encounter.fmt_skill_value(_model.player_move_cost_per_unit())
	var can_dodge := _model.weapon in [Encounter.Weapon.BOW, Encounter.Weapon.STAFF]
	_profile_values[&"dodge"].text = "%d%%" % roundi(Encounter.DODGE_CHANCE * 100.0) if can_dodge else "—"
	_equipment_health_bonus = _model.loadout.equipped_stats().get(Gear.Stat.MAX_HEALTH, 0.0)
	refresh_resources()


func refresh_resources() -> void:
	var health := "%s / %s" % [Encounter.fmt(_model.health), Encounter.fmt(_model.max_health)]
	_profile_values[&"health"].text = _with_equipment(health, _equipment_health_bonus)
	_profile_values[&"mana"].text = "%s / %s" % [Encounter.fmt_available_points(_model.mana), Encounter.fmt(_model.max_mana)]
	_profile_values[&"charge"].text = "%s / %s" % [Encounter.fmt_charge(_model.charge), Encounter.fmt(Encounter.MAX_CHARGE)]
	_profile_values[&"durability"].text = "%d / %d" % [_model.durability, Encounter.MAX_DURABILITY] if _model.has_weapon() else "—"
	_resource_meters[&"health"].value = _model.health / _model.max_health if _model.max_health > 0.0 else 0.0
	_resource_meters[&"mana"].value = _model.mana / _model.max_mana if _model.max_mana > 0.0 else 0.0
	_resource_meters[&"charge"].value = _model.charge / Encounter.MAX_CHARGE


func _with_equipment(value: String, bonus: float) -> String:
	var amount := Encounter.fmt_skill_value(absf(bonus))
	if amount == "0":
		return value
	return "%s（%s%s）" % [value, "+" if bonus > 0.0 else "-", amount]


func _select(cell: int) -> void:
	if _model == null:
		return
	_cells[_selected].queue_redraw()
	_selected = cell
	_cells[cell].queue_redraw()
	_detail_icon.queue_redraw()
	var item := _model.loadout.item_at(cell)
	var in_bag := cell >= Gear.BAG_START
	if item == null:
		_detail_title.text = "空的背包格" if in_bag else Gear.SLOT_NAMES[cell]
		_detail_kind.text = "" if in_bag else "裝備欄"
		_detail_stats.text = "" if in_bag else "可拖入符合部位的裝備。"
		return
	_detail_title.text = item.title
	_detail_kind.text = _item_kind(item) if in_bag else "已裝備　·　" + Gear.SLOT_NAMES[cell]
	_detail_stats.text = _item_stats(item)


func _cell_input(event: InputEvent, cell: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
		and event.pressed and event.double_click:
		_cells[cell].accept_event()
		var item := _model.loadout.item_at(cell)
		if item == null:
			return
		var target := _model.loadout.equip_target(item) if cell >= Gear.BAG_START else _model.loadout.first_bag_space()
		if target < 0:
			_hint.text = "背包已滿，先騰出一格再卸下。"
		else:
			_move_item(cell, target)


func _drag(_at: Vector2, cell: int) -> Variant:
	var item := _model.loadout.item_at(cell)
	if item == null:
		return null
	_select(cell)
	var preview := Panel.new()
	preview.size = Vector2(165, 48)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#29231dec")
	surface.border_color = ACCENT
	surface.set_border_width_all(1)
	preview.add_theme_stylebox_override("panel", surface)
	_label(preview, item.title, Vector2(43, 14), 115, 15)
	preview.draw.connect(_draw_item_icon.bind(preview, item, Vector2(23, 23)))
	_cells[cell].set_drag_preview(preview)
	return {"inventory": self, "cell": cell, "item": item}


func _drop_target(data: Variant, target: int) -> int:
	if not visible or not data is Dictionary or data.get("inventory") != self:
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
	var item := _model.loadout.item_at(target)
	if target < Gear.BAG_START:
		_hint.text = "已裝備 " + item.title
	elif source < Gear.BAG_START and _model.loadout.item_at(source) == null:
		_hint.text = "已卸下 " + item.title
	else:
		_hint.text = INSTRUCTIONS
	_selected = target
	_refresh()
	_cells[target].grab_focus()
	equipment_changed.emit()


func _item_kind(item: Gear.Item) -> String:
	return "戒指" if item.slot == Gear.Slot.RING_ONE else Gear.SLOT_NAMES[item.slot]


func _item_stats(item: Gear.Item) -> String:
	var properties := PackedStringArray()
	for stat in item.stats:
		properties.append("%s　+%s" % [Gear.STAT_NAMES[stat], Encounter.fmt_skill_value(item.stats[stat])])
	if item.slot == Gear.Slot.WEAPON:
		properties.append("武器耐久　%d / %d" % [item.durability, Encounter.MAX_DURABILITY])
	return "普通衣物" if properties.is_empty() else "\n".join(properties)


func _item_tooltip(item: Gear.Item) -> String:
	return item.title + "\n" + _item_stats(item)


func _draw_cell(cell: int) -> void:
	if _model == null:
		return
	var button := _cells[cell]
	var item := _model.loadout.item_at(cell)
	var in_bag := cell >= Gear.BAG_START
	var active := _selected == cell or button.has_focus()
	var can_equip := _can_drop(Vector2.ZERO, get_viewport().gui_get_drag_data(), cell)
	var border := Color("#453b32") if item == null else EDGE
	var fill := Color("#171512") if item == null else Color("#2b241d")
	if button.is_hovered() or active or can_equip:
		fill = Color("#352b21")
		border = ACCENT if active or can_equip else Color("#8b755d")
	button.draw_rect(Rect2(Vector2.ZERO, button.size), fill)
	button.draw_rect(Rect2(Vector2(.5, .5), button.size - Vector2.ONE), border, false)
	if active or can_equip:
		button.draw_line(Vector2(1, 1), Vector2(button.size.x - 1.0, 1), border, 2.0)
	var center := Vector2(button.size.x * .5, 31 if in_bag else 19)
	if item != null:
		_draw_item_icon(button, item, center, 1.0 if in_bag else .74)
	elif not in_bag:
		_draw_slot_icon(button, cell, center, Color("#73685a"), Color("#73685a"), .69)
	else:
		var mark := button.size * .5
		button.draw_rect(Rect2(mark - Vector2(1.5, 1.5), Vector2(3, 3)), EDGE, false)


func _draw_detail_icon() -> void:
	var item := _model.loadout.item_at(_selected) if _model != null else null
	_detail_icon.draw_rect(Rect2(Vector2.ZERO, _detail_icon.size), Color("#261f18"))
	_detail_icon.draw_rect(Rect2(Vector2(.5, .5), _detail_icon.size - Vector2.ONE), EDGE, false)
	if item != null:
		_draw_item_icon(_detail_icon, item, _detail_icon.size * .5, 1.12)


func _draw_figure() -> void:
	var can_equip := _can_drop(Vector2.ZERO, get_viewport().gui_get_drag_data(), FIGURE_DROP)
	var ink := ACCENT if can_equip else Color("#a39b90")
	LineArt.equipment_outline(_figure, _figure.size * .5, ink)


func _draw_item_icon(canvas: CanvasItem, item: Gear.Item, center: Vector2, scale := 1.0) -> void:
	if item.slot == Gear.Slot.WEAPON:
		LineArt.weapon_icon(canvas, item.weapon_id, center, .26 * scale, PAPER, EDGE, ACCENT)
		return
	_draw_slot_icon(canvas, item.slot, center, PAPER, ACCENT, scale)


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
		tint: Color = PAPER) -> Label:
	var label := Label.new()
	label.position = at
	label.size.x = width
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label
