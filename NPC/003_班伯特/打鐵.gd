extends Node2D

const SHEET := preload("res://NPC/003_班伯特/打鐵.png")
# 每列一槌。第 10 格接觸，第 11 格停在砧上，餘火獨立熄滅。
const MS := [
	90, 100, 110, 130, 150, 210, 100, 80, 50, 70, 320, 60, 80,
	80, 90, 90, 100, 110, 160, 90, 70, 50, 70, 280, 60, 80,
]
const ORIGIN := Vector2(48,84)
var smith := AnimatedSprite2D.new()
var sound := AudioStreamPlayer2D.new()
var lighting := ShaderMaterial.new()
var anvil: ShaderMaterial
var shade := Node2D.new()
var sparks := Node2D.new()
var afterglow := Timer.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lighting.shader = preload("res://NPC/003_班伯特/爐光.gdshader")
	smith.material = lighting
	var front := get_node_or_null("../鐵砧前景") as Polygon2D
	if front:
		anvil = front.material as ShaderMaterial
	add_child(shade)
	shade.draw.connect(_feet_shadow)
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default",1000.0)
	for n in MS.size():
		var i := (n+4)%26
		var cell := AtlasTexture.new()
		cell.atlas = SHEET
		cell.region = Rect2(72*(i%13),80*floori(i/13.0),72,80)
		frames.add_frame(&"default",cell,MS[n])
	smith.sprite_frames = frames
	smith.centered = false
	smith.position = -ORIGIN
	add_child(smith)
	sparks.position = -ORIGIN + Vector2(57,58)
	add_child(sparks)
	sparks.draw.connect(_draw_sparks)
	afterglow.one_shot = true
	add_child(afterglow)
	afterglow.timeout.connect(_clear_afterglow)
	sound.stream = _clang()
	sound.max_distance = 430
	sound.volume_db = -14
	add_child(sound)
	smith.frame_changed.connect(_on_frame)
	visibility_changed.connect(_sync)
	_sync()

# 爐前木踏台，頂面對齊後腳，前腳落在砧座後。
func _draw() -> void:
	var grain := RandomNumberGenerator.new()
	grain.seed = 371
	for board in [Rect2(-44,-7,44,10),Rect2(-42,3,25,10),Rect2(-44,13,24,10)]:
		draw_rect(board, Color("302727"))
		draw_rect(board.grow(-1),Color("624e3f"))
		draw_rect(Rect2(board.position,Vector2(board.size.x,1)),Color("907763"))
		for i in 35:
			var pt: Vector2 = board.position+Vector2(grain.randi_range(1,int(board.size.x)-7),grain.randi_range(1,8))
			draw_rect(Rect2(pt,Vector2(grain.randi_range(1,6),1)),Color("2c201f55") if i%2 else Color("ae896542"))
		for x in [3,16]:
			draw_rect(Rect2(board.position+Vector2(x,4),Vector2(2,2)),Color("3b3030"))
			draw_rect(Rect2(board.position+Vector2(x,4),Vector2.ONE),Color("9c8670"))

func _feet_shadow() -> void:
	var lift: int = [1,1,2,2,2,2,2,1,0,0,0,0,1][smith.frame % 13]
	for y in range(-3,4):
		var width: int = 19 - lift - y*y
		shade.draw_rect(Rect2(-26-width,-8+y,width*2,1),Color("32180770"))
	shade.draw_rect(Rect2(-39,-8,12,2),Color("2e170bbd"))
	shade.draw_rect(Rect2(-23,-10,12,2),Color("2e170bbd"))

var face: Sprite2D

func converse(active: bool) -> void:
	if not face:
		face = Sprite2D.new()
		# 保留原稿兩列眼睛，只將單點反光換成暖灰色。
		var front := preload("res://NPC/003_班伯特/正面.png").get_image()
		for x in [11,18]:
			front.set_pixel(x,13,Color("bd9990"))
		face.texture = ImageTexture.create_from_image(front)
		face.region_enabled = true
		face.region_rect = Rect2(0,0,31,23)
		face.centered = false
		face.position = Vector2(11,19) - ORIGIN
		add_child(face)
	face.visible = active
	lighting.set_shader_parameter("talking",active)
	if active:
		smith.frame = 11
	_sync()

func _sync() -> void:
	if is_visible_in_tree() and not (face and face.visible):
		smith.play()
	else:
		smith.pause()
		sound.stop()

func _on_frame() -> void:
	afterglow.stop()
	if smith.frame in [10,23]:
		afterglow.start(0.07)
	var hit := smith.frame in [9,22]
	lighting.set_shader_parameter("impact",hit)
	if anvil:
		anvil.set_shader_parameter("strike",1.0 if hit else (.25 if smith.frame in [10,23] else 0.0))
	shade.queue_redraw()
	sparks.queue_redraw()
	if hit and is_visible_in_tree():
		sound.pitch_scale = 1.0 if smith.frame == 9 else 1.06
		sound.volume_db = -14 if smith.frame == 9 else -17
		sound.play()

func _clear_afterglow() -> void:
	if anvil:
		anvil.set_shader_parameter("strike",0.0)
	sparks.queue_redraw()

func _draw_sparks() -> void:
	if smith.frame in [9,22]:
		sparks.draw_rect(Rect2(-4,-1,9,1),Color("fffbe3"))
		for pt in [Vector2(-5,-3),Vector2(4,-3),Vector2(7,-5),Vector2(6,-2)]:
			sparks.draw_rect(Rect2(pt,Vector2(2,1)),Color("ffb348"))
	elif smith.frame in [10,23] and not afterglow.is_stopped():
		for pt in [Vector2(7,-5),Vector2(11,-6),Vector2(13,-4)]:
			sparks.draw_rect(Rect2(pt,Vector2.ONE),Color("ff9848c0"))

# 短促金屬撞擊，避免循環音檔與動畫逐漸錯拍。
func _clang() -> AudioStreamWAV:
	var cached: AudioStreamWAV
	var pcm := PackedByteArray()
	pcm.resize(22050)
	var rng := RandomNumberGenerator.new()
	rng.seed = 173
	for i in 11025:
		var t := i/22050.0
		var attack := rng.randf_range(-0.42,0.42)*exp(-330*t)
		var ring := 0.21*sin(TAU*938*t)+0.13*sin(TAU*2137*t)+0.06*sin(TAU*3974*t)
		var sample := attack + 0.17*sin(TAU*263*t)*exp(-78*t)+ring*exp(-14*t)
		pcm.encode_s16(i*2,roundi(sample*32767))
	cached = AudioStreamWAV.new()
	cached.mix_rate = 22050
	cached.format = AudioStreamWAV.FORMAT_16_BITS
	cached.data = pcm
	return cached