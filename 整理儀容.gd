extends Control

signal closed
const Look = preload("res://主角造型.gd")
const Keys = preload("res://共用/操作輸入.gd")
const Text = preload("res://文字/選單與序章文字.gd").Mirror
const PANEL := Vector2(1040, 628)
const PAPER := Color("e6dfd3")
const LINE := Color("716e69")
const DIM := Color("aaa6a1")
var build := 0
var hair := 0
var _hover := -1
var _cursor := -1


func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)


func open() -> void:
	build = Look.build
	hair = Look.hair
	_hover = -1
	_cursor = -1
	show()
	queue_redraw()


func _finish(save: bool) -> void:
	if save:
		Look.select(build, hair)
	hide()
	closed.emit()


func _activate(index: int) -> void:
	if index < 0:
		return
	if index < 2:
		build = index
	elif index < 10:
		hair = index - 2
	else:
		_finish(index == 11)
	queue_redraw()


func _ratio() -> float:
	return minf(1.0, minf(size.x / PANEL.x, size.y / PANEL.y))


func _origin() -> Vector2:
	return ((size - PANEL * _ratio()) * .5).round()


func _box(i: int) -> Rect2:
	if i < 2:
		return Rect2(508 + i * 250, 98, 236, 132)
	if i < 10:
		var j := i - 2
		return Rect2(508 + j % 4 * 124, 266 + j / 4 * 124, 114, 114)
	return Rect2(660 + (i - 10) * 174, 545, 160, 48)


func _gui_input(event: InputEvent) -> void:
	if not visible or not event is InputEventMouse:
		return
	if Keys.secondary(event):
		accept_event()
		_finish(false)
		return
	var point: Vector2 = (event.position - _origin()) / _ratio()
	var target := -1
	for i in 12:
		if _box(i).has_point(point):
			target = i
			break
	if _hover != target or _cursor != -1:
		_hover = target
		_cursor = -1
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if target >= 0 else CURSOR_ARROW
		queue_redraw()
	if Keys.primary(event):
		accept_event()
		_activate(target)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not Keys.key_press(event):
		return
	if Keys.matches(event, &"cancel"):
		get_viewport().set_input_as_handled()
		_finish(false)
		return
	if Keys.confirms_dialogue(event):
		get_viewport().set_input_as_handled()
		_activate(11 if _cursor < 0 else _cursor)
		return
	var dx := int(Keys.matches(event, &"move_right")) - int(Keys.matches(event, &"move_left"))
	var dy := int(Keys.matches(event, &"move_down")) - int(Keys.matches(event, &"move_up"))
	if dx == 0 and dy == 0:
		return
	get_viewport().set_input_as_handled()
	_hover = -1
	if _cursor < 0:
		_cursor = build
	var row := 0 if _cursor < 2 else (1 if _cursor < 6 else (2 if _cursor < 10 else 3))
	var starts := [0, 2, 6, 10]
	var counts := [2, 4, 4, 2]
	var col: int = _cursor - starts[row]
	var next := posmod(row + dy, 4)
	_cursor = starts[next] + posmod(col + dx, counts[next])
	queue_redraw()


