extends RefCounted

signal feedback(message: String)
signal action_blocked(reason: String)
signal impact(kind: String, from: Vector2, to: Vector2, amount: float)

const Arena = preload("res://戰場座標與路徑.gd")
const Gear = preload("res://裝備配置.gd")
const Rules = preload("res://遊戲數值.gd")

# 保留原有教學、介面與測試使用的公開常數，數值只在遊戲數值.gd 定義。
const WOLF_MAX_HP := Rules.WOLF_MAX_HP
const MAX_DURABILITY := Rules.MAX_DURABILITY
const STARTING_ATTRIBUTE := Rules.STARTING_ATTRIBUTE
const PLAYER_MOVE_SPEED := Rules.PLAYER_MOVE_SPEED
const SNIPE_COOLDOWN := Rules.SNIPE_COOLDOWN
const MAGIC_BOLT_COST := Rules.MAGIC_BOLT_COST
const WARD_COST := Rules.WARD_COST
const BLOCK_DURATION := Rules.BLOCK_DURATION
const DODGE_DURATION := Rules.DODGE_DURATION
const DODGE_CHANCE := Rules.DODGE_CHANCE
const WARD_DURATION := Rules.WARD_DURATION
const MIN_FOLLOW_CHARGE := Rules.MIN_FOLLOW_CHARGE
const MAX_CHARGE := Rules.MAX_CHARGE
const BASE_RECHARGE_SECONDS := Rules.BASE_RECHARGE_SECONDS
const CHOICE_SECONDS := Rules.CHOICE_SECONDS
const CHOICE_RATE := Rules.CHOICE_RATE
const DISENGAGE_SECONDS := Rules.DISENGAGE_SECONDS
const EPS := 0.001
const TIME_EPS := 0.00001

enum Phase { IDLE, PLACE, WALK, FOLLOW, AIM }
enum Wolf { ROAM, WATCH, ALERT, HOSTILE, RETREAT, DOWN }
enum Parts { BODY, HEAD, LEGS }
enum Weapon { GREATSWORD, BOW, STAFF, UNARMED }
enum Defense { BLOCK, DODGE, WARD }

const WEAPON_NAMES := ["大劍", "弓", "法杖", "徒手"]

var loadout := Gear.new()
var weapon := Weapon.UNARMED
var strength_points := 0
var intelligence_points := 0
var equipment_strength_bonus := 0.0
var equipment_intelligence_bonus := 0.0
var equipment_physical_attack := 0.0
var equipment_magic_attack := 0.0
var agility := STARTING_ATTRIBUTE
var move_talent_multiplier := 1.0
var max_mana := 0.0
var mana := 0.0
var snipe_cooldown := 0.0
var player := Arena.PLAYER_START
var wolf := Arena.WOLF_START
var max_health := Rules.PLAYER_MAX_HP
var health := max_health
var wolf_health := WOLF_MAX_HP
var charge := MAX_CHARGE
var wolf_charge := 0.0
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
var wolf_state := Wolf.ROAM
var remaining := 0.0
var guard_left := 0.0
var guard_mode := Defense.BLOCK
var dodge_unbalanced := false
var counter_left := 0.0
var heavy := false
var part := -1
var wolf_attack := ""
var windup := 0.0
var pounce_hold := 0.0
var recovery := 0.0
var bleed_stacks := 0
var lost_target := 0.0
var last_move_distance := 0.0
var last_move_cost := 0.0

var _rng := RandomNumberGenerator.new()
var _recharge := BASE_RECHARGE_SECONDS
var _guard_hit := false
var _mana_recovery_time := 0.0
var _stored_mana := Rules.STARTING_MANA
var _stored_mana_limit := Rules.STARTING_MANA
var _battle_exit := -1.0
var _player_route := PackedVector2Array()
var _walk_remaining := 0.0
var _walk_cost_per_unit := 0.0
var _wolf_route := PackedVector2Array()
var _pursuit_origin := Vector2.INF
var _sense_left := 0.0
var _clock := 0.0
var _bleed_end := 0.0
var _bleed_tick := 0.0
var _reentry_delay := 0.0
var _awaiting_reapproach := false
var _ambushed := false


func _init(equipped: Weapon = Weapon.GREATSWORD) -> void:
	if equipped != Weapon.UNARMED:
		move_equipment(loadout.store(_starter_weapon(equipped)), Gear.Slot.WEAPON)
	_rng.randomize()


func _starter_weapon(kind: Weapon) -> Gear.Item:
	var stat := Gear.Stat.MAGIC_ATTACK if kind == Weapon.STAFF else Gear.Stat.PHYSICAL_ATTACK
	var bonus := Rules.STARTER_SWORD_ATTACK
	if kind == Weapon.BOW:
		bonus = Rules.STARTER_BOW_ATTACK
	elif kind == Weapon.STAFF:
		bonus = Rules.STARTER_STAFF_MAGIC
	return Gear.Item.new("新手" + WEAPON_NAMES[kind], Gear.Slot.WEAPON, {stat: bonus}, kind, MAX_DURABILITY)


