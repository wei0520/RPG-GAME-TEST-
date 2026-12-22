extends RefCounted

const Copy = preload("res://文字/戰鬥文字.gd")
const Words = preload("res://文字/共用文字.gd")
const Controls = preload("res://共用/操作輸入.gd")

## 教學保留完整命中解說，林地只補充角色跳字無法表達的結果。
signal strike_summary(message: String)
signal field_notice(message: String)
signal received(item_id: StringName, amount: int)
signal action_blocked(reason: String)
signal impact(kind: String, from: Vector2, to: Vector2, amount: float)

const Arena = preload("res://戰場座標與路徑.gd")
const Gear = preload("res://裝備配置.gd")
const Rules = preload("res://遊戲數值.gd")

const Route = preload("res://戰鬥/戰鬥路徑.gd")
const Monster = preload("res://戰鬥/怪物資料.gd")
const Enemy = preload("res://戰鬥/怪物行動.gd")
const Skills = preload("res://戰鬥/技能資料.gd")
const Calc = preload("res://戰鬥/戰鬥計算.gd")

# 保留原有教學、介面與測試使用的公開常數，數值只在遊戲數值.gd 定義。
const WOLF_MAX_HP := Rules.WOLF_MAX_HP
const MAX_DURABILITY := Rules.MAX_DURABILITY
const STARTING_ATTRIBUTE := Rules.STARTING_ATTRIBUTE
const PLAYER_MOVE_SPEED := Rules.PLAYER_MOVE_SPEED
const MAGIC_BOLT_COST := Rules.MAGIC_BOLT_COST
const DODGE_CHANCE := Rules.DODGE_CHANCE
const MIN_FOLLOW_CHARGE := Rules.MIN_FOLLOW_CHARGE
const MAX_CHARGE := Rules.MAX_CHARGE
const BASE_RECHARGE_SECONDS := Rules.BASE_RECHARGE_SECONDS
const CHOICE_SECONDS := Rules.CHOICE_SECONDS
const CHOICE_RATE := Rules.CHOICE_RATE
const DISENGAGE_SECONDS := Rules.DISENGAGE_SECONDS
const EPS := Calc.EPS
const TIME_EPS := Calc.TIME_EPS

enum Phase { IDLE, PLACE, WALK, FOLLOW, AIM }
const Wolf = Enemy.State
enum Parts { BODY, HEAD, LEGS }
enum Weapon { GREATSWORD, BOW, STAFF, UNARMED }
enum Defense { BLOCK, DODGE, WARD }

const WEAPON_NAMES := [Words.SWORD, Words.BOW, Words.STAFF, Copy.UNARMED]

var loadout: Gear
var starved := false
var weapon := Weapon.UNARMED
var strength_points := 0
var intelligence_points := 0
var equipment_strength_bonus := 0.0
var equipment_intelligence_bonus := 0.0
var equipment_physical_attack := 0.0
var equipment_magic_attack := 0.0
var agility := STARTING_ATTRIBUTE
var move_talent_multiplier := 1.0
var max_mana := Rules.BASE_MANA
var mana := Rules.BASE_MANA
var player := Arena.PLAYER_START
var enemy: Enemy
var skills := Skills.new()
var _cooldowns: Dictionary[StringName, float] = {}

# 林地與教學沿用原有的單一目標介面，實際狀態只存於 enemy。
var wolf: Vector2:
	get: return enemy.position
	set(value): enemy.position = value
var max_health := Rules.PLAYER_MAX_HP
var health := max_health
var wolf_health: float:
	get: return enemy.health
	set(value): enemy.health = value
var charge := MAX_CHARGE
var wolf_charge: float:
	get: return enemy.charge
	set(value): enemy.charge = value
var durability: int:
	get:
		var item := loadout.item_at(Gear.Slot.WEAPON)
		return item.durability if item != null else 0
	set(value):
		var item := loadout.item_at(Gear.Slot.WEAPON)
		if item != null:
			item.durability = value
var weapon_drawn := false
var weapon_draw_cooldown := 0.0
var in_battle := false
var defeated := false
var quest_ready := false
var phase := Phase.IDLE
var wolf_state: Enemy.State:
	get: return enemy.state
	set(value): enemy.state = value
var remaining := 0.0
var guard_left := 0.0
var guard_mode := Defense.BLOCK
var dodge_unbalanced := false
var counter_left := 0.0
var heavy := false
var part := -1
var windup: float:
	get: return enemy.windup
	set(value): enemy.windup = value
