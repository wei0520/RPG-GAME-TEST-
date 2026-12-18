extends Node2D

# 煙從煙囪口生成，火星只在爐膛內升起。離開街區就停止更新。
@onready var _mouth: Vector2 = get_node("../煙囪").position
@onready var _fire: Vector2 = get_node("../爐心").position
var _time := 0.0
var _frame := -1


func _ready() -> void:
	get_node("../外觀").material.set_shader_parameter("coals", _fire)
	visibility_changed.connect(_sync)
	_sync()


func _sync() -> void:
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	_time += delta
	var frame := int(_time * 20.0)
	if frame != _frame:
		_frame = frame
		queue_redraw()


func _draw() -> void:
	for i in 23:
		var t := fmod(_time*.24 + i/23.0, 1.0)
		var drift := t*t*88 + sin(_time*1.8 - t*8)*t*17
		var point := _mouth + Vector2(drift + sin(i*7.1)*6, -t*105)
		var tone := Color("ada798").lerp(Color("e1ded1"),t)
		tone.a = .128 * (1.-smoothstep(.18,1.,t)) * smoothstep(.0,.09,t)
		# 破開外緣，煙團越高越疏。
		for j in 3:
			var phase := i*13.7 + j*2.1
			var offset := Vector2.from_angle(phase + t*2.2) * (3.0 + t*(9+6*sin(phase)))
			draw_circle(point+offset,4+t*(11+4*cos(phase)),tone,true,-1,true)
	for i in 5:
		var t := fmod(_time*.85 + i*.39, 1.0)
		if t > .62:
			continue
		var p := _fire + Vector2(24*sin(i*28.54)+sin(_time*7+i)*3*t, -40*t)
		draw_rect(Rect2(p.round(),Vector2(1.6,2.2)),Color(1,.81,.34,.87-t))