func can_move_equipment(source: int, target: int) -> bool:
	return not defeated and not in_battle and loadout.can_move(source, target)


func move_equipment(source: int, target: int) -> bool:
	if not can_move_equipment(source, target):
		return false
	var previous := loadout.equipped_stats()
	var last_weapon := loadout.item_at(Gear.Slot.WEAPON)
	loadout.move(source, target)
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
	var next_weapon := loadout.item_at(Gear.Slot.WEAPON)
	if next_weapon != last_weapon:
		_change_weapon(next_weapon.weapon_id as Weapon if next_weapon != null else Weapon.UNARMED)
	return true


func _change_weapon(next: Weapon) -> void:
	if weapon == Weapon.STAFF and next != Weapon.STAFF:
		_stored_mana = mana
		_stored_mana_limit = max_mana
		mana = 0.0
		max_mana = 0.0
	elif weapon != Weapon.STAFF and next == Weapon.STAFF:
		max_mana = _stored_mana_limit
		mana = _stored_mana
	weapon = next
	weapon_drawn = false


static func effective_investment(points: int) -> float:
	var invested := float(maxi(0, points))
	return invested * (1.0 + Rules.INVESTMENT_BONUS * invested / (Rules.INVESTMENT_OFFSET + invested))


func base_physical_attack() -> float:
	return Rules.BASE_PHYSICAL + Rules.ATTACK_PER_STRENGTH * effective_investment(strength_points)


func panel_physical_attack() -> float:
	return base_physical_attack() + Rules.ATTACK_PER_STRENGTH * equipment_strength_bonus + equipment_physical_attack


func base_magic_attack() -> float:
	return Rules.BASE_MAGIC + Rules.MAGIC_PER_INTELLIGENCE * effective_investment(intelligence_points)


func panel_magic_attack() -> float:
	return base_magic_attack() + Rules.MAGIC_PER_INTELLIGENCE * equipment_intelligence_bonus + equipment_magic_attack


func magic_bolt_description() -> String:
	return "朝瞄準的部位射出魔力彈，造成 %s 點魔法傷害。可能打偏或落空。" % fmt_skill_value(attack_base_damage(true))


func weapon_name() -> String:
	return WEAPON_NAMES[weapon]


func has_weapon() -> bool:
	return weapon != Weapon.UNARMED


func has_attack(use_heavy: bool) -> bool:
	return has_weapon() and (weapon != Weapon.STAFF or use_heavy)


func attack_name(use_heavy: bool) -> String:
	match weapon:
		Weapon.BOW:
			return "狙擊" if use_heavy else "普通射擊"
		Weapon.STAFF:
			return "魔力彈" if use_heavy else ""
		Weapon.UNARMED:
			return ""
		_:
			return "重擊" if use_heavy else "普通攻擊"


func _uses_special(requested: Variant) -> bool:
	if requested != null:
		return bool(requested)
	return heavy if phase == Phase.AIM else weapon == Weapon.STAFF


func attack_range(use_heavy: Variant = null) -> float:
	match weapon:
		Weapon.BOW:
			return Rules.SNIPE_RANGE if _uses_special(use_heavy) else Rules.BOW_RANGE
		Weapon.STAFF:
			return Rules.MAGIC_RANGE
		Weapon.UNARMED:
			return 0.0
		_:
			return Rules.SWORD_RANGE


func find_distance() -> float:
	return player.distance_to(wolf) / Arena.UNIT


func visible_wolf() -> bool:
	return Arena.segment_clear(player, wolf, Arena.WALL)


func choosing() -> bool:
	return phase in [Phase.PLACE, Phase.FOLLOW, Phase.AIM]


func ready() -> bool:
	return in_battle and phase == Phase.IDLE and guard_left <= 0.0 and counter_left <= EPS \
		and charge >= MAX_CHARGE - EPS and not _ambushed and _battle_exit < 0.0 and not defeated


func can_sheath() -> bool:
	return _sheath_block_reason().is_empty()


func _sheath_block_reason() -> String:
	if not weapon_drawn or defeated:
		return "現在無法收起武器。"
	if not in_battle:
		return ""
	if _battle_exit >= 0.0:
		return "等待脫戰倒數結束。"
	if wolf_state not in [Wolf.WATCH, Wolf.ALERT, Wolf.RETREAT]:
		return "野狼已進入攻擊狀態，暫時無法收起武器。"
	if phase == Phase.WALK:
		return "走位完成後，先收手再收起武器。"
	if choosing():
		return "先按 Esc 或右鍵收手，再按 F 收起武器。"
	if guard_left > 0.0:
		return "防禦結束後才能收起武器。"
	return ""


