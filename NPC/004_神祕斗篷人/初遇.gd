extends Node

const Hood = preload("res://NPC/004_神祕斗篷人/場景動作.gd")
const Flow = preload("res://NPC/對話流程.gd")
const Profile = preload("res://NPC/角色資料.gd")
const Gear = preload("res://裝備配置.gd")
# 南北村道及西側農田小徑交會處，採用地圖座標，不依視窗大小觸發。
static func at_crossing(yard, at: Vector2) -> bool:
	var offset: Vector2 = (at - yard.hood_crossing) / yard.UNIT
	return (offset / Vector2(137, 67)).length_squared() <= 1.0
var room
var person := Profile.new()
var actor := Hood.new()
var beat := AudioStreamPlayer.new()

static func ready_to_meet(gear: Gear) -> bool:
	if gear.quests.entries.get(gear.quests.KNIVES, {}).get("state","") != "已完成":
		return false
	for cell in range(Gear.BAG_START, Gear.BAG_START + gear.bag_capacity()):
		var item := gear.item_at(cell)
		if item and item.item_id == Gear.Icons.CLEAN_KNIVES:
			return true
	return false

func _say(key: String) -> void:
	room._dialogue.show_dialogue(Flow.new(person, room.people, room._hero, key))
	await room._dialogue.closed

func _view(point: Vector2, zoom: float, duration: float) -> Tween:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(room, "_focus", point, duration)
	t.tween_method(room._place_camera, room._shot, Vector3(0,0,zoom), duration)
	return t

func _pulse(t: float) -> void:
	var power := smoothstep(0.,.26,t) * (1.-smoothstep(.31,1.,t))
	room._dizzy.focus_pulse(power,t*7.6)

func _wait(seconds: float) -> void:
	await create_tween().tween_interval(seconds).finished

func _step_to(point: Vector2, facing: Vector2) -> void:
	var previous: Vector2 = room._player
	if not room._clear_walk(previous,point): return
	room._player = point
	room._gait.advance(point - previous, get_process_delta_time())
	room._gait.facing = facing
	room._yard.follow(point)
	room._actor.queue_redraw()

func _step(direction: Vector2, distance: float, duration: float) -> void:
	var origin: Vector2 = room._player
	var target := origin + direction * distance
	if not room._clear_walk(origin,target): return
	await create_tween().tween_method(_step_to.bind(direction),origin,target,duration).finished
	room._gait.rest(direction)
	room._actor.queue_redraw()

func play(host) -> void:
	room = host
	room._waypoints.clear()
	room._arrival = room.Arrival.FLOOR
	room.set_active(false)
	room._dizzy.ended = true
	room._gait.rest(room._gait.facing)
	room._actor.queue_redraw()
	person.id = "004"
	person.display_name = "？？？"
	person.portraits = {"平常": preload("res://NPC/004_神祕斗篷人/神祕斗篷人.png")}
	person.dialogue_file = "res://NPC/004_神祕斗篷人/初遇.json"
	var yard = room._yard
	var tree: Node2D = yard.layout.get_node("下坡村道/老樹20")
	var hidden_at: Vector2 = tree.position + Vector2(-2,-65)
	var start: Vector2 = yard.hood_crossing + Vector2(202,-18) * yard.UNIT
	var ambient: float = room._birds.volume_db
	if room._birds_fade: room._birds_fade.kill()
	create_tween().tween_property(room._birds,"volume_db",-46.,.9)
	beat.stream = preload("res://素材/序章/藏身時的心跳與喘息.ogg")
	beat.volume_db = -32
	add_child(beat)
	beat.play()
	create_tween().tween_property(beat,"volume_db",-10.,1.1)
	room._dizzy.thought.text = ""
	room._dizzy.show()
	create_tween().tween_method(_pulse,0.,1.,1.65)
	room._curtain.modulate.a = 0.
	room._curtain.show()
	await create_tween().tween_property(room._curtain,"modulate:a",1.,.48).set_delay(.62).finished
	tree.get_parent().add_child(actor)
	tree.get_parent().move_child(actor,tree.get_index())
	actor.scale = Vector2.ONE / yard.UNIT
	actor.position = start / yard.UNIT
	actor.face(Vector2.UP)
	room._gait.rest(start - room._player)
	room._actor.queue_redraw()
	var center: Vector2 = (room._player + start)*.5 + Vector2(0,30)
	_view(center, .96, 1.55)
	await _wait(.56)
	room._dizzy.hide()
	await create_tween().tween_property(room._curtain,"modulate:a",0.,.72).finished
	room._curtain.hide()
	actor.face(room._player - start)
	var toward: Vector2 = room._player.direction_to(start)
	await _step(toward,-8.,.2)
	await _wait(.7)
	await _say("找到")
	# 第一聲後只讓現場失焦，不切換夢境畫面。
	room._dizzy.show()
	await create_tween().tween_method(_pulse,0.,1.,1.38).finished
	room._dizzy.hide()
	create_tween().tween_property(beat,"volume_db",-40.,1.4)
	await _say("預言")
	actor.face(Vector2.RIGHT)
	await _wait(.38)
	await _say("挽留")
	actor.walk_to(hidden_at)
	var seconds: float = start.distance_to(hidden_at * yard.UNIT) / (52. * yard.UNIT)
	_view(start.lerp(hidden_at * yard.UNIT,.53), .8, seconds)
	await _wait(.32)
	await _step(toward,40.,.42)
	while actor.position != hidden_at:
		await get_tree().process_frame
	await _wait(.18)
	actor.queue_free()
	await _wait(1.17)
	create_tween().tween_property(room._birds,"volume_db",ambient,1.6)
	await _say("消失")
	await _view(room._player - Vector2(0,39), 0., .95).finished
	room._encounter = null
	room._resume_exploration()
	queue_free()