var recovery: float:
	get: return enemy.recovery
	set(value): enemy.recovery = value
var bleed_stacks := 0
var last_move_distance := 0.0
var last_move_cost := 0.0

var _rng := RandomNumberGenerator.new()
var _recharge := BASE_RECHARGE_SECONDS
var _guard_hit := false
var _mana_recovery_time := 0.0
var _battle_exit := -1.0
var _path := Route.new()
var _walk_remaining := 0.0
var _walk_cost_per_unit := 0.0
var _clock := 0.0
var _bleed_end := 0.0
var _bleed_tick := 0.0
var _ambushed := false


func _init(equipped: Weapon = Weapon.GREATSWORD, profile: Monster = null,
		shared_loadout: Gear = null) -> void:
	loadout = shared_loadout if shared_loadout != null else Gear.new()
	enemy = Enemy.new(profile if profile != null else Monster.forest_wolf(), Arena.WOLF_START)
	enemy.started.connect(_on_enemy_started)
	enemy.strike.connect(_resolve_enemy_attack)
	enemy.recovered.connect(_on_enemy_recovered)
	enemy.withdrew.connect(_on_enemy_withdrew)
	if equipped != Weapon.UNARMED:
		loadout.equip_starter_once(_starter_weapon(equipped))
	_apply_equipment({}, null)
	health = max_health * loadout.life.health_ratio
	mana = max_mana
	_rng.randomize()


func _starter_weapon(kind: Weapon) -> Gear.Item:
	var stat := Gear.Stat.MAGIC_ATTACK if kind == Weapon.STAFF else Gear.Stat.PHYSICAL_ATTACK
	var bonus := Rules.STARTER_SWORD_ATTACK
	if kind == Weapon.BOW:
		bonus = Rules.STARTER_BOW_ATTACK
	elif kind == Weapon.STAFF:
		bonus = Rules.STARTER_STAFF_MAGIC
	var stats: Dictionary[Gear.Stat, float] = {stat: bonus}
	if kind == Weapon.STAFF:
		stats[Gear.Stat.MAX_MANA] = Rules.STARTER_STAFF_MANA
	return Gear.Item.new(Copy.STARTER + WEAPON_NAMES[kind], Gear.Slot.WEAPON, stats, kind, MAX_DURABILITY)


func use_item(cell: int) -> bool:
	var item := loadout.item_at(cell)
	if cell >= Gear.BAG_START and item != null and item.eat_seconds > 0:
		return loadout.life.begin(self, cell)
	if defeated or in_battle or cell < Gear.BAG_START or item == null \
			or not item.can_use or item.slot != Gear.Slot.BAG_ONLY or not item.use_effect.is_valid():
		return false
	if not item.use_effect.call(self):
		return false
	return loadout.remove_from_bag(cell, 1)


func can_move_equipment(source: int, target: int) -> bool:
	return not defeated and (not in_battle or (source >= Gear.BAG_START and target >= Gear.BAG_START)) \
		and loadout.can_move(source, target)


func move_equipment(source: int, target: int) -> bool:
	if not can_move_equipment(source, target):
		return false
	if source >= Gear.BAG_START and target >= Gear.BAG_START:
		return loadout.move(source, target)
	var previous := loadout.equipped_stats()
	var last_weapon := loadout.item_at(Gear.Slot.WEAPON)
	loadout.move(source, target)
	_apply_equipment(previous, last_weapon)
	return true


func _apply_equipment(previous: Dictionary, last_weapon: Gear.Item) -> void:
	var current := loadout.equipped_stats()
	equipment_physical_attack += current.get(Gear.Stat.PHYSICAL_ATTACK, 0.0) - previous.get(Gear.Stat.PHYSICAL_ATTACK, 0.0)
	equipment_magic_attack += current.get(Gear.Stat.MAGIC_ATTACK, 0.0) - previous.get(Gear.Stat.MAGIC_ATTACK, 0.0)
	equipment_strength_bonus += current.get(Gear.Stat.STRENGTH, 0.0) - previous.get(Gear.Stat.STRENGTH, 0.0)
	equipment_intelligence_bonus += current.get(Gear.Stat.INTELLIGENCE, 0.0) - previous.get(Gear.Stat.INTELLIGENCE, 0.0)
	var health_bonus: float = current.get(Gear.Stat.MAX_HEALTH, 0.0) - previous.get(Gear.Stat.MAX_HEALTH, 0.0)
	if not is_zero_approx(health_bonus):
		var health_fraction := health / max_health
		max_health += health_bonus
		health = health_fraction * max_health
	# 換裝只調整上限，避免重複裝卸補魔。
	max_mana = Rules.BASE_MANA + current.get(Gear.Stat.MAX_MANA, 0.0)
	mana = minf(mana, max_mana)
	var next_weapon := loadout.item_at(Gear.Slot.WEAPON)
	if next_weapon != last_weapon:
		_change_weapon(next_weapon.weapon_id as Weapon if next_weapon != null else Weapon.UNARMED)


