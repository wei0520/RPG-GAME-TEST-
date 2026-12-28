extends RefCounted

const Copy = preload("res://文字/戰鬥文字.gd")
const Names = preload("res://文字/名稱文字.gd")
const Words = preload("res://文字/共用文字.gd")

const Arena = preload("res://戰場座標與路徑.gd")
const Encounter = preload("res://戰鬥與讀條.gd")
const AMBER := Color("#eeeeee")
const BRASS := Color("#878787")
const BRIGHT := Color("#fafafa")
const PALE := Color("#ffffff")
const MOSS := Color("#e6e6e6")
const MOSS_EDGE := Color("#a0a0a0")
const CORAL := Color("#e1e1e1")
const EMBER := Color("#969696")
const DUST := Color("#b6b6b6")
const MAGIC := Color("#d5d5d5")
const INK := Color("#151515")
const MAX_AGE := 0.85


static func damage_text(kind: String, amount: float) -> String:
	var number := "−" + Encounter.fmt_skill_value(amount)
	match kind:
		"blocked": return Names.Skill.BLOCK + " " + number
		"ward_hit": return Names.Skill.WARD + " " + number
		"dodge_fail": return Copy.DODGE_FAILED + " " + number
		"bleed": return Copy.BLEED + " " + number
	return number


static func draw_effect(canvas: CanvasItem, event: Dictionary, bounds: Rect2, font: Font) -> void:
	var kind: String = event.kind
	var age: float = event.age
	if age < 0.0 or age >= MAX_AGE:
		return
	var origin: Vector2 = event.from
	var landing: Vector2 = event.to
	var heading := origin.direction_to(landing)
	if heading.is_zero_approx():
		heading = Vector2.RIGHT
	var angle := heading.angle()
	var damage: float = event.amount
	var text_tint := CORAL
	var readout_age := age
	match kind:
		"heavy":
			_heavy(canvas, landing, heading, age, bounds)
			text_tint = PALE
		"attack":
			_attack(canvas, landing, heading, age, bounds)
			text_tint = AMBER
		"counter":
			_counter(canvas, landing, heading, age, bounds)
			text_tint = BRIGHT
		"bow_shot", "snipe", "magic_bolt", "bow_miss", "snipe_miss", "magic_miss", "player_miss":
			var magic := kind.begins_with("magic")
			var sniper := kind.begins_with("snipe")
			var flight := .15 if magic else (.09 if sniper else .12)
			text_tint = MAGIC if magic else PALE if sniper else BRIGHT
			readout_age = age - flight
			_ranged(canvas, origin, landing, age, flight, text_tint, magic, sniper, damage > 0.0, bounds)
		"guard":
			_guard(canvas, landing, angle, age, bounds, false)
		"blocked":
			_guard(canvas, landing, angle + PI, age, bounds, true)
			text_tint = MOSS
		"dodge", "dodge_ready", "ward", "ward_hit":
			text_tint = MAGIC if kind.begins_with("ward") else MOSS
			_defense_pulse(canvas, landing, angle, age, text_tint, kind.begins_with("ward"), bounds)
		"dodge_fail":
			_bite(canvas, landing, angle, age, bounds)
		"bite":
			_bite(canvas, landing, angle, age, bounds)
		"miss":
			_miss(canvas, landing, heading, age, bounds)
		"bleed":
			_bleed(canvas, landing, age, bounds)
	if readout_age < 0.0:
		return
	if damage > 0.0:
		var text_anchor := Arena.forward_limit(landing, landing + heading * Arena.UNIT) if kind == "heavy" else landing
		var caption: String = event.readout if event.has("readout") else "−" + Encounter.fmt_skill_value(damage)
		var points := 25 if kind == "heavy" else 20
		if kind == "bleed":
			text_anchor.y += 26.0
			points = 16
		_readout(canvas, text_anchor, caption, text_tint, readout_age, bounds, points, heading, font)
	elif kind == "miss" or kind.ends_with("_miss"):
		_readout(canvas, landing, Words.MISS, DUST, readout_age, bounds, 17, heading, font)
	elif kind == "dodge":
		_readout(canvas, landing, Names.Skill.DODGE, MOSS, age, bounds, 17, heading, font)


