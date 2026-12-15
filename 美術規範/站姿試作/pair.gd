extends SceneTree
# 獨立校對場景。沿用遊戲的房間、家具、鏡頭、光線與陰影，不變更主角圖集或劇情。
const Room = preload("res://序章木屋.gd")
const Game = preload("res://遊戲流程.gd")
const Looks = preload("res://主角造型.gd")
const Gait = preload("res://主角步態.gd")
var folder: String
var room: Room
var sprites: Array[Texture2D] = []
var render_size := Vector2i(1280,720)

func _initialize():
	folder = get_script().resource_path.get_base_dir() + "/"
	run.call_deferred()


func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = render_size
	for key in ["hero", "triss"]:
		var raw := Image.load_from_file(ProjectSettings.globalize_path(folder + key + ".png"))
		assert(raw != null and raw.get_size() == Vector2i(32,60))
		sprites.append(ImageTexture.create_from_image(raw))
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
	await snap("bedside")
	await in_room("room", Vector2(538,330))
	await closeup("near",4.85)
	# 臥室原本會裁切走廊外的居民，第二張先把預覽角色移至全場座標。
	room._resident.reparent(room._cabin, false)
	room._resident.position = Vector2.ZERO
	room._resident.scale = Vector2.ONE
	room._player = Vector2(1000,565)
	room._triss_pos = Vector2(1050,565)
	room._focus = Vector2(1025,530)
	room._reveal = -1
	room._place_camera(Vector3.ZERO)
	await snap("window")
	await in_room("sunroom", Vector2(373,360))
	await closeup("day",4.85)
	room.queue_free()
	await process_frame
	await process_frame
	quit()


func in_room(label: String, center: Vector2):
	# 中景另外擺鏡頭，兩人的原始位置保持不動。
	var area := Rect2i(192,104,896,512)
	room._cabin.scale = Vector2.ONE * 3.0
	room._cabin.position = Vector2(area.position) + center - room._player * 3.0
	await snap(label,area)


func closeup(label:String, scale:float):
	room._cabin.scale = Vector2.ONE * scale
	room._cabin.position = Vector2(render_size) * .5 - ((room._player + room._triss_pos) * .5 - Vector2(0,4)) * scale
	await snap(label,Rect2i(260,158,760,404))


func snap(label:String, region:=Rect2i()):
	room._actor.queue_redraw()
	room._resident.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image()
	if region.has_area():
		result=result.get_region(region)
	var err := result.save_png(folder+label+".png")
	assert(err == OK)
	print(label, " ",result.get_size(), " scale ",room._cabin.scale.x, "  light ",room._sun_at(room._player), " ",room._sun_at(room._triss_pos))


func draw_figure(id:int):
	var at := room._player if id==0 else room._triss_pos
	var canvas := room._actor if id==0 else room._resident
	var shade := room._player_shadow if id==0 else room._triss_shadow
	var sign_x := 1.0 if id==0 else -1.0
	var light := room._sun_at(at)
	# 鞋底取自每張站姿腳跟與鞋尖之間。換邊時光源留在世界座標。
	var shoes := Vector2(-5.5,4.5) if id==0 else Vector2(-4.5,4)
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