func _change_weapon(next: Weapon) -> void:
	weapon = next
	weapon_drawn = false


static func effective_investment(points: int) -> float:
	var invested := float(maxi(0, points))
	return invested * (1.0 + Rules.INVESTMENT_BONUS * invested / (Rules.INVESTMENT_OFFSET + invested))


func base_physical_attack() -> float:
	return Rules.BASE_PHYSICAL + Rules.ATTACK_PER_STRENGTH * effective_investment(strength_points)


func panel_physical_attack() -> float:
	return base_physical_attack() + Rules.ATTACK_PER_STRENGTH * (equipment_strength_bonus + loadout.life.bonus(&"strength")) + equipment_physical_attack


func base_magic_attack() -> float:
	return Rules.BASE_MAGIC + Rules.MAGIC_PER_INTELLIGENCE * effective_investment(intelligence_points)


func panel_magic_attack() -> float:
	return base_magic_attack() + Rules.MAGIC_PER_INTELLIGENCE * (equipment_intelligence_bonus + loadout.life.bonus(&"intelligence")) + equipment_magic_attack


func magic_bolt_description() -> String:
	return Copy.BOLT_DESCRIPTION % [skills.staff.special.label, fmt_skill_value(attack_base_damage(true))]


func weapon_name() -> String:
	return WEAPON_NAMES[weapon]


func has_weapon() -> bool:
	return weapon != Weapon.UNARMED


func _kit() -> Skills.Kit:
	match weapon:
		Weapon.GREATSWORD: return skills.sword
		Weapon.BOW: return skills.bow
		Weapon.STAFF: return skills.staff
		_: return skills.unarmed


func attack_skill(use_heavy: bool) -> Skills.Attack:
	var kit := _kit()
	return kit.special if use_heavy else kit.normal


func cooldown_left(skill: Skills.Attack) -> float:
	return _cooldowns.get(skill.id, 0.0)


func has_attack(use_heavy: bool) -> bool:
	return attack_skill(use_heavy) != null


func attack_name(use_heavy: bool) -> String:
	var skill := attack_skill(use_heavy)
	return skill.label if skill != null else ""


func _uses_special(requested: Variant) -> bool:
	if requested != null:
		return bool(requested)
	return heavy if phase == Phase.AIM else weapon == Weapon.STAFF


func attack_range(use_heavy: Variant = null) -> float:
	var skill := attack_skill(_uses_special(use_heavy))
	if skill == null and weapon == Weapon.STAFF:
		skill = skills.staff.special
	return skill.reach if skill != null else 0.0


func find_distance() -> float:
	return player.distance_to(wolf) / Arena.UNIT


func visible_wolf() -> bool:
	return enemy.visible(player)


func choosing() -> bool:
	return phase in [Phase.PLACE, Phase.FOLLOW, Phase.AIM]


func ready() -> bool:
	return in_battle and phase == Phase.IDLE and guard_left <= 0.0 and counter_left <= EPS \
		and charge >= MAX_CHARGE - EPS and not _ambushed and _battle_exit < 0.0 and not defeated


func can_sheath() -> bool:
	return _sheath_block_reason().is_empty()


func _sheath_block_reason() -> String:
	if not weapon_drawn or defeated:
		return Copy.CANNOT_SHEATHE
	if not in_battle:
		return ""
	if _battle_exit >= 0.0:
		return Copy.WAIT_EXIT
	if wolf_state not in [Wolf.WATCH, Wolf.ALERT, Wolf.RETREAT]:
		return Copy.HOSTILE_SHEATHE % enemy.data.label
	if phase == Phase.WALK:
		return Copy.WALK_SHEATHE
	if choosing():
		return Controls.hint(Copy.CANCEL_FIRST)
	if guard_left > 0.0:
		return Copy.GUARD_SHEATHE
	return ""


func disengage_time_left() -> float:
	return maxf(0.0, _battle_exit)


