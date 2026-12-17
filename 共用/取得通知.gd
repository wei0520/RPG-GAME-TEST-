extends Control

const Icons = preload("res://共用/物品圖示.gd")
const Ui = preload("res://共用/介面主題.gd")
const LIMIT := 3
const SLIDE := .22
const HOLD := 3.0
const FADE := .45
const GAP := .16
const PITCH := 49.0

class Entry:
	var id: StringName
	var title: String
	var amount: int
	var icon: Texture2D
	var age := 0.0
	var y := 0.0
	var pulse := 0.0

var tracker: Control
var rows: Array[Entry] = []
var waiting: Array[Entry] = []
var _delay := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	set_process(not rows.is_empty())


func push(id: StringName, amount: int, title := "", icon: Texture2D = null) -> void:
	if amount <= 0 or id.is_empty():
		return
	for entry: Entry in rows + waiting:
		if entry.id == id:
			entry.amount += amount
			entry.age = minf(entry.age, SLIDE)
			entry.pulse = .22
			queue_redraw()
			return
	var entry := Entry.new()
	entry.id = id
	entry.title = title if not title.is_empty() else Icons.TITLES.get(id, String(id))
	entry.icon = icon if icon != null else Icons.icon(id)
	entry.amount = amount
	waiting.append(entry)
	_admit()
	set_process(true)


func _admit() -> void:
	if waiting.is_empty() or rows.size() >= LIMIT or _delay > 0:
		return
	# 先等空出的行距收合，避免連續掉寶向下擠進操作區。
	if not rows.is_empty() and rows.back().y > (LIMIT - 2) * PITCH:
		return
	var entry: Entry = waiting.pop_front()
	entry.y = 0.0 if rows.is_empty() else rows.back().y + PITCH
	rows.append(entry)
	_delay = GAP


func clear() -> void:
	rows.clear()
	waiting.clear()
	_delay = 0.0
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	_delay = maxf(0, _delay - delta)
	var redraw := false
	for i in range(rows.size() - 1, -1, -1):
		var entry := rows[i]
		var before := entry.age
		entry.age += delta
		if entry.age >= SLIDE + HOLD + FADE:
			rows.remove_at(i)
			redraw = true
			continue
		if before < SLIDE or entry.age >= SLIDE + HOLD or entry.pulse > 0 or entry.y != i * PITCH:
			redraw = true
		entry.y = move_toward(entry.y, i * PITCH, delta * 340)
		entry.pulse = maxf(0, entry.pulse - delta)
	_admit()
	if rows.is_empty() and waiting.is_empty():
		clear()
	elif redraw:
		queue_redraw()


func _start_y() -> float:
	var top := minf(size.y * .26, size.y * .55 - PITCH * LIMIT)
	if is_instance_valid(tracker) and tracker.visible:
		top = maxf(top, tracker.get_rect().end.y + 14)
	return maxf(12,top)


func _draw() -> void:
	var font := get_theme_font("font", "JourneyHeading")
	var figures := get_theme_font("font", "FieldNumber")
	var width := minf(222, size.x - 24)
	var y := _start_y()
	for entry in rows:
		var arrival := 1.0 - pow(1.0 - minf(1, entry.age / SLIDE), 3)
		var alpha := arrival * (1 - smoothstep(SLIDE + HOLD, SLIDE + HOLD + FADE, entry.age))
		var at := Vector2(size.x - width - 22 + (1 - arrival) * 68, y + entry.y).round()
		var ink := Color(1, 1, 1, alpha)
		draw_rect(Rect2(at + Vector2(0, 2), Vector2(width, 44)), Color("00000066") * ink)
		draw_rect(Rect2(at, Vector2(width, 44)), Color("151411ee") * ink)
		draw_rect(Rect2(at, Vector2(width, 44)), Ui.HUD_EDGE * ink, false)
		draw_rect(Rect2(at, Vector2(2, 44)), Ui.HUD_ACCENT * ink)
		if entry.icon:
			draw_texture_rect(entry.icon, Rect2(at + Vector2(8, 6), Vector2(32, 32)), false, ink)
		draw_line(at + Vector2(46, 10), at + Vector2(46, 34), Ui.BAG_RULE * ink)
		var count := "+%d" % entry.amount
		var space := figures.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string(font, at + Vector2(58, 29), entry.title, HORIZONTAL_ALIGNMENT_LEFT,
			maxf(1, width - 81 - space), 19, Ui.BAG_TEXT * ink)
		var tint := Ui.BAG_ACCENT.lerp(Color.WHITE, entry.pulse / .22)
		draw_string(figures, at + Vector2(width - 14 - space, 28), count,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 17, tint * ink)
