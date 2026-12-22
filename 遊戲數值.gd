extends RefCounted
## 試玩版數值設定。距離用身位，秒數預設為戰鬥時間，機率用 0～1。
## 修改後重啟遊戲。調整平衡時同步更新「數值核對.md」與測試案例。

# 角色與新手裝備
const NAME_LIMIT := 12                        # 名字字數上限
const BAG_CAPACITY := 10                      # 基礎容量，擴充後由裝備配置管理
const PLAYER_MAX_HP := 100.0                  # 玩家生命上限
const STARTING_ATTRIBUTE := 1.0               # 起始屬性
const BASE_PHYSICAL := 7.0                    # 基礎物攻
const BASE_MAGIC := 7.0                       # 基礎魔攻
const INVESTMENT_BONUS := 0.5                 # 有效投入 n × (1 + 加成 × n / (平滑常數 + n))
const INVESTMENT_OFFSET := 50.0               # 成長曲線平滑常數
const ATTACK_PER_STRENGTH := 0.12             # 每點有效力量換算物攻
const MAGIC_PER_INTELLIGENCE := 0.15          # 每點有效智力換算魔攻
const STARTER_SWORD_ATTACK := 5.0             # 新手大劍物攻加值
const STARTER_BOW_ATTACK := 3.0               # 新手弓物攻加值
const STARTER_STAFF_MAGIC := 5.0              # 新手法杖魔攻加值
const MAX_DURABILITY := 50                    # 新手武器耐久上限
const DURABILITY_COST := 1                    # 每次出手、反擊或防禦接到一擊
const BASE_MANA := 20.0                       # 所有角色共用
const STARTER_STAFF_MANA := 6.0               # 新手法杖的 MP 上限加成
const MANA_TICK_SECONDS := 2.0                # 戰鬥回魔間隔
const MANA_PER_TICK := 1.0                    # 每次回復的魔力

# 行動與時鐘
const MAX_CHARGE := 100.0                     # 行動條上限
const MIN_FOLLOW_CHARGE := 60.0               # 走位後接招門檻
const EMPTY_GUARD_CHARGE := 70.0              # 空防到期保留值，與接招門檻獨立
const BASE_RECHARGE_SECONDS := 4.0            # 一般行動蓄滿時間
const HEAVY_RECHARGE_SECONDS := 6.0           # 重擊蓄滿時間
const SNIPE_RECHARGE_SECONDS := 5.0           # 狙擊蓄滿時間
const WOLF_RECHARGE_SECONDS := 6.2            # 野狼蓄滿時間
const CHOICE_SECONDS := 5.0                   # 實際秒數
const CHOICE_RATE := 0.25                     # 選擇行動時的世界速度
const WEAPON_DRAW_COOLDOWN := 7.0             # 實際秒數
const COUNTER_SECONDS := 1.0                  # 實際秒數，閃避反擊另受敵方收招限制
const DISENGAGE_SECONDS := 1.5                # 脫戰倒數

# 走位與交付
const UNIT := 58.0                            # 地圖座標單位／身位
const PLAYER_MOVE_SPEED := 2.5 * UNIT         # 玩家移速
const WOLF_MOVE_SPEED := 3.0 * UNIT           # 野狼移速
const PLAYER_BASE_MOVE_COST := 25.0           # 玩家每身位基準耗條
const WOLF_BASE_MOVE_COST := 22.0             # 野狼每身位基準耗條
const AGILITY_MOVE_FACTOR := 0.022            # 敏捷對走位耗條的影響
const MIN_MOVE_COST := 5.0                    # 每身位耗條下限
const MAX_MOVE_COST := 100.0                  # 每身位耗條上限
const SWORD_MOVE_WEIGHT := 1.2                # 大劍重量倍率
const BOW_MOVE_WEIGHT := 1.0                  # 弓重量倍率
const STAFF_MOVE_WEIGHT := 1.0                # 法杖重量倍率
const CAMP_REACH := 0.95                      # 營地交付半徑

# 主動招式。Vector2 的第一項為面板百分比，第二項為固定加值。
const SLASH_TERMS := Vector2(100, 0)          # 普通攻擊
const HEAVY_TERMS := Vector2(100, 4)          # 重擊
const SHOT_TERMS := Vector2(90, 0)            # 普通射擊
const SNIPE_TERMS := Vector2(120, 1)          # 狙擊
const BOLT_TERMS := Vector2(100, 0)           # 魔力彈
const CHARGE_DAMAGE_BASE := 0.5               # 重擊及魔力彈的起始倍率，須小於 1
const CHARGE_DIVISOR := MAX_CHARGE / (1.0 - CHARGE_DAMAGE_BASE) # 讀條倍率公式的除數，自動計算
const SWORD_RANGE := 1.5                      # 大劍射程
const SWORD_CLOSE_RANGE := 1.1                # 大劍近距離衰減界線
const SWORD_CLOSE_MULTIPLIER := 0.90          # 界線內傷害倍率
const HEAVY_PUSH := 1.0                       # 重擊最大擊退距離
const BOW_RANGE := 4.0                        # 普射射程
const BOW_FULL_DAMAGE_RANGE := 3.0            # 普射全傷距離
const BOW_LONG_MULTIPLIER := 0.85             # 普射遠距傷害倍率
const SNIPE_RANGE := 5.0                      # 狙擊射程
const SNIPE_FULL_DAMAGE_RANGE := 4.5          # 狙擊全傷距離
const SNIPE_LONG_MULTIPLIER := 0.95           # 狙擊遠距傷害倍率
const SNIPE_COOLDOWN := 9.0                   # 狙擊獨立冷卻
const MAGIC_RANGE := 4.5                      # 魔力彈射程
const MAGIC_BOLT_FULL_DAMAGE_RANGE := 3.5     # 魔力彈全傷距離
const MAGIC_BOLT_LONG_RANGE_MULTIPLIER := 0.90 # 魔力彈遠距傷害倍率
const MAGIC_BOLT_COST := 5.0                  # 魔力彈與法杖反擊耗魔
# EXACT 為指定部位命中率，HIT 為含偏至其他部位的總命中率。大劍必中。
const SHOT_EXACT := 0.85                      # 普射指定部位命中
const SHOT_HIT := 0.95                        # 普射總命中
const SNIPE_EXACT := 0.95                     # 狙擊指定部位命中
const SNIPE_HIT := 0.99                       # 狙擊總命中
const BOLT_EXACT := 0.80                      # 魔力彈指定部位命中
const BOLT_HIT := 0.90                        # 魔力彈總命中

