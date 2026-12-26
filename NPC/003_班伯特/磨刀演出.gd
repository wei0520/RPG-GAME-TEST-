extends ColorRect

var fade: Tween
var scrape := AudioStreamPlayer.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.BLACK
	modulate.a = 0
	add_child(scrape)
	scrape.stream = _stone()

func play(action: String, box) -> void:
	if action == "交還": return
	if fade: fade.kill()
	fade = create_tween()
	box.advance_locked = true
	if action == "磨刀":
		fade.tween_property(self,"modulate:a",1.0,.5)
		fade.tween_callback(scrape.play)
		fade.tween_interval(1.65)
	else:
		fade.tween_property(self,"modulate:a",0.0,.6)
	fade.tween_callback(func(): box.advance_locked = false)

func stop(box) -> void:
	if fade: fade.kill()
	box.advance_locked = false
	scrape.stop()
	modulate.a = 0

# 三次刀刃經過磨石的摩擦聲，往返力度略有不同。
func _stone() -> AudioStreamWAV:
	var audio := AudioStreamWAV.new()
	var data := PackedByteArray()
	data.resize(3*11500*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 403
	var soft := 0.0
	var low := 0.0
	for i in 34500:
		var t := float(i%11500)/11500.0
		var envelope := sin(PI*minf(t*1.25,1.0))
		soft = lerpf(soft,rng.randf_range(-1,1),.36)
		low = lerpf(low,soft,.12)
		var ring := sin(.48*i+60*t*t)*.04
		data.encode_s16(2*i,int((soft-low+ring)*envelope*(4200 if i<11500 else 3300)))
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = 22050
	audio.data = data
	return audio