func wolf_is_withdrawn() -> bool:
	return wolf_state == Wolf.RETREAT or enemy.awaiting_reapproach


func can_draw_weapon() -> bool:
	return has_weapon() and not weapon_drawn and not defeated and weapon_draw_cooldown <= EPS


func draw_weapon() -> bool:
	if not can_draw_weapon():
		return false
	weapon_drawn = true
	weapon_draw_cooldown = Rules.WEAPON_DRAW_COOLDOWN
	return true


func can_engage_wolf() -> bool:
	return not in_battle and not defeated and wolf_state != Wolf.DOWN \
		and find_distance() <= enemy.data.sense_range and visible_wolf()


func engage_wolf() -> bool:
	if not weapon_drawn or not can_engage_wolf():
		return false
	enemy.awaiting_reapproach = false
	_enter_battle(false)
	if wolf_state in [Wolf.ROAM, Wolf.WATCH]:
		wolf_state = Wolf.ALERT
	return true


func sheath() -> void:
	var blocked := _sheath_block_reason()
	if not blocked.is_empty():
		action_blocked.emit(blocked)
		return
	weapon_drawn = false
	if in_battle:
		_leave_battle()


func _enter_battle(ambush: bool) -> void:
	if in_battle or defeated:
		return
	in_battle = true
	loadout.life.cancel()
	loadout.life.heal_time = 0
	if ambush:
		charge = 0.0
		_recharge = BASE_RECHARGE_SECONDS
	_ambushed = ambush
	_path.points.clear()
	_walk_remaining = 0.0


func _leave_battle() -> void:
	in_battle = false
	_battle_exit = -1.0
	phase = Phase.IDLE
	close_choice()
	_ambushed = false
	_path.points.clear()
	_walk_remaining = 0.0
	guard_left = 0.0
	dodge_unbalanced = false
	end_counter()


func walk_free(direction: Vector2, delta: float) -> void:
	if in_battle or defeated:
		return
	_path.points.clear()
	var goal := player + direction.normalized() * PLAYER_MOVE_SPEED * delta * loadout.life.speed_rate()
	var next := Arena.forward_limit(player, goal)
	_set_obstacle()
	if _path.blocks_step(player, next):
		return
	player = next


func set_free_destination(goal: Vector2) -> void:
	if not in_battle and not defeated:
		_path.points = PackedVector2Array() if goal.is_equal_approx(player) else plan_path(goal)


func plan_path(goal: Vector2) -> PackedVector2Array:
	_set_obstacle()
	return _path.plan(player, goal)


func _set_obstacle() -> void:
	_path.obstacle = wolf
	_path.clearance = enemy.data.clearance if wolf_state != Wolf.DOWN else 0.0


func current_route() -> PackedVector2Array:
	return _path.points.duplicate()


func move_distance_left() -> float:
	return _walk_remaining / Arena.UNIT if phase == Phase.WALK else 0.0


static func move_cost_per_unit(base_cost: float, effective_agility := STARTING_ATTRIBUTE,
		weapon_weight := 1.0, talent_multiplier := 1.0) -> float:
	return Calc.move_cost_per_unit(base_cost, effective_agility, weapon_weight, talent_multiplier)


func effective_agility() -> float:
	return agility + loadout.life.bonus(&"agility")


func dodge_chance() -> float:
	return Calc.dodge_chance(effective_agility(), dodge_unbalanced)


func player_move_cost_per_unit() -> float:
	var weight := 1.0
	match weapon:
		Weapon.GREATSWORD: weight = Rules.SWORD_MOVE_WEIGHT
		Weapon.BOW: weight = Rules.BOW_MOVE_WEIGHT
		Weapon.STAFF: weight = Rules.STAFF_MOVE_WEIGHT
	return move_cost_per_unit(Rules.PLAYER_BASE_MOVE_COST, effective_agility(), weight,
		move_talent_multiplier) * loadout.life.move_rate()


func cost_of(route: PackedVector2Array) -> float:
	return Arena.length(route, player) / Arena.UNIT * player_move_cost_per_unit()


func can_commit_path(route: PackedVector2Array, cost: float) -> bool:
	return not defeated and not route.is_empty() and cost > EPS and cost <= charge + EPS


func choose_move() -> void:
	if ready():
		phase = Phase.PLACE
		remaining = CHOICE_SECONDS


