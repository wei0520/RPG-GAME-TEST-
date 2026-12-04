extends Control

const FADE_IN := 0.24
const FADE_OUT := 0.22
const SWEEP_TIME := 0.68
const LIGHT := Color("#e6e6e6")
const STRANDS := [
	Vector3(0.02, 0.17, 0.74), Vector3(0.00, 0.37, 0.46), Vector3(0.03, 0.72, 0.65),
	Vector3(0.00, 0.89, 0.83), Vector3(0.24, 0.00, 0.52), Vector3(0.78, 0.02, 0.57),
	Vector3(0.98, 0.12, 0.83), Vector3(1.00, 0.29, 0.64), Vector3(0.97, 0.48, 0.40),
	Vector3(1.00, 0.73, 0.73), Vector3(0.95, 0.94, 0.87), Vector3(0.66, 1.00, 0.48),
	Vector3(0.36, 0.98, 0.68), Vector3(0.13, 1.00, 0.61),
]

var _active := false
var _strength := 0.0
var _sweep := 1.0
var _flow := 0.0
var _anchor := Vector2.ZERO


func _ready() -> void:
	name = "ActionSlowMotion"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func update_focus(active: bool, anchor: Vector2, delta: float, world_delta: float) -> void:
	if active and not _active:
		_sweep = 0.0
	_active = active
	if not active and _strength <= 0.0:
		return
	_anchor = anchor
	_strength = move_toward(_strength, 1.0 if active else 0.0, delta / (FADE_IN if active else FADE_OUT))
	_sweep = minf(1.0, _sweep + delta / SWEEP_TIME)
	_flow = fposmod(_flow + world_delta, TAU)
	queue_redraw()


func _draw() -> void:
	if _strength <= 0.0 or size.x < 2.0 or size.y < 2.0:
		return
	var focus := smoothstep(0.0, 1.0, _strength)
	_draw_vignette(focus)
	var center := _anchor.lerp(size * 0.5, 0.42)
	var sweep := 1.0 - pow(1.0 - _sweep, 3.0)
	var arrival := sin(PI * _sweep)
	for strand: Vector3 in STRANDS:
		var edge := Vector2(strand.x, strand.y) * size
		var slip := 0.012 * sin(_flow * 2.0 + strand.z * 13.0)
		var tail := edge.lerp(center, focus * (0.05 + sweep * 0.16 + slip))
		var tip := tail.lerp(center, (0.08 + arrival * 0.14) * strand.z)
		_draw_strand(tail, tip, focus * strand.z * (0.22 + arrival * 0.55), 1.8 + arrival)
	if _sweep < 1.0:
		var radius := lerpf(30.0, 86.0, sweep)
		var ink := Color(LIGHT, focus * (1.0 - _sweep) * 0.6)
		draw_arc(_anchor, radius, -2.82, -1.83, 22, ink, 1.3, true)
		draw_arc(_anchor, radius, 0.29, 1.38, 22, ink, 1.3, true)
		draw_arc(_anchor, radius + 7.0, 0.53, 1.12, 14, Color(ink, ink.a * 0.45), 1.0, true)


func _draw_vignette(focus: float) -> void:
	var dark := Color(0.0, 0.0, 0.0, 0.68 * focus)
	var inside := Color(0.0, 0.0, 0.0, 0.0)
	var x := size.x * 0.26
	var y := size.y * 0.22
	_shade(Vector2.ZERO, Vector2(0, size.y), Vector2(x, size.y), Vector2(x, 0), dark, inside)
	_shade(size, Vector2(size.x, 0), Vector2(size.x - x, 0), Vector2(size.x - x, size.y), dark, inside)
	_shade(Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, y), Vector2(0, y), dark, inside)
	_shade(size, Vector2(0, size.y), Vector2(0, size.y - y), Vector2(size.x, size.y - y), dark, inside)


func _shade(a: Vector2, b: Vector2, c: Vector2, d: Vector2, dark: Color, inside: Color) -> void:
	draw_polygon(PackedVector2Array([a, b, c, d]), PackedColorArray([dark, dark, inside, inside]))


func _draw_strand(tail: Vector2, tip: Vector2, alpha: float, thickness: float) -> void:
	var side := tail.direction_to(tip).orthogonal() * thickness
	var center := tail.lerp(tip, 0.57)
	var clear := Color(LIGHT, 0.0)
	var light := Color(LIGHT, alpha)
	draw_polygon(PackedVector2Array([tail, center + side, tip, center - side]),
		PackedColorArray([clear, light, clear, light]))