func disengage_time_left() -> float:
	return maxf(0.0, _battle_exit)


func wolf_is_withdrawn() -> bool:
	return wolf_state == Wolf.RETREAT or _awaiting_reapproach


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
		and find_distance() <= Rules.WOLF_SENSE_RANGE and visible_wolf()


func engage_wolf() -> bool:
	if not weapon_drawn or not can_engage_wolf():
		return false
	_awaiting_reapproach = false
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
	if ambush:
		charge = 0.0
		_recharge = BASE_RECHARGE_SECONDS
	_ambushed = ambush
	_player_route.clear()
	_walk_remaining = 0.0


func _leave_battle() -> void:
	in_battle = false
	_battle_exit = -1.0
	phase = Phase.IDLE
	close_choice()
	_ambushed = false
	_player_route.clear()
	_walk_remaining = 0.0
	guard_left = 0.0
	dodge_unbalanced = false
	end_counter()


func walk_free(direction: Vector2, delta: float) -> void:
	if in_battle or defeated:
		return
	_player_route.clear()
	var goal := player + direction.normalized() * PLAYER_MOVE_SPEED * delta
	var next := Arena.forward_limit(player, goal)
	if _wolf_blocks_step(player, next):
		return
	player = next


func set_free_destination(goal: Vector2) -> void:
	if not in_battle and not defeated:
		_player_route = PackedVector2Array() if goal.is_equal_approx(player) else plan_path(goal)


func plan_path(goal: Vector2) -> PackedVector2Array:
	var route := Arena.path(player, goal)
	var from := player
	for waypoint in route:
		if _wolf_blocks_step(from, waypoint):
			return PackedVector2Array()
		from = waypoint
	return route


func _wolf_blocks_step(from: Vector2, to: Vector2) -> bool:
	var movement := to - from
	if wolf_state == Wolf.DOWN or movement.length_squared() <= EPS * EPS:
		return false
	var clearance_squared := Rules.WOLF_CLEARANCE * Rules.WOLF_CLEARANCE
	var offset := from - wolf
	if offset.length_squared() < clearance_squared:
		# If the wolf moves too close, the player can still move out of contact.
		return offset.dot(movement) < 0.0
	var nearest := Geometry2D.get_closest_point_to_segment(wolf, from, to)
	return nearest.distance_squared_to(wolf) < clearance_squared


func current_route() -> PackedVector2Array:
	return _player_route.duplicate()


func move_distance_left() -> float:
	return _walk_remaining / Arena.UNIT if phase == Phase.WALK else 0.0


static func move_cost_per_unit(base_cost: float, effective_agility := STARTING_ATTRIBUTE,
		weapon_weight := 1.0, talent_multiplier := 1.0) -> float:
	var agility_factor := 1.0 + Rules.AGILITY_MOVE_FACTOR * maxf(0.0, effective_agility - STARTING_ATTRIBUTE)
	return clampf(base_cost * weapon_weight * talent_multiplier / agility_factor, Rules.MIN_MOVE_COST, Rules.MAX_MOVE_COST)


func player_move_cost_per_unit() -> float:
	var weight := 1.0
	match weapon:
		Weapon.GREATSWORD: weight = Rules.SWORD_MOVE_WEIGHT
		Weapon.BOW: weight = Rules.BOW_MOVE_WEIGHT
		Weapon.STAFF: weight = Rules.STAFF_MOVE_WEIGHT
	return move_cost_per_unit(Rules.PLAYER_BASE_MOVE_COST, agility, weight, move_talent_multiplier)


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
	_player_route = route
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
		return "玩家已倒下"
	if _battle_exit >= 0.0:
		return "正在脫戰"
	if wolf_health <= 0.0:
		return "野狼已倒下"
	if not has_weapon():
		return "需要先裝備武器"
	if not weapon_drawn:
		return "按 F 備好武器"
	if durability < Rules.DURABILITY_COST:
		return "%s耐久不足" % weapon_name()
	var special := _uses_special(use_heavy)
	if not has_attack(special):
		return "法杖無普通攻擊"
	if weapon == Weapon.STAFF and mana < MAGIC_BOLT_COST:
		return "魔力彈需要 %s MP" % fmt_skill_value(MAGIC_BOLT_COST)
	if weapon == Weapon.BOW and special:
		if phase in [Phase.PLACE, Phase.WALK, Phase.FOLLOW] or available_charge < MAX_CHARGE - EPS:
			return "狙擊需站定且滿條"
		if snipe_cooldown > EPS:
			return "狙擊冷卻 %.1f 秒" % snipe_cooldown
	if available_charge < MIN_FOLLOW_CHARGE - EPS:
		return "接招還差 %s 點讀條" % _fmt_shortfall(MIN_FOLLOW_CHARGE - available_charge)
	if not Arena.segment_clear(origin, wolf, Arena.WALL):
		return "矮牆擋住出手路線"
	var distance := origin.distance_to(wolf) / Arena.UNIT
	var reach := attack_range(special)
	if distance > reach + EPS:
		return "離野狼還差 %s 身位" % _fmt_shortfall(distance - reach)
	return ""