static func _ranged(canvas: CanvasItem, from: Vector2, to: Vector2, age: float, flight: float, tint: Color,
		magic: bool, sniper: bool, hit: bool, bounds: Rect2) -> void:
	var direction := from.direction_to(to)
	var at := from.lerp(to, clampf(age / flight, 0.0, 1.0))
	var weight := 1.0 - smoothstep(flight, flight + .18, age)
	if weight > 0.0:
		var tail := at.move_toward(from, 80.0 if sniper else (54.0 if magic else 37.0))
		_segment(canvas, tail, at, _tint(tint, weight * .36), 10.0 if magic else 5.0, bounds)
		_segment(canvas, tail.lerp(at, .22), at, _tint(tint, weight), 3.3 if sniper else 1.55, bounds)
		if magic:
			_dot(canvas, at, 6.0, _tint(MAGIC, weight * .68), bounds)
			_dot(canvas, at, 3.5, _tint(Color("#f5f5f5"), weight), bounds)
			for side: float in [-1.0, 1.0]:
				var mote := tail.lerp(at, .68) + direction.orthogonal() * side * (6.0 + sin(age * 35.0) * 2.8)
				_segment(canvas, tail, mote, _tint(MAGIC, weight * .63), 1.1, bounds)
		else:
			var wing := direction.orthogonal() * (4.0 if sniper else 2.5)
			_segment(canvas, at - direction * 8.0 + wing, at, _tint(PALE, weight), 1.5, bounds)
			_segment(canvas, at - direction * 8.0 - wing, at, _tint(PALE, weight), 1.5, bounds)
	if hit and age >= flight:
		var impact_age := age - flight
		_hit_flash(canvas, to, direction.angle(), impact_age, 1.0 if magic or sniper else .64, tint, bounds)
		_sparks(canvas, to, direction.angle(), impact_age, 7 if magic or sniper else 4, 62.0, tint, bounds)


static func _defense_pulse(canvas: CanvasItem, at: Vector2, angle: float, age: float, tint: Color,
		ward: bool, bounds: Rect2) -> void:
	var opacity := 1.0 - smoothstep(.06, .43, age)
	if opacity <= 0.0:
		return
	var radius := 24.0 + 30.0 * smoothstep(0.0, .43, age)
	_arc(canvas, at, radius, angle, angle + (TAU if ward else 2.9), _tint(tint, opacity * .83), 2.25, bounds, 38)
	_arc(canvas, at, radius - 6.0, angle + .16, angle + (6.10 if ward else 2.5),
		_tint(tint, opacity * .37), 1.3, bounds, 30)


static func _heavy(canvas: CanvasItem, at: Vector2, direction: Vector2, age: float, bounds: Rect2) -> void:
	var weight := 1.0 - smoothstep(0.08, 0.41, age)
	var angle := direction.angle()
	var sweep := smoothstep(0.0, 0.15, age)
	var pivot := at - direction * 37.0
	var start := angle - 1.31 + 0.20 * sweep
	var end := angle + 0.44 + 0.77 * sweep
	var radius := 47.0 + 10.0 * sweep
	if weight > 0.0:
		_ribbon(canvas, pivot, radius + 5.0, start - 0.17, end + 0.10, 22.0,
			_tint(BRASS, weight * .28), bounds)
		_ribbon(canvas, pivot, radius, start, end, 12.0,
			_tint(AMBER, weight * .80), bounds)
		_ribbon(canvas, pivot, radius + 2.3, start + .09, end - .12, 3.0,
			_tint(PALE, weight), bounds)
		_arc(canvas, pivot, radius - 12.0, start + .05, end - .20,
			_tint(AMBER, weight * .50), 1.3, bounds, 22)
	_hit_flash(canvas, at, angle, age, 1.25, AMBER, bounds)
	_sparks(canvas, at, angle, age, 10, 70.0, AMBER, bounds)


