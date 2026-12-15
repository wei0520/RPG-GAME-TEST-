extends SceneTree
# 獨立校對場景。沿用遊戲的房間、家具、鏡頭、光線與陰影，不變更主角圖集或劇情。
const Room = preload("res://序章木屋.gd")
const Game = preload("res://遊戲流程.gd")
const Looks = preload("res://主角造型.gd")
const Gait = preload("res://主角步態.gd")
var folder: String
var stance := 0
var front: Texture2D
var side: Texture2D
var panels: Array[Texture2D] = []
var heading := SystemFont.new()
var room: Room
var sprites: Array[Texture2D] = []
var render_size := Vector2i(1280,720)

func _initialize():
	folder = get_script().resource_path.get_base_dir() + "/"
	run.call_deferred()


func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = render_size
	var art = load(folder + "poses.gd")
	front = ImageTexture.create_from_image(art.make(art.FRONT))
	side = ImageTexture.create_from_image(art.make(art.RIGHT))
	sprites.append(ImageTexture.create_from_image(art.make(art.HERO)))
	sprites.append(front)
	room = Room.new()
	var game := Game.new()
	room.theme = game._make_theme()
	game.free()
	root.add_child(room)
	room.size = Vector2(render_size)
	room.sit_up(2.0)
	room._seated = false
	room._dismount = 1.0
	room.set_active(false)
	room._actor.draw.disconnect(room._draw_traveler)
	room._resident.draw.disconnect(room._draw_triss)
	room._actor.draw.connect(draw_figure.bind(0))
	room._resident.draw.connect(draw_figure.bind(1))
	for layer in [room._actor,room._resident]:
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	room._player = Room.BEDSIDE
	room._triss_pos = Room.TRISS
	room._focus = Room.BEDSIDE - Vector2(0,39)
	room._reveal = -1
	room._place_camera(Vector3.ZERO)
	# 保留臥室兩個停留點，分別檢查面向鏡頭和轉向主角。
	for i in 2:
		stance = i
		sprites[1] = front if i == 0 else side
		room._place_camera(Vector3.ZERO)
		panels.append(await capture(Rect2i(468,333,392,168),"bed-front" if i == 0 else "bed-left"))
		await closeup()
	# 走廊換邊，讓右側面、窗光及地面投影一起入鏡。
	room._resident.reparent(room._cabin, false)
	room._resident.position = Vector2.ZERO
	room._resident.scale = Vector2.ONE
	stance = 2
	room._player = Vector2(1050,565)
	room._triss_pos = Vector2(1000,565)
	room._focus = Vector2(1025,530)
	room._reveal = -1
	room._place_camera(Vector3.ZERO)
	await capture(Rect2i(),"light-right")
	room._cabin.scale = Vector2.ONE * 4.0
	room._cabin.position = Vector2(render_size)*.5 - (Vector2(1025,559))*4.0
	await capture(Rect2i(280,160,720,400),"window")
	room.queue_free()
	await process_frame
	await process_frame
	root.size = Vector2i(786,484)
	var page := Node2D.new()
	root.add_child(page)
	page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	page.draw.connect(compare.bind(page))
	await process_frame
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(folder+"scene.png")
	assert(err == OK)
	quit()


func closeup():
	room._cabin.scale = Vector2.ONE*4.45
	room._cabin.position = Vector2(render_size)*.5 - ((room._player+room._triss_pos)*.5-Vector2(0,4))*4.45
	panels.append(await capture(Rect2i(444,226,392,268)))


func capture(region: Rect2i, label := "") -> Texture2D:
	room._actor.queue_redraw()
	room._resident.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image()
	if not label.is_empty():
		var picture := result.get_region(region) if label == "window" else result
		var err := picture.save_png(folder+label+".png")
		assert(err == OK)
		print(label, " ",picture.get_size(), " scale ",room._cabin.scale.x)
	if region.has_area():
		result = result.get_region(region)
	return ImageTexture.create_from_image(result)


func compare(p: Node2D):
	heading.font_names=PackedStringArray(["Microsoft JhengHei","PingFang TC","Noto Sans CJK TC"])
	heading.font_weight=600
	p.draw_rect(Rect2(0,0,786,484),Color("#d6cdbb"))
	p.draw_rect(Rect2(0,0,786,46),Color("#e6dfd0"))
	for i in 2:
		p.draw_string(heading,Vector2(i*394,30),["面向玩家","轉向主角"][i],HORIZONTAL_ALIGNMENT_CENTER,392,19,Color("#41332d"))
		p.draw_texture(panels[2*i+1],Vector2(i*394,46))
		p.draw_texture(panels[2*i],Vector2(i*394,316))


func draw_figure(id:int):
	var at := room._player if id==0 else room._triss_pos
	var canvas := room._actor if id==0 else room._resident
	var shade := room._player_shadow if id==0 else room._triss_shadow
	var sign_x := -1.0 if (id == 0 and stance == 2) or (id == 1 and stance == 1) else 1.0
	var light := room._sun_at(at)
	# 鞋底取自每張站姿腳跟與鞋尖之間。換邊時光源留在世界座標。
	var shoes := Vector2(-5.5,4.5) if id==0 else (Vector2(-4,4) if stance == 0 else Vector2(-1.5,3.5))
	if sign_x < 0:
		shoes = Vector2(-shoes.y, -shoes.x)
	shoes *= .79 * Gait.ROOM_SCALE
	shade.place(at,light,Vector3(shoes.x,0,0),Vector3(shoes.y,0,0))
	if sign_x<0:
		light = Vector3(light.y, light.x, light.z)
	var cloth := Color("#dedede").lightened(.08)
	var sun := Color(1.18,1.15,1.09)
	var left := cloth.lerp(sun,light.x)
	var right := cloth.lerp(sun,light.y)
	var hem := cloth.lerp(Color(1.04,1.02,1.),light.z)
	canvas.draw_set_transform(Gait.origin(at),0.0,Vector2(sign_x,1)*Gait.ROOM_SCALE)
	for part in [Rect2(0,0,32,23),Rect2(0,23,32,12),Rect2(0,35,32,8),Rect2(0,43,16,17),Rect2(16,43,16,17)]:
		var y:float=part.position.y
		Looks.draw_strip(canvas,Vector2.ZERO,part,Vector2.ZERO,Vector2.ZERO,
				left if y<35 else hem,right if y<35 else hem,left if y<23 else hem,right if y<23 else hem,
				Vector2.ZERO,Vector2.ZERO,sprites[id])
	canvas.draw_set_transform(Vector2.ZERO)
