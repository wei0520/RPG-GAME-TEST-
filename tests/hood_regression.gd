extends SceneTree
const Room=preload("res://序章木屋.gd")

func _initialize(): run.call_deferred()
func run():
	var room=Room.new()
	room.theme=Room.Ui.build()
	root.add_child(room)
	room.size=Vector2(1280,720)
	room._seated=false
	room._dismount=1.
	room._player=Room.House.GATE_STEP
	room.set_active(true)
	var gear=room.people.loadout
	gear.quests.accept(gear.quests.KNIVES,gear)
	var key=InputEventKey.new()
	key.keycode=KEY_E
	key.pressed=true
	room._unhandled_key_input(key)
	while room._crossing: await process_frame
	if not (room._outside):
		push_error("初遇流程檢查失敗，請查看下方行號")
		quit(1)
		return
	room._hero="路易"
	var y=room._yard
	room._player=y.forge_at
	room._focus=room._player
	room._place_camera(Vector3.ZERO)
	y.follow(room._player)
	if not (gear.receive_gifts({gear.Icons.KNIVES:1}) and gear.quests.advance(gear.quests.KNIVES,0)):
		push_error("初遇流程檢查失敗，請查看下方行號")
		quit(1)
		return
	if not (gear.sharpen_knife()):
		push_error("初遇流程檢查失敗，請查看下方行號")
		quit(1)
		return
	room._talk_smith()
	var box=room._dialogue
	box._close()
	if not (room._leaving_forge):
		push_error("初遇流程檢查失敗，請查看下方行號")
		quit(1)
		return
	room._waypoints.append(room._player+Vector2(110,0))
	for step in 20: room._process(.05)
	if room._encounter or not room._active:
		push_error("不可在鐵匠鋪觸發")
		quit(1)
		return
	room._player = y.hood_crossing + Vector2(0,85)
	room._waypoints = y.grid.route(room._player,y.hood_crossing)
	room._focus = room._player
	room._place_camera(Vector3.ZERO)
	y.follow(room._player)
	Engine.time_scale=3
	for event in ["找到","預言","挽留","消失"]:
		while not box.visible: await process_frame
		if not (box._flow.event==event):
			push_error("初遇流程檢查失敗，請查看下方行號")
			quit(1)
			return
		await create_timer(.97).timeout

		for i in (9 if event=="預言" else 1):
			print(box._body.text)
			box._finish_line()
			box._advance()
		if event=="找到":
			if not (room._dizzy.visible and not room._active):
				push_error("初遇流程檢查失敗，請查看下方行號")
				quit(1)
				return
			await create_timer(.38).timeout

	await create_timer(1.2).timeout
	if not (room._active and room._dizzy.ended and room.people.completed("004","消失")):
		push_error("初遇流程檢查失敗，請查看下方行號")
		quit(1)
		return
	room._player=y.forge_at
	room._talk_smith()
	box._close()
	if room._leaving_forge:
		push_error("初遇流程檢查失敗，請查看下方行號")
		quit(1)
		return
	room.queue_free()
	await create_timer(1.0).timeout
	print("hood OK")
	quit()
