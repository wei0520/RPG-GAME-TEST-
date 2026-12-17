extends Control

signal closed
const Controls = preload("res://共用/操作輸入.gd")
const Ui = preload("res://共用/介面主題.gd")
const Icons = preload("res://共用/物品圖示.gd")
const INK := Ui.BAG_TEXT
const GOLD := Ui.BAG_ACCENT
const FAINT := Ui.BAG_MUTED
const EDGE := Ui.BAG_EDGE
const PAGE := Vector2(826,480)
var book
var selected := ""
var panel := Control.new()

func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(panel)
	panel.size = PAGE
	panel.pivot_offset = PAGE * .5
	panel.draw.connect(_paper)
	resized.connect(_fit)

func _fit() -> void:
	panel.position = ((size - PAGE) * .5).round()
	panel.scale = Vector2.ONE * minf(1.0, minf(size.x / 866, size.y / 520))

func _paper() -> void:
	var bounds := Rect2(Vector2.ZERO,PAGE)
	panel.draw_rect(bounds.grow(5),Color(0,0,0,.48))
	panel.draw_rect(bounds, Color("#1d1b19"))
	panel.draw_rect(Rect2(5,5,240,470),Color("#151514"))
	# 書脊以固定細線與暗部壓出厚度。
	for i in 18:
		panel.draw_line(Vector2(245+i,7),Vector2(245+i,473),Color(0,0,0,.36*(1-i/18.0)))
	panel.draw_line(Vector2(244,7),Vector2(244,473),EDGE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 415
	for i in 3000:
		var at := Vector2(rng.randi_range(7,817),rng.randi_range(7,472))
		panel.draw_rect(Rect2(at,Vector2(rng.randi_range(1,3),1)),Color(GOLD,rng.randf_range(.01,.042)))
	panel.draw_rect(bounds.grow(-5),EDGE,false)
	for x in [10,816]:
		for y in [10,470]:
			var corner := Vector2(x,y)
			panel.draw_line(corner,corner+Vector2(24 if x==10 else -24,0),GOLD)
			panel.draw_line(corner,corner+Vector2(0,24 if y==10 else -24),GOLD)
	panel.draw_line(Vector2(29,82),Vector2(218,82),EDGE)
	if selected != "":
		panel.draw_line(Vector2(288,171),Vector2(777,171),EDGE)
		panel.draw_line(Vector2(372,303),Vector2(777,303),EDGE)
	# 酒紅色布書籤
	panel.draw_colored_polygon(PackedVector2Array([Vector2(32,0),Vector2(60,0),Vector2(60,67),Vector2(46,57),Vector2(32,67)]),Color("#794239"))
	_diamond(Vector2(46,35),7,GOLD,true)

func _diamond(at: Vector2, r: float, c: Color, fill: bool) -> void:
	var points := PackedVector2Array([at + Vector2.UP*r, at + Vector2.RIGHT*r*.8, at + Vector2.DOWN*r, at + Vector2.LEFT*r*.8, at + Vector2.UP*r])
	panel.draw_polyline(points,c,1.3,true)
	if fill: panel.draw_circle(at,2.2,c)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size), Color(0,0,0,.56))

func _text(parent: Control, s: String, x: int, y: int, pt: int, color: Color, width := 465, story := false) -> void:
	var label := Label.new()
	label.position = Vector2(x,y)
	label.size.x = width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = s
	if story: label.theme_type_variation = &"JourneyHeading"
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size",pt)
	label.add_theme_constant_override("line_spacing",6)
	parent.add_child(label)

func _button(parent: Control, s: String, x: int, y: int, w: int, action: Callable, active := false) -> void:
	var b := Button.new()
	b.text = s
	b.position = Vector2(x,y)
	b.size = Vector2(w,38)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_color_override("font_color", GOLD if active else INK)
	b.add_theme_font_size_override("font_size",17)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#393126") if active else Color.TRANSPARENT
	bg.border_width_left = 2 if active else 0
	bg.border_color = GOLD
	b.add_theme_stylebox_override("normal",bg)
	var hover := bg.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#463c30")
	b.add_theme_stylebox_override("hover",hover)
	b.add_theme_stylebox_override("pressed",hover)
	b.pressed.connect(action)
	parent.add_child(b)

