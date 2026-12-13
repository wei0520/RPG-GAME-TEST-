extends RefCounted
const Copy = preload("res://文字/名稱文字.gd")
const Words = preload("res://文字/共用文字.gd")
## 怪物原型。只記錄固定規格，位置、血量與讀條由「怪物行動」各自持有。
const Rules = preload("res://遊戲數值.gd")
const Skills = preload("res://戰鬥/技能資料.gd")

var id: StringName
var label: String
var max_hp: float
var physical_attack: float
var recharge_seconds: float
var move_speed: float
var base_move_cost: float
var clearance: float

var sense_range: float
var auto_sense_range: float
var sense_interval: float
var sense_base: float
var sense_per_step: float
var watch_chance: float
var alert_chance: float
var hostile_chance: float
var retreat_distance: float
var alert_lost_distance: float
var alert_lost_seconds: float
var chase_lost_distance: float
var chase_lost_seconds: float
var chase_limit: float
var chase_stop_distance: float
var reentry_seconds: float

var close_attack: Skills.MonsterAttack
var far_attack: Skills.MonsterAttack
var close_chance: float
var far_chance: float
var bleed_chance: float
var bleed_source: String


static func forest_wolf():
	var wolf := new()
	wolf.id = &"forest_wolf"
	wolf.label = Copy.Monster.WOLF
	wolf.max_hp = Rules.WOLF_MAX_HP
	wolf.physical_attack = Rules.WOLF_PHYSICAL_ATTACK
	wolf.recharge_seconds = Rules.WOLF_RECHARGE_SECONDS
	wolf.move_speed = Rules.WOLF_MOVE_SPEED
	wolf.base_move_cost = Rules.WOLF_BASE_MOVE_COST
	wolf.clearance = Rules.WOLF_CLEARANCE
	wolf.sense_range = Rules.WOLF_SENSE_RANGE
	wolf.auto_sense_range = Rules.WOLF_AUTO_SENSE_RANGE
	wolf.sense_interval = Rules.WOLF_SENSE_INTERVAL
	wolf.sense_base = Rules.WOLF_SENSE_BASE
	wolf.sense_per_step = Rules.WOLF_SENSE_PER_STEP
	wolf.watch_chance = Rules.WATCH_CHANCE
	wolf.alert_chance = Rules.ALERT_CHANCE
	wolf.hostile_chance = Rules.HOSTILE_CHANCE
	wolf.retreat_distance = Rules.RETREAT_DISTANCE
	wolf.alert_lost_distance = Rules.ALERT_LOST_DISTANCE
	wolf.alert_lost_seconds = Rules.ALERT_LOST_SECONDS
	wolf.chase_lost_distance = Rules.CHASE_LOST_DISTANCE
	wolf.chase_lost_seconds = Rules.CHASE_LOST_SECONDS
	wolf.chase_limit = Rules.CHASE_LIMIT
	wolf.chase_stop_distance = Rules.CHASE_STOP_DISTANCE
	wolf.reentry_seconds = Rules.REENTRY_SECONDS
	wolf.close_attack = Skills.MonsterAttack.new(&"bite", Copy.Monster.BITE, Rules.BITE_RANGE, Rules.BITE_WINDUP,
		Rules.BITE_RECOVERY, Rules.BITE_RATE, Rules.BITE_COUNTER_CHANCE)
	wolf.far_attack = Skills.MonsterAttack.new(&"pounce", Copy.Monster.POUNCE, Rules.POUNCE_RANGE, Rules.POUNCE_WINDUP,
		Rules.POUNCE_RECOVERY, Rules.POUNCE_RATE, Rules.POUNCE_COUNTER_CHANCE)
	wolf.far_attack.hold = Rules.POUNCE_HOLD
	wolf.far_attack.advance = Rules.POUNCE_ADVANCE
	wolf.close_chance = Rules.BITE_CHANCE
	wolf.far_chance = Rules.POUNCE_CHANCE
	wolf.bleed_chance = Rules.BLEED_CHANCE
	wolf.bleed_source = Words.WOLF_FANG
	return wolf