func commit_move(goal: Vector2) -> bool:
	if phase != Phase.PLACE:
		return false
	var route := plan_path(goal)
	var distance := Arena.length(route, player)
	var rate := player_move_cost_per_unit()
	var cost := distance / Arena.UNIT * rate
	if not can_commit_path(route, cost):
		return false
	_path.points = route
	_walk_remaining = distance
	_walk_cost_per_unit = rate
	last_move_distance = 0.0
	last_move_cost = 0.0
	phase = Phase.WALK
	return true


func can_attack(use_heavy: Variant = null) -> bool:
	return attack_block_reason(use_heavy).is_empty()


func attack_block_reason(use_heavy: Variant = null) -> String:
	return attack_block_reason_at(player, charge, use_heavy)


func attack_block_reason_at(origin: Vector2, available_charge: float, use_heavy: Variant = null) -> String:
	if defeated:
		return Copy.DEFEATED
	if _battle_exit >= 0.0:
		return Copy.LEAVING
	if wolf_health <= 0.0:
		return enemy.data.label + Copy.TARGET_DOWN
	if not has_weapon():
		return Copy.EQUIP
	if not weapon_drawn:
		return Controls.hint(Copy.DRAW)
	if durability < Rules.DURABILITY_COST:
		return Copy.DURABILITY % weapon_name()
	var special := _uses_special(use_heavy)
	var skill := attack_skill(special)
	if skill == null:
		return Copy.NO_NORMAL % weapon_name()
	if mana < skill.mana_cost:
		return Copy.MANA_REQUIREMENT % [skill.label, fmt_skill_value(skill.mana_cost)]
	if skill.stationary and (phase in [Phase.PLACE, Phase.WALK, Phase.FOLLOW] or available_charge < MAX_CHARGE - EPS):
		return skill.label + Copy.STATIONARY
	if cooldown_left(skill) > EPS:
		return Copy.COOLDOWN % [skill.label, cooldown_left(skill)]
	if available_charge < MIN_FOLLOW_CHARGE - EPS:
		return Copy.SHORTFALL % _fmt_shortfall(MIN_FOLLOW_CHARGE - available_charge)
	if not Arena.segment_clear(origin, wolf, Arena.WALL):
		return Copy.BLOCKED
	var distance := origin.distance_to(wolf) / Arena.UNIT
	var reach := skill.reach
	if distance > reach + EPS:
		return Copy.RANGE_SHORT % [enemy.data.label, _fmt_shortfall(distance - reach)]
	return ""


func wolf_is_approaching() -> bool:
	return wolf_state == Wolf.HOSTILE and not enemy.route.points.is_empty()


func choose_attack(use_heavy: bool) -> bool:
	if (not ready() and phase != Phase.FOLLOW) or not can_attack(use_heavy):
		return false
	if phase == Phase.IDLE:
		remaining = CHOICE_SECONDS
	phase = Phase.AIM
	heavy = use_heavy
	part = -1
	return true


func choose_part(selected: int) -> void:
	if phase == Phase.AIM and selected in [Parts.BODY, Parts.HEAD, Parts.LEGS]:
		part = selected


func finish_attack() -> bool:
	if phase != Phase.AIM or part == -1 or not can_attack(heavy):
		return false
	var selected := part
	var skill := attack_skill(heavy)
	var hit := Calc.roll_part(skill, selected, _rng)
	var damage := attack_damage_at(find_distance(), charge, heavy)
	_recharge = skill.recharge
	if skill.cooldown > 0.0:
		_cooldowns[skill.id] = skill.cooldown
	mana -= skill.mana_cost
	charge = 0.0
	durability -= Rules.DURABILITY_COST
	close_choice()
	wolf_state = Wolf.HOSTILE
	if hit < 0:
		strike_summary.emit(Copy.MISS % skill.label)
		impact.emit(skill.miss_effect, player, wolf, 0.0)
		return true
	_damage_wolf(damage, skill.effect, skill.label, part_name(hit), part_name(selected) if hit != selected else "")
	if skill.push > 0.0 and wolf_state != Wolf.DOWN:
		var push := (wolf - player).normalized() * skill.push * Arena.UNIT
		wolf = Arena.forward_limit(wolf, wolf + push)
		enemy.route.points.clear()
	return true


func _attack_panel(skill: Skills.Attack) -> float:
	return panel_magic_attack() if skill.magic else panel_physical_attack()


func attack_base_damage(use_heavy: bool) -> float:
	var skill := attack_skill(use_heavy)
	return Calc.base_damage(skill, _attack_panel(skill)) if skill != null else 0.0


