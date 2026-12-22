extends RefCounted
## 預估和出手共用相同公式。命中與閃避使用呼叫端傳入的亂數。
const Rules = preload("res://遊戲數值.gd")
const Skills = preload("res://戰鬥/技能資料.gd")
const EPS := 0.001
const TIME_EPS := 0.00001


static func move_cost_per_unit(base_cost: float, effective_agility := Rules.STARTING_ATTRIBUTE,
		weapon_weight := 1.0, talent_multiplier := 1.0) -> float:
	var agility_factor := 1.0 + Rules.AGILITY_MOVE_FACTOR * maxf(0.0, effective_agility - Rules.STARTING_ATTRIBUTE)
	return clampf(base_cost * weapon_weight * talent_multiplier / agility_factor, Rules.MIN_MOVE_COST, Rules.MAX_MOVE_COST)


static func damage_value(source: float, coefficient: float, flat := 0.0, charge_factor := 1.0,
		range_factor := 1.0, received_factor := 1.0) -> float:
	return maxf(0.0, (flat + source * coefficient) * charge_factor * range_factor * received_factor)


static func charge_multiplier(skill: Skills.Attack, charge: float) -> float:
	return Rules.CHARGE_DAMAGE_BASE + charge / Rules.CHARGE_DIVISOR if skill.scales_with_charge else 1.0


static func range_multiplier(skill: Skills.Attack, distance: float) -> float:
	return skill.near_multiplier if distance <= skill.falloff_distance + EPS else skill.far_multiplier


static func base_damage(skill: Skills.Attack, panel: float) -> float:
	return damage_value(panel, skill.terms.x / 100.0, skill.terms.y)


static func attack_damage(skill: Skills.Attack, panel: float, distance: float, charge: float) -> float:
	return damage_value(panel, skill.terms.x / 100.0, skill.terms.y,
		charge_multiplier(skill, charge), range_multiplier(skill, distance))


enum DodgeResult { FAILED, EVADED, COUNTER }


static func dodge_chance(agility: float, unbalanced: bool) -> float:
	var extra := maxf(0.0, agility - Rules.STARTING_ATTRIBUTE)
	var base := Rules.UNBALANCED_DODGE_CHANCE if unbalanced else Rules.DODGE_CHANCE
	return base + Rules.DODGE_BONUS_LIMIT * extra / (Rules.DODGE_HALF_BONUS + extra)


# 閃避失敗不抽反擊。成功後依這一次敵方招式的反擊率再抽一次。
static func roll_dodge(chance: float, incoming: Skills.MonsterAttack, rng: RandomNumberGenerator) -> DodgeResult:
	if rng.randf() >= chance:
		return DodgeResult.FAILED
	return DodgeResult.COUNTER if rng.randf() < incoming.counter_chance else DodgeResult.EVADED


static func roll_part(skill: Skills.Attack, selected: int, rng: RandomNumberGenerator) -> int:
	if skill.exact_chance >= 1.0:
		return selected
	var roll := rng.randf()
	if roll < skill.exact_chance:
		return selected
	if roll < skill.hit_chance:
		return (selected + rng.randi_range(1, 2)) % 3
	return -1
