extends Control
## 只在進度變動時重排。任務文字不攔截走路與場景點擊。
const Ui = preload("res://共用/介面主題.gd")
const Quest = preload("res://任務紀錄.gd")
const WIDTH := 264
const ROW := 55
const PULSE_TIME := .42
const SWITCH_AT := 1.18
const REVEAL_END := SWITCH_AT + .32
# 只延後右側文字。任務本、背包和場景在拾取當下就讀到新進度。
var _transitions: Dictionary[String, float] = {}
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
	if not visible and not _transitions.is_empty():
		_transitions.clear()
		queue_redraw()
	set_process(not _transitions.is_empty())

func _refresh(changed_id := "", event := "") -> void:
	if event == "更新" and visible and changed_id in ids:
		_transitions[changed_id] = 0.0
	ids.clear()
	for kind in ["主線","支線","委託","隱藏"]:
		for id in book.entries:
			if book.entries[id].state == "進行中" and book.definitions[id].get("kind","") == kind:
				ids.append(id)
				break
		if ids.size() == 2: break
	for id in _transitions.keys():
		if id not in ids:
			_transitions.erase(id)
	size.y = ROW * ids.size() + 6
	set_exploring(exploring)
	queue_redraw()

func _process(delta: float) -> void:
	for id in _transitions.keys():
		_transitions[id] += delta
		if _transitions[id] >= REVEAL_END:
			_transitions.erase(id)
	set_process(not _transitions.is_empty())
	queue_redraw()

func _goal(id: String) -> String:
	var step: int = book.entries[id].step
	if _transitions.get(id, REVEAL_END) < SWITCH_AT:
		step -= 1
	return book.definitions[id].steps[step][0]

# 兩道柔光沿目標上緣掠過，範圍限在完成的這一行。
func _completion(y: int, age: float, alpha: float) -> void:
	var mark := Vector2(19, y + 42)
	var gold := Color("#f5d69a")
	var t := fmod(age, PULSE_TIME) / PULSE_TIME
	var light := sin(t * PI) if age < 2.0 * PULSE_TIME else 0.0
	if light > 0:
		var x := lerpf(32.0, 251.0, t)
		var l := maxf(10, x - 72)
		var r := minf(WIDTH, x + 65)
		var clear := Color(gold, 0)
		var lit := Color(gold, .29 * light)
		draw_polygon(PackedVector2Array([Vector2(l,y+28), Vector2(x,y+28), Vector2(r,y+28),
			Vector2(r,y+54), Vector2(x,y+54), Vector2(l,y+54)]), PackedColorArray([clear,lit,clear,clear,lit,clear]))
		draw_line(Vector2(33,y+28), Vector2(250,y+28), Color(gold,.68 * light), 1.4)
		draw_line(Vector2(x-7,y+28),Vector2(x+7,y+28), Color(Color.WHITE,light),1.5,true)
		draw_circle(mark, 8.0, Color(gold,.23 * light))
		draw_arc(mark, 6.0 + 7.0 * t, 0, TAU, 24, Color(gold,.6 * light), 1.0, true)
	draw_polyline(PackedVector2Array([mark + Vector2(-5,0), mark + Vector2(-1,4), mark + Vector2(6,-5)]),
		Color(gold.lerp(Color.WHITE,light), alpha), 2.0, true)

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
		var y := 3 + i * ROW
		var p := Vector2(19,y+15)
		draw_polyline(PackedVector2Array([p+Vector2.UP*7,p+Vector2.RIGHT*5,p+Vector2.DOWN*7,p+Vector2.LEFT*5,p+Vector2.UP*8]),gold,1.3,true)
		draw_circle(p,1.9,gold)
		_line(font,Vector2(33,y+20),spec.kind,13,gold)
		_line(heading,Vector2(70,y+21),id,18,Ui.BAG_TEXT)
		if i == 0: _line(font,Vector2(229,y+19),"[ J ]",12,Ui.BAG_MUTED)
		draw_line(Vector2(33,y+28),Vector2(250,y+28),Color(gold,.35))
		var age: float = _transitions.get(id, REVEAL_END)
		var pos := Vector2(33, y + 47)
		var ink := Color("#e0dbd1")
		if age < SWITCH_AT:
			ink = Color("#ffe6af", 1.0 - smoothstep(SWITCH_AT - .22, SWITCH_AT, age))
			_completion(y, age, ink.a)
		elif age < REVEAL_END:
			ink.a = smoothstep(SWITCH_AT, REVEAL_END, age)
			pos.y += 4 * (1.0 - ink.a)
		_line(font, pos, _goal(id), 13, ink)

func _line(font: Font, pos: Vector2, text: String, pt: int, ink: Color) -> void:
	draw_string_outline(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,3,Color(0,0,0,.64 * ink.a))
	draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,ink)