static func _attack(canvas: CanvasItem, at: Vector2, direction: Vector2, age: float, bounds: Rect2) -> void:
	var weight := 1.0 - smoothstep(0.04, 0.24, age)
	var angle := direction.angle()
	if weight > 0.0:
		var swing := smoothstep(0.0, 0.10, age)
		var pivot := at - direction * 26.0
		var start := angle - .71 + swing * .15
		var end := angle + .62 + swing * .29
		_ribbon(canvas, pivot, 32.0 + swing * 4.0, start, end, 5.5,
			_tint(AMBER, weight * .73), bounds)
		_ribbon(canvas, pivot, 34.0 + swing * 4.0, start + .09, end - .09, 1.6,
			_tint(PALE, weight), bounds)
	_hit_flash(canvas, at, angle, age, .66, AMBER, bounds)
	_sparks(canvas, at, angle, age, 4, 47.0, AMBER, bounds)


static func _counter(canvas: CanvasItem, at: Vector2, direction: Vector2, age: float, bounds: Rect2) -> void:
	var angle := direction.angle()
	var weight := 1.0 - smoothstep(.06, .33, age)
	if weight > 0.0:
		var edge := direction.rotated(-.84)
		var across := direction.rotated(.72)
		var flare := smoothstep(0.0, .15, age)
		var center := at + direction * flare * 7.0
		_segment(canvas, center - edge * 37.0, center + edge * 34.0, _tint(BRASS, weight * .46), 9.2, bounds)
		_segment(canvas, center - edge * 35.0, center + edge * 32.0, _tint(BRIGHT, weight), 3.0, bounds)
		_segment(canvas, center - across * 17.0, center + across * 19.0, _tint(PALE, weight * .87), 1.8, bounds)
		_arc(canvas, at, 13.0 + 36.0 * flare, angle - 1.84, angle + 1.00,
			_tint(BRIGHT, weight * .67), 2.0, bounds, 20)
	_hit_flash(canvas, at, angle, age, 1.12, BRIGHT, bounds)
	_sparks(canvas, at, angle, age, 8, 82.0, BRIGHT, bounds)


static func _guard(canvas: CanvasItem, at: Vector2, angle: float, age: float, bounds: Rect2, blocked: bool) -> void:
	var duration := .43 if blocked else .46
	var weight := 1.0 - smoothstep(.04, duration, age)
	if weight <= 0.0:
		return
	var spread := smoothstep(0.0, duration, age)
	var radius := 24.0 + spread * (31.0 if blocked else 22.0)
	var edge := MOSS if blocked else PALE
	var start := angle - 1.31 if blocked else angle - PI
	var end := angle + 1.31 if blocked else angle + PI
	_arc(canvas, at, radius, start, end, _tint(MOSS_EDGE, weight * .36), 6.0, bounds, 36)
	_arc(canvas, at, radius, start, end, _tint(edge, weight * .91), 2.3, bounds, 36)
	_arc(canvas, at, radius + (5.0 if blocked else -7.0), start + .16, end - .16,
		_tint(MOSS, weight * .65), 1.1, bounds, 34)
	if blocked:
		var collision := at + Vector2.from_angle(angle) * 19.0
		_hit_flash(canvas, collision, angle, age, .88, MOSS, bounds)
		_sparks(canvas, collision, angle, age, 7, 57.0, MOSS, bounds)


