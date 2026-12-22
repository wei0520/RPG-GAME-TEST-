extends SceneTree

const Game = preload("res://遊戲流程.gd")
const Gear = preload("res://裝備配置.gd")
const Battle = preload("res://戰鬥與讀條.gd")
const FIRST := Gear.BAG_START
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed += 1
		push_error(message)


func _test_stacks() -> void:
	var gear := Gear.new()
	_check(gear.receive_gifts({"bread": 198, "silver": 5}), "可收到整批物品")
	var a := gear.item_at(FIRST)
	var b := gear.item_at(FIRST + 1)
	_check(a != b and a.amount == 99 and b.amount == 99, "每格上限 99")
	_check(not gear.move(FIRST, FIRST + 1), "不能拖入已滿的同類堆疊")
	gear.remove_from_bag(FIRST, 4)
	_check(gear.move(FIRST + 1, FIRST) and a.amount == 99 and b.amount == 95, "多餘數量留在來源格")
	_check(gear.split_stack(FIRST, 0) == -1 and gear.split_stack(FIRST, 99) == -1, "拆分數量限制")
	for i in 8:
		gear.store(Gear.Item.new("帽子", Gear.Slot.HEAD))
	_check(gear.bag_used() == 10 and gear.split_stack(FIRST, 1) == -1, "裝備不疊且滿包不可拆")
	_check(not gear.receive_gifts({"bread": 5, "silver": 7}) and b.amount == 95 and gear.silver == 5, "無空間不部分入帳")
	_check(gear.receive_gifts({"bread": 4}) and b.amount == 99, "滿包還能補既有堆疊")
	var model := Battle.new(Battle.Weapon.UNARMED)
	model.loadout.receive_gifts({"wolf_fang": 2})
	var sample := model.loadout.item_at(FIRST)
	sample.use_effect = func(actor):
		actor.mana += 1
		return true
	var original := model.mana
	model.in_battle = true
	_check(not model.use_item(FIRST) and model.mana == original and sample.amount == 2, "戰鬥期間無法使用")
	model.in_battle = false
	_check(model.use_item(FIRST) and model.mana == original + 1 and sample.amount == 1, "使用成功只扣一件")
	sample.use_effect = func(_actor): return false
	_check(not model.use_item(FIRST) and sample.amount == 1, "效果失敗不扣除")


