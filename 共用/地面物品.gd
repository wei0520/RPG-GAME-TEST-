extends Control

const Gear = preload("res://裝備配置.gd")
const Battle = preload("res://戰鬥與讀條.gd")
const Ui = preload("res://共用/介面主題.gd")
const Controls = preload("res://共用/操作輸入.gd")
const UNIT := Gear.Rules.UNIT
var model: Battle
var area: StringName
var valid_path: Callable
var bag: Control
var marks := Node2D.new()
var nearby: Array[Gear.Drop] = []
var _signature := ""
var _last_player := Vector2.INF
var _last_area: StringName
var _next_scan := 0.0
var _revision := -1
var _animate_until := 0.0
var _menu := Panel.new()
var _scroll := ScrollContainer.new()
var _footer: Label
var _rows := VBoxContainer.new()
var _amount := preload("res://共用/物品操作.gd").new()
var _hint: Label
var _thought: Label
var _loss: Label
var _thought_until := 0.0
var _loss_until := 0.0
const FALLING := [
	["再撐下去……會倒的。", "餓得眼前發黑了……", "得馬上吃點東西……"],
	["餓得手都在抖……", "腿都快沒力了……", "好餓……快走不動了。"],
	["得找點吃的了。", "好餓……還有麵包嗎？", "胃都餓疼了……"],
	["有點餓了……", "肚子叫了。", "想吃點東西……"],
	["剛才那頓消化得差不多了。", "好像又吃得下了。", "肚子沒那麼滿了。"],
	["總算沒那麼撐了。", "呼……舒服多了。", "終於能輕鬆走路了。"], []
]
const RISING := [
	[], ["還是好餓……", "還得再吃點……", "總算有東西下肚了。"],
	["好些了……還不太夠。", "還想再吃一點。", "胃沒那麼難受了。"],
	["先墊墊肚子。", "稍微有力氣了。", "還有點餓……"],
	["嗯，不餓了。", "這樣就夠了。", "肚子總算安靜了。"],
	["吃飽了！", "嗯……剛剛好。", "這下有精神了。"],
	["吃太多了……", "早知道少吃一口。", "好撐……"]
]
var _notice: Label
var _until := 0.0
var _requested := -1
var _last_hp := 0.0
var _fade := 0.0
var _last_scene_count := 0



func setup(actor: Battle, scene: StringName, world: Node, inventory: Control, reachable: Callable) -> void:
	model = actor
	area = scene
	bag = inventory
	valid_path = reachable
	_last_hp = model.health
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	marks.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marks.draw.connect(_paint)
	world.add_child(marks)
	bag.ground = self
	_thought = _chip(0, 0)
	_thought.z_index = 12
	_thought.hide()
	_thought.draw.connect(func():
		var p := Vector2(_thought.size.x * .5, _thought.size.y)
		_thought.draw_colored_polygon(PackedVector2Array([p + Vector2(-5,-1), p + Vector2(5,-1), p + Vector2(0,5)]), Color("151616ed"))
	)
	_loss = Ui.label(self, "", Vector2.ZERO, 90, 20, Color("ff9883"))
	_loss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loss.z_index = 12
	_loss.hide()
	_hint = _chip(0, 0)
	_hint.add_theme_font_size_override("font_size", 12)
	_notice = _chip(320, 0)
	_notice.set_anchors_preset(PRESET_CENTER_TOP)
	_notice.position = Vector2((size.x - 320) * .5, 58)
	_hint.hide()
	_notice.hide()
	_menu.add_theme_stylebox_override("panel", Ui.box(Color("#171715f5"), Ui.BAG_EDGE))
	add_child(_menu)
	Ui.label(_menu, "附近的物品", Vector2(11, 6), 172, 15, Ui.BAG_ACCENT)
	_scroll.position = Vector2(9, 32)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_menu.add_child(_scroll)
	_scroll.add_child(_rows)
	_rows.size_flags_horizontal = SIZE_EXPAND_FILL
	_footer = Ui.label(_menu, Controls.hint("[{pickup}] 全取　 [{cancel}] 關閉"), Vector2.ZERO, 184, 13, Ui.BAG_MUTED)
	_menu.hide()
	add_child(_amount)
	_amount.requested.connect(_take_amount)
	model.loadout.life.stage_changed.connect(_on_stage)
	model.loadout.life.hunger_damage.connect(_on_damage)
	_update()