func wolf_is_approaching() -> bool:
	return wolf_state == Wolf.HOSTILE and not _wolf_route.is_empty()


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
	var hit := _hit_part(selected, heavy)
	var action := attack_name(heavy)
	var effect := _attack_effect(heavy)
	var damage := attack_damage_at(find_distance(), charge, heavy)
	var knockback := weapon == Weapon.GREATSWORD and heavy
	_recharge = Rules.HEAVY_RECHARGE_SECONDS if knockback else BASE_RECHARGE_SECONDS
	if weapon == Weapon.BOW and heavy:
		_recharge = Rules.SNIPE_RECHARGE_SECONDS
		snipe_cooldown = SNIPE_COOLDOWN
	if weapon == Weapon.STAFF:
		mana -= MAGIC_BOLT_COST
	charge = 0.0
	durability -= Rules.DURABILITY_COST
	close_choice()
	wolf_state = Wolf.HOSTILE
	if hit < 0:
		feedback.emit("%s偏離，落空。" % action)
		var miss := "magic_miss" if weapon == Weapon.STAFF else ("snipe_miss" if heavy else "bow_miss")
		impact.emit(miss, player, wolf, 0.0)
		return true
	_damage_wolf(damage, effect, action, part_name(hit), part_name(selected) if hit != selected else "")
	if knockback and wolf_state != Wolf.DOWN:
		var push := (wolf - player).normalized() * Rules.HEAVY_PUSH * Arena.UNIT
		wolf = Arena.forward_limit(wolf, wolf + push)
		_wolf_route.clear()
	return true


func _attack_effect(use_heavy: bool) -> String:
	match weapon:
		Weapon.BOW:
			return "snipe" if use_heavy else "bow_shot"
		Weapon.STAFF:
			return "magic_bolt"
		_:
			return "heavy" if use_heavy else "attack"


static func damage_value(source: float, coefficient: float, flat := 0.0, charge_factor := 1.0,
		range_factor := 1.0, received_factor := 1.0) -> float:
	return maxf(0.0, (flat + source * coefficient) * charge_factor * range_factor * received_factor)


func _attack_panel() -> float:
	return panel_magic_attack() if weapon == Weapon.STAFF else panel_physical_attack()


# x 為面板百分比，y 為招式固定加值。
func _attack_terms(use_heavy: bool) -> Vector2:
	match weapon:
		Weapon.BOW:
			return Rules.SNIPE_TERMS if use_heavy else Rules.SHOT_TERMS
		Weapon.STAFF:
			return Rules.BOLT_TERMS if use_heavy else Vector2.ZERO
		Weapon.GREATSWORD:
			return Rules.HEAVY_TERMS if use_heavy else Rules.SLASH_TERMS
		_:
			return Vector2.ZERO


func attack_base_damage(use_heavy: bool) -> float:
	var terms := _attack_terms(use_heavy)
	return damage_value(_attack_panel(), terms.x / 100.0, terms.y)


func attack_damage_at(distance: float, available_charge: float, use_heavy: bool) -> float:
	var terms := _attack_terms(use_heavy)
	return damage_value(_attack_panel(), terms.x / 100.0, terms.y, _charge_damage_multiplier(available_charge, use_heavy),
		_distance_damage_multiplier(distance, use_heavy))


func attack_damage_details(distance: float, available_charge: float, use_heavy: bool) -> String:
	var terms := _attack_terms(use_heavy)
	var details := "%s %s × %s%%" % ["面板魔攻" if weapon == Weapon.STAFF else "面板物攻",
		fmt_skill_value(_attack_panel()), fmt_skill_value(terms.x)]
	if terms.y != 0:
		details += " ＋ " + fmt_skill_value(terms.y)
	if _scales_with_charge(use_heavy):
		details += "\n讀條倍率（%s ＋ %s ÷ %s）→ %s%%" % [
			fmt_skill_value(Rules.CHARGE_DAMAGE_BASE), fmt_skill_value(available_charge), fmt_skill_value(Rules.CHARGE_DIVISOR),
			fmt_skill_value(_charge_damage_multiplier(available_charge, use_heavy) * 100.0)
		]
	return details + "\n距離 %s 身位　×%s%%" % [
		fmt_skill_value(distance), fmt_skill_value(_distance_damage_multiplier(distance, use_heavy) * 100.0)]