func _run() -> void:
	_test_stacks()
	var game := Game.new()
	root.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.show_creation()
	game.people.grant_once("002", "送行", 7, {"silver": 50, "bread": 3})
	game.people.complete("002", "送行", 0)
	game.view.submitted.emit("旅人", Battle.Weapon.BOW)
	game._toggle_inventory()
	await process_frame
	await process_frame
	var bag := game._inventory
	var ui := bag._actions
	var gear := game.people.loadout
	var cell := bag._cells[FIRST]
	var item := gear.item_at(FIRST)
	var equipment_updates := [0]
	bag.equipment_changed.connect(func(): equipment_updates[0] += 1)
	gear.life.satiety = 130
	item.can_drop = false
	_click(cell, MOUSE_BUTTON_RIGHT)
	var use := ui._panel.get_node("Use") as Button
	_check(use.disabled and use.tooltip_text == "你已經吃不下了。", "過飽時先提示無法進食")
	_check(ui._panel.get_node("Discard").disabled, "禁止丟棄的物品不開放丟棄")
	gear.life.satiety = 100
	gear.life.changed.emit()
	_check(not use.disabled, "飽食度變化後即時更新選單")
	_key(KEY_ESCAPE)
	item.can_drop = true
	game.encounter.health = 50
	_double_click(cell)
	_check(item.amount == 3 and game.encounter.health == 50 and gear.life.meal == item, "雙擊開始進食，完成前不消耗")
	_click(cell, MOUSE_BUTTON_RIGHT)
	_check(gear.life.meal == null, "右鍵取消進食")
	_click(cell, MOUSE_BUTTON_RIGHT)
	_check(ui.visible and ui._panel.has_node("Split"), "右鍵開啟選單")
	_check(absf(ui._panel.global_position.x - cell.get_global_rect().end.x - 8) < 1, "選單緊鄰所選格")
	_click(ui._panel.get_node("Use"))
	_check(not ui.visible and item.amount == 3 and game.encounter.health == 50 and gear.life.meal == item, "選單使用開始進食")
	_click(cell, MOUSE_BUTTON_RIGHT)
	_click(cell, MOUSE_BUTTON_RIGHT)
	_click(ui._panel.get_node("Split"))
	_check(not ui._summary.visible and ui._quantity.text == "1" and ui._limit == 2, "三個預設拆一個")
	_check(ui._panel.get_node("Less").disabled, "最小數量停用減號")
	_enter(ui, "1a")
	_check(ui._confirm.disabled, "拒絕混合文字的數量")
	_enter(ui, "3")
	_check(ui._confirm.disabled, "不能拆完整疊")
	_enter(ui, "2")
	_check(ui._panel.get_node("More").disabled, "最大數量停用加號")
	_click(ui._confirm)
	await process_frame
	_check(item.amount == 1 and gear.item_at(FIRST + 1).amount == 2, "手動數量與空格")
	await _drag_item(bag._cells[FIRST + 1], cell)
	_check(item.amount == 3 and gear.bag_used() == 1, "實際拖曳合併")
	_click(cell, MOUSE_BUTTON_RIGHT)
	_click(ui._panel.get_node("Discard"))
	_key(KEY_ESCAPE)
	_check(not ui.visible and bag.visible and item.amount == 3, "Esc 只取消丟棄")
	_click(cell, MOUSE_BUTTON_RIGHT)
	_click(ui._panel.get_node("Discard"))
	_click(ui._confirm)
	_check(item.amount == 2 and gear.silver == 50, "確認後僅丟棄指定數量")
	_check(equipment_updates[0] == 0, "拆分、合併與丟棄不觸發裝備更新")
	_check(bag._cell_names[FIRST].text == "2" and bag._cell_names[FIRST + 1].text == "", "局部更新格子數量")
	for i in 9:
		gear.store(Gear.Item.new("帽子", Gear.Slot.HEAD))
	bag._refresh()
	_click(cell, MOUSE_BUTTON_RIGHT)
	_check(ui._panel.get_node("Split").disabled, "滿包停用拆分")
	_click(ui._panel.get_node("Discard"))
	_enter(ui, "2")
	_click(ui._confirm)
	_check(gear.item_at(FIRST) == null and gear.bag_used() == 9, "丟棄全部釋放格子")
	_check(gear.drops.size() == 2, "兩次丟棄各自獨立")
	game._toggle_inventory()
	_key(KEY_G)
	_check(bag.ground._menu.visible and gear.bag_used() == 9, "多件按 G 開清單")
	await process_frame
	await process_frame
	var ground = bag.ground
	_click(ground._rows.get_child(1), MOUSE_BUTTON_RIGHT)
	_check(ground._amount.visible, "右鍵拾取可選數量")
	_enter(ground._amount, "1")
	_click(ground._amount._confirm)
	_check(gear.drops.size() == 2 and gear.drops[1].item.amount == 1, "部分拾取後清單仍開啟")
	await process_frame
	await process_frame
	_double_click(ground._rows.get_child(0))
	_check(gear.drops.size() == 1 and ground._menu.visible, "雙擊拾取指定組")
	_key(KEY_G)
	_check(gear.drops.is_empty() and gear.item_at(FIRST).amount == 3, "再次按 G 全部拾取")
	for i in 3:
		_check(ground.discard(FIRST, 1), "建立多組地面物品")
	_key(KEY_G)
	_key(KEY_G)
	_check(gear.drops.is_empty() and gear.item_at(FIRST).amount == 3 and not ground._menu.visible, "批次全取不遺失")
	var better := gear.item_at(FIRST).copy_stack(1)
	better.nutrition += 1
	_check(not gear.item_at(FIRST).stacks_with(better), "同名但效果不同的食物不可合併")
	game._toggle_inventory()
	await process_frame
	game.encounter.in_battle = true
	_click(cell, MOUSE_BUTTON_RIGHT)
	_check(ui._panel.get_node("Use").disabled, "戰鬥中停用右鍵使用")
	_key(KEY_ESCAPE)
	_double_click(cell)
	_check(gear.life.meal == null, "戰鬥中雙擊也不能進食")
	game.encounter.in_battle = false
	_double_click(cell)
	gear.life.advance(game.encounter, 2.0)
	_check(bag.visible and bag._cell_names[FIRST].text == "2" and not bag._message.visible, "進食完成後保留背包、更新數量並移除過期提示")
	game.queue_free()
	await create_timer(.4).timeout
	print("Inventory actions regression: %d failed" % failed)
	quit(int(failed > 0))


func _enter(ui, value: String) -> void:
	ui._quantity.text = value
	ui._quantity.text_changed.emit(value)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)


func _click(control: Control, button := MOUSE_BUTTON_LEFT) -> void:
	var at := control.get_global_rect().get_center()
	_mouse_motion(at)
	_mouse_button(at, true, false, button)
	_mouse_button(at, false, false, button)


func _double_click(control: Control) -> void:
	var at := control.get_global_rect().get_center()
	_mouse_motion(at)
	_mouse_button(at, true)
	_mouse_button(at, false)
	_mouse_button(at, true, true)
	_mouse_button(at, false)


func _drag_item(source: Control, target: Control) -> void:
	var from := source.get_global_rect().get_center()
	var to := target.get_global_rect().get_center()
	var step := from.direction_to(to) * 16.0
	_mouse_motion(from)
	_mouse_button(from, true)
	_mouse_motion(from + step, step, MOUSE_BUTTON_MASK_LEFT)
	_check(root.gui_is_dragging(), "Moving a pressed item starts a native drag")
	_mouse_motion(to, to - from - step, MOUSE_BUTTON_MASK_LEFT)
	await process_frame
	_mouse_button(to, false)
	await process_frame


func _mouse_motion(at: Vector2, delta := Vector2.ZERO, mask := 0) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.relative = delta
	event.button_mask = mask
	root.push_input(event, true)


func _mouse_button(at: Vector2, pressed: bool, double_click := false, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = button
	event.button_mask = (MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if pressed else 0
	event.pressed = pressed
	event.double_click = double_click
	root.push_input(event, true)
