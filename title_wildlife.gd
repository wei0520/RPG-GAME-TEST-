extends RefCounted

const INK := Color("#3d342b")
const BIRD := Color("#293c44")
const HAZE := Color("#657579")
const PERCHES := [
	[Vector2(759, 556), Rect2(719, 485, 131, 100), Color("#ddaf7d")],
	[Vector2(668, 608), Rect2(588, 538, 164, 115), Color("#d2aaa8")],
	[Vector2(1120, 476), Rect2(1042, 391, 195, 100), Color("#e1c187")],
]

var _rng := RandomNumberGenerator.new()
var _butterflies: Array[Dictionary] = []
var _flock: Dictionary


func _init(seed_override: int = -1) -> void:
	if seed_override < 0:
		_rng.randomize()
	else:
		_rng.seed = seed_override
	_butterflies = [
		_new_butterfly(0, -.66),
		_new_butterfly(1, _rng.randf_range(1.4, 3.2)),
		_new_butterfly(2, _rng.randf_range(2.6, 5.7)),
	]
	_flock = _new_flock(_rng.randf_range(2.0, 3.8))


func advance(now: float) -> void:
	for index in range(_butterflies.size()):
		var next: float = _butterflies[index].next
		if now >= next:
			_butterflies[index] = _new_butterfly(index, now)
	if now >= float(_flock.next):
		_flock = _new_flock(now)


func draw(canvas: CanvasItem, now: float) -> void:
	_draw_flock(canvas, now)
	for butterfly in _butterflies:
		_draw_butterfly(canvas, now, butterfly)


func _new_butterfly(index: int, start: float) -> Dictionary:
	var perch: Vector2 = PERCHES[index][0]
	var bank: Rect2 = PERCHES[index][1]
	var origin := perch + Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-9.0, 6.0))
	var side := -1.0 if _rng.randf() < .5 else 1.0
	var endpoint := _in_bank(origin + Vector2(side * _rng.randf_range(29.0, 65.0),
		_rng.randf_range(-9.0, 8.0)), bank)
	var height := _rng.randf_range(16.0, 36.0)
	var track := PackedVector2Array([
		origin,
		_in_bank(origin + Vector2(-side * _rng.randf_range(4.0, 13.0), -height * .57), bank),
		_in_bank(origin.lerp(endpoint, .48) + Vector2(side * 3.0, -height), bank),
		_in_bank(endpoint + Vector2(-side * _rng.randf_range(7.0, 18.0), -height * .43), bank),
		endpoint,
	])
	var legs := PackedFloat32Array([
		_rng.randf_range(.45, .72),
		_rng.randf_range(.50, .91),
		_rng.randf_range(.65, 1.22),
		_rng.randf_range(.58, 1.01),
	])
	var flight := 0.0
	for duration in legs:
		flight += duration
	var settle := _rng.randf_range(.46, .92)
	return {"start": start, "next": start + flight + settle + _rng.randf_range(3.5, 11.4),
		"track": track, "legs": legs, "flight": flight, "settle": settle, "color": PERCHES[index][2],
		"scale": _rng.randf_range(.75, 1.0), "beat": _rng.randf_range(7.1, 9.5), "phase": _rng.randf_range(0.0, TAU)}


func _in_bank(point: Vector2, bank: Rect2) -> Vector2:
	return point.clamp(bank.position, bank.end)


func _sample_track(track: PackedVector2Array, legs: PackedFloat32Array, age: float) -> Vector2:
	for segment in range(legs.size()):
		var length := legs[segment]
		if age <= length:
			var blend := clampf(age / length, 0.0, 1.0)
			if segment == legs.size() - 1:
				blend = 1.0 - pow(1.0 - blend, 1.65)
			return track[segment].cubic_interpolate(track[segment + 1], track[maxi(0, segment - 1)],
				track[mini(track.size() - 1, segment + 2)], blend)
		age -= length
	return track[track.size() - 1]