func _scales_with_charge(use_heavy: bool) -> bool:
	return weapon == Weapon.STAFF or (weapon == Weapon.GREATSWORD and use_heavy)


func _charge_damage_multiplier(available_charge: float, use_heavy: bool) -> float:
	return Rules.CHARGE_DAMAGE_BASE + available_charge / Rules.CHARGE_DIVISOR if _scales_with_charge(use_heavy) else 1.0


func _distance_damage_multiplier(distance: float, use_heavy: bool) -> float:
	match weapon:
		Weapon.BOW:
			if use_heavy:
				return Rules.SNIPE_LONG_MULTIPLIER if distance > Rules.SNIPE_FULL_DAMAGE_RANGE + EPS else 1.0
			return Rules.BOW_LONG_MULTIPLIER if distance > Rules.BOW_FULL_DAMAGE_RANGE + EPS else 1.0
		Weapon.STAFF:
			return Rules.MAGIC_BOLT_LONG_RANGE_MULTIPLIER if distance > Rules.MAGIC_BOLT_FULL_DAMAGE_RANGE + EPS else 1.0
		_:
			return Rules.SWORD_CLOSE_MULTIPLIER if distance <= Rules.SWORD_CLOSE_RANGE + EPS else 1.0


func _hit_part(selected: int, use_heavy: bool) -> int:
	if weapon == Weapon.GREATSWORD:
		return selected
	var exact_chance := Rules.SNIPE_EXACT if use_heavy else Rules.SHOT_EXACT
	var hit_chance := Rules.SNIPE_HIT if use_heavy else Rules.SHOT_HIT
	if weapon == Weapon.STAFF:
		exact_chance = Rules.BOLT_EXACT
		# The part of a bolt's deviation aimed at another enemy misses in a one-enemy fight.
		hit_chance = Rules.BOLT_HIT
	var roll := _rng.randf()
	if roll < exact_chance:
		return selected
	if roll < hit_chance:
		return (selected + _rng.randi_range(1, 2)) % 3
	return -1


func close_choice() -> void:
	if phase != Phase.WALK:
		phase = Phase.IDLE
		remaining = 0.0
		part = -1


func _defense_for(use_dodge: bool) -> Defense:
	if weapon == Weapon.GREATSWORD:
		return Defense.BLOCK
	if weapon == Weapon.STAFF and not use_dodge:
		return Defense.WARD
	return Defense.DODGE


func defense_name(use_dodge: bool = false) -> String:
	return ["格擋", "閃避", "魔力防禦"][_defense_for(use_dodge)]


func can_guard(use_dodge: bool = false) -> bool:
	return weapon_drawn and ready() and durability >= Rules.DURABILITY_COST \
		and (_defense_for(use_dodge) != Defense.WARD or mana >= WARD_COST)


func begin_guard(use_dodge: bool = false) -> bool:
	if not can_guard(use_dodge):
		return false
	guard_mode = _defense_for(use_dodge)
	_guard_hit = false
	dodge_unbalanced = false
	match guard_mode:
		Defense.DODGE:
			guard_left = DODGE_DURATION
			impact.emit("dodge_ready", player, player, 0.0)
		Defense.WARD:
			mana -= WARD_COST
			guard_left = WARD_DURATION
			feedback.emit("魔力防禦消耗 %s MP。" % fmt_skill_value(WARD_COST))
			impact.emit("ward", player, player, 0.0)
		_:
			guard_left = BLOCK_DURATION
			impact.emit("guard", player, player, 0.0)
	return true


func end_counter() -> void:
	counter_left = 0.0


func counter_damage() -> float:
	return damage_value(_attack_panel(), Rules.COUNTER_DAMAGE_RATE) if has_weapon() else 0.0


func counterattack() -> bool:
	if counter_left <= EPS or durability < Rules.DURABILITY_COST or not can_counter_reach():
		return false
	end_counter()
	guard_left = 0.0
	dodge_unbalanced = false
	_recharge = BASE_RECHARGE_SECONDS
	durability -= Rules.DURABILITY_COST
	var location := part_name(_rng.randi_range(0, 2))
	var damage := counter_damage()
	match weapon:
		Weapon.BOW:
			_damage_wolf(damage, "bow_shot", "反擊射擊", location)
		Weapon.STAFF:
			mana -= MAGIC_BOLT_COST
			_damage_wolf(damage, "magic_bolt", "反擊魔力彈", location)
		_:
			_damage_wolf(damage, "counter", "反擊", location)
	return true


