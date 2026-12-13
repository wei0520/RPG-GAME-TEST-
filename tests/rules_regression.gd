extends SceneTree

# 設定連動檢查。另由 combat_regression.gd 鎖定已核准版本的數字與案例。
const Rules = preload("res://遊戲數值.gd")
const Battle = preload("res://戰鬥與讀條.gd")
const Game = preload("res://遊戲流程.gd")
const GameScene = preload("res://遊戲主場景.tscn")
const Lesson = preload("res://武器教學.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	_check(Rules.MIN_MOVE_COST > 0 and Rules.MIN_MOVE_COST <= Rules.MAX_MOVE_COST, "走位耗條範圍")
	_check(Rules.MAX_CHARGE > 0 and Rules.MIN_FOLLOW_CHARGE >= 0 and Rules.MIN_FOLLOW_CHARGE <= Rules.MAX_CHARGE, "接招門檻")
	_check(Rules.EMPTY_GUARD_CHARGE >= 0 and Rules.EMPTY_GUARD_CHARGE <= Rules.MAX_CHARGE, "空防保留讀條")
	_check(Rules.DURABILITY_COST > 0 and Rules.DURABILITY_COST <= Rules.MAX_DURABILITY, "耐久消耗")
	_check(Rules.BITE_RANGE <= Rules.POUNCE_RANGE and Rules.CHASE_STOP_DISTANCE <= Rules.BITE_RANGE, "追近與咬擊距離")
	_check(Rules.WATCH_CHANCE + Rules.ALERT_CHANCE + Rules.HOSTILE_CHANCE <= 1.0, "野狼反應合計")
	for probability: float in [Rules.WATCH_CHANCE, Rules.ALERT_CHANCE, Rules.HOSTILE_CHANCE,
			Rules.BITE_CHANCE, Rules.POUNCE_CHANCE, Rules.BLEED_CHANCE, Rules.DODGE_CHANCE,
			Rules.UNBALANCED_DODGE_CHANCE, Rules.BITE_COUNTER_CHANCE, Rules.POUNCE_COUNTER_CHANCE]:
		_check(probability >= 0 and probability <= 1, "機率超出 0 到 1")
	for pair: Array in [[Rules.SHOT_EXACT, Rules.SHOT_HIT], [Rules.SNIPE_EXACT, Rules.SNIPE_HIT],
			[Rules.BOLT_EXACT, Rules.BOLT_HIT]]:
		_check(pair[0] >= 0 and pair[0] <= pair[1] and pair[1] <= 1, "指定部位與總命中率")
	for seconds: float in [Rules.BASE_RECHARGE_SECONDS, Rules.WOLF_RECHARGE_SECONDS, Rules.SNIPE_RECHARGE_SECONDS,
			Rules.HEAVY_RECHARGE_SECONDS, Rules.BLEED_INTERVAL, Rules.MANA_TICK_SECONDS, Rules.COUNTER_SECONDS]:
		_check(seconds > 0, "時間必須為正")
	if failures == 0:
		_test_rules()
		_test_hud()
	await process_frame
	print("Rules regression: %d failed" % failures)
	quit(1 if failures else 0)


func _test_rules() -> void:
	var sword := Battle.new()
	sword.player = Vector2(136, 400)
	sword.wolf = sword.player + Vector2(Rules.UNIT, 0)
	sword.in_battle = true
	sword.weapon_drawn = true
	sword.wolf_state = Battle.Wolf.WATCH
	sword.phase = Battle.Phase.FOLLOW
	sword.charge = Rules.MIN_FOLLOW_CHARGE
	_check(sword.can_attack(false), "抵達時等於門檻可接招")
	sword.charge -= 0.1
	_check(not sword.can_attack(false), "低於門檻不可接招")
	_check(is_equal_approx(Battle.move_cost_per_unit(0), Rules.MIN_MOVE_COST), "走位下限")
	sword.phase = Battle.Phase.IDLE
	sword.charge = Rules.MAX_CHARGE
	_check(sword.begin_guard(), "格擋可發動")
	sword._step_guard(Rules.BLOCK_DURATION)
	_check(is_equal_approx(sword.charge, Rules.EMPTY_GUARD_CHARGE), "空防不借用接招門檻")
	sword.enemy.recharge(Rules.WOLF_RECHARGE_SECONDS * .5)
	_check(is_equal_approx(sword.wolf_charge, Rules.MAX_CHARGE * .5), "野狼半條時間")
	var staff := Battle.new(Battle.Weapon.STAFF)
	staff.in_battle = true
	staff.mana = 0
	staff._update_status(Rules.MANA_TICK_SECONDS, Rules.MANA_TICK_SECONDS)
	_check(is_equal_approx(staff.mana, Rules.MANA_PER_TICK), "回魔間隔與回復量")
	_check(is_equal_approx(staff.attack_damage_at(1, Rules.MAX_CHARGE, true), staff.attack_base_damage(true)), "滿條魔力彈")


func _test_hud() -> void:
	var game := GameScene.instantiate() as Game
	root.add_child(game)
	game.set_physics_process(false)
	game.selected_weapon = Battle.Weapon.STAFF
	game.show_lesson()
	var lesson := game.view as Lesson
	_check(lesson._meter.max_value == Rules.MAX_CHARGE and lesson._charge_label.text.ends_with("／" + Battle.fmt(Rules.MAX_CHARGE)), "教學讀條")
	game.start_forest()
	var model := game.encounter
	_check(game.charge_bar.max_value == Rules.MAX_CHARGE, "戰鬥讀條")
	_check(model.durability == Rules.MAX_DURABILITY, "新手耐久")
	model.in_battle = true
	model.counter_left = Rules.COUNTER_SECONDS * 0.5
	game._sync_field()
	_check(is_equal_approx(game.choice_bar.ratio, .5), "反擊半程")
	model._leave_battle()
	model.quest_ready = true
	model.player = Battle.Arena.CAMP
	model.durability -= Rules.DURABILITY_COST
	game._try_report()
	var expected := "%d / %d" % [model.durability, Rules.MAX_DURABILITY]
	var found := false
	for label: Label in game.view.find_children("*", "Label", true, false):
		if label.text == expected:
			found = true
	_check(found, "交付頁使用實際耐久上限")
	game.queue_free()