# 防禦與反擊。承傷倍率為實際承受的比例。
const BLOCK_DURATION := 2.0                   # 格擋有效時間
const BLOCK_RECEIVED := 0.60                  # 格擋承傷倍率
const WARD_DURATION := 1.5                    # 魔力防禦有效時間
const WARD_COST := 3.0                        # 魔力防禦耗魔
const WARD_RECEIVED := 0.70                   # 魔力防禦承傷倍率
const DODGE_DURATION := 0.8                   # 閃避有效時間
const DODGE_BONUS_LIMIT := .35
const DODGE_HALF_BONUS := 50.0
const DODGE_CHANCE := 0.45                    # 一般閃避率
const UNBALANCED_DODGE_CHANCE := 0.40         # 失衡閃避率
const BITE_COUNTER_CHANCE := 0.20             # 閃避成功後第二次判定
const POUNCE_COUNTER_CHANCE := 0.60           # 閃過撲咬後的反擊機率
const COUNTER_DAMAGE_RATE := 0.70             # 三種武器的反擊傷害倍率

# 野狼感知與追擊
const WOLF_MAX_HP := 75.0                     # 野狼生命上限
const WOLF_SENSE_RANGE := 7.0                 # 感知與主動接戰半徑
const WOLF_AUTO_SENSE_RANGE := 2.0            # 視線暢通時必定發現的距離
const WOLF_SENSE_INTERVAL := 1.0              # 重新感知間隔
const WOLF_SENSE_BASE := 0.10                 # 感知最外圈機率
const WOLF_SENSE_PER_STEP := 0.18             # 每靠近一身位增加的機率
# 抽選依序為觀察、警戒、直接攻擊，剩下為退開。
const WATCH_CHANCE := 0.30                    # 觀察機率
const ALERT_CHANCE := 0.45                    # 警戒機率
const HOSTILE_CHANCE := 0.20                  # 直接攻擊機率
const RETREAT_DISTANCE := 2.5                 # 退開距離
const ALERT_LOST_DISTANCE := 9.0              # 解除觀察或警戒的距離
const ALERT_LOST_SECONDS := 2.0               # 解除警戒所需時間
const CHASE_LOST_DISTANCE := 12.0             # 停追距離
const CHASE_LOST_SECONDS := 3.0               # 停追所需無傷時間
const CHASE_LIMIT := 15.0                     # 距首次追近起點的最遠直線距離
const REENTRY_SECONDS := 2.5                  # 停追後再感知延遲
const CHASE_STOP_DISTANCE := 0.96             # 追近落點與玩家的距離
const WOLF_CLEARANCE := 0.72 * UNIT           # 走位避讓與撲咬靠近的間距

# 野狼出招與流血
const WOLF_PHYSICAL_ATTACK := 8.0             # 野狼物攻
const BITE_RANGE := 1.1                       # 快咬距離
const BITE_CHANCE := 0.70                     # 快咬範圍內，否則改用撲咬
const BITE_WINDUP := 0.57                     # 快咬前搖
const BITE_RECOVERY := 0.38                   # 快咬收招
const BITE_RATE := 1.0                        # 快咬物攻倍率
const POUNCE_RANGE := 2.0                     # 撲咬距離
const POUNCE_CHANCE := 0.70                   # 超出快咬、仍在撲咬範圍內，否則追近
const POUNCE_HOLD := 1.0                      # 撲咬起手前滿條等待
const POUNCE_WINDUP := 1.05                   # 撲咬前搖
const POUNCE_RECOVERY := 1.0                  # 撲咬收招
const POUNCE_RATE := 1.75                     # 撲咬物攻倍率
const POUNCE_ADVANCE := 1.0                   # 撲咬結算後最大靠近距離
const BLEED_CHANCE := 0.10                    # 受傷後流血機率
const BLEED_RATE := 0.02                      # 每層每跳扣最大 HP 的比例
const BLEED_INTERVAL := 1.0                   # 流血跳傷間隔
const BLEED_DURATION := 3.0                   # 流血持續時間

# 練習場木靶使用獨立的出手提示時間
const PRACTICE_WINDUP := 1.45                 # 木靶出手前搖
const PRACTICE_GUARD_MARGIN := 0.04           # 防禦按鈕預留時間
