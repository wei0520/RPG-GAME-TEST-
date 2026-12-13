extends SceneTree

const Battle = preload("res://戰鬥與讀條.gd")
const Monster = preload("res://戰鬥/怪物資料.gd")
const Skills = preload("res://戰鬥/技能資料.gd")
const Field = preload("res://林地探索.gd")
const UNIT := Battle.Arena.UNIT
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_catalog()
	_test_enemy_instance()
	_test_telegraph_and_strike()
	_test_player_skill()
	_test_cooldown()
	_test_retreat()
	print("Combat data regression: %d failed" % failures)
	quit(1 if failures else 0)


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _test_catalog() -> void:
	var book := Skills.new()
	var ids := {}
	for kit: Skills.Kit in [book.sword, book.bow, book.staff]:
		for skill: Skills.Attack in [kit.normal, kit.special, kit.counter]:
			if skill == null:
				continue
			_check(not skill.id.is_empty() and not ids.has(skill.id), "攻擊識別碼不可空白或重複")
			ids[skill.id] = true
			_check(skill.reach > 0 and skill.recharge > 0 and skill.mana_cost >= 0, "射程、回條、耗魔")
			_check(skill.exact_chance >= 0 and skill.exact_chance <= skill.hit_chance and skill.hit_chance <= 1, "命中機率")
	_check(ids.size() == 8 and book.staff.normal == null and book.unarmed.special == null, "五招主動攻擊、三招反擊")
	for guard: Skills.Guard in [book.block, book.dodge, book.ward]:
		_check(not ids.has(guard.id) and guard.duration > 0 and guard.mana_cost >= 0, "防禦資料")
		ids[guard.id] = true
	var profile: Monster = Monster.forest_wolf()
	for skill: Skills.MonsterAttack in [profile.close_attack, profile.far_attack]:
		_check(not ids.has(skill.id) and skill.windup > 0 and skill.recovery > 0 and skill.reach > 0, "怪物攻擊資料")
		ids[skill.id] = true


func _test_enemy_instance() -> void:
	var profile: Monster = Monster.forest_wolf()
	profile.max_hp = 130
	profile.recharge_seconds = 8
	var first := Battle.new(Battle.Weapon.BOW, profile)
	var second := Battle.new(Battle.Weapon.BOW, profile)
	first.enemy.recharge(4.0)
	first.enemy.start_windup(profile.close_attack)
	first.enemy.route.points.append(Vector2.ONE)
	first.wolf_health -= 7
	_check(first.wolf_charge == 50 and first.wolf_health == 123, "自訂怪物生命與回條")
	_check(second.wolf_charge == 0 and second.wolf_health == 130, "共用規格時生命與讀條獨立")
	_check(second.enemy.attack == null and second.enemy.route.points.is_empty(), "出招和路徑獨立")
	_check(Battle.new().enemy.data.max_hp == Battle.WOLF_MAX_HP, "自訂測試不污染預設野狼")


func _test_telegraph_and_strike() -> void:
	var profile: Monster = Monster.forest_wolf()
	profile.bleed_chance = 0.0
	profile.far_chance = 1.0
	profile.physical_attack = 10
	var leap := profile.far_attack
	leap.label = "測試招式"
	leap.reach = 3.0
	leap.hold = 0.25
	leap.windup = 0.5
	leap.rate = 2.0
	leap.advance = 0.5
	var game := Battle.new(Battle.Weapon.GREATSWORD, profile)
	game.player = Vector2(130, 400)
	game.wolf = game.player + Vector2(2.5 * UNIT, 0)
	game.wolf_state = Battle.Wolf.HOSTILE
	game.wolf_charge = Battle.MAX_CHARGE
	var view := Field.new()
	view.model = game
	root.add_child(view)
	game.step(0.1)
	_check(game.enemy.attack == leap and view._wolf_activity() == "蓄勢測試招式", "蓄勢使用技能資料")
	game.step(0.25)
	_check(game.windup == 0.5 and view._wolf_activity() == "準備測試招式", "改名不影響前搖")
	game.step(0.5)
	_check(game.health == game.max_health - 20 and game.enemy.attack == null, "套用物攻倍率且只結算一次")
	_check(is_equal_approx(game.find_distance(), 2.0) and game.recovery == leap.recovery, "招式位移與收招")
	game.enemy.start_windup(profile.close_attack)
	game.step(profile.close_attack.windup)
	_check(game.health == game.max_health - 20, "出手時重新檢查射程")
	view.free()


func _test_player_skill() -> void:
	var game := Battle.new(Battle.Weapon.STAFF)
	var bolt := game.attack_skill(true)
	bolt.label = "測試魔法"
	bolt.terms = Vector2(150, 1)
	bolt.mana_cost = 8
	bolt.exact_chance = 1.0
	bolt.hit_chance = 1.0
	game.wolf = game.player + Vector2(UNIT, 0)
	game.in_battle = true
	game.weapon_drawn = true
	var preview := game.attack_damage_at(1.0, game.charge, true)
	_check(preview == 19 and game.attack_name(true) == bolt.label, "技能係數、固定值與名稱")
	var before := game.mana
	_check(game.choose_attack(true), "魔法可瞄準")
	game.choose_part(Battle.Parts.HEAD)
	_check(game.finish_attack(), "魔法可出手")
	_check(game.wolf_health == game.enemy.data.max_hp - preview and game.mana == before - 8, "預估與實傷、耗魔同步")


func _test_cooldown() -> void:
	var game := Battle.new(Battle.Weapon.BOW)
	game.wolf = game.player + Vector2(UNIT, 0)
	game.in_battle = true
	game.weapon_drawn = true
	var skill := game.attack_skill(true)
	skill.cooldown = 2.0
	game.choose_attack(true)
	game.choose_part(Battle.Parts.BODY)
	_check(game.finish_attack(), "狙擊可出手")
	game.charge = Battle.MAX_CHARGE
	_check(not game.can_attack(true) and game.can_attack(false), "技能獨立冷卻")
	game._update_status(4.0, 1.0)
	_check(game.cooldown_left(skill) == 1.0, "冷卻採戰鬥時間")
	game._update_status(1.0, 1.0)
	_check(game.can_attack(true), "冷卻到期重新開放")


func _test_retreat() -> void:
	var game := Battle.new()
	game.in_battle = true
	game.wolf_state = Battle.Wolf.RETREAT
	game.step(0.1)
	_check(game.disengage_time_left() > 0.0, "退開開始脫戰倒數")
	game.step(Battle.DISENGAGE_SECONDS)
	_check(not game.in_battle and not game.quest_ready, "脫戰後可自由探索，不發放狼牙")
