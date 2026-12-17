extends SceneTree

const Battle = preload("res://戰鬥與讀條.gd")
const Gear = preload("res://裝備配置.gd")
const Room = preload("res://序章木屋.gd")
const Game = preload("res://遊戲流程.gd")
const FIRST = Gear.BAG_START
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, error: String) -> void:
	if not ok:
		push_error(error)
		failures += 1


func _food() -> void:
	var probe := Battle.new()
	var status := probe.loadout.life
	var events := []
	var losses := []
	status.stage_changed.connect(func(index, rising): events.append([index, rising]))
	status.hunger_damage.connect(func(loss): losses.append(loss))
	status.satiety = 60
	status.advance(probe, 60)
	check(events == [[3, false]], "下降跨級只提示一次")
	probe.loadout.receive_gifts({"bread": 1})
	status.begin(probe, FIRST)
	status.advance(probe, 2)
	check(events.back() == [4, true], "進食跨級使用上升台詞")
	status.satiety = 1
	status.advance(probe, 48)
	check(events.size() == 3 and events.back() == [0, false] and losses == [3.0, 3.0], "歸零一次台詞，逐次顯示傷害")
	var hero := Battle.new()
	var gear := hero.loadout
	var life := gear.life
	gear.receive_gifts({"bread": 10})
	var food := gear.item_at(FIRST)
	life.advance(hero, 20)
	hero._enter_battle(false)
	life.advance(hero, 5)
	check(life.satiety == 99 and is_zero_approx(life.spent), "切換戰鬥保留消耗")
	hero._leave_battle()
	hero.health = 62
	life.advance(hero, 10)
	check(hero.health == 63, "飽足脫戰恢復")
	var cost := hero.player_move_cost_per_unit()
	var hit := hero.attack_damage_at(1,100,false)
	for row in [[130,1.15], [111,1.15], [110,1.0], [85,1.0], [84,1.0], [30,1.0], [29,1.1], [10,1.1], [9,1.2], [0,1.2]]:
		life.satiety = row[0]
		check(is_equal_approx(hero.player_move_cost_per_unit(), cost * row[1]), "移動耗條 %d" % row[0])
		check(is_equal_approx(hero.attack_damage_at(1,100,false), hit * (.9 if row[0] < 10 else 1.0)), "傷害 %d" % row[0])
	life.satiety = 126
	check(not hero.use_item(FIRST), "禁止超過 130")
	life.satiety = 125
	check(hero.use_item(FIRST), "剛好 130 可吃")
	life.advance(hero, 1.95)
	check(life.meal == food and food.amount == 10 and not gear.move(FIRST, FIRST + 1)
		and gear.split_stack(FIRST, 2) == -1 and not gear.remove_from_bag(FIRST, 1), "進食中鎖定該疊")
	life.advance(hero, .05)
	check(life.satiety == 130 and food.amount == 9 and hero.health == 63, "吃完只增加 5 點飽食度")
	life.satiety = 50
	hero.use_item(FIRST)
	hero._hurt_player(1,"physical")
	check(life.meal == null and food.amount == 9, "受擊中斷不消耗")
	hero.use_item(FIRST)
	hero._enter_battle(false)
	check(life.meal == null and food.amount == 9 and not hero.use_item(FIRST), "戰鬥禁止食用")
	check(gear.split_stack(FIRST, 2) == FIRST + 1 and hero.move_equipment(FIRST + 1,FIRST)
		and not hero.move_equipment(Gear.Slot.WEAPON, FIRST + 1), "戰鬥允許整理，禁止換裝")
	hero._leave_battle()
	food.food_buffs.append({"stat": &"strength", "duration": 12.0, "value": 3})
	for i in 2:
		hero.use_item(FIRST)
		life.advance(hero, 2)
	check(life.bonus(&"strength") == 6, "同種增益完全疊加")
	life.advance(hero, 10)
	check(life.bonus(&"strength") == 3, "每份增益獨立到期")
	life.advance(hero, 2)
	check(life.bonus(&"strength") == 0, "最後一份到期")


