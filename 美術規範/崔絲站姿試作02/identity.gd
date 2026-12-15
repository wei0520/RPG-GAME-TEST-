extends SceneTree
# 以「平常、睜眼」的對話立繪對照場景站姿。兩邊皆用最近鄰取樣。
const FACES := preload("res://NPC/001_崔絲/崔絲表情.png")
var root_dir: String
var pictures: Array[Texture2D] = []
var font := SystemFont.new()

func _initialize():
	root_dir = get_script().resource_path.get_base_dir() + "/"
	render.call_deferred()

func render():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1012, 432)
	font.font_names = PackedStringArray(["Microsoft JhengHei", "PingFang TC", "Noto Sans CJK TC"])
	font.font_weight = 600
	for key in ["front", "left", "right"]:
		var raw := Image.load_from_file(ProjectSettings.globalize_path(root_dir+"triss-"+key+".png"))
		assert(raw != null and raw.get_size() == Vector2i(32,60))
		pictures.append(ImageTexture.create_from_image(raw))
	var left := pictures[1].get_image()
	var right := pictures[2].get_image()
	for y in 60:
		for x in 32:
			assert(left.get_pixel(x,y) == right.get_pixel(31-x,y))
	print("Mirror match 1920/1920")
	var page := Node2D.new()
	root.add_child(page)
	page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	page.draw.connect(layout.bind(page))
	await process_frame
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(root_dir+"identity.png")
	assert(err == OK)
	quit()

func layout(p: Node2D):
	p.draw_rect(Rect2(0,0,1012,432),Color("#e6dfd0"))
	p.draw_texture_rect_region(FACES,Rect2(3,0,320,384),Rect2(0,0,160,192))
	for i in 2:
		var center := 500 + 326*i
		p.draw_texture_rect_region(pictures[i],Rect2(center-176,10,352,374),Rect2(0,0,32,34))
	p.draw_rect(Rect2(0,384,1012,48),Color("#d8d0c0"))
	for i in 3:
		var cx: int = [163,500,826][i]
		p.draw_string(font,Vector2(cx-145,416),["崔絲　對話立繪","正面","左側面"][i],HORIZONTAL_ALIGNMENT_CENTER,290,19,Color("#41332d"))
