extends ColorRect

const Gear = preload("res://裝備配置.gd")
const Ui = preload("res://共用/介面主題.gd")
const Controls = preload("res://共用/操作輸入.gd")

signal requested(action: StringName, cell: int, item: Gear.Item, amount: int)
signal dismissed(cell: int)

var _cell := -1
var _item: Gear.Item
var _panel: Panel
var _quantity: LineEdit
var _confirm: Button
var _summary: Label
var _limit := 0
var _action: StringName
var _original := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if Controls.key_press(event) and (Controls.matches(event, &"cancel") or Controls.matches(event, &"inventory")):
		get_viewport().set_input_as_handled()
		dismiss()


func _gui_input(event: InputEvent) -> void:
	if Controls.primary(event) or Controls.secondary(event):
		accept_event()
		dismiss()


func dismiss() -> void:
	if not visible:
		return
	hide()
	_item = null
	dismissed.emit(_cell)


func _surface(dimensions: Vector2, at: Vector2, modal: bool) -> void:
	if is_instance_valid(_panel):
		_panel.hide()
		_panel.queue_free()
	color = Color("#07090ac0") if modal else Color.TRANSPARENT
	_panel = Panel.new()
	_panel.name = "ItemDialog" if modal else "ActionList"
	_panel.position = at.clamp(Vector2(8, 8), size - dimensions - Vector2(8, 8))
	_panel.size = dimensions
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := Ui.box(Color("#1b1a18"), Color("#9b896a"))
	style.shadow_size = 9
	style.shadow_color = Color("#00000066")
	style.set_corner_radius_all(2)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	show()


func _button(caption: String, at: Vector2, dimensions: Vector2, callback: Callable, key: String) -> Button:
	var button := Button.new()
	button.name = key
	button.theme_type_variation = &"FieldCommand"
	button.position = at
	button.size = dimensions
	button.text = caption
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(callback)
	_panel.add_child(button)
	return button


func _rule(y: float) -> void:
	var rule := ColorRect.new()
	rule.color = Ui.BAG_EDGE
	rule.position = Vector2(16, y)
	rule.size = Vector2(_panel.size.x - 32, 1)
	_panel.add_child(rule)


func open_menu(cell: int, item: Gear.Item, anchor: Rect2, full: bool, battle := false) -> void:
	_cell = cell
	_item = item
	_original = item.amount
	var dimensions := Vector2(196, 181)
	var x := anchor.end.x + 8
	if x + dimensions.x > size.x - 8:
		x = anchor.position.x - dimensions.x - 8
	_surface(dimensions, Vector2(x, anchor.position.y), false)
	var heading := Ui.label(_panel, item.title, Vector2(16, 10), 115, 18, Ui.BAG_ACCENT)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var count := Ui.label(_panel, "× %d" % item.amount, Vector2(132, 12), 46, 15, Ui.BAG_MUTED)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rule(43)
	var equipped := cell < Gear.BAG_START
	var verb := "使用"
	if item.slot != Gear.Slot.BAG_ONLY:
		verb = "卸下" if equipped else "裝備"
	var use := _button(verb, Vector2(10, 51), Vector2(176, 36), _send.bind(&"use", 1), "Use")
	use.disabled = battle or (full and equipped)
	var split := _button("拆分", Vector2(10, 92), Vector2(176, 36), _ask.bind(&"split"), "Split")
	split.disabled = full or item.amount < 2 or item.slot != Gear.Slot.BAG_ONLY
	if full and item.amount > 1:
		split.text = "拆分（背包已滿）"
	var discard := _button("丟棄", Vector2(10, 133), Vector2(176, 36), _ask.bind(&"discard"), "Discard")
	discard.disabled = equipped
	discard.add_theme_color_override("font_color", Color("#e9ac94"))
	if equipped:
		discard.tooltip_text = "請先卸下裝備"
	for b in [use, split, discard]:
		if not b.disabled:
			b.grab_focus()
			break


func ask_pickup(id: int, item: Gear.Item) -> void:
	_cell = id
	_item = item
	_original = item.amount
	_ask(&"pickup")


func _ask(action: StringName) -> void:
	_action = action
	var splitting := action == &"split"
	_limit = _original - 1 if splitting else _original
	var dimensions := Vector2(390, 210 if splitting else 252)
	_surface(dimensions, (size - dimensions) * 0.5, true)
	var verb := "拆分" if splitting else ("拾取" if action == &"pickup" else "丟棄")
	Ui.label(_panel, verb + "物品", Vector2(24, 16), 166, 23, Ui.BAG_ACCENT)
	var name_label := Ui.label(_panel, "%s  × %d" % [_item.title, _original], Vector2(181, 22), 184, 16, Ui.BAG_TEXT)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_rule(59)
	_button("−", Vector2(76, 80), Vector2(42, 40), _adjust.bind(-1), "Less")
	_button("＋", Vector2(272, 80), Vector2(42, 40), _adjust.bind(1), "More")
	_quantity = LineEdit.new()
	_quantity.name = "Quantity"
	_quantity.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quantity.position = Vector2(128, 80)
	_quantity.size = Vector2(134, 40)
	_quantity.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_quantity.add_theme_stylebox_override("normal", Ui.box(Color("#101010"), Ui.BAG_EDGE))
	_quantity.add_theme_font_size_override("font_size", 20)
	_panel.add_child(_quantity)
	_quantity.text_changed.connect(_update_summary)
	_quantity.text_submitted.connect(func(_value): _accept_amount())
	_summary = Ui.label(_panel, "", Vector2(12, 139), 366, 16, Ui.BAG_MUTED)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var buttons_y := 146 if splitting else 188
	_button("取消", Vector2(24, buttons_y), Vector2(162, 42), dismiss, "Cancel")
	_confirm = _button("確認" + verb, Vector2(204, buttons_y), Vector2(162, 42), _accept_amount, "Confirm")
	_confirm.theme_type_variation = &"FieldPrimary"
	_quantity.text = str(floori(_original * .5) if splitting else 1)
	_update_summary(_quantity.text)
	_quantity.grab_focus()
	_quantity.select_all()


func _adjust(delta: int) -> void:
	_quantity.text = str(clampi(_quantity.text.to_int() + delta, 1, _limit))
	_update_summary(_quantity.text)


func _update_summary(value: String) -> void:
	var n := value.to_int()
	_confirm.disabled = value != str(n) or n < 1 or n > _limit
	if _action == &"split":
		_summary.hide()
		_quantity.add_theme_color_override("font_color", Color("#ff9078") if _confirm.disabled else Ui.BAG_TEXT)
		_quantity.tooltip_text = "請輸入 1 至 %d 的整數" % _limit
		return
	if _confirm.disabled:
		_summary.text = "請輸入 1 至 %d 的整數" % _limit
	elif _action == &"pickup":
		_summary.text = "拾取 %d 個，地面剩餘 %d 個" % [n, _original - n]
	else:
		_summary.text = "丟下 %d 個，5 分鐘後消失。" % n


func _accept_amount() -> void:
	if not visible or _item == null:
		return
	_update_summary(_quantity.text)
	if not _confirm.disabled:
		_send(_action, _quantity.text.to_int())


func _send(action: StringName, amount: int) -> void:
	var item := _item
	dismiss()
	if item != null and item.amount == _original:
		requested.emit(action, _cell, item, amount)
