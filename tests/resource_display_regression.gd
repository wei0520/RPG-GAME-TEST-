extends SceneTree

const Game = preload("res://遊戲流程.gd")
const GameScene = preload("res://遊戲主場景.tscn")
const Encounter = preload("res://戰鬥與讀條.gd")
const Gear = preload("res://裝備配置.gd")
const Lesson = preload("res://武器教學.gd")
const Arena = preload("res://戰場座標與路徑.gd")

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := GameScene.instantiate() as Game
	root.add_child(game)
	game.set_physics_process(false)
	game.selected_weapon = Encounter.Weapon.STAFF
	game.start_forest()

	var player := game.encounter
	player.max_health = 247.148148
	player.health = player.max_health
	player.max_mana = 105.0
	player.mana = player.max_mana
	game._sync_field()
	_expect(game.player_line.text == "247.1 / 247.1", "Combat HUD shows maximum HP above 100")
	_expect(game.mana_line.text == "105/105", "Combat HUD shows full mana above 100")
	_expect(is_equal_approx(game.player_bar.max_value, player.max_health) and is_equal_approx(game.player_bar.ratio, 1.0),
		"Full HP fills its bar at the player's current maximum")
	_expect(is_equal_approx(game.mana_bar.max_value, player.max_mana) and is_equal_approx(game.mana_bar.ratio, 1.0),
		"Full MP fills its bar at the player's current maximum")

	player.health = player.max_health * 0.5
	player.mana = 104.99
	game._sync_field()
	await process_frame
	_expect(game.player_line.text == "123.6 / 247.1", "Combat HUD shows damaged HP with its maximum")
	_expect(is_equal_approx(game.player_bar.ratio, 0.5), "Half HP fills half its bar")
	_expect(game.mana_line.text == "104.9/105", "Mana display does not round up to full")
	_expect(is_equal_approx(game.mana_bar.ratio, 104.99 / 105.0), "Partial mana uses its actual fraction")
	_expect(game.player_line.get_line_count() == 1 and game.mana_line.get_line_count() == 1,
		"Three-digit resource displays fit the combat HUD")

	player.max_mana = 0.0
	player.mana = 0.0
	game._sync_field()
	_expect(game.mana_line.text == "0/0" and is_zero_approx(game.mana_bar.ratio),
		"Zero maximum MP has an empty bar")

	player.max_mana = 105.0
	player.mana = 105.0
	player.quest_ready = true
	player.player = Arena.CAMP
	game._try_report()
	_expect(game.screen == "report", "Quest report opens from the camp")
	_expect(_has_label(game.view, "123.6 / 247.1"), "Quest report shows the player's HP and maximum")
	_expect(_has_label(game.view, "魔力　105 / 105"), "Quest report shows full mana above 100")
	var has_health_bar := false
	for bar: ProgressBar in game.view.find_children("*", "ProgressBar", true, false):
		if is_equal_approx(bar.max_value, player.max_health) and is_equal_approx(bar.ratio, 0.5):
			has_health_bar = true
	_expect(has_health_bar, "Quest report uses the player's maximum for the HP bar")

	game.show_lesson()
	var lesson := game.view as Lesson
	lesson.set_physics_process(false)
	lesson._practice.max_mana = 105.0
	lesson._practice.mana = 4.99
	lesson._refresh()
	_expect(lesson._mana_label.text == "魔力  4.9／105 MP", "Tutorial shows available MP and its maximum")
	lesson._prepare_aim_lesson(true)
	_expect(lesson._subtext.text.contains("12 點魔法傷害"), "Tutorial shows the magic bolt description")
	_test_magic_bolt_skill_hud(game)
	_test_physical_damage_hud(game)
	_test_field_feedback(game)
	_test_weapon_affixes(game)
	await _test_equipment_controls(game)
	_test_inventory(game)

	for failure in failures:
		push_error(failure)
	print("Resource display regression: %d failed" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _test_magic_bolt_skill_hud(game: Game) -> void:
	game.start_forest()
	var player := game.encounter
	player.wolf = player.player + Vector2(2.8 * Arena.UNIT, 0.0)
	game._draw_weapon()
	game._try_engage_wolf()
	player.intelligence_points = 58
	game._sync_field()
	var tooltip := game.action_buttons[2].tooltip_text
	_expect(tooltip.contains("23.04 點魔法傷害") and tooltip.contains("5 MP") and tooltip.contains("4.5 身位"),
		"Magic bolt tooltip shows current panel damage, cost, and reach")

	player.intelligence_points = 0
	player.choose_move()
	_expect(player.commit_move(player.player - Vector2(1.2 * Arena.UNIT, 0.0)), "Staff can step back before aiming")
	player.step(0.48)
	game._sync_field()
	_expect(not game.field_feed.visible and game.guide.text == "可接招", "Move cost stays beside the player, follow-up stays in the action panel")
	game._trigger_shortcut("heavy")
	game._trigger_shortcut("part0")
	_expect(game.guide.text.contains("命中預估・防禦前　9.18 點魔法傷害"), "Aim shows charge and range adjusted damage")
	_expect(not game.guide.text.contains("讀條倍率"), "Details start collapsed")
	game._trigger_shortcut("damage_details")
	_expect(game.guide.text.contains("讀條倍率（0.5 ＋ 70 ÷ 200）→ 85%") and game.guide.text.contains("距離 4 身位　×90%"),
		"Expanded details show the charge and distance multipliers")
	game._trigger_shortcut("damage_details")
	_expect(not game.guide.text.contains("讀條倍率"), "Damage details can be closed")

	var wolf_position := player.wolf
	player.wolf = player.player + Vector2(4.6 * Arena.UNIT, 0.0)
	game._sync_field()
	_expect(game.guide.text.begins_with("離野狼還差") and game.action_buttons[3].disabled,
		"Leaving range replaces the estimate and blocks casting")
	player.wolf = wolf_position
	player._rng.seed = 51
	var wolf_health_before := player.wolf_health
	game._sync_field()
	game._trigger_shortcut("strike")
	_expect(is_equal_approx(wolf_health_before - player.wolf_health, 9.18),
		"The aim preview matches a landed bolt")
	_expect(game.field._effects.back().readout == "−9.18" and not game.field_feed.visible, "Attack feedback retains the precision of the estimate")
	player.mana = 0.0
	player.counter_left = 1.0
	game._sync_field()
	_expect(not player.can_counter() and game.guide.text.contains("MP"), "Low mana explains why a counter is blocked")


func _test_physical_damage_hud(game: Game) -> void:
	var trials := [
		{ "weapon": Encounter.Weapon.GREATSWORD, "special": false, "distance": 1.0, "charge": 100.0, "damage": 10.8 },
		{ "weapon": Encounter.Weapon.GREATSWORD, "special": true, "distance": 1.3, "charge": 70.0, "damage": 13.6 },
		{ "weapon": Encounter.Weapon.BOW, "special": false, "distance": 3.5, "charge": 100.0, "damage": 7.65 },
		{ "weapon": Encounter.Weapon.BOW, "special": true, "distance": 4.8, "charge": 100.0, "damage": 12.35 },
	]
	for trial: Dictionary in trials:
		game.people = Game.People.new()
		game.selected_weapon = trial.weapon
		game.start_forest()
		var player := game.encounter
		player.player = Vector2(680.0, 350.0)
		player.wolf = player.player + Vector2(float(trial.distance) * Arena.UNIT, 0.0)
		game._draw_weapon()
		game._try_engage_wolf()
		player.charge = trial.charge
		if player.charge < Encounter.MAX_CHARGE:
			player.phase = Encounter.Phase.FOLLOW
			player.remaining = Encounter.CHOICE_SECONDS
		game._sync_field()
		game._trigger_shortcut("heavy" if trial.special else "normal")
		game._trigger_shortcut("part0")
		var attack := player.attack_name(trial.special)
		var expected := Encounter.fmt_skill_value(trial.damage)
		_expect(game.guide.text.contains("%s 點物理傷害" % expected), "%s shows adjusted damage" % attack)
		_expect(not game.guide.text.contains("面板物攻"), "%s starts with details collapsed" % attack)
		game._trigger_shortcut("damage_details")
		_expect(game.guide.text.contains("面板物攻") and game.guide.text.contains("距離"), "%s explains damage" % attack)
		player._rng.seed = 51
		var health_before := player.wolf_health
		game._trigger_shortcut("strike")
		_expect(is_equal_approx(health_before - player.wolf_health, trial.damage), "%s preview matches the hit" % attack)
		_expect(game.field._effects.back().readout == "−" + expected and not game.field_feed.visible, "%s feedback matches the preview" % attack)

	var player := game.encounter
	player.counter_left = 1.0
	game._sync_field()
	_expect(game.action_buttons[0].disabled and not player.can_counter() and game.phase_line.text == "反擊受阻",
		"Out-of-reach counters have no active prompt")
	player.wolf = player.player + Vector2(3.5 * Arena.UNIT, 0.0)
	game._sync_field()
	_expect(game.guide.text.contains("命中預估　7 點") and not game.action_buttons[0].disabled and player.can_counter(),
		"Counterattack previews 70 percent of starter bow panel attack")
	var health_before := player.wolf_health
	game._trigger_shortcut("counter")
	_expect(is_equal_approx(health_before - player.wolf_health, 7.0), "Counterattack matches its estimate at zero charge")


func _test_field_feedback(game: Game) -> void:
	game.people = Game.People.new()
	game.selected_weapon = Encounter.Weapon.GREATSWORD
	game.start_forest()
	var player := game.encounter
	_expect(not game.field_feed.visible and game.guide.text.contains("尋找野狼"), "Exploration starts with one objective and no empty log")
	player.player = Vector2(680, 350)
	player.wolf = player.player + Vector2(Arena.UNIT, 0)
	game._sync_field()
	game._try_engage_wolf()
	game._sync_field()
	_expect(game.guide.text.contains("備好武器") and not game.field_feed.visible, "Blocked actions do not enter combat history")
	game._draw_weapon()
	game._try_engage_wolf()
	game._sync_field()
	_expect(player.in_battle and not game.field_feed.visible and game._action_warning.is_empty(), "Drawing and engaging clear the warning")
	player.wolf_state = Encounter.Wolf.HOSTILE
	player._hurt_player(8.0, "bite")
	_expect(game.field._effects.back().readout == "−8" and not game.field_feed.visible,
		"Damage appears only beside the affected character")
	player.enemy.start_windup(player.enemy.data.close_attack)
	game._sync_field()
	_expect(not game.field_feed.visible and game.field._wolf_activity().contains("快咬"),
		"Windup appears only overhead")
	player.sheath()
	game._sync_field()
	_expect(game.guide.text.contains("無法收起") and not game.field_feed.visible, "Failed sheath stays in the controls")
	game._warning_until = 0
	game._sync_field()
	_expect(game._action_warning.is_empty(), "Action warnings expire")
	for trial in [["blocked", "格擋"], ["ward_hit", "魔力防禦"], ["dodge_fail", "閃避失敗"]]:
		player._hurt_player(4.8, trial[0])
		_expect(game.field._effects.back().readout == trial[1] + " −4.8" and not game.field_feed.visible,
			"Defensive outcome and damage share a single readout")
	player.bleed_stacks = 2
	player._hurt_player(4.0, "bleed")
	game._sync_field()
	_expect(game.bleed_status.visible and game.bleed_status.text == "流血 ×2" and not game.field_feed.visible
		and game.field._effects.back().readout == "流血 −4", "Bleed stacks stay beside health without a log")
	player.bleed_stacks = 0
	player._damage_wolf(1.0, "normal", "普通攻擊", "身體", "頭部")
	game._sync_field()
	_expect(not game.bleed_status.visible and game.field_feed.visible and game.field_feed.text.contains("身體"),
		"Expired bleed disappears and an off-target hit identifies the actual location")
	game._step_notice(Game.NOTICE_SECONDS - Game.NOTICE_FADE * 0.5)
	_expect(is_equal_approx(game.field_feed.modulate.a, 0.5), "Field notice fades on real time")
	player.guard_left = 0.1
	player._step_guard(0.2)
	_expect(game.field_feed.text.contains("保留") and game.field_feed.modulate.a == 1.0, "Empty guard replaces the fading notice")
	game._step_notice(Game.NOTICE_SECONDS)
	_expect(not game.field_feed.visible and game.field_feed.text.is_empty(), "Old notices fully clear")
	player._damage_wolf(Encounter.WOLF_MAX_HP, "normal", "普通攻擊", "身體")
	game._sync_field()
	_expect(not game.field_feed.visible and game.choice_bar.visible, "Defeat shows only the exit timer")
	player.step(Encounter.DISENGAGE_SECONDS)
	game._sync_field()
	_expect(not game.field_feed.visible and game._pickups.rows.size() == 1
		and game._pickups.rows[0].id == &"wolf_fang" and game._pickups.rows[0].amount == 1
		and game.phase_line.text.contains("回營地"),
		"Loot appears once alongside return instructions")
	game._pickups._process(4.0)
	_expect(game._pickups.rows.is_empty() and game.phase_line.text.contains("回營地"), "Return objective persists")
	player.player = Arena.CAMP
	game._sync_field()
	_expect(game.phase_line.text == "交付委託" and not game.action_buttons[0].disabled, "Camp arrival replaces travel instructions")


func _test_weapon_affixes(game: Game) -> void:
	var hero := Encounter.new(Encounter.Weapon.STAFF)
	_expect(hero.mana == 26 and hero.max_mana == 26, "Starter staff starts full")
	var bag := hero.loadout.first_bag_space()
	hero.move_equipment(Gear.Slot.WEAPON, bag)
	_expect(hero.mana == 20 and hero.max_mana == 20, "Unarmed mana clamps to base")
	hero.move_equipment(bag, Gear.Slot.WEAPON)
	_expect(hero.mana == 20 and hero.max_mana == 26, "No free mana on re-equip")
	var plain := hero.loadout.store(Gear.Item.new("測試法杖", Gear.Slot.WEAPON, {}, Encounter.Weapon.STAFF, 50))
	hero.move_equipment(plain, Gear.Slot.WEAPON)
	_expect(hero.max_mana == 20, "A plain staff has no mana bonus")
	var cases := [
		{ "weapon": Encounter.Weapon.GREATSWORD, "label": "武器物攻", "bonus": "+5", "physical": "8.58（+7.36）", "magic": "8.97（+2.6）" },
		{ "weapon": Encounter.Weapon.BOW, "label": "武器物攻", "bonus": "+3", "physical": "8.58（+5.36）", "magic": "8.97（+2.6）" },
		{ "weapon": Encounter.Weapon.STAFF, "label": "武器魔攻", "bonus": "+5", "physical": "8.58（+2.36）", "magic": "8.97（+7.6）" },
	]
	for test: Dictionary in cases:
		game.people = Game.People.new()
		game.selected_weapon = test.weapon
		game.start_forest()
		var player := game.encounter
		_expect(player.loadout.bag_used() == 0, "The starter backpack is empty")
		for cell in range(Gear.Slot.HEAD, Gear.BAG_START):
			_expect(player.loadout.item_at(cell) == null, "Only the chosen weapon is equipped at the start")
		player.strength_points = 12
		player.intelligence_points = 12
		player.equipment_strength_bonus = 3.0
		player.equipment_intelligence_bonus = 4.0
		player.equipment_physical_attack += 2.0
		player.equipment_magic_attack += 2.0
		player.durability = 37
		game._toggle_inventory()
		var inventory := game._inventory
		_expect(inventory._detail_stats.text.contains("%s\t%s" % [test.label, test.bonus]),
			"Starter %s shows its own attack bonus with attribute points and extra equipment attack" % player.weapon_name())
		_expect(inventory._profile_values[&"physical"].text + inventory._bonuses[&"physical"].text == test.physical
			and inventory._profile_values[&"magic"].text + inventory._bonuses[&"magic"].text == test.magic,
			"The character column separates invested attack from direct and attribute-derived equipment bonuses")
		_expect(inventory._profile_values[&"strength"].text + inventory._bonuses[&"strength"].text == "14.16（+3）"
			and inventory._profile_values[&"intelligence"].text + inventory._bonuses[&"intelligence"].text == "14.16（+4）",
			"Strength and intelligence also separate their equipment bonuses")
		_expect(inventory._detail_stats.text.contains("武器耐久\t37 / 50"), "The equipped weapon displays its current durability")
		player.health = 63.5
		player.charge = 55.5
		if player.weapon == Encounter.Weapon.STAFF:
			_expect(inventory._detail_stats.text.contains("MP 上限\t+6"), "Staff mana affix")
			player.mana = 23.79
		game._sync_field()
		var mana_expected := "23.7 / 26" if player.weapon == Encounter.Weapon.STAFF else "20 / 20"
		_expect(inventory._profile_values[&"health"].text + inventory._bonuses[&"health"].text == "63.5 / 100"
			and inventory._profile_values[&"mana"].text == mana_expected
			and inventory._profile_values[&"charge"].text == "55.5 / 100"
			and inventory._profile_values[&"durability"].text == "37 / 50",
			"The open character column updates HP, MP, action and durability")


func _test_equipment_controls(game: Game) -> void:
	game.people = Game.People.new()
	game.selected_weapon = Encounter.Weapon.GREATSWORD
	game.start_forest()
	var player := game.encounter
	var loadout := player.loadout
	var staff_loadout := Encounter.new(Encounter.Weapon.STAFF).loadout
	var carried_staff := loadout.store(staff_loadout.item_at(Gear.Slot.WEAPON))
	var carried_vest := loadout.store(Gear.Item.new("測試護甲", Gear.Slot.TORSO, {Gear.Stat.MAX_HEALTH: 6.0}))
	var carried_ring := loadout.store(Gear.Item.new("測試戒指一", Gear.Slot.RING_ONE, {Gear.Stat.STRENGTH: 2.0}))
	var other_ring := loadout.store(Gear.Item.new("測試戒指二", Gear.Slot.RING_ONE, {Gear.Stat.MAX_HEALTH: 3.0}))
	game._toggle_inventory()
	await process_frame
	var inventory := game._inventory
	_expect(inventory._cells.size() == Gear.BAG_START + 10, "The backpack has ten cells")
	_expect(carried_staff >= 0 and carried_vest >= 0 and carried_ring >= 0 and other_ring >= 0,
		"The backpack accepts weapons, clothing and accessories")
	if carried_staff < 0 or carried_vest < 0 or carried_ring < 0 or other_ring < 0:
		return
	player.health = 80.0
	player.durability = 31
	player.weapon_draw_cooldown = 4.0
	_double_click(inventory._cells[carried_vest])
	_expect(loadout.item_at(Gear.Slot.TORSO) != null and loadout.item_at(carried_vest) == null,
		"Double-clicking a vest equips it")
	_expect(is_equal_approx(player.max_health, 106.0) and is_equal_approx(player.health, 84.8),
		"Clothing changes maximum HP while keeping the current health percentage")
	_expect(inventory._profile_values[&"health"].text + inventory._bonuses[&"health"].text == "84.8 / 106（+6）",
		"The equipment contribution appears beside the actual maximum HP")
	await _drag_item(inventory._cells[carried_ring], inventory._cells[Gear.Slot.RING_TWO])
	_expect(loadout.item_at(Gear.Slot.RING_TWO) != null and player.equipment_strength_bonus == 2.0,
		"Dragging a ring to either ring slot applies its bonus")
	_double_click(inventory._cells[other_ring])
	_expect(loadout.item_at(Gear.Slot.RING_ONE) != null and loadout.item_at(Gear.Slot.RING_TWO) != null,
		"Double-clicking the other ring fills the free slot")
	await _drag_item(inventory._cells[Gear.Slot.TORSO], inventory._cells[Gear.Slot.WEAPON])
	_expect(loadout.item_at(Gear.Slot.TORSO) != null and player.weapon == Encounter.Weapon.GREATSWORD,
		"An incompatible drag leaves both equipment slots intact")
	await _drag_item(inventory._cells[carried_staff], inventory._figure)
	_expect(player.weapon == Encounter.Weapon.STAFF and game._mana_row.visible and game._weapon_label.text == "法杖",
		"Dropping a staff on the figure equips it and updates the field HUD")
	_expect(player.max_mana == 26.0 and player.mana == 20 and player.weapon_draw_cooldown == 4.0 and not player.weapon_drawn,
		"Switching weapons activates their combat resources and preserves draw cooldown")
	player.mana = 17.0
	_double_click(inventory._cells[carried_staff])
	_expect(player.weapon == Encounter.Weapon.GREATSWORD and player.durability == 31 and game._mana_row.visible and player.max_mana == 20 and player.mana == 17,
		"The swapped weapon retains its individual durability")
	_double_click(inventory._cells[carried_staff])
	_expect(player.weapon == Encounter.Weapon.STAFF and player.mana == 17.0, "Swapping a staff cannot refill mana")
	var freed_cell := loadout.first_bag_space()
	_double_click(inventory._cells[Gear.Slot.WEAPON])
	_expect(not player.has_weapon() and player.durability == 0 and not player.draw_weapon()
		and not player.has_attack(true) and loadout.item_at(freed_cell) != null,
		"Removing the weapon leaves a functional unarmed state")
	_expect(inventory._bonuses[&"magic"].text.is_empty(), "Removing the staff clears its magic bonus")
	_double_click(inventory._cells[freed_cell])
	_expect(player.weapon == Encounter.Weapon.STAFF and player.mana == 17.0, "Re-equipping a weapon restores its state")
	for cell in range(Gear.BAG_START, Gear.CELL_COUNT):
		if loadout.item_at(cell) == null:
			loadout.store(Gear.Item.new("備用兜帽", Gear.Slot.HEAD))
	inventory._refresh()
	_double_click(inventory._cells[Gear.Slot.TORSO])
	_expect(loadout.item_at(Gear.Slot.TORSO) != null and loadout.bag_used() == 10,
		"A full backpack prevents removing equipment without losing items")
	player._enter_battle(false)
	_expect(not player.move_equipment(carried_staff, Gear.Slot.WEAPON), "Equipment changes are blocked during combat")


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
	_expect(root.gui_is_dragging(), "Moving a pressed item starts a native drag")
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


func _mouse_button(at: Vector2, pressed: bool, double_click := false) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	event.double_click = double_click
	root.push_input(event, true)


func _test_inventory(game: Game) -> void:
	game.people = Game.People.new()
	game.selected_weapon = Encounter.Weapon.STAFF
	game.start_forest()
	var player := game.encounter
	_expect(game.view.find_child("FieldObjective", true, false) == null, "The field has no top-right objective overlay")
	game._toggle_inventory()
	_expect(game._inventory.visible and not player.quest_ready,
		"Inventory shows equipped gear before any quest item is earned")
	for key in [&"strength", &"vitality", &"agility", &"intelligence", &"spirit"]:
		_expect(game._inventory._profile_values[key].text == "1", "Each starting attribute displays one: %s" % key)
		_expect(not game._inventory._profile_values[key].tooltip_text.contains("待接入"), "No internal attribute note: %s" % key)
	_expect(game._inventory._detail_title.text == "新手法杖" and game._inventory._detail_stats.text.contains("武器耐久\t50 / 50"),
		"Inventory shows the selected weapon and actual durability")
	game._terrain_clicked(player.player - Vector2(50, 0))
	_expect(player.current_route().is_empty(), "An open inventory prevents clicks from moving the player")
	player._enter_battle(false)
	game._sync_field()
	_expect(game._inventory.visible and not game._inventory_button.disabled,
		"Entering combat leaves the inventory open")
	game._toggle_inventory()
	game._toggle_inventory()
	_expect(game._inventory.visible, "Inventory can be reopened during combat")
	player._damage_wolf(Encounter.WOLF_MAX_HP, "magic_bolt", "魔力彈", "身體")
	player.step(Encounter.DISENGAGE_SECONDS)
	game._sync_field()
	game._toggle_inventory()
	_expect(player.quest_ready, "A defeated wolf grants one quest tooth after disengagement")
	player.player = Arena.CAMP
	game._try_report()
	_expect(game.screen == "report" and not player.quest_ready, "Turning the quest in consumes the item")


func _has_label(view: Control, text: String) -> bool:
	for label: Label in view.find_children("*", "Label", true, false):
		if label.text == text:
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