func open(data, id := "") -> void:
	book = data
	selected = id
	show()
	_fit()
	panel.queue_redraw()
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	_text(panel,"任務本",80,23,30,INK,145,true)
	_button(panel,"關閉  [ J ]",683,22,112,_close)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(22,99)
	scroll.size = Vector2(218,353)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	var column := Control.new()
	column.custom_minimum_size.x = 198
	scroll.add_child(column)
	var y := 0
	for kind in ["主線","支線","委託","隱藏","已完成","逾期"]:
		var list := []
		for key in book.entries:
			var state: String = book.entries[key].state
			if (book.definitions[key].get("kind","") if state == "進行中" else state) == kind:
				list.append(key)
		if kind in ["隱藏","逾期"] and list.is_empty(): continue
		_text(column,kind,12,y,16,FAINT if list.is_empty() else GOLD,130)
		_text(column,str(list.size()),176,y,15,FAINT,24)
		y += 34
		for key in list:
			if selected == "": selected = key
			if key == selected: scroll.set_deferred("scroll_vertical",maxi(0,y - 296))
			_button(column,key,4,y,196,open.bind(data,key),key==selected)
			y += 47
		y += 15
	column.custom_minimum_size.y = y
	if selected == "":
		_text(panel,"目前沒有任務。",290,190,21,FAINT,400,true)
		return
	var spec: Dictionary = book.definitions[selected]
	var entry: Dictionary = book.entries[selected]
	var step: Array = spec.steps[entry.step]
	_text(panel,"%s　/　%s" % [spec.kind,entry.state],288,30,16,GOLD)
	_text(panel,selected,285,75,34,INK,400,true)
	_text(panel,"委託人　" + spec.giver,289,130,16,FAINT)
	var icon := Icons.icon(spec.get("icon",&""))
	if icon:
		var picture := TextureRect.new()
		picture.texture_filter = TEXTURE_FILTER_NEAREST
		picture.texture = icon
		picture.position = Vector2(699,73)
		picture.size = icon.get_size()*3
		picture.tooltip_text = Icons.TITLES[spec.icon]
		panel.add_child(picture)
	_text(panel,step[1],289,192,20,INK,485,true)
	_text(panel,"任務進度",289,291,16,GOLD)
	var history := ScrollContainer.new()
	history.position = Vector2(286,331)
	history.size = Vector2(494,85 if spec.get("abandon",false) else 110)
	history.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(history)
	var steps := VBoxContainer.new()
	steps.add_theme_constant_override("separation",10)
	history.add_child(steps)
	for i in range(entry.step,-1,-1):
		var current: bool = i == entry.step and entry.state == "進行中"
		var line := Label.new()
		line.text = spec.steps[i][0]
		line.add_theme_color_override("font_color",INK if current else FAINT)
		line.add_theme_font_size_override("font_size",18 if current else 16)
		line.custom_minimum_size = Vector2(474,29)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var margin := StyleBoxEmpty.new()
		margin.content_margin_left = 29
		line.add_theme_stylebox_override("normal",margin)
		line.draw.connect(_mark.bind(line,current,i < entry.step or entry.state == "已完成"))
		steps.add_child(line)
	if entry.state == "進行中" and spec.get("abandon",false):
		_button(panel,"放棄任務",646,418,128,_abandon)

func _mark(line: Label, active: bool, done: bool) -> void:
	if done:
		line.draw_polyline(PackedVector2Array([Vector2(4,14),Vector2(8,18),Vector2(16,8)]),FAINT,1.5,true)
	else:
		line.draw_polyline(PackedVector2Array([Vector2(10,6),Vector2(16,14),Vector2(10,22),Vector2(4,14),Vector2(10,6)]),GOLD,1.3,true)
		if active: line.draw_circle(Vector2(10,14),2,GOLD)

func _abandon() -> void:
	if book.finish(selected,"放棄"): open(book)

func _close() -> void:
	hide()
	closed.emit()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if Controls.matches(event,&"journal") or Controls.matches(event,&"cancel"):
		get_viewport().set_input_as_handled()
		_close()