func _chip(width: int, y: int) -> Label:
	var label := Ui.label(self, "", Vector2(0, y), width, 16, Ui.BAG_TEXT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var style := Ui.box(Color("#101311dd"), Color("#887753bb"))
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	label.add_theme_stylebox_override("normal", style)
	return label


func _on_stage(index: int, rising: bool) -> void:
	var lines: Array = RISING[index] if rising else FALLING[index]
	if lines.is_empty(): return
	_thought.text = "  %s  " % lines.pick_random()
	_thought.reset_size()
	_thought_until = model.loadout.life.now + 3.0


func _on_damage(loss: float) -> void:
	_loss.text = "−" + Battle.fmt_skill_value(loss)
	_loss_until = model.loadout.life.now + 1.2


func _follow_feedback(now: float) -> void:
	_thought.visible = now < _thought_until and not model.defeated
	_loss.visible = now < _loss_until
	if not _thought.visible and not _loss.visible: return
	var inverse := get_global_transform_with_canvas().affine_inverse()
	var world := inverse * marks.get_global_transform_with_canvas()
	var head := world * (model.player - Vector2(0, 33))
	if bag.visible:
		head = inverse * bag.figure_head()
	elif area == &"序章終點":
		head = Vector2(size.x * .5, 100)
	if _thought.visible:
		var remaining := _thought_until - now
		_thought.modulate.a = minf(smoothstep(0, .2, 3.0 - remaining), smoothstep(0, .4, remaining))
		_thought.position = (head - Vector2(_thought.size.x * .5, _thought.size.y + 8)).clamp(Vector2(6,6), size - _thought.size - Vector2(6,6))
	if _loss.visible:
		var remaining := _loss_until - now
		_loss.modulate.a = smoothstep(0, .45, remaining)
		_loss.position = (head - Vector2(45, 26 + 23 * (1.2 - remaining))).clamp(Vector2(6,6), size - _loss.size - Vector2(6,6))


func notify(message: String) -> void:
	_notice.text = message
	_until = model.loadout.life.now + 1.65


func discard(cell: int, count: int) -> bool:
	var origin := model.player
	var angle := randf_range(0, TAU)
	for i in 24:
		var radius := UNIT * (randf_range(.3, .8) if i < 16 else .3)
		var pos := origin + Vector2.from_angle(angle + i * 2.4) * radius
		if not _clear(origin, pos): continue
		var entry := model.loadout.drop(cell, count, area, origin, pos)
		if entry == null: return false
		marks.queue_redraw()
		_update()
		return true
	return false


func _clear(origin: Vector2, pos: Vector2) -> bool:
	return not valid_path.is_valid() or valid_path.call(origin, pos)


func _paint() -> void:
	for entry in model.loadout.drops:
		if entry.scene != area: continue
		var age := model.loadout.life.now - entry.born
		var t := clampf(age / .32, 0, 1)
		var point := entry.origin.lerp(entry.at, t)
		var lift := 15.0 * sin(PI * t) + 9.0 * (1.0 - t)
		if age > .32 and age < .47:
			lift = 2.8 * sin(PI * (age - .32) / .15)
		marks.draw_set_transform(point + Vector2(0, 12), 0, Vector2(1, .33))
		marks.draw_circle(Vector2.ZERO, 8, Color("#0d0b0a7a"))
		marks.draw_set_transform(Vector2.ZERO)
		point.y += 6 - lift
		bag._draw_item_icon(marks, entry.item, point, .67)


func _process(delta: float) -> void:
	if model == null: return
	_update(false)
	if model.health < _last_hp:
		_fade = .35
	_last_hp = model.health
	if _fade > 0:
		_fade = maxf(0, _fade - delta)
		queue_redraw()


func _draw() -> void:
	if _fade <= 0: return
	for i in 12:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-2.0 * i), Color(.75, .11, .06, _fade * (1.0 - i / 12.0)), false, 2.0)


func _update(force := true) -> void:
	var life := model.loadout.life
	if model.defeated or bag.visible or not visible:
		close()
	_follow_feedback(life.now)
	_notice.visible = life.now < _until and not bag.visible
	# 人物靜止時只定期重查門與障礙物。實際按鍵、換區、到期或移動均立即重查。
	var scan := force or model.player != _last_player or area != _last_area \
		or _revision != model.loadout.drop_revision or life.now >= _next_scan
	if scan:
		_last_player = model.player
		_last_area = area
		_revision = model.loadout.drop_revision
		_next_scan = life.now + .1
		_scan()
	if life.now < _animate_until:
		marks.queue_redraw()
	_hint.visible = not nearby.is_empty() and not _menu.visible and not bag.visible and not model.defeated
	if (_menu.visible or _hint.visible) and not nearby.is_empty():
		_follow_item()


func _scan() -> void:
	nearby.clear()
	var key := ""
	_animate_until = 0.0
	var count := 0
	for entry in model.loadout.drops:
		if entry.scene != area: continue
		count += 1
		_animate_until = maxf(_animate_until, entry.born + .55)
		if model.player.distance_squared_to(entry.at) <= UNIT * UNIT and _clear(model.player, entry.at):
			nearby.append(entry)
			key += "%d/%d " % [entry.id, entry.item.amount]
	if count != _last_scene_count:
		marks.queue_redraw()
	_last_scene_count = count
	if nearby.is_empty(): close()
	var contents_changed := key != _signature
	if contents_changed:
		_signature = key
		if _menu.visible: _rebuild()
		if _amount.visible and not nearby.any(func(d): return d.id == _requested):
			_amount.dismiss()
	if contents_changed and not nearby.is_empty():
		var target := nearby[0].item
		_hint.text = Controls.hint("[{pickup}] 拾取　") + ("%s × %d" % [target.title, target.amount] if nearby.size() == 1 else "附近 %d 組物品" % nearby.size())

		_hint.reset_size()


