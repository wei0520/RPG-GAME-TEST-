extends SceneTree

const Encounter = preload("res://戰鬥與讀條.gd")
const Arena = preload("res://戰場座標與路徑.gd")

var failures: Array[String] = []


func _initialize() -> void:
	var sword := _encounter(1.3)
	sword.strength_points = 30
	_expect_near(sword.attack_base_damage(false), 16.275, "Strength scales sword")
	_expect_near(sword.attack_damage_at(1.0, 70, true), 20.275 * .85 * .9, "Heavy scales before modifiers")
	_expect_near(sword.counter_damage(), 16.275 * .7, "Sword counter scales")
	var bow := _encounter(3.5, Encounter.Weapon.BOW)
	bow.equipment_physical_attack += 5
	_expect_near(bow.attack_damage_at(3.5, 100, false), 15 * .9 * .85, "Bow equipment scales before range")
	_expect_near(bow.attack_damage_at(4.8, 100, true), 19 * .95, "Snipe scales")
	var mage := _encounter(4, Encounter.Weapon.STAFF)
	mage.equipment_magic_attack += 3
	_expect_near(mage.attack_damage_at(4, 70, true), 15 * .85 * .9, "Magic scales")
	_expect_near(mage.counter_damage(), 15 * .7 * .9, "Magic counter scales")
	_test_move_cost_formula()
	_test_walk_at_modified_cost()
	var wolf_test := _encounter(1.0)
	wolf_test.step(3.1)
	_expect_near(wolf_test.wolf_charge, 50.0, "Wolf charges halfway in 3.1 seconds")
	wolf_test.step(3.1)
	_expect_near(wolf_test.wolf_charge, 100.0, "Wolf fully charges in 6.2 seconds")
	_test_wolf_pursuit_cost()
	_test_walk_and_follow_up()
	_test_follow_threshold()
	_test_walk_interrupted()
	_test_walk_around_wall()
	_test_last_bleed_tick()
	_test_bleed_refresh()
	_test_attack_at_arrival()
	_test_timeout_when_hit()
	_test_guard_at_pounce_distance()
	_test_guard_impact_timing()
	_test_shared_defense_expiry()
	_test_magic_bolt_uses_current_panel()
	_test_counter_uses_current_panel()
	_test_timeout_kill_and_disengage()
	for failure in failures:
		push_error(failure)
	print("Combat regression: %d failed" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _encounter(wolf_distance: float, weapon := Encounter.Weapon.GREATSWORD) -> Encounter:
	var game := Encounter.new(weapon)
	game.player = Vector2(136, 400)
	game.wolf = game.player + Vector2(wolf_distance * Arena.UNIT, 0)
	game.wolf_state = Encounter.Wolf.HOSTILE
	game.in_battle = true
	game.weapon_drawn = true
	game._rng.seed = 74
	return game


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _expect_near(actual: float, expected: float, label: String) -> void:
	_expect(absf(actual - expected) < 0.002,
		"%s: %.4f, expected %.4f" % [label, actual, expected])


func _test_move_cost_formula() -> void:
	var agile := _encounter(1.0, Encounter.Weapon.BOW)
	_expect_near(agile.dodge_chance(), .45, "Starting dodge")
	agile.agility += Encounter.effective_investment(30)
	_expect_near(agile.dodge_chance(), .59562, "Agility affects dodge")
	agile.dodge_unbalanced = true
	_expect_near(agile.dodge_chance(), .54562, "Unbalanced penalty")
	agile.agility = 51
	_expect_near(agile.dodge_chance(), .575, "Half bonus while unbalanced")
	_expect_near(Encounter.new(Encounter.Weapon.GREATSWORD).player_move_cost_per_unit(), 30.0, "Greatsword movement cost")
	_expect_near(Encounter.new(Encounter.Weapon.BOW).player_move_cost_per_unit(), 25.0, "Basic bow movement cost")
	_expect_near(Encounter.new(Encounter.Weapon.STAFF).player_move_cost_per_unit(), 25.0, "Basic staff movement cost")
	_expect_near(Encounter.move_cost_per_unit(25.0, 8.0, 1.2), 25.9965, "Effective agility 8 with a greatsword")
	_expect_near(Encounter.move_cost_per_unit(25.0, 8.0, 1.2, 0.9), 23.3969, "Apply a 10 percent talent discount")
	_expect_near(Encounter.move_cost_per_unit(22.0, 1.0, 0.0), 5.0, "Wolf respects minimum cost")
	_expect_near(Encounter.move_cost_per_unit(25.0, 0.0, 1.2), 30.0, "Effective agility has a minimum of one")
	_expect_near(Encounter.move_cost_per_unit(25.0, 1.0, 10.0), 100.0, "Apply the maximum cost per unit")
	for weapon in [Encounter.Weapon.GREATSWORD, Encounter.Weapon.BOW, Encounter.Weapon.STAFF]:
		var game := _encounter(2.0, weapon)
		var points := 165 if weapon == Encounter.Weapon.GREATSWORD else 134
		game.agility = 1.0 + Encounter.effective_investment(points - 1)
		_expect(game.player_move_cost_per_unit() > 5.0, "Movement cost still decreases before the floor")
		game.agility = 1.0 + Encounter.effective_investment(points)
		_expect_near(game.player_move_cost_per_unit(), 5.0, "High agility reaches the 5-point floor")


func _test_walk_at_modified_cost() -> void:
	var game := _encounter(4.0)
	game.agility = 8.0
	game.move_talent_multiplier = 0.9
	var destination := game.player + Vector2(Arena.UNIT, 0.0)
	game.choose_move()
	_expect_near(game.cost_of(game.plan_path(destination)), 23.3969, "Route preview uses the effective cost")
	_expect(game.commit_move(destination), "Modified-cost walk can commit")
	game.step(0.16)
	_expect_near(game.charge, 90.6412, "Spend the modified cost for only 0.4 unit")
	game.agility = 1.0
	game.step(0.24)
	_expect_near(game.charge, 76.6031, "Walking uses the same rate that was accepted at departure")


func _test_wolf_pursuit_cost() -> void:
	var game := _encounter(1.96)
	game.wolf_charge = 100.0
	game.enemy.start_pursuit(game.player)
	game.step(1.0 / 3.0)
	_expect_near(game.find_distance(), 0.96, "Wolf pursues for one unit")
	_expect_near(game.wolf_charge, 78.0, "One unit of wolf pursuit costs 22 charge")


func _test_walk_and_follow_up() -> void:
	var game := _encounter(2.4)
	game.choose_move()
	game.step(2.0)
	_expect(game.commit_move(game.player + Vector2(Arena.UNIT, 0)), "Valid walk should commit")
	_expect_near(game.charge, 100.0, "Selecting a destination doesn't spend charge")
	game.step(0.16)
	_expect_near(game.charge, 88.0, "Walking 0.4 unit spends 12 charge")
	_expect_near(game.last_move_distance, 0.4, "Display actual distance while walking")
	game.step(0.24)
	_expect_near(game.charge, 70.0, "Walking 1 unit spends 30 charge")
	_expect_near(game.remaining, 3.0, "Walking pauses the shared choice timer")
	_expect(game.attack_block_reason_at(game.player, 65.0, true).is_empty(),
		"65 charge now allows a follow-up")
	_expect(game.choose_attack(true), "70 charge allows a follow-up heavy attack")
	game.choose_part(Encounter.Parts.BODY)
	_expect(game.finish_attack(), "Legal heavy attack should fire")
	_expect_near(game.wolf_health, 61.4, "70-charge heavy damage at 1.4 units")
	_expect_near(game.charge, 0.0, "An attack clears charge")


func _test_follow_threshold() -> void:
	for weapon in [Encounter.Weapon.GREATSWORD, Encounter.Weapon.BOW, Encounter.Weapon.STAFF]:
		var distance := 40.0 / 30.0 if weapon == Encounter.Weapon.GREATSWORD else 1.6
		var game := _encounter(distance + 1.0, weapon)
		game.choose_move()
		_expect(game.commit_move(game.player + Vector2(distance * Arena.UNIT, 0)), "Walk to follow-up boundary")
		game.step(0.7)
		_expect_near(game.charge, 60.0, "Walking spends exactly 40 charge")
		var special: bool = weapon == Encounter.Weapon.STAFF
		_expect(not game.attack_block_reason_at(game.player, 59.9, special).is_empty(), "59.9 blocks follow-up")
		if weapon == Encounter.Weapon.BOW:
			_expect(not game.can_attack(true), "Snipe still requires standing at full charge")
		elif weapon == Encounter.Weapon.GREATSWORD:
			_expect(game.can_attack(true), "Heavy can follow movement at 60")
		_expect(game.choose_attack(special), "60 permits a follow-up")


func _test_walk_interrupted() -> void:
	var game := _encounter(4.0)
	game.choose_move()
	_expect(game.commit_move(game.player + Vector2(Arena.UNIT, 0)), "Initial route passable")
	game.step(0.16)
	game.wolf = game.player + Vector2(0.72 * Arena.UNIT, 0)
	game.step(0.05)
	_expect_near(game.last_move_distance, 0.4, "Interruption retains distance already walked")
	_expect_near(game.last_move_cost, 12.0, "Interruption retains cost already spent")
	_expect_near(game.charge, 88.0, "Interruption does not charge the unwalked route")


func _test_last_bleed_tick() -> void:
	for health_cap: float in [100.0, 171.25]:
		var game := _encounter(4.0)
		game.max_health = health_cap
		game.health = health_cap
		game.wolf_state = Encounter.Wolf.DOWN
		game.bleed_stacks = 1
		game._bleed_tick = 1.0
		game._bleed_end = 3.0
		for second in range(1, 4):
			game.step(1.0)
			_expect_near(game.health, health_cap * (1.0 - .02 * second),
				"Bleed at second %s with %s maximum HP" % [second, health_cap])
		_expect(game.bleed_stacks == 0, "Bleed expires after its last tick")


func _test_walk_around_wall() -> void:
	var game := _encounter(4.0)
	game.player = Vector2(343, 198)
	game.wolf = Vector2(650, 231)
	var destination := Vector2(439, 198)
	var route := game.plan_path(destination)
	var distance := Arena.length(route, game.player) / Arena.UNIT
	_expect(route.size() > 1, "A blocked line uses the route around the wall")
	game.choose_move()
	_expect(game.commit_move(destination), "Walk around the wall fits the charge budget")
	for _tick in range(120):
		if game.phase != Encounter.Phase.WALK:
			break
		game.step(1.0 / 120.0)
	_expect(game.player.is_equal_approx(destination), "Small walk ticks arrive without sticking at a corner")
	_expect_near(game.last_move_distance, distance, "Track both turns of the wall detour")
	_expect_near(game.charge, 100.0 - distance * 30.0, "Charge only the real greatsword detour cost")


func _test_bleed_refresh() -> void:
	var game := _encounter(4.0)
	game.wolf_state = Encounter.Wolf.DOWN
	game.bleed_stacks = 1
	game._bleed_tick = 1.0
	game._bleed_end = 3.0
	game.step(1.5)
	game.bleed_stacks += 1
	game._bleed_end = 4.5
	game.step(3.0)
	_expect_near(game.health, 86.0, "Refresh stacks and preserves the original tick cadence")
	_expect(game.bleed_stacks == 0, "Refreshed bleed also expires")


func _test_attack_at_arrival() -> void:
	var game := _encounter(1.0)
	game.enemy.start_windup(game.enemy.data.close_attack)
	game.windup = 0.08
	game.choose_move()
	_expect(game.commit_move(game.player - Vector2(0.2 * Arena.UNIT, 0)), "Can dodge away by walking")
	game.step(0.08)
	_expect_near(game.find_distance(), 1.2, "Step reaches destination before hit test")
	_expect_near(game.health, 100.0, "A bite due at arrival uses the new position")


func _test_guard_at_pounce_distance() -> void:
	var game := _encounter(2.0)
	game.enemy.start_windup(game.enemy.data.far_attack)
	game.windup = 0.25
	game.durability = 1
	_expect(game.begin_guard(), "Can block with the final durability point")
	game.step(0.25)
	_expect_near(game.health, 91.6, "The final point still blocks physical damage")
	_expect(game.durability == 0, "The block consumes the final point")
	_expect_near(game.find_distance(), 1.0, "Pounce approaches after damage")
	_expect_near(game.counter_left, 0.0, "Pounce must not grant retroactive counter range")


func _test_guard_impact_timing() -> void:
	const GUARD_END := 0.058
	for frame_rate: int in [30, 60, 120]:
		for hit_time: float in [0.043, GUARD_END, 0.073]:
			var label := "%d FPS, bite at %.3f" % [frame_rate, hit_time]
			var game := _encounter(1.0)
			_expect(game.begin_guard(), "%s: can start block" % label)
			game.guard_left = GUARD_END
			game.enemy.start_windup(game.enemy.data.close_attack)
			game.windup = hit_time
			var impacts: Array[Dictionary] = []
			var record_hit := func(kind: String, _from: Vector2, _to: Vector2, _amount: float) -> void:
				impacts.append({"kind": kind, "time": game._clock, "charge": game.charge})
			game.impact.connect(record_hit)
			for _frame in range(roundi(0.1 * frame_rate)):
				game.step(1.0 / frame_rate)
			game.impact.disconnect(record_hit)
			_expect(impacts.size() == 1, "%s: exactly one bite resolved" % label)
			if impacts.size() != 1:
				continue
			var should_block := hit_time <= GUARD_END
			_expect(impacts[0].kind == ("blocked" if should_block else "bite"), "%s: correct defense outcome" % label)
			_expect_near(game.health, 95.2 if should_block else 92.0, "%s: health" % label)
			_expect(game.durability == (49 if should_block else 50), "%s: durability" % label)
			_expect_near(game.guard_left, 0.0, "%s: block expires" % label)
			if should_block:
				_expect_near(impacts[0].time, hit_time, "%s: guarded hit resolves at impact time" % label)
				_expect_near(impacts[0].charge, 0.0, "%s: hit clears charge" % label)
			else:
				_expect_near(game.charge, 71.05, "%s: empty block costs 30, then charge resumes" % label)


func _test_shared_defense_expiry() -> void:
	for weapon: Encounter.Weapon in [Encounter.Weapon.BOW, Encounter.Weapon.STAFF]:
		var game := _encounter(1.0, weapon)
		var label := game.defense_name()
		_expect(game.begin_guard(), "%s: can start defense" % label)
		game.guard_left = 0.0005
		game.enemy.start_windup(game.enemy.data.close_attack)
		game.windup = 0.0005
		game.step(1.0 / 60.0)
		_expect(game.durability == 49, "%s: a hit at the end still spends durability" % label)
		_expect_near(game.guard_left, 0.0, "%s: defense ends after the hit" % label)
		_expect(game.charge < 1.0, "%s: the hit resets charge" % label)
		if weapon == Encounter.Weapon.STAFF:
			_expect_near(game.health, 94.4, "Ward reduces bite damage at expiry")
			_expect_near(game.mana, 23.0, "Ward spends three MP at activation")


func _test_magic_bolt_uses_current_panel() -> void:
	var starter := _encounter(3.5, Encounter.Weapon.STAFF)
	_expect_magic_bolt_damage(starter, 12.0, "Starter bolt at full charge and full distance multiplier")

	var veteran := _encounter(3.5, Encounter.Weapon.STAFF)
	veteran.intelligence_points = 58
	_expect_magic_bolt_damage(veteran, 23.036111, "Bolt after investing 58 points in intelligence")

	var moving_staff := _encounter(2.8, Encounter.Weapon.STAFF)
	moving_staff.intelligence_points = 58
	moving_staff.equipment_intelligence_bonus = 3.0
	moving_staff.equipment_magic_attack += 2.0
	moving_staff.choose_move()
	_expect(moving_staff.commit_move(moving_staff.player - Vector2(1.2 * Arena.UNIT, 0.0)),
		"Staff can step back 1.2 units")
	moving_staff.step(0.48)
	_expect_near(moving_staff.charge, 70.0, "Staff retains 70 charge after stepping")
	_expect_near(moving_staff.find_distance(), 4.0, "Staff finishes four units away")
	_expect_magic_bolt_damage(moving_staff, 19.496875, "Equipment, charge and distance affect the same bolt")


func _expect_magic_bolt_damage(game: Encounter, expected: float, label: String) -> void:
	game._rng.seed = 51
	var health_before := game.wolf_health
	var mana_before := game.mana
	_expect(game.choose_attack(true), "%s: can aim" % label)
	game.choose_part(Encounter.Parts.BODY)
	_expect(game.finish_attack(), "%s: can fire" % label)
	_expect_near(health_before - game.wolf_health, expected, "%s: damage" % label)
	_expect_near(mana_before - game.mana, Encounter.MAGIC_BOLT_COST, "%s: MP spent" % label)
	_expect_near(game.charge, 0.0, "%s: charge cleared" % label)


func _test_counter_uses_current_panel() -> void:
	var starting_damage: Array[float] = [8.4, 7.0, 4.2]
	var level_twenty_damage: Array[float] = [14.580222, 13.180222, 8.062639]
	for weapon: Encounter.Weapon in [Encounter.Weapon.GREATSWORD, Encounter.Weapon.BOW, Encounter.Weapon.STAFF]:
		for points: int in [0, 58]:
			var game := _encounter(1.0, weapon)
			if weapon == Encounter.Weapon.STAFF:
				game.intelligence_points = points
			else:
				game.strength_points = points
			game.charge = 0.0
			game.counter_left = 1.0
			var mana_before := game.mana
			var label := "%s counter with %d attack points" % [game.weapon_name(), points]
			_expect(game.counterattack(), "%s can fire at zero charge" % label)
			var expected := starting_damage[weapon] if points == 0 else level_twenty_damage[weapon]
			_expect_near(Encounter.WOLF_MAX_HP - game.wolf_health, expected, label)
			_expect(game.durability == 49, "%s spends one durability" % label)
			if weapon == Encounter.Weapon.STAFF:
				_expect_near(mana_before - game.mana, Encounter.MAGIC_BOLT_COST, "%s spends MP" % label)

	for trial in [[3.5, 0, 4.2], [4.5, 0, 3.78], [4.0, 70, 6.426], [3.5, 100, 8.4]]:
		var caster := _encounter(trial[0], Encounter.Weapon.STAFF)
		caster.counter_left = 1.0
		caster.charge = trial[1]
		_expect_near(caster.counter_damage(), trial[2], "Staff counter preview")
		_expect(caster.counterattack(), "Staff counter fires")
		_expect_near(Encounter.WOLF_MAX_HP - caster.wolf_health, trial[2], "Staff counter impact")

	var staff := _encounter(4.2, Encounter.Weapon.STAFF)
	staff.charge = 0.0
	staff.counter_left = 1.0
	staff.intelligence_points = 58
	staff.equipment_intelligence_bonus = 3.0
	staff.equipment_magic_attack += 2.0
	_expect(staff.counterattack(), "Staff can counter within its reach")
	_expect_near(Encounter.WOLF_MAX_HP - staff.wolf_health, 17.840278 * .5 * .9,
		"Counter includes equipment intelligence and direct magic attack at release")


func _test_timeout_when_hit() -> void:
	for lethal in [false, true]:
		var game := _encounter(1.0)
		var impacts: Array[String] = []
		game.impact.connect(func(kind: String, _from: Vector2, _to: Vector2, _amount: float):
			impacts.append(kind))
		game.health = 8.0 if lethal else 100.0
		game.enemy.start_windup(game.enemy.data.close_attack)
		game.windup = 0.2
		_expect(game.choose_attack(false), "Can aim before the wolf's first hit")
		game.choose_part(Encounter.Parts.BODY)
		game.remaining = 0.8
		game.step(0.8)
		if lethal:
			_expect(impacts == ["bite"] and game.defeated, "A lethal hit cancels the simultaneous attack")
			_expect(game.durability == 50 and game.charge == 100.0, "Cancellation spends no attack resources")
		else:
			_expect(impacts == ["bite", "attack"], "A nonlethal hit resolves before the legal timed attack")


func _test_timeout_kill_and_disengage() -> void:
	var game := _encounter(1.4)
	game.wolf_health = 1.0
	_expect(game.choose_attack(false), "Can aim at wolf")
	game.choose_part(Encounter.Parts.BODY)
	game.remaining = 0.5
	game.step(0.5)
	_expect(game.wolf_state == Encounter.Wolf.DOWN, "Legal selected attack fires at timeout")
	_expect_near(game.disengage_time_left(), 1.5, "Disengage begins at the killing blow")
	game.step(1.49)
	_expect(game.in_battle, "Disengage remains active until 1.5 seconds")
	game.step(0.01)
	_expect(not game.in_battle and game.quest_ready, "Disengage finishes and quest can be reported")