func _label(s: String, x: int, y: int, w: int, pt: int, col := PAPER) -> void:
	draw_string(get_theme_default_font(), Vector2(x, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, pt, col)


func _line(x: float, y: float, x2: float, y2: float, col := LINE) -> void:
	draw_line(Vector2(x, y), Vector2(x2, y2), col)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0,0,0,.54))
	draw_set_transform(_origin(), 0, Vector2.ONE * _ratio())
	var panel := Rect2(Vector2.ZERO, PANEL)
	draw_rect(panel, Color("151516fa"))
	draw_rect(panel.grow(-1), DIM, false)
	draw_rect(panel.grow(-6), Color("4b4949"), false)
	_label(Text.TITLE, 0, 59, 1040, 30)
	_line(245, 48, 418, 48)
	_line(622, 48, 795, 48)
	_label(Text.BUILD, 397, 133, 96, 23)
	_label(Text.HAIR, 397, 301, 96, 23)
	_line(412, 248, 995, 248)
	_line(412, 523, 995, 523)
	var focus := maxi(_hover, _cursor)
	var shown := focus if focus in [0,1] else build
	var style := focus - 2 if focus >= 2 and focus < 10 else hair
	_mirror(shown, style)
	_label(Text.STYLES[style], 46, 575, 320, 21, PAPER)
	for i in 12:
		var box := _box(i)
		var pt := box.position
		var selected := i == build or i == hair + 2
		var light := i == 11
		draw_rect(box, PAPER if light else (Color("383431") if focus == i else Color("222122")))
		draw_rect(box, PAPER if selected or focus == i else LINE, false)
		if i < 2:
			_label("A" if i == 0 else "B", int(pt.x) + 6, int(pt.y) + 28, 36, 19)
			draw_texture_rect_region(Look.SPRITES, Rect2(pt+Vector2(86,6), Look.SIZE*2), Look.region(i, style))
		elif i < 10:
			var src := Vector2(i-2, shown) * Look.BUST + Vector2(6,0)
			draw_texture_rect_region(Look.PORTRAITS, Rect2(pt+Vector2.ONE, Vector2(112,112)), Rect2(src,Vector2(148,148)), Color.WHITE if selected or focus == i else Color(.83,.83,.83))
		else:
			_label(Text.APPLY if light else Text.CANCEL, int(pt.x), int(pt.y)+32, 160, 22, Color("181716") if light else PAPER)
		if selected:
			var r := box.grow(-5)
			for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
				var pos: Vector2 = r.position + corner * r.size
				draw_line(pos, pos+Vector2(11-22*corner.x,0), PAPER, 2)
				draw_line(pos, pos+Vector2(0,11-22*corner.y), PAPER, 2)
			var center := Vector2(box.end.x-15,pt.y+15)
			draw_colored_polygon(PackedVector2Array([center+Vector2.LEFT*5,center+Vector2.UP*5,center+Vector2.RIGHT*5,center+Vector2.DOWN*5]),PAPER)
		if i == focus:
			draw_rect(box.grow(3), PAPER, false, 1.5)


func _mirror(type: int, style: int) -> void:
	draw_set_transform(_origin()+Vector2(46,139)*_ratio(), 0, Vector2.ONE*_ratio())
	var cap := PackedVector2Array([Vector2(-10,-8),Vector2(-10,-21),Vector2(79,-32),Vector2(106,-44),Vector2(214,-44),Vector2(241,-32),Vector2(330,-21),Vector2(330,-8),Vector2(-10,-8)])
	draw_rect(Rect2(-10,-9,340,405), Color("353232"))
	draw_rect(Rect2(-10,-9,340,405), LINE, false)
	draw_colored_polygon(cap, Color("383433"))
	draw_polyline(cap, LINE, 1.3, true)
	_line(-8,-14,328,-14)
	draw_rect(Rect2(-1,-1,322,386),DIM,false)
	for j in 96:
		draw_rect(Rect2(0,j*4,320,4), Color("484544").lerp(Color("252328"),float(j)/96))
	draw_colored_polygon(PackedVector2Array([Vector2(0,219),Vector2(219,0),Vector2(253,0),Vector2(0,253)]),Color(1,1,1,.04))
	draw_texture_rect_region(Look.PORTRAITS,Rect2(Vector2.ZERO,Look.BUST*2),Rect2(Vector2(style,type)*Look.BUST,Look.BUST))
	draw_rect(Rect2(-16,384,352,14),Color("4b4541"))
	draw_rect(Rect2(-16,384,352,14),LINE,false)
	_line(-13,394,333,394,Color("2d2928"))
	draw_set_transform(_origin(),0,Vector2.ONE*_ratio())
