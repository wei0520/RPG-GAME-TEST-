extends RefCounted
const Copy = preload("res://文字/名稱文字.gd")
## 每場戰鬥建立一份技能表。名稱只負責顯示，技能身分用固定 id。
const Rules = preload("res://遊戲數值.gd")


class Attack:
	var id: StringName
	var label: String
	var effect: String
	var miss_effect := ""
	var reach: float
	var terms: Vector2  # x 面板百分比，y 固定加值
	var magic := false
	var scales_with_charge := false
	var falloff_distance := INF
	var near_multiplier := 1.0
	var far_multiplier := 1.0
	var exact_chance := 1.0
	var hit_chance := 1.0
	var mana_cost := 0.0
	var recharge := Rules.BASE_RECHARGE_SECONDS
	var cooldown := 0.0
	var stationary := false
	var push := 0.0

	func _init(key: StringName, title: String, fx: String, distance: float, damage: Vector2) -> void:
		id = key
		label = title
		effect = fx
		reach = distance
		terms = damage


class Guard:
	var id: StringName
	var label: String
	var effect: String
	var duration: float
	var received: float
	var mana_cost: float

	func _init(key: StringName, title: String, fx: String, seconds: float, multiplier: float, mp := 0.0) -> void:
		id = key
		label = title
		effect = fx
		duration = seconds
		received = multiplier
		mana_cost = mp


class MonsterAttack:
	var id: StringName
	var label: String
	var reach: float
	var windup: float
	var recovery: float
	var rate: float
	var counter_chance: float
	var hold := 0.0
	var advance := 0.0
	var effect := "bite"

	func _init(key: StringName, title: String, distance: float, preparation: float,
			recovery_time: float, multiplier: float, counter: float) -> void:
		id = key
		label = title
		reach = distance
		windup = preparation
		recovery = recovery_time
		rate = multiplier
		counter_chance = counter


class Kit:
	var normal: Attack
	var special: Attack
	var counter: Attack

	func _init(primary: Attack, secondary: Attack, reaction: Attack) -> void:
		normal = primary
		special = secondary
		counter = reaction


var sword: Kit
var bow: Kit
var staff: Kit
var unarmed := Kit.new(null, null, null)
var block := Guard.new(&"block", Copy.Skill.BLOCK, "guard", Rules.BLOCK_DURATION, Rules.BLOCK_RECEIVED)
var dodge := Guard.new(&"dodge", Copy.Skill.DODGE, "dodge_ready", Rules.DODGE_DURATION, 0.0)
var ward := Guard.new(&"ward", Copy.Skill.WARD, "ward", Rules.WARD_DURATION, Rules.WARD_RECEIVED, Rules.WARD_COST)


func _init() -> void:
	var slash := Attack.new(&"slash", Copy.Skill.SLASH, "attack", Rules.SWORD_RANGE, Rules.SLASH_TERMS)
	var heavy := Attack.new(&"heavy", Copy.Skill.HEAVY, "heavy", Rules.SWORD_RANGE, Rules.HEAVY_TERMS)
	for skill: Attack in [slash, heavy]:
		skill.falloff_distance = Rules.SWORD_CLOSE_RANGE
		skill.near_multiplier = Rules.SWORD_CLOSE_MULTIPLIER
	heavy.scales_with_charge = true
	heavy.push = Rules.HEAVY_PUSH
	heavy.recharge = Rules.HEAVY_RECHARGE_SECONDS
	sword = Kit.new(slash, heavy, _counter(&"counter", Copy.Skill.COUNTER, "counter", slash))

	var shot := Attack.new(&"shot", Copy.Skill.SHOT, "bow_shot", Rules.BOW_RANGE, Rules.SHOT_TERMS)
	shot.miss_effect = "bow_miss"
	shot.falloff_distance = Rules.BOW_FULL_DAMAGE_RANGE
	shot.far_multiplier = Rules.BOW_LONG_MULTIPLIER
	shot.exact_chance = Rules.SHOT_EXACT
	shot.hit_chance = Rules.SHOT_HIT
	var snipe := Attack.new(&"snipe", Copy.Skill.SNIPE, "snipe", Rules.SNIPE_RANGE, Rules.SNIPE_TERMS)
	snipe.miss_effect = "snipe_miss"
	snipe.falloff_distance = Rules.SNIPE_FULL_DAMAGE_RANGE
	snipe.far_multiplier = Rules.SNIPE_LONG_MULTIPLIER
	snipe.exact_chance = Rules.SNIPE_EXACT
	snipe.hit_chance = Rules.SNIPE_HIT
	snipe.recharge = Rules.SNIPE_RECHARGE_SECONDS
	snipe.cooldown = Rules.SNIPE_COOLDOWN
	snipe.stationary = true
	bow = Kit.new(shot, snipe, _counter(&"counter_shot", Copy.Skill.COUNTER_SHOT, "bow_shot", shot))

	var bolt := Attack.new(&"bolt", Copy.Skill.BOLT, "magic_bolt", Rules.MAGIC_RANGE, Rules.BOLT_TERMS)
	bolt.miss_effect = "magic_miss"
	bolt.magic = true
	bolt.mana_cost = Rules.MAGIC_BOLT_COST
	bolt.scales_with_charge = true
	bolt.falloff_distance = Rules.MAGIC_BOLT_FULL_DAMAGE_RANGE
	bolt.far_multiplier = Rules.MAGIC_BOLT_LONG_RANGE_MULTIPLIER
	bolt.exact_chance = Rules.BOLT_EXACT
	bolt.hit_chance = Rules.BOLT_HIT
	var counter_bolt := _counter(&"counter_bolt", Copy.Skill.COUNTER_BOLT, "magic_bolt", bolt)
	counter_bolt.scales_with_charge = bolt.scales_with_charge
	counter_bolt.falloff_distance = bolt.falloff_distance
	counter_bolt.near_multiplier = bolt.near_multiplier
	counter_bolt.far_multiplier = bolt.far_multiplier
	staff = Kit.new(null, bolt, counter_bolt)


# 所有反擊沿用射程與耗魔，只有法杖繼承魔力彈的傷害折減。
static func _counter(key: StringName, title: String, fx: String, source: Attack) -> Attack:
	var skill := Attack.new(key, title, fx, source.reach, Vector2(Rules.COUNTER_DAMAGE_RATE * 100.0, 0))
	skill.magic = source.magic
	skill.mana_cost = source.mana_cost
	return skill
