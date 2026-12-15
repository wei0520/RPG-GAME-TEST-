extends SceneTree
# 重建三張 32 × 60 RGBA 站姿與 7 倍對照。站姿內不含投影或標籤。
var folder: String
var raws: Array[Texture2D] = []
var font := SystemFont.new()
const SIZE := Vector2i(704, 518)

func _initialize():
	folder = get_script().resource_path.get_base_dir() + "/"
	run.call_deferred()


func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = SIZE
	font.font_names = PackedStringArray(["Microsoft JhengHei", "PingFang TC", "Noto Sans CJK TC"])
	font.font_weight = 600
	var drawing = load(folder + "poses.gd")
	var mirrored := []
	for row in drawing.RIGHT:
		var flip := ""
		for x in 32:
			flip += row[31-x]
		mirrored.append(flip)
	var names := ["triss-front", "triss-left", "triss-right"]
	for rows in [drawing.FRONT, mirrored, drawing.RIGHT]:
		var img: Image = drawing.make(rows)
		var label: String = names[raws.size()]
		var palette := {}
		var glints := 0
		var soft := 0
		for y in 60:
			for x in 32:
				var p := img.get_pixel(x,y)
				if p.a8 > 0:
					if y < 20 and p.to_html(false).to_upper() == drawing.PALETTE["Z"]:
						glints += 1
					palette[p.to_html(false)] = true
					if p.a8 < 255:
						soft += 1
		var box := img.get_used_rect()
		print(label, " ", box, " colors ", palette.size(), " semi ", soft, " glints ", glints)
		assert(glints == (2 if label == "triss-front" else 1))
		assert(img.get_size() == Vector2i(32,60))
		assert(box.size.x >= 20 and box.size.x <= 27)
		assert(box.size.y >= 57 and box.size.y <= 59 and box.end.y == 60)
		assert(palette.size() <= 32 and soft == 0)
		var err := img.save_png(folder + label + ".png")
		assert(err == OK)
		raws.append(ImageTexture.create_from_image(img))
	var board := Node2D.new()
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(board)
	board.draw.connect(show_reference.bind(board))
	await process_frame
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(folder + "poses.png")
	assert(err == OK)
	quit()


func show_reference(p: Node2D):
	var ground := 446
	p.draw_rect(Rect2(Vector2.ZERO, SIZE), Color("#e6dfd0"))
	p.draw_rect(Rect2(0, ground, SIZE.x, SIZE.y-ground), Color("#d8d0c0"))
	for i in 2:
		var cx := 188 + 328 * i
		for a in [0,1]:
			var radius := (76 if a == 0 else 59) if i == 0 else (66 if a == 0 else 48)
			p.draw_set_transform(Vector2(cx,ground), 0, Vector2(radius, 9-a*4))
			p.draw_circle(Vector2.ZERO, 1, Color("#49393621") if a == 0 else Color("#43393534"), true,-1, true)
		p.draw_set_transform(Vector2(cx,ground), 0, Vector2.ONE)
		p.draw_texture_rect(raws[i], Rect2(-112,-420,224,420), false)
		p.draw_set_transform(Vector2.ZERO)
		p.draw_string(font,Vector2(cx-140,492),["正面","左側面"][i],HORIZONTAL_ALIGNMENT_CENTER,280,22,Color("#302925"))
