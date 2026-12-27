extends ColorRect

const WORDS := ["……頭好痛。","嘖……又來了。","怎麼回事……？"]
var countdown := 5.0
var elapsed := 0.0
var count := 0
var ended := false
var thought := Label.new()
var ink := ShaderMaterial.new()
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.shader = preload("res://序章暈眩.gdshader")
	material = ink
	add_child(thought)
	thought.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thought.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	thought.offset_top = 80
	thought.offset_bottom = -80
	thought.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thought.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	thought.add_theme_font_size_override("font_size",21)
	thought.add_theme_constant_override("outline_size",5)
	thought.add_theme_color_override("font_outline_color",Color("160f0f"))

func interrupt() -> void:
	if visible:
		hide()
		elapsed = 0
		countdown = rng.randf_range(22,38)

func focus_pulse(level: float, phase: float) -> void:
	ink.set_shader_parameter("strength",level)
	ink.set_shader_parameter("sway",sin(phase)*level)
	ink.set_shader_parameter("drift",sin(phase-.85)*level)

func tick(delta: float, returning: bool) -> void:
	if ended: return
	if returning:
		interrupt()
		ended = true
		return
	if not visible:
		countdown -= delta
		if countdown > 0: return
		thought.text = WORDS[count] if count < WORDS.size() else ""
		count += 1
		show()
	elapsed += delta
	var t := elapsed
	# 兩次緩慢收暗，中心保留視野，不改鏡頭與點擊座標。
	var pulse := smoothstep(0.,.48,t)*(1.-smoothstep(.48,1.55,t))
	pulse += .68*smoothstep(.86,1.54,t)*(1.-smoothstep(1.54,2.58,t))
	var level := pulse * minf(.88+.06*(count-1),1.)
	focus_pulse(level,t*3.55)
	thought.modulate.a = smoothstep(.28,.62,t)*(1.-smoothstep(1.8,2.6,t))
	if t >= 2.6: interrupt()