func attack_damage_at(distance: float, available_charge: float, use_heavy: bool) -> float:
	var skill := attack_skill(use_heavy)
	return Calc.attack_damage(skill, _attack_panel(skill), distance, available_charge) * loadout.life.attack_rate() if skill != null else 0.0


func attack_damage_details(distance: float, available_charge: float, use_heavy: bool) -> String:
	var skill := attack_skill(use_heavy)
	if skill == null:
		return ""
	var terms := skill.terms
	var details := "%s %s × %s%%" % [Copy.MAGIC_PANEL if skill.magic else Copy.PHYSICAL_PANEL,
		fmt_skill_value(_attack_panel(skill)), fmt_skill_value(terms.x)]
	if terms.y != 0:
		details += " ＋ " + fmt_skill_value(terms.y)
	if skill.scales_with_charge:
		details += Copy.CHARGE_DETAIL % [
			fmt_skill_value(Rules.CHARGE_DAMAGE_BASE), fmt_skill_value(available_charge), fmt_skill_value(Rules.CHARGE_DIVISOR),
			fmt_skill_value(Calc.charge_multiplier(skill, available_charge) * 100.0)
		]
	return details + Copy.RANGE_DETAIL % [
		fmt_skill_value(distance), fmt_skill_value(Calc.range_multiplier(skill, distance) * 100.0)] + (" × 90%（飢餓）" if loadout.life.satiety < 10 else "")


func close_choice() -> void:
	if phase != Phase.WALK:
		phase = Phase.IDLE
		remaining = 0.0
		part = -1


func defense_mode(use_dodge: bool) -> Defense:
	if weapon == Weapon.GREATSWORD:
		return Defense.BLOCK
	if weapon == Weapon.STAFF and not use_dodge:
		return Defense.WARD
	return Defense.DODGE


func guard_skill(mode: Defense) -> Skills.Guard:
	match mode:
		Defense.DODGE: return skills.dodge
		Defense.WARD: return skills.ward
		_: return skills.block


func defense_name(use_dodge: bool = false) -> String:
	return guard_skill(defense_mode(use_dodge)).label


func can_guard(use_dodge: bool = false) -> bool:
	return weapon_drawn and ready() and durability >= Rules.DURABILITY_COST \
		and mana >= guard_skill(defense_mode(use_dodge)).mana_cost


func begin_guard(use_dodge: bool = false) -> bool:
	if not can_guard(use_dodge):
		return false
	guard_mode = defense_mode(use_dodge)
	_guard_hit = false
	dodge_unbalanced = false
	var skill := guard_skill(guard_mode)
	guard_left = skill.duration
	if skill.mana_cost > 0.0:
		mana -= skill.mana_cost
	impact.emit(skill.effect, player, player, 0.0)
	return true


func end_counter() -> void:
	counter_left = 0.0


func counter_damage() -> float:
	var skill := _kit().counter
	return Calc.attack_damage(skill, _attack_panel(skill), find_distance(), charge) * loadout.life.attack_rate() if skill != null else 0.0


func counter_block_reason() -> String:
	if durability < Rules.DURABILITY_COST:
		return Copy.COUNTER_BROKEN
	var skill := _kit().counter
	if skill != null and mana < skill.mana_cost:
		return Copy.MANA_REQUIREMENT % [skill.label, fmt_skill_value(skill.mana_cost)]
	return "" if can_counter_reach() else Copy.COUNTER_UNAVAILABLE


func can_counter() -> bool:
	return counter_left > EPS and counter_block_reason().is_empty()


func counterattack() -> bool:
	if not can_counter():
		return false
	var skill := _kit().counter
	end_counter()
	guard_left = 0.0
	dodge_unbalanced = false
	_recharge = skill.recharge
	durability -= Rules.DURABILITY_COST
	var location := part_name(_rng.randi_range(0, 2))
	mana -= skill.mana_cost
	_damage_wolf(counter_damage(), skill.effect, skill.label, location)
	return true


func can_counter_reach() -> bool:
	var skill := _kit().counter
	return skill != null and weapon_drawn and not defeated and wolf_health > 0.0 \
		and find_distance() <= skill.reach + EPS and mana >= skill.mana_cost and visible_wolf()