func can_counter_reach() -> bool:
	return weapon_drawn and not defeated and wolf_health > 0.0 \
		and find_distance() <= attack_range(weapon == Weapon.STAFF) + EPS \
		and (weapon != Weapon.STAFF or mana >= MAGIC_BOLT_COST) and visible_wolf()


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
			player = _advance_route(player, _player_route, PLAYER_MOVE_SPEED * dt, true)
		if window_open:
			remaining -= slice
		_update_status(slice, dt)
		if defeated:
			return
		if wolf_state != Wolf.DOWN:
			_step_wolf(dt)
			if defeated:
				return
		# A hit at the defense deadline still uses the active defense.
		_step_guard(dt)
		if walking and _player_route.is_empty() and in_battle:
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
					feedback.emit("取得狼牙。")
				else:
					feedback.emit("已脫戰。")
		if slice <= TIME_EPS and phase in [Phase.WALK, Phase.PLACE, Phase.FOLLOW, Phase.AIM]:
			break
		unspent -= slice


func _update_status(real: float, dt: float) -> void:
	_clock += dt
	weapon_draw_cooldown = maxf(0.0, weapon_draw_cooldown - real)
	snipe_cooldown = maxf(0.0, snipe_cooldown - dt)
	_reentry_delay = maxf(0.0, _reentry_delay - dt)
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
			_hurt_player(damage_value(max_health, Rules.BLEED_RATE * bleed_stacks), "bleed")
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
		feedback.emit("%s結束，保留 %s 讀條。" % [defense_name(guard_mode == Defense.DODGE), fmt_charge(charge)])


func _step_wolf(dt: float) -> void:
	var distance := find_distance()
	if wolf_state == Wolf.ROAM:
		_sense_wolf(dt, distance)
		return
	if wolf_state == Wolf.RETREAT:
		wolf = _advance_route(wolf, _wolf_route, Rules.WOLF_MOVE_SPEED * dt)
		if _wolf_route.is_empty() or find_distance() > Rules.ALERT_LOST_DISTANCE:
			_retreat_from_combat()
		return
	if wolf_state in [Wolf.WATCH, Wolf.ALERT]:
		lost_target = lost_target + dt if distance >= Rules.ALERT_LOST_DISTANCE else 0.0
		if lost_target >= Rules.ALERT_LOST_SECONDS:
			_retreat_from_combat()
			return
		if distance <= Rules.WOLF_AUTO_SENSE_RANGE and visible_wolf():
			wolf_state = Wolf.HOSTILE
		elif wolf_state == Wolf.WATCH:
			return
		else:
			_wolf_charge(dt)
			return
	lost_target = lost_target + dt if distance >= Rules.CHASE_LOST_DISTANCE else 0.0
	if lost_target >= Rules.CHASE_LOST_SECONDS:
		_retreat_from_combat()
		return
	if not _wolf_route.is_empty():
		wolf = _advance_route(wolf, _wolf_route, Rules.WOLF_MOVE_SPEED * dt)
		_check_pursuit_limit()
		return
	if windup > 0.0:
		windup = maxf(0.0, windup - dt)
		if windup <= TIME_EPS:
			windup = 0.0
			_resolve_wolf_attack()
		return
	_wolf_charge(dt)
	if recovery > 0.0:
		recovery = maxf(0.0, recovery - dt)
		if recovery <= EPS and weapon != Weapon.GREATSWORD:
			end_counter()
		return
	if wolf_charge < MAX_CHARGE - EPS:
		return
	if wolf_attack == "撲咬":
		if distance > Rules.POUNCE_RANGE or not visible_wolf():
			_start_pursuit()
		else:
			pounce_hold += dt
			if pounce_hold >= Rules.POUNCE_HOLD:
				_start_windup(true)
		return
	if not visible_wolf() or distance > Rules.POUNCE_RANGE:
		_start_pursuit()
	elif distance <= Rules.BITE_RANGE and _rng.randf() < Rules.BITE_CHANCE:
		_start_windup(false)
	elif distance <= Rules.BITE_RANGE or _rng.randf() < Rules.POUNCE_CHANCE:
		wolf_attack = "撲咬"
		pounce_hold = 0.0
	else:
		_start_pursuit()


func _sense_wolf(dt: float, distance: float) -> void:
	if distance > Rules.WOLF_SENSE_RANGE:
		_awaiting_reapproach = false
	if _battle_exit >= 0.0 or _awaiting_reapproach or _reentry_delay > 0.0 \
			or distance > Rules.WOLF_SENSE_RANGE or not visible_wolf():
		_sense_left = 0.0
		return
	_sense_left -= dt
	if distance > Rules.WOLF_AUTO_SENSE_RANGE and _sense_left > 0.0:
		return
	_sense_left = Rules.WOLF_SENSE_INTERVAL
	var detection := Rules.WOLF_SENSE_BASE + (Rules.WOLF_SENSE_RANGE - distance) * Rules.WOLF_SENSE_PER_STEP
	if distance > Rules.WOLF_AUTO_SENSE_RANGE and _rng.randf() >= detection:
		return
	var reaction := _rng.randf()
	if reaction < Rules.WATCH_CHANCE:
		wolf_state = Wolf.WATCH
	elif reaction < Rules.WATCH_CHANCE + Rules.ALERT_CHANCE:
		wolf_state = Wolf.ALERT
	elif reaction < Rules.WATCH_CHANCE + Rules.ALERT_CHANCE + Rules.HOSTILE_CHANCE:
		wolf_state = Wolf.HOSTILE
	else:
		wolf_state = Wolf.RETREAT
		var away := (wolf - player).normalized() * Rules.RETREAT_DISTANCE * Arena.UNIT
		_wolf_route = Arena.path(wolf, Arena.within(wolf + away))