func _follow_item() -> void:
	var transform_to_ui := get_global_transform_with_canvas().affine_inverse() * marks.get_global_transform_with_canvas()
	var entry := nearby[0]
	for other in nearby:
		if other.at.distance_squared_to(model.player) < entry.at.distance_squared_to(model.player):
			entry = other
	var target := transform_to_ui * (entry.at + Vector2(0, 6))
	var panel: Control = _menu if _menu.visible else _hint
	if _amount.visible:
		panel = _amount._panel
		for other in nearby:
			if other.id == _requested:
				target = transform_to_ui * (other.at + Vector2(0, 6))
				break
	var bounds := panel.size * panel.scale
	var gap := 13.0 * transform_to_ui.x.length()
	var right := target.x + gap
	var left := target.x - gap - bounds.x
	for other in nearby:
		var point := transform_to_ui * (other.at + Vector2(0, 6))
		if absf(point.y - target.y) < bounds.y * .5 + gap:
			left = minf(left, point.x - gap - bounds.x)
			right = maxf(right, point.x + gap)
	var x := right
	if right + bounds.x > size.x - 6 or (target.x < (transform_to_ui * model.player).x and left >= 6):
		x = left
	panel.position = Vector2(x, target.y - bounds.y * .5).clamp(Vector2(6, 6), size - bounds - Vector2(6, 6)).round()


func close() -> void:
	_menu.hide()
	_amount.dismiss()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or bag.visible or model.defeated or _amount.visible: return
	if Controls.secondary(event) and _menu.visible and _menu.get_global_rect().has_point(event.global_position):
		return
	if Controls.secondary(event) and model.loadout.life.meal != null:
		model.loadout.life.cancel()
		notify("已取消進食")
	elif Controls.matches(event, &"cancel") and _menu.visible:
		close()
	elif Controls.matches(event, &"pickup"):
		_update()
		if nearby.is_empty(): return
		if _menu.visible:
			_take_all()
		elif nearby.size() == 1:
			_take(nearby[0], nearby[0].item.amount)
		else:
			_menu.show()
			_rebuild()
	else:
		return
	get_viewport().set_input_as_handled()


func _rebuild() -> void:
	var height := mini(5, nearby.size()) * 36 - 4
	_scroll.size = Vector2(180, height)
	_footer.position = Vector2(11, height + 40)
	_menu.size = Vector2(198, height + 66)
	_follow_item()
	for old in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	for entry in nearby:
		var row := Button.new()
		row.theme_type_variation = &"FieldCommand"
		row.custom_minimum_size = Vector2(0, 32)
		row.add_theme_font_size_override("font_size", 13)
		row.text = "%s　× %d" % [entry.item.title, entry.item.amount]
		row.tooltip_text = "雙擊整組拾取，右鍵選擇數量"
		row.gui_input.connect(_row_input.bind(entry, row))
		_rows.add_child(row)


func _row_input(event: InputEvent, entry: Gear.Drop, row: Button) -> void:
	if Controls.secondary(event):
		row.accept_event()
		_requested = entry.id
		_amount.ask_pickup(entry.id, entry.item)
		_amount._panel.scale = Vector2.ONE * .76
		_follow_item()
	elif Controls.primary(event) and event.double_click:
		row.accept_event()
		_take(entry, entry.item.amount)


func _take_amount(_action: StringName, id: int, item: Gear.Item, amount: int) -> void:
	for entry in nearby:
		if entry.id == id and entry.item == item:
			_take(entry, amount)
			return


# 更新整批物品後才重建一次清單，保留放不下的數量與原到期時間。
func _take_all() -> void:
	var total := 0
	var full := false
	for entry in nearby:
		var count := entry.item.amount
		var taken := model.loadout.pickup(entry, count, area, model.player)
		total += taken
		if taken < count: full = true
	if total > 0:
		notify("拾取 %d 件物品" % total + ("　背包已滿" if full else ""))
		marks.queue_redraw()
	else:
		notify("背包已滿")
	_update()


func _take(entry: Gear.Drop, amount: int) -> void:
	if not _clear(model.player, entry.at): return
	var taken := model.loadout.pickup(entry, amount, area, model.player)
	if taken == 0:
		notify("背包已滿" if model.loadout.drops.has(entry) else "物品已消失")
	else:
		notify("取得 %s × %d" % [entry.item.title, taken] + ("　背包已滿" if taken < amount else ""))
		marks.queue_redraw()
	_update()