func step(delta: float) -> void:
	if defeated:
		return
	var unspent := delta
	while unspent > TIME_EPS:
		var slice := unspent
		if phase == Phase.WALK:
			slice = minf(slice, _walk_remaining / PLAYER_MOVE_SPEED)
		elif choosing():
			slice = minf(slice, remaining)
		var rate := CHOICE_RATE if choosing() else 1.0
		if guard_left > 0.0:
			slice = minf(slice, guard_left / rate)
			if windup > 0.0:
				slice = minf(slice, windup / rate)
		var exiting := _battle_exit >= 0.0
		if exiting:
			slice = minf(slice, _battle_exit / rate)
		var dt := slice * rate
		var walking := phase == Phase.WALK
		var window_open := choosing()
		if walking or not in_battle:
			_advance_player(PLAYER_MOVE_SPEED * dt * loadout.life.speed_rate())
		if window_open:
			remaining -= slice
		_update_status(slice, dt)
		if defeated:
			return
		if wolf_state != Wolf.DOWN:
			enemy.step(dt, player, _battle_exit >= 0.0, _rng)
			if defeated:
				return
		loadout.life.advance(self, dt)
		if defeated: return
		# A hit at the defense deadline still uses the active defense.
		_step_guard(dt)
		if walking and _path.points.is_empty() and in_battle:
			_walk_remaining = 0.0
			if _battle_exit >= 0.0:
				phase = Phase.IDLE
				close_choice()
			else:
				phase = Phase.FOLLOW
		elif window_open and choosing() and remaining <= TIME_EPS:
			if not finish_attack():
				close_choice()
		if exiting and in_battle and _battle_exit >= 0.0:
			_battle_exit -= dt
			if _battle_exit <= TIME_EPS:
				_leave_battle()
				quest_ready = wolf_state == Wolf.DOWN
				if quest_ready:
					received.emit(&"wolf_fang", 1)
		if slice <= TIME_EPS and phase in [Phase.WALK, Phase.PLACE, Phase.FOLLOW, Phase.AIM]:
			break
		unspent -= slice


func _update_status(real: float, dt: float) -> void:
	_clock += dt
	weapon_draw_cooldown = maxf(0.0, weapon_draw_cooldown - real)
	for id: StringName in _cooldowns:
		_cooldowns[id] = maxf(0.0, _cooldowns[id] - dt)
	if in_battle and mana < max_mana:
		_mana_recovery_time += dt
		var restored := floorf((_mana_recovery_time + EPS) / Rules.MANA_TICK_SECONDS)
		if restored > 0.0:
			mana = minf(max_mana, mana + restored * Rules.MANA_PER_TICK)
			_mana_recovery_time = maxf(0.0, _mana_recovery_time - restored * Rules.MANA_TICK_SECONDS) if mana < max_mana else 0.0
	if phase == Phase.IDLE and counter_left <= EPS and (guard_left <= 0.0 or _guard_hit):
		charge = minf(MAX_CHARGE, charge + dt * MAX_CHARGE / _recharge)
	if counter_left > 0.0:
		counter_left = maxf(0.0, counter_left - real)
	if bleed_stacks > 0:
		while _bleed_tick <= minf(_clock, _bleed_end) + EPS:
			_hurt_player(Calc.damage_value(max_health, Rules.BLEED_RATE * bleed_stacks), "bleed")
			if defeated:
				return
			_bleed_tick += Rules.BLEED_INTERVAL
		if _clock >= _bleed_end - EPS:
			bleed_stacks = 0


func _step_guard(dt: float) -> void:
	if guard_left <= 0.0:
		return
	guard_left -= dt
	if guard_left > TIME_EPS:
		return
	guard_left = 0.0
	dodge_unbalanced = false
	if not _guard_hit:
		charge = Rules.EMPTY_GUARD_CHARGE
		_recharge = BASE_RECHARGE_SECONDS
		field_notice.emit(Copy.GUARD_END % [defense_name(guard_mode == Defense.DODGE), fmt_charge(charge)])


func _on_enemy_started() -> void:
	_enter_battle(not visible_wolf())


func _on_enemy_recovered() -> void:
	if weapon != Weapon.GREATSWORD:
		end_counter()


