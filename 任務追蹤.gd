extends Control
## 只在進度變動時重排。任務文字不攔截走路與場景點擊。
const Ui = preload("res://共用/介面主題.gd")
const Quest = preload("res://任務紀錄.gd")
const WIDTH := 264
const ROW := 55
var book: Quest
var ids: Array[String] = []
var exploring := false

func setup(data: Quest) -> void:
	book = data
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	offset_left = -WIDTH - 20
	offset_right = -20
	offset_top = 106
	book.changed.connect(_refresh)
	_refresh()

func set_exploring(value: bool) -> void:
	exploring = value
	visible = exploring and not ids.is_empty()

func _refresh(_id := "", _event := "") -> void:
	ids.clear()
	for kind in ["主線","支線","委託","隱藏"]:
		for id in book.entries:
			if book.entries[id].state == "進行中" and book.definitions[id].get("kind","") == kind:
				ids.append(id)
				break
		if ids.size() == 2: break
	size.y = ROW * ids.size() + 6
	set_exploring(exploring)
	queue_redraw()

func _draw() -> void:
	var font := get_theme_default_font()
	var heading := get_theme_font("font","JourneyHeading")
	var gold := Ui.BAG_ACCENT
	var shade := Color("#0e0e0e")
	var stops := [0, 34, 199, WIDTH]
	var fade := [0.0,.59,.59,.24]
	for i in 3:
		var left: int = stops[i]
		var right: int = stops[i+1]
		var a := Color(shade,fade[i])
		var b := Color(shade,fade[i+1])
		draw_polygon(PackedVector2Array([Vector2(left,0),Vector2(right,0),Vector2(right,size.y),Vector2(left,size.y)]),
			PackedColorArray([a,b,b,a]))
	for i in ids.size():
		var id := ids[i]
		var spec: Dictionary = book.definitions[id]
		var goal: String = spec.steps[book.entries[id].step][0]
		var y := 3 + i * ROW
		var p := Vector2(19,y+15)
		draw_polyline(PackedVector2Array([p+Vector2.UP*7,p+Vector2.RIGHT*5,p+Vector2.DOWN*7,p+Vector2.LEFT*5,p+Vector2.UP*8]),gold,1.3,true)
		draw_circle(p,1.9,gold)
		_line(font,Vector2(33,y+20),spec.kind,13,gold)
		_line(heading,Vector2(70,y+21),id,18,Ui.BAG_TEXT)
		if i == 0: _line(font,Vector2(229,y+19),"[ J ]",12,Ui.BAG_MUTED)
		draw_line(Vector2(33,y+28),Vector2(250,y+28),Color(gold,.35))
		_line(font,Vector2(33,y+47),goal,13,Color("#e0dbd1"))

func _line(font: Font, pos: Vector2, text: String, pt: int, ink: Color) -> void:
	draw_string_outline(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,3,Color(0,0,0,.64))
	draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,ink)
