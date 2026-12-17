extends RefCounted

# 由旅程持有，不依附背包視窗或單一地圖。
const LIMIT := 130
const EPS := 0.000001
const STARTS := [0, 1, 10, 30, 60, 85, 111]
const STAGES := ["飢餓難耐", "極度飢餓", "飢餓", "微餓", "正常", "飽足", "過飽"]
signal stage_changed(index: int, rising: bool)
signal hunger_damage(loss: float)
signal changed
var started := true
var now := 0.0
var satiety := 100:
	set(value):
		satiety = clampi(value, 0, LIMIT)
		if satiety > 0:
			starve_time = 0.0
		if satiety < 85 or satiety > 110:
			heal_time = 0.0
var spent := 0.0
var starve_time := 0.0
var heal_time := 0.0
var health_ratio := 1.0
var meal_cell := -1
var meal
var meal_time := 0.0
var buffs: Array[Dictionary] = []


func stage_index() -> int:
	return STARTS.bsearch(satiety, false) - 1


func stage() -> String:
	return STAGES[stage_index()]


func _change_satiety(delta: int) -> void:
	var previous := stage_index()
	satiety += delta
	var current := stage_index()
	if previous != current:
		stage_changed.emit(current, current > previous)


func move_rate() -> float:
	if satiety > 110: return 1.15
	if satiety < 10: return 1.2
	return 1.1 if satiety < 30 else 1.0


func attack_rate() -> float:
	return .9 if satiety < 10 else 1.0


func speed_rate() -> float:
	return .5 if meal != null else 1.0


func progress() -> float:
	return clampf(meal_time / meal.eat_seconds, 0, 1) if meal != null else 0.0


func begin(actor, cell: int) -> bool:
	var item = actor.loadout.item_at(cell)
	if not started or actor.in_battle or actor.defeated or meal != null or item == null or not item.can_use or item.eat_seconds <= 0:
		return false
	if satiety + item.nutrition > LIMIT:
		return false
	meal = item
	meal_time = 0
	meal_cell = cell
	changed.emit()
	return true


func cancel() -> void:
	if meal == null: return
	meal = null
	meal_time = 0
	meal_cell = -1
	changed.emit()


func bonus(stat: StringName) -> float:
	var total := 0.0
	for buff in buffs:
		if buff.stat == stat and buff.until > now + EPS:
			total += buff.value
	return total


func _finish(actor) -> void:
	var food = meal
	var cell := meal_cell
	if actor.loadout.item_at(cell) != food or actor.in_battle or actor.defeated or satiety + food.nutrition > LIMIT:
		cancel()
		return
	meal = null
	meal_cell = -1
	meal_time = 0
	if not actor.loadout.remove_from_bag(cell, 1):
		changed.emit()
		return
	_change_satiety(food.nutrition)
	actor.mana = minf(actor.max_mana, actor.mana + food.restore_mp)
	for effect in food.food_buffs:
		buffs.append({"stat": effect.stat, "value": effect.value, "until": now + effect.duration})
	changed.emit()


# 切在每個事件的時點，切換戰鬥只改變消耗速度，不會重設進度。
func advance(actor, delta: float) -> void:
	if actor.in_battle or actor.defeated:
		cancel()
	if actor.in_battle:
		heal_time = 0.0
	if not started:
		now += delta
		actor.loadout.quests.tick(now)
		actor.loadout.expire_drops()
		health_ratio = actor.health / maxf(actor.max_health, EPS)
		return
	var left := delta
	while left > EPS and not actor.defeated:
		var speed := 2.0 if actor.in_battle else 1.0
		var healing: bool = not actor.in_battle and satiety >= 85 and satiety <= 110
		var dt := minf(left, (30.0 - spent) / speed) if satiety > 0 else minf(left, 10.0 - starve_time)
		if healing: dt = minf(dt, 10.0 - heal_time)
		if meal != null: dt = minf(dt, meal.eat_seconds - meal_time)
		now += dt
		left -= dt
		if satiety > 0: spent += dt * speed
		else: starve_time += dt
		if healing: heal_time += dt
		if meal != null: meal_time += dt
		for i in range(buffs.size() - 1, -1, -1):
			if buffs[i].until <= now + EPS:
				buffs.remove_at(i)
				changed.emit()
		if heal_time >= 10.0 - EPS:
			heal_time = 0.0
			actor.health = minf(actor.max_health, actor.health + actor.max_health * .01)
		if spent >= 30.0 - EPS:
			spent = 0.0
			_change_satiety(-1)
			changed.emit()
		if meal != null and meal_time >= meal.eat_seconds - EPS:
			_finish(actor)
		if satiety == 0 and starve_time >= 10.0 - EPS:
			starve_time = 0.0
			var before: float = actor.health
			actor.starve()
			hunger_damage.emit(before - actor.health)
	health_ratio = actor.health / maxf(actor.max_health, EPS)
	actor.loadout.quests.tick(now)
	actor.loadout.expire_drops()