func _draw_butterfly(canvas: CanvasItem, now: float, butterfly: Dictionary) -> void:
	var age := now - float(butterfly.start)
	var flight: float = butterfly.flight
	var settle: float = butterfly.settle
	if age < 0.0 or age >= flight + settle:
		return
	var track: PackedVector2Array = butterfly.track
	var legs: PackedFloat32Array = butterfly.legs
	var phase: float = butterfly.phase
	var progress := minf(age / flight, 1.0)
	var resting := smoothstep(flight - .23, flight + .19, age)
	var center := _sample_track(track, legs, age)
	var ahead := _sample_track(track, legs, minf(age + .08, flight))
	var heading := clampf((ahead.x - center.x) * .12, -.5, .5)
	var jitter := sin(age * 13.0 + phase) * .8 * (1.0 - resting)
	center += Vector2(jitter * .48, jitter)
	var rotation := heading * (1.0 - resting) + .11 * sin(age * 7.8 + phase) * (1.0 - resting)
	var scale: float = butterfly.scale
	var opacity := (.85 * smoothstep(0.0, .27, age) *
		(1.0 - smoothstep(flight + settle * .17, flight + settle, age)))
	var wings: Color = butterfly.color
	var flutter: float = butterfly.beat
	var phase_now := TAU * (flutter * age + .06 * sin(age * 6.4 + phase)) + phase
	var glide := smoothstep(.31, .42, progress) * (1.0 - smoothstep(.48, .59, progress))
	canvas.draw_set_transform(center, rotation, Vector2.ONE * scale)
	for side in [-1.0, 1.0]:
		var stroke := .5 + .5 * cos(phase_now + side * .16)
		var span := lerpf(.27 + .75 * pow(stroke, .76), .80, .52 * glide)
		span = lerpf(span, .23, resting) * (1.0 - side * heading * .24)
		_paint_butterfly_wing(canvas, side, span, wings, opacity)
	canvas.draw_line(Vector2(0.0, -2.5), Vector2(.3, 2.5), _alpha(INK, opacity * .91), 1.2, true)
	canvas.draw_line(Vector2.ZERO, Vector2(-1.3, -3.9), _alpha(INK, opacity * .62), .62, true)
	canvas.draw_line(Vector2.ZERO, Vector2(1.4, -3.6), _alpha(INK, opacity * .62), .62, true)
	canvas.draw_set_transform(Vector2.ZERO)


func _paint_butterfly_wing(canvas: CanvasItem, side: float, spread: float, color: Color, opacity: float) -> void:
	var extension := side * 7.2 * spread
	var fold := absf(1.0 - spread)
	var fore := PackedVector2Array([Vector2(0, -.5), Vector2(extension * .38, -3.5 - fold),
		Vector2(extension * .82, -4.6 - fold), Vector2(extension, -3.1),
		Vector2(extension * .84, -1.3), Vector2(extension * .49, .35)])
	var hind := PackedVector2Array([Vector2(.1 * side, -.1), Vector2(extension * .61, -1.3),
		Vector2(extension * .70, .9), Vector2(extension * .54, 2.8),
		Vector2(extension * .26, 3.25), Vector2(extension * .10, 1.65)])
	canvas.draw_colored_polygon(hind, _alpha(color.darkened(.24), opacity))
	canvas.draw_colored_polygon(fore, _alpha(color, opacity))
	if spread > .43:
		canvas.draw_line(fore[1], fore[2], _alpha(color.lightened(.30), opacity * .51), .70, true)


func _new_flock(start: float) -> Dictionary:
	var duration := _rng.randf_range(8.9, 12.3)
	var heading := -1.0 if _rng.randf() < .5 else 1.0
	var height := _rng.randf_range(71.0, 132.0)
	var members: Array[Dictionary] = []
	for index in range(_rng.randi_range(2, 4)):
		var side := -1.0 if index % 2 == 0 else 1.0
		var depth := float(index) + _rng.randf_range(.0, .65)
		var offset := Vector2(-depth * _rng.randf_range(19.0, 34.0), side * depth * _rng.randf_range(3.7, 6.0))
		members.push_back({"offset": offset, "size": _rng.randf_range(.83, 1.13) - depth * .055,
			"haze": depth * .095, "seed": _rng.randf_range(0.0, TAU), "beats": _new_beats(duration)})
	return {"start": start, "duration": duration, "next": start + duration + _rng.randf_range(13.0, 27.0),
		"heading": heading, "height": height, "lift": _rng.randf_range(-21.0, 11.0),
		"wave": _rng.randf_range(4.0, 15.0), "cloud": _rng.randf() < .43,
		"entry": _rng.randf_range(.45, .63), "members": members}


func _new_beats(duration: float) -> Array[Vector3]:
	var beats: Array[Vector3] = []
	var start := _rng.randf_range(-.58, 1.03)
	while start < duration:
		var rate := _rng.randf_range(2.6, 3.9)
		var length := float(_rng.randi_range(2, 5)) / rate
		beats.push_back(Vector3(start, length, rate))
		start += length + _rng.randf_range(.46, 1.66)
	return beats