func _wolf_charge(dt: float) -> void:
	wolf_charge = minf(MAX_CHARGE, wolf_charge + dt * MAX_CHARGE / Rules.WOLF_RECHARGE_SECONDS)


func _start_pursuit() -> void:
	wolf_attack = ""
	pounce_hold = 0.0
	var destination := player.move_toward(wolf, Rules.CHASE_STOP_DISTANCE * Arena.UNIT)
	var route := Arena.path(wolf, destination)
	if route.is_empty():
		route = Arena.path(wolf, player)
	if route.is_empty() or Arena.length(route, wolf) < 0.1:
		return
	if _pursuit_origin == Vector2.INF:
		_pursuit_origin = wolf
	_wolf_route.clear()
	var rate := move_cost_per_unit(Rules.WOLF_BASE_MOVE_COST)
	var budget := wolf_charge / rate * Arena.UNIT
	var current := wolf
	var travelled := 0.0
	for point in route:
		var step_to := current.move_toward(point, budget - travelled)
		travelled += current.distance_to(step_to)
		_wolf_route.append(step_to)
		current = step_to
		if travelled >= budget - EPS:
			break
	wolf_charge = maxf(0.0, wolf_charge - travelled / Arena.UNIT * rate)


func _start_windup(pounce: bool) -> void:
	wolf_attack = "撲咬" if pounce else "快咬"
	windup = Rules.POUNCE_WINDUP if pounce else Rules.BITE_WINDUP
	_enter_battle(not visible_wolf())


func _resolve_wolf_attack() -> void:
	var pounce := wolf_attack == "撲咬"
	var hit := find_distance() <= (Rules.POUNCE_RANGE if pounce else Rules.BITE_RANGE) + EPS and visible_wolf()
	var received := 1.0
	wolf_attack = ""
	pounce_hold = 0.0
	wolf_charge = 0.0
	recovery = Rules.POUNCE_RECOVERY if pounce else Rules.BITE_RECOVERY
	_ambushed = false
	if hit:
		var damage_kind := "bite"
		if guard_left > 0.0 and durability >= Rules.DURABILITY_COST:
			durability -= Rules.DURABILITY_COST
			charge = 0.0
			_recharge = BASE_RECHARGE_SECONDS
			_guard_hit = true
			match guard_mode:
				Defense.DODGE:
					end_counter()
					if _rng.randf() < (Rules.UNBALANCED_DODGE_CHANCE if dodge_unbalanced else DODGE_CHANCE):
						dodge_unbalanced = false
						received = 0.0
						if _rng.randf() < (Rules.POUNCE_COUNTER_CHANCE if pounce else Rules.BITE_COUNTER_CHANCE) and can_counter_reach():
							counter_left = Rules.COUNTER_SECONDS
						feedback.emit("閃避成功。")
						impact.emit("dodge", wolf, player, 0.0)
					else:
						dodge_unbalanced = true
						damage_kind = "dodge_fail"
				Defense.WARD:
					received = Rules.WARD_RECEIVED
					damage_kind = "ward_hit"
				_:
					received = Rules.BLOCK_RECEIVED
					damage_kind = "blocked"
					if can_counter_reach():
						counter_left = Rules.COUNTER_SECONDS
		var damage := damage_value(Rules.WOLF_PHYSICAL_ATTACK, Rules.POUNCE_RATE if pounce else Rules.BITE_RATE, 0, 1, 1, received)
		if damage > 0.0:
			_hurt_player(damage, damage_kind)
			if defeated:
				return
			if _rng.randf() < Rules.BLEED_CHANCE:
				if bleed_stacks == 0:
					_bleed_tick = _clock + Rules.BLEED_INTERVAL
				bleed_stacks += 1
				_bleed_end = _clock + Rules.BLEED_DURATION
				feedback.emit("狼牙造成流血，%d 層。" % bleed_stacks)
	else:
		feedback.emit("野狼的%s落空。" % ("撲咬" if pounce else "快咬"))
		impact.emit("miss", wolf, player, 0.0)
	if pounce:
		var approach := maxf(0.0, wolf.distance_to(player) - Rules.WOLF_CLEARANCE)
		var goal := wolf.move_toward(player, minf(Rules.POUNCE_ADVANCE * Arena.UNIT, approach))
		wolf = Arena.forward_limit(wolf, goal)
		_check_pursuit_limit()