func _resolve_enemy_attack(skill: Skills.MonsterAttack) -> void:
	var hit := find_distance() <= skill.reach + EPS and visible_wolf()
	var received := 1.0
	_ambushed = false
	if hit:
		var damage_kind := skill.effect
		if guard_left > 0.0 and durability >= Rules.DURABILITY_COST:
			durability -= Rules.DURABILITY_COST
			charge = 0.0
			_recharge = BASE_RECHARGE_SECONDS
			_guard_hit = true
			match guard_mode:
				Defense.DODGE:
					end_counter()
					var result := Calc.roll_dodge(dodge_chance(), skill, _rng)
					if result != Calc.DodgeResult.FAILED:
						dodge_unbalanced = false
						received = 0.0
						if result == Calc.DodgeResult.COUNTER and can_counter_reach():
							counter_left = Rules.COUNTER_SECONDS
						impact.emit("dodge", wolf, player, 0.0)
					else:
						dodge_unbalanced = true
						damage_kind = "dodge_fail"
				Defense.WARD:
					received = skills.ward.received
					damage_kind = "ward_hit"
				_:
					received = skills.block.received
					damage_kind = "blocked"
					if can_counter_reach():
						counter_left = Rules.COUNTER_SECONDS
		var damage := Calc.damage_value(enemy.data.physical_attack, skill.rate, 0, 1, 1, received)
		if damage > 0.0:
			_hurt_player(damage, damage_kind)
			if defeated:
				return
			if _rng.randf() < enemy.data.bleed_chance:
				if bleed_stacks == 0:
					_bleed_tick = _clock + Rules.BLEED_INTERVAL
				bleed_stacks += 1
				_bleed_end = _clock + Rules.BLEED_DURATION
	else:
		impact.emit("miss", wolf, player, 0.0)
	enemy.advance_after_attack(player, skill.advance)


func _on_enemy_withdrew() -> void:
	if in_battle:
		_battle_exit = DISENGAGE_SECONDS
		close_choice()
		guard_left = 0.0
		dodge_unbalanced = false
		end_counter()


func _damage_wolf(amount: float, kind: String, action: String, location: String, aimed_location: String = "") -> void:
	wolf_health = maxf(0.0, wolf_health - amount)
	enemy.lost_target = 0.0
	if not aimed_location.is_empty():
		field_notice.emit(Copy.DEVIATED_TO % location)
	if strike_summary.has_connections():
		var displayed_damage := fmt_skill_value(amount)
		var result := Copy.HIT % [action, location, displayed_damage]
		if not aimed_location.is_empty():
			result = Copy.DEVIATE % [action, aimed_location, location, displayed_damage]
		strike_summary.emit(result)
	impact.emit(kind, player, wolf, amount)
	if wolf_health <= 0.0:
		wolf_state = Wolf.DOWN
		wolf_charge = 0.0
		enemy.cancel_attack()
		enemy.route.points.clear()
		_path.points.clear()
		_battle_exit = DISENGAGE_SECONDS
		end_counter()


func starve() -> void:
	if defeated: return
	health = maxf(0.0, health - max_health * .03)
	if health <= EPS:
		health = 0.0
		starved = true
		_defeat_player()


func _hurt_player(amount: float, kind: String) -> void:
	if defeated:
		return
	if kind != "bleed":
		loadout.life.cancel()
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		_defeat_player()
	impact.emit(kind, wolf, player, amount)


func _defeat_player() -> void:
	defeated = true
	loadout.life.cancel()
	_leave_battle()
	heavy = false
	bleed_stacks = 0
	_bleed_tick = 0.0
	_bleed_end = 0.0
	enemy.cancel_attack()
	enemy.route.points.clear()


func _advance_player(budget: float) -> void:
	_set_obstacle()
	player = _path.advance(player, budget)
	if phase == Phase.WALK:
		var steps := _path.travelled / Arena.UNIT
		var cost := steps * _walk_cost_per_unit
		_walk_remaining = 0.0 if _path.points.is_empty() else maxf(0.0, _walk_remaining - _path.travelled)
		last_move_distance += steps
		last_move_cost += cost
		charge = maxf(0.0, charge - cost)
	if _path.blocked:
		field_notice.emit(Copy.PATH_BLOCKED % enemy.data.label)


static func fmt(value: float) -> String:
	return "%.1f" % value if absf(value - roundf(value)) > 0.049 else "%.0f" % value


static func fmt_skill_value(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".")


static func fmt_available_points(value: float) -> String:
	return fmt(floorf(maxf(0.0, value) * 10.0) / 10.0)


static func fmt_charge(value: float) -> String:
	return fmt_available_points(clampf(value, 0.0, MAX_CHARGE) + EPS)


static func _fmt_shortfall(value: float) -> String:
	if value < 0.1:
		return Copy.FRACTION
	return fmt(ceilf((value - 0.000001) * 10.0) / 10.0)


static func part_name(index: int) -> String:
	return [Words.BODY, Words.HEAD, Words.LEGS][index]