static func _bite(canvas: CanvasItem, at: Vector2, angle: float, age: float, bounds: Rect2) -> void:
	var weight := 1.0 - smoothstep(.06, .33, age)
	var forward := Vector2.from_angle(angle)
	var pivot := at - forward * 9.0
	if weight > 0.0:
		for index in range(3):
			var sideways := forward.orthogonal() * (float(index) - 1.0) * 8.0
			var reach := 15.0 + float(2 - abs(index - 1)) * 4.0 + age * 12.0
			var path := PackedVector2Array([
				pivot + sideways - forward * 9.0 - forward.orthogonal() * 9.0,
				pivot + sideways + forward * 7.0 - forward.orthogonal() * 2.0,
				pivot + sideways + forward * reach + forward.orthogonal() * 7.0
			])
			_segment(canvas, path[0], path[1], _tint(EMBER, weight * .55), 5.0, bounds)
			_segment(canvas, path[1], path[2], _tint(EMBER, weight * .55), 5.0, bounds)
			_segment(canvas, path[0], path[1], _tint(CORAL, weight * .93), 1.9, bounds)
			_segment(canvas, path[1], path[2], _tint(CORAL, weight * .93), 1.9, bounds)
	_hit_flash(canvas, at, angle, age, .8, CORAL, bounds)
	_sparks(canvas, at, angle, age, 5, 49.0, CORAL, bounds)


static func _miss(canvas: CanvasItem, at: Vector2, direction: Vector2, age: float, bounds: Rect2) -> void:
	var weight := 1.0 - smoothstep(.05, .36, age)
	if weight <= 0.0:
		return
	var pivot := at - direction * 25.0
	var angle := direction.angle()
	var drift := 8.0 * smoothstep(0.0, .36, age)
	_arc(canvas, pivot, 20.0 + drift, angle - 1.17, angle - .31,
		_tint(DUST, weight * .61), 1.8, bounds, 12)
	_arc(canvas, pivot, 24.0 + drift, angle - .12, angle + .59,
		_tint(DUST, weight * .38), 1.3, bounds, 12)


static func _bleed(canvas: CanvasItem, at: Vector2, age: float, bounds: Rect2) -> void:
	var weight := 1.0 - smoothstep(.08, .47, age)
	if weight <= 0.0:
		return
	var drift := smoothstep(0.0, .47, age)
	for index in range(4):
		var side := (float(index) - 1.5) * 7.0
		var center := at + Vector2(side * (1.0 + drift * .42), -8.0 - drift * (20.0 + index * 4.0))
		_dot(canvas, center, 3.8 - drift, _tint(EMBER, weight * .33), bounds)
		_dot(canvas, center, 1.6, _tint(CORAL, weight * .85), bounds)


static func _hit_flash(canvas: CanvasItem, at: Vector2, angle: float, age: float, scale: float,
		palette: Color, bounds: Rect2) -> void:
	var weight := 1.0 - smoothstep(.04, .28, age)
	if weight <= 0.0:
		return
	var pulse := smoothstep(0.0, .27, age)
	var radius := (7.0 + pulse * 20.0) * scale
	_dot(canvas, at, (3.0 + pulse * 2.0) * scale, _tint(PALE, weight * .89), bounds)
	_arc(canvas, at, radius, angle - 1.43, angle + .89, _tint(palette, weight * .72),
		1.6 * scale, bounds, 16)
	_arc(canvas, at, radius, angle + 2.09, angle + 3.78, _tint(palette, weight * .50),
		1.3 * scale, bounds, 12)


static func _sparks(canvas: CanvasItem, from: Vector2, angle: float, age: float, count: int,
		speed: float, palette: Color, bounds: Rect2) -> void:
	var weight := 1.0 - smoothstep(.06, .46, age)
	if weight <= 0.0:
		return
	for index in range(count):
		var fan := (float(index) / maxf(1.0, float(count - 1)) - .5) * 2.84
		var ray := Vector2.from_angle(angle + fan + sin(float(index) * 5.7) * .30)
		var velocity := speed * (.62 + .13 * float(index % 4))
		var end := from + ray * (6.0 + velocity * age) + Vector2(0.0, 43.0 * age * age)
		var tail := end - ray * (3.0 + 9.0 * weight)
		_segment(canvas, tail, end, _tint(palette, weight * .74), 1.3, bounds)
		if index % 3 == 0:
			_dot(canvas, end, 1.45 * weight + .1, _tint(PALE, weight * .92), bounds)