func _check_pursuit_limit() -> void:
	if _pursuit_origin != Vector2.INF and _pursuit_origin.distance_to(wolf) >= Rules.CHASE_LIMIT * Arena.UNIT:
		wolf = _pursuit_origin.move_toward(wolf, Rules.CHASE_LIMIT * Arena.UNIT)
		_retreat_from_combat()


func _retreat_from_combat() -> void:
	_reset_wolf()
	_reentry_delay = Rules.REENTRY_SECONDS
	_awaiting_reapproach = find_distance() <= Rules.WOLF_SENSE_RANGE
	if in_battle:
		_battle_exit = DISENGAGE_SECONDS
		close_choice()
		guard_left = 0.0
		dodge_unbalanced = false
		end_counter()


func _reset_wolf() -> void:
	wolf_state = Wolf.ROAM
	wolf_charge = 0.0
	wolf_attack = ""
	windup = 0.0
	pounce_hold = 0.0
	recovery = 0.0
	lost_target = 0.0
	_pursuit_origin = Vector2.INF
	_wolf_route.clear()


func _damage_wolf(amount: float, kind: String, action: String, location: String, aimed_location: String = "") -> void:
	wolf_health = maxf(0.0, wolf_health - amount)
	lost_target = 0.0
	var displayed_damage := fmt_skill_value(amount)
	var result := "%s命中%s，傷害 %s。" % [action, location, displayed_damage]
	if not aimed_location.is_empty():
		result = "%s偏離%s，命中%s，傷害 %s。" % [action, aimed_location, location, displayed_damage]
	feedback.emit(result)
	impact.emit(kind, player, wolf, amount)
	if wolf_health <= 0.0:
		wolf_state = Wolf.DOWN
		wolf_charge = 0.0
		windup = 0.0
		wolf_attack = ""
		_wolf_route.clear()
		_player_route.clear()
		_battle_exit = DISENGAGE_SECONDS
		end_counter()


func _hurt_player(amount: float, kind: String) -> void:
	if defeated:
		return
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		_defeat_player()
	var displayed_damage := fmt_skill_value(amount)
	var action := "承受 %s 點傷害。" % displayed_damage
	if kind == "blocked":
		action = "格擋成功，承受 %s 點傷害。" % displayed_damage
	elif kind == "ward_hit":
		action = "魔力防禦減輕傷害，承受 %s 點傷害。" % displayed_damage
	elif kind == "dodge_fail":
		action = "閃避失敗，承受 %s 點傷害。" % displayed_damage
	elif kind == "bleed":
		action = "流血扣除 %s 點生命。" % displayed_damage
	feedback.emit(action)
	impact.emit(kind, wolf, player, amount)


func _defeat_player() -> void:
	defeated = true
	_leave_battle()
	heavy = false
	bleed_stacks = 0
	_bleed_tick = 0.0
	_bleed_end = 0.0
	windup = 0.0
	pounce_hold = 0.0
	wolf_attack = ""
	_wolf_route.clear()


func _advance_route(from: Vector2, route: PackedVector2Array, budget: float, stops_at_wolf := false) -> Vector2:
	var travelled := 0.0
	var blocked := false
	while not route.is_empty():
		var next := route[0]
		var distance := from.distance_to(next)
		# A snapped position can equal its waypoint before float arithmetic spends the full budget.
		# Consume that waypoint even at zero budget so walking cannot hold the combat clock.
		var reaches_waypoint := distance <= budget + EPS
		var end := next if reaches_waypoint else from.move_toward(next, budget)
		if stops_at_wolf and _wolf_blocks_step(from, end):
			route.clear()
			blocked = true
			break
		travelled += distance if reaches_waypoint else from.distance_to(end)
		from = end
		if not reaches_waypoint:
			break
		budget = maxf(0.0, budget - distance)
		route.remove_at(0)
	if stops_at_wolf and phase == Phase.WALK:
		var steps := travelled / Arena.UNIT
		var cost := steps * _walk_cost_per_unit
		_walk_remaining = 0.0 if route.is_empty() else maxf(0.0, _walk_remaining - travelled)
		last_move_distance += steps
		last_move_cost += cost
		charge = maxf(0.0, charge - cost)
	if blocked:
		feedback.emit("野狼擋住去路，已停下。")
	return from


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
		return "不到 0.1"
	return fmt(ceilf((value - 0.000001) * 10.0) / 10.0)


static func part_name(index: int) -> String:
	return ["身體", "頭部", "腿部"][index]
