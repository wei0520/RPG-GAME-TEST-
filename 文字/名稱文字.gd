extends RefCounted
## 繁體中文。保留 %s、%d 等格式欄位及大括號內的操作名稱。


# 裝備
class Gear:
	const WEAPON := "武器"
	const HANDS := "手部"
	const WAIST := "腰部"
	const FEET := "足部"
	const NECK := "項鍊"
	const RING_ONE := "戒指一"
	const RING_TWO := "戒指二"
	const MAX_HEALTH := "生命上限"
	const WEAPON_PHYSICAL := "武器物攻"
	const MAX_MANA := "MP 上限"
	const WEAPON_MAGIC := "武器魔攻"


# 技能
class Skill:
	const BLOCK := "格擋"
	const DODGE := "閃避"
	const WARD := "魔力防禦"
	const SLASH := "普通攻擊"
	const HEAVY := "重擊"
	const COUNTER := "反擊"
	const SHOT := "普通射擊"
	const SNIPE := "狙擊"
	const COUNTER_SHOT := "反擊射擊"
	const BOLT := "魔力彈"
	const COUNTER_BOLT := "反擊魔力彈"


# 怪物
class Monster:
	const WOLF := "野狼"
	const BITE := "快咬"
	const POUNCE := "撲咬"
