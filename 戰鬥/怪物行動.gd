extends RefCounted
## 單隻怪物的執行狀態。由戰鬥時鐘推進，命中、防禦與任務交由戰鬥流程結算。
const Route = preload("res://戰鬥/戰鬥路徑.gd")
const Arena = preload("res://戰場座標與路徑.gd")
const Rules = preload("res://遊戲數值.gd")
const Monster = preload("res://戰鬥/怪物資料.gd")
const Skills = preload("res://戰鬥/技能資料.gd")
const Calc = preload("res://戰鬥/戰鬥計算.gd")
const EPS := Calc.EPS
const TIME_EPS := Calc.TIME_EPS
const MAX_CHARGE := Rules.MAX_CHARGE

enum State { ROAM, WATCH, ALERT, HOSTILE, RETREAT, DOWN }

signal started
signal strike(skill: Skills.MonsterAttack)
signal recovered
signal withdrew

var data: Monster
var position: Vector2
var state := State.ROAM
var health: float
var charge := 0.0
var attack: Skills.MonsterAttack
var windup := 0.0
var hold := 0.0
var recovery := 0.0
var lost_target := 0.0
var route := Route.new()
var awaiting_reapproach := false
var _sense_left := 0.0
var _pursuit_origin := Vector2.INF
var _reentry_delay := 0.0


func _init(profile: Monster, spawn: Vector2) -> void:
	data = profile
	health = data.max_hp
	position = spawn


func step(dt: float, player: Vector2, exiting: bool, rng: RandomNumberGenerator) -> void:
	if state == State.DOWN:
		return
	_reentry_delay = maxf(0.0, _reentry_delay - dt)
	var distance := player.distance_to(position) / Arena.UNIT
	if state == State.ROAM:
		_sense(dt, distance, player, exiting, rng)
		return
	if state == State.RETREAT:
		position = route.advance(position, data.move_speed * dt)
		if route.points.is_empty() or player.distance_to(position) / Arena.UNIT > data.alert_lost_distance:
			_retreat(player)
		return
	if state in [State.WATCH, State.ALERT]:
		lost_target = lost_target + dt if distance >= data.alert_lost_distance else 0.0
		if lost_target >= data.alert_lost_seconds:
			_retreat(player)
			return
		if distance <= data.auto_sense_range and visible(player):
			state = State.HOSTILE
		elif state == State.WATCH:
			return
		else:
			recharge(dt)
			return
	lost_target = lost_target + dt if distance >= data.chase_lost_distance else 0.0
	if lost_target >= data.chase_lost_seconds:
		_retreat(player)
		return
	if not route.points.is_empty():
		position = route.advance(position, data.move_speed * dt)
		_check_pursuit_limit(player)
		return
	if windup > 0.0:
		windup = maxf(0.0, windup - dt)
		if windup <= TIME_EPS:
			var skill := attack
			cancel_attack()
			charge = 0.0
			recovery = skill.recovery
			strike.emit(skill)
		return
	recharge(dt)
	if recovery > 0.0:
		recovery = maxf(0.0, recovery - dt)
		if recovery <= EPS:
			recovered.emit()
		return
	if charge >= MAX_CHARGE - EPS:
		_choose_attack(dt, player, distance, rng)


func visible(player: Vector2) -> bool:
	return Arena.segment_clear(player, position, Arena.WALL)


func _choose_attack(dt: float, player: Vector2, distance: float, rng: RandomNumberGenerator) -> void:
	if attack != null:
		if distance > attack.reach or not visible(player):
			start_pursuit(player)
		else:
			hold += dt
			if hold >= attack.hold:
				start_windup(attack)
		return
	if not visible(player) or distance > data.far_attack.reach:
		start_pursuit(player)
		return
	var close := distance <= data.close_attack.reach
	if close and rng.randf() < data.close_chance:
		attack = data.close_attack
	elif close or rng.randf() < data.far_chance:
		attack = data.far_attack
	else:
		start_pursuit(player)
		return
	hold = 0.0
	if attack.hold <= 0.0:
		start_windup(attack)


func start_windup(skill: Skills.MonsterAttack) -> void:
	attack = skill
	windup = skill.windup
	started.emit()


func cancel_attack() -> void:
	attack = null
	hold = 0.0
	windup = 0.0


func _sense(dt: float, distance: float, player: Vector2, exiting: bool, rng: RandomNumberGenerator) -> void:
	if distance > data.sense_range:
		awaiting_reapproach = false
	if exiting or awaiting_reapproach or _reentry_delay > 0.0 \
			or distance > data.sense_range or not visible(player):
		_sense_left = 0.0
		return
	_sense_left -= dt
	if distance > data.auto_sense_range and _sense_left > 0.0:
		return
	_sense_left = data.sense_interval
	var detection := data.sense_base + (data.sense_range - distance) * data.sense_per_step
	if distance > data.auto_sense_range and rng.randf() >= detection:
		return
	var reaction := rng.randf()
	if reaction < data.watch_chance:
		state = State.WATCH
	elif reaction < data.watch_chance + data.alert_chance:
		state = State.ALERT
	elif reaction < data.watch_chance + data.alert_chance + data.hostile_chance:
		state = State.HOSTILE
	else:
		state = State.RETREAT
		var away := (position - player).normalized() * data.retreat_distance * Arena.UNIT
		route.points = Arena.path(position, Arena.within(position + away))


func recharge(dt: float) -> void:
	charge = minf(MAX_CHARGE, charge + dt * MAX_CHARGE / data.recharge_seconds)


func start_pursuit(player: Vector2) -> void:
	cancel_attack()
	var destination := player.move_toward(position, data.chase_stop_distance * Arena.UNIT)
	var path := Arena.path(position, destination)
	if path.is_empty():
		path = Arena.path(position, player)
	if path.is_empty() or Arena.length(path, position) < 0.1:
		return
	if _pursuit_origin == Vector2.INF:
		_pursuit_origin = position
	route.points.clear()
	var rate := Calc.move_cost_per_unit(data.base_move_cost)
	var budget := charge / rate * Arena.UNIT
	var current := position
	var travelled := 0.0
	for point in path:
		var step_to := current.move_toward(point, budget - travelled)
		travelled += current.distance_to(step_to)
		route.points.append(step_to)
		current = step_to
		if travelled >= budget - EPS:
			break
	charge = maxf(0.0, charge - travelled / Arena.UNIT * rate)


func advance_after_attack(player: Vector2, units: float) -> void:
	if units <= 0.0:
		return
	var approach := maxf(0.0, position.distance_to(player) - data.clearance)
	var goal := position.move_toward(player, minf(units * Arena.UNIT, approach))
	position = Arena.forward_limit(position, goal)
	_check_pursuit_limit(player)


func _check_pursuit_limit(player: Vector2) -> void:
	var limit := data.chase_limit * Arena.UNIT
	if _pursuit_origin != Vector2.INF and _pursuit_origin.distance_to(position) >= limit:
		position = _pursuit_origin.move_toward(position, limit)
		_retreat(player)


func _retreat(player: Vector2) -> void:
	state = State.ROAM
	charge = 0.0
	cancel_attack()
	recovery = 0.0
	lost_target = 0.0
	_pursuit_origin = Vector2.INF
	route.points.clear()
	_reentry_delay = data.reentry_seconds
	awaiting_reapproach = player.distance_to(position) / Arena.UNIT <= data.sense_range
	withdrew.emit()