static func _ribbon(canvas: CanvasItem, center: Vector2, radius: float, start: float, end: float,
		thickness: float, color: Color, bounds: Rect2) -> void:
	const SAMPLES := 26
	var vertices := PackedVector2Array()
	var inside := true
	for step in range(SAMPLES + 1):
		var t := float(step) / SAMPLES
		var side := pow(maxf(.02, sin(t * PI)), .7) * thickness * .5
		var point := center + Vector2.from_angle(lerpf(start, end, t)) * (radius + side)
		vertices.push_back(point)
		inside = inside and bounds.has_point(point)
	for step in range(SAMPLES, -1, -1):
		var t := float(step) / SAMPLES
		var side := pow(maxf(.02, sin(t * PI)), .7) * thickness * .5
		var point := center + Vector2.from_angle(lerpf(start, end, t)) * (radius - side)
		vertices.push_back(point)
		inside = inside and bounds.has_point(point)
	if inside:
		canvas.draw_colored_polygon(vertices, color)
	else:
		var rect := PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y),
			bounds.end, Vector2(bounds.position.x, bounds.end.y)])
		for polygon in Geometry2D.intersect_polygons(vertices, rect):
			if polygon.size() >= 3:
				canvas.draw_colored_polygon(polygon, color)


static func _arc(canvas: CanvasItem, center: Vector2, radius: float, start: float, end: float,
		color: Color, width: float, bounds: Rect2, steps: int) -> void:
	if bounds.has_point(center - Vector2.ONE * radius) and bounds.has_point(center + Vector2.ONE * radius):
		canvas.draw_arc(center, radius, start, end, steps, color, width, true)
		return
	var previous := center + Vector2.from_angle(start) * radius
	for index in range(1, steps + 1):
		var point := center + Vector2.from_angle(lerpf(start, end, float(index) / steps)) * radius
		_segment(canvas, previous, point, color, width, bounds)
		previous = point


static func _dot(canvas: CanvasItem, center: Vector2, radius: float, color: Color, bounds: Rect2) -> void:
	if bounds.has_point(center - Vector2.ONE * radius) and bounds.has_point(center + Vector2.ONE * radius):
		canvas.draw_circle(center, radius, color, true, -1.0, true)


static func _segment(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color,
		width: float, bounds: Rect2) -> void:
	if bounds.has_point(from) and bounds.has_point(to):
		canvas.draw_line(from, to, color, width, true)


static func _readout(canvas: CanvasItem, at: Vector2, message: String, color: Color, age: float,
		bounds: Rect2, font_size: int, heading: Vector2, font: Font) -> void:
	var opacity := 1.0 - smoothstep(.40, MAX_AGE, age)
	var rise := 22.0 * smoothstep(0.0, MAX_AGE, age)
	var width := font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var right := at.x + 36.0
	var left := at.x - width - 36.0
	var point := Vector2(right if heading.x >= 0.0 else left, at.y + 13.0 - rise)
	if point.x + width > bounds.end.x - 5.0:
		point.x = left
	elif point.x < bounds.position.x + 5.0:
		point.x = right
	point = point.clamp(bounds.position + Vector2(5.0, float(font_size) + 6.0),
		bounds.end - Vector2(width + 5.0, 6.0))
	canvas.draw_string_outline(font, point, message, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
		font_size, 4, _tint(INK, opacity * .96))
	canvas.draw_string(font, point, message, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, _tint(color, opacity))


static func _tint(color: Color, opacity: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * opacity)