func _draw_flock(canvas: CanvasItem, now: float) -> void:
	var age := now - float(_flock.start)
	var duration: float = _flock.duration
	if age < 0.0 or age >= duration:
		return
	var direction: float = _flock.heading
	var lift: float = _flock.lift
	var wave: float = _flock.wave
	var base_altitude: float = _flock.height
	var members: Array[Dictionary] = _flock.members
	for index in range(members.size() - 1, -1, -1):
		var member := members[index]
		var offset: Vector2 = member.offset
		var shimmer: float = member.seed
		var progress := age / duration
		var x := 640.0 + direction * (-729.0 + 1458.0 * progress + offset.x + sin(age * .7 + shimmer) * 6.5)
		if x < -20.0 or x > 1300.0:
			continue
		var y := base_altitude + lift * progress - wave * sin(PI * progress) + offset.y + sin(age * 1.5 + shimmer) * 2.6
		var opacity := smoothstep(3.0, 63.0, minf(x, 1280.0 - x))
		if bool(_flock.cloud):
			var entry: float = _flock.entry
			var crossing := progress + offset.x / 1458.0
			opacity *= 1.0 - smoothstep(entry - .072, entry + .029, crossing)
		if opacity <= .005:
			continue
		var haze: float = member.haze
		var size: float = member.size
		var beats: Array[Vector3] = member.beats
		var body_angle := direction * (.032 * sin(age * 1.12 + shimmer) + direction * lift / 1458.0)
		_paint_bird(canvas, Vector2(x, y), body_angle, direction, size, haze, age, opacity, beats)


func _wing_pose(age: float, bursts: Array[Vector3]) -> float:
	for burst in bursts:
		var elapsed := age - burst.x
		if elapsed < 0.0 or elapsed >= burst.y:
			continue
		var phase := fposmod(elapsed * burst.z, 1.0)
		var stroke := lerpf(-1.0, .80, smoothstep(.0, .46, phase)) if phase < .46 \
			else lerpf(.80, -1.0, smoothstep(.46, 1.0, phase))
		var energy := smoothstep(0.0, .10, elapsed) * (1.0 - smoothstep(burst.y - .17, burst.y, elapsed))
		return lerpf(-.11, stroke, energy)
	return -.11


func _paint_bird(canvas: CanvasItem, center: Vector2, angle: float, direction: float, size: float,
		haze: float, age: float, opacity: float, bursts: Array[Vector3]) -> void:
	canvas.draw_set_transform(center, angle, Vector2(direction * size, size))
	var visible := _alpha(BIRD.lerp(HAZE, haze), opacity * (.76 - haze * .13))
	_bird_wing(canvas, 1.0, .81, _wing_pose(age - .039, bursts), _wing_pose(age - .081, bursts),
		_alpha(visible, .70))
	var body := PackedVector2Array([Vector2(-6.9, -1.3), Vector2(-3.0, -1.25), Vector2(.7, -1.55),
		Vector2(3.0, -1.06), Vector2(4.5, -.45), Vector2(6.1, -.19), Vector2(4.6, .39),
		Vector2(2.25, .72), Vector2(.0, 1.4), Vector2(-2.9, .96), Vector2(-6.7, 1.6), Vector2(-5.8, .2)])
	canvas.draw_colored_polygon(body, visible)
	_bird_wing(canvas, -1.0, 1.0, _wing_pose(age, bursts), _wing_pose(age - .026, bursts), visible)
	canvas.draw_set_transform(Vector2.ZERO)


func _bird_wing(canvas: CanvasItem, side: float, foreshorten: float, inner: float, outer: float, color: Color) -> void:
	var spread := (1.0 - .26 * absf(outer)) * foreshorten
	var elbow := Vector2(side * 2.7 * spread, inner * 2.9 * foreshorten - .45)
	var wrist := Vector2(side * 5.1 * spread, outer * 4.7 * foreshorten - .9)
	var tip := Vector2(side * 9.6 * spread - .95, outer * 7.8 * foreshorten - .8)
	var root := Vector2(.34 if side < 0.0 else .95, -.37 if side < 0.0 else -.6)
	var profile := PackedVector2Array([
		root - Vector2(0, .38), elbow - Vector2(0, 1.2 * foreshorten),
		wrist - Vector2(0, 1.03 * foreshorten), tip,
		wrist + Vector2(0, 1.27 * foreshorten), elbow + Vector2(0, 1.48 * foreshorten),
		root + Vector2(0, .76 * foreshorten),
	])
	canvas.draw_colored_polygon(profile, color)


func _alpha(color: Color, opacity: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * opacity)