func _hunger() -> void:
	var hero := Battle.new()
	var life := hero.loadout.life
	life.advance(hero, 3000)
	check(life.satiety == 0 and hero.health == 100, "50 分鐘歸零不立即扣血")
	life.advance(hero, 9.99)
	check(hero.health == 100, "第十秒前無傷害")
	hero._enter_battle(false)
	hero.guard_left = 2
	life.advance(hero, .01)
	check(hero.health == 97 and not hero.dodge_unbalanced and hero.guard_left == 2, "飢餓無視防禦")
	life.advance(hero, 330)
	check(hero.starved and hero.defeated, "第 34 次飢餓傷害致死")
	hero = Battle.new()
	life = hero.loadout.life
	life.satiety = 0
	life.advance(hero, 8)
	hero.loadout.receive_gifts({"bread": 1})
	hero.use_item(FIRST)
	life.advance(hero, 2)
	check(hero.health == 100 and life.satiety == 5 and life.starve_time == 0, "同時吃完先解除飢餓")


func _ground() -> void:
	var hero := Battle.new()
	var gear := hero.loadout
	hero.durability = 17
	hero.move_equipment(Gear.Slot.WEAPON,FIRST)
	var at := Vector2(112,212)
	var drop := gear.drop(FIRST,1,&"客房",at,at)
	check(gear.pickup(drop,1,&"走廊",at) == 0, "場景隔離")
	gear.life.advance(hero,120)
	check(gear.pickup(drop,1,&"客房",at + Vector2(59,0)) == 0, "超出範圍")
	check(gear.pickup(drop,1,&"客房",at) == 1 and gear.item_at(FIRST).durability == 17, "回來仍保留耐久")
	gear.receive_gifts({"bread": 105})
	var rest := gear.drop(FIRST+2,6,&"客房",at,at)
	for i in 8: gear.store(Gear.Item.new("帽", Gear.Slot.HEAD))
	gear.remove_from_bag(FIRST+1,4)
	gear.life.advance(hero,299.9)
	check(gear.pickup(rest,6,&"客房",at) == 4 and rest.item.amount == 2 and gear.item_at(FIRST+1).amount == 99, "滿包部分拾取")
	gear.life.advance(hero,.1)
	check(gear.drops.is_empty() and gear.pickup(rest,1,&"客房",at) == 0, "五分鐘到期，不可從舊選單拾取")


func _run() -> void:
	_food()
	_hunger()
	_ground()
	var game := Game.new()
	root.add_child(game)
	var room := Room.new()
	room.people = game.people
	game._replace_view("creation", room)
	room._seated = false
	room._dismount = 1
	room._player = Vector2(920,530)
	room.set_active(true)
	var clock := game.people.loadout.life
	clock.advance(room._bag_model, 90)
	check(not clock.started and clock.spent == 0 and clock.satiety == 100 and clock.now == 90, "院長對話前世界照常而飽食度暫停")
	game.people.complete("002", "送行", 0)
	clock.advance(room._bag_model, 29)
	game.people.complete("002", "送行", 0)
	clock.advance(room._bag_model, 1)
	check(clock.satiety == 99, "院長對話後完整三十秒才扣一點")
	clock.satiety = 100
	game.people.grant_once("002","送行",7,{"silver":50,"bread":3})
	var gear := game.people.loadout
	room._open_bag()
	room._bag._perform_action(&"use",FIRST,gear.item_at(FIRST),1)
	room._process(1)
	check(room._bag.visible and gear.life.progress() == .5, "背包開啟期間進食")
	room._close_bag()
	room._process(.5)
	room._open_bag()
	room._process(.5)
	check(gear.item_at(FIRST).amount == 2 and gear.life.satiety == 105, "開關背包不中斷")
	room._bag._perform_action(&"discard", FIRST, gear.item_at(FIRST), 1)
	check(gear.drops.size() == 1, "孤兒院實際丟棄")
	room._close_bag()
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_G
	root.push_input(key,true)
	check(gear.drops.is_empty() and gear.item_at(FIRST).amount == 2, "孤兒院按 G 拾取")
	room.set_active(false)
	var before := gear.life.now
	room._process(1.0)
	check(gear.life.now == before, "劇情停止消耗")
	room.set_active(true)
	room._open_bag()
	gear.life.satiety = 0
	room._bag_model.health = 1
	room._process(10)
	check(is_instance_valid(game.death_overlay), "開著背包仍會餓死")
	game.show_title()
	game.queue_free()
	await create_timer(.5).timeout
	print("Survival regression: %d failed" % failures)
	quit(int(failures > 0))
