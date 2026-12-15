extends Control
const Ui = preload("res://共用/介面主題.gd")
const Copy = preload("res://文字/選單與序章文字.gd")
const Words = preload("res://文字/共用文字.gd")
const Controls = preload("res://共用/操作輸入.gd")

signal finished

const BurningStreet = preload("res://素材/序章/門框外的火街（夜色）.jpg")
const WoodpileGap = preload("res://素材/序章/柴堆縫隙（夜色）.jpg")
const ClawLunge = preload("res://素材/序章/縫外撲近的暗影.png")
const WakingRoom = preload("res://序章木屋.gd")
const NightSound = preload("res://素材/序章/夜火與哭聲.ogg")
const Footsteps = preload("res://素材/序章/腳步接近.ogg")
const Collapse = preload("res://素材/序章/木構倒塌.ogg")
const Fright = preload("res://素材/序章/藏身時的心跳與喘息.ogg")
const Swallow = preload("res://素材/序章/吞嚥聲.ogg")
const Impact = preload("res://素材/序章/近撲撞擊.ogg")
const WakingBreath = preload("res://素材/序章/驚醒音效.ogg")
const Firelight = preload("res://開場火光.gdshader")
const Blink = preload("res://開場眨眼.gdshader")
const LungeEffect = preload("res://開場近撲.gdshader")
const DARK_HOLD := 3.8
const COLLAPSE_START := 8.65
const STREET_END := 15.8
const SCREAMS_CUE := Vector2(20.2, 23.1)
const FOOTSTEPS_CUE := Vector2(23.45, 27.50)
const FOOTSTEPS_START := FOOTSTEPS_CUE.x
const FOOTSTEPS_DISTANT_DB := -23.5
const FOOTSTEPS_NEAR_DB := -6.5
const CAPTION_FADE := .42
const FRIGHT_START := 25.90
const HIDING_START := 28.32
const BLINK_HOLD := .045
# Each blink lists the start, closing time, and reopening time in seconds.
const BLINKS := [
	Vector3(29.56, .092, .169),
	Vector3(31.36, .080, .139),
	Vector3(32.98, .101, .154),
	Vector3(34.56, .115, .170),
]
const FOOTSTEPS_STOP := 34.89
const SWALLOW_START := 36.16
const LUNGE_START := 36.90
const LUNGE_END := LUNGE_START + .27
const CAUGHT_CUE := Vector2(LUNGE_START + .78, LUNGE_START + 2.95)
const WAKE_START := LUNGE_START + 3.33
const WAKE_BREATH_START := WAKE_START - .10
const WAKE_GREETING := WAKE_START + 1.70
const WAKE_AUDIO_END := WAKE_START + 3.07
const SKIP_HOLD := 1.2
const SCREAMS := Copy.Opening.SCREAMS
const FOOTSTEPS := Copy.Opening.STEPS
const CAUGHT := Copy.Opening.CAUGHT

var player_name := Words.HERO
var people := preload("res://NPC/人物紀錄.gd").new()
var _elapsed := 0.0
var _ending := false
var _street: TextureRect
var _hiding_place: TextureRect
var _lunge: ColorRect
var _lunge_material := ShaderMaterial.new()
var _waking: WakingRoom
var _caption: Label
var _skip: Button
var _skip_bar: ColorRect
var _held := 0.0
var _skipping := false
var _eyelids: ColorRect
var _blackout: ColorRect
var _sound: AudioStreamPlayer
var _footsteps: AudioStreamPlayer
var _collapse: AudioStreamPlayer
var _fright: AudioStreamPlayer
var _swallow: AudioStreamPlayer
var _impact: AudioStreamPlayer
var _waking_breath: AudioStreamPlayer
var _audio_players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fill(Color.BLACK)
	_street = _make_shot("BurningStreet", BurningStreet)
	_hiding_place = _make_shot("WoodpileGap", WoodpileGap)
	(_hiding_place.material as ShaderMaterial).set_shader_parameter("woodpile", true)
	_lunge = _fill(Color.WHITE)
	_lunge.name = "ClawLunge"
	_lunge_material.shader = LungeEffect
	_lunge_material.set_shader_parameter("shot", ClawLunge)
	_lunge.material = _lunge_material
	_waking = WakingRoom.new()
	_waking.people = people
	_waking.name = "WakingRoom"
	_waking.hide()
	_waking.exit_requested.connect(_close_story)
	add_child(_waking)
	_waking.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caption = Label.new()
	_caption.name = "BlackScreenCaption"
	_caption.theme_type_variation = &"JourneyHeading"
	_caption.add_theme_font_size_override("font_size", 34)
	_caption.add_theme_color_override("font_color", Ui.OPENING_TEXT)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caption.offset_left = 40.0
	_caption.offset_right = -40.0

	_skip = Button.new()
	_skip.name = "SkipStory"
	_skip.text = Controls.hint(Copy.Opening.SKIP)
	_skip.flat = true
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.add_theme_font_size_override("font_size", 14)
	_skip.add_theme_color_override("font_color", Ui.OPENING_SKIP)
	_skip.pressed.connect(_skip_nightmare)
	add_child(_skip)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_skip.offset_left = -70.0
	_skip.offset_right = 70.0
	_skip.offset_top = -42.0
	_skip.offset_bottom = -14.0
	_skip_bar = ColorRect.new()
	_skip_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_bar.color = Ui.OPENING_SKIP
	_skip.add_child(_skip_bar)
	_skip_bar.position = Vector2(21, 27)
	_eyelids = _fill(Color.WHITE)
	var eyelid_material := ShaderMaterial.new()
	eyelid_material.shader = Blink
	_eyelids.material = eyelid_material
	_blackout = _fill(Color.TRANSPARENT)

	_sound = _make_player("NightAmbience", NightSound, 0.0)
	_footsteps = _make_player("Footsteps", Footsteps, FOOTSTEPS_DISTANT_DB)
	_collapse = _make_player("Collapse", Collapse, 4.5)
	_fright = _make_player("Fright", Fright, -1.0)
	_swallow = _make_player("Swallow", Swallow, -1.6)
	_impact = _make_player("ClawImpact", Impact, -.35)
	_waking_breath = _make_player("WakingBreath", WakingBreath, -1.0)
	_sound.play()
	_update_frame()


func _process(delta: float) -> void:
	if _skipping:
		return
	if _elapsed < WAKE_BREATH_START:
		_held = _held + delta if Input.is_action_pressed(&"skip_intro") else 0.0
		if _held >= SKIP_HOLD:
			_skip_nightmare()
			return
	var previous := _elapsed
	_elapsed = minf(_elapsed + delta, WAKE_AUDIO_END)
	_update_frame()
	_play_cue(_collapse, COLLAPSE_START, previous)
	_play_cue(_footsteps, FOOTSTEPS_START, previous)
	_play_cue(_fright, FRIGHT_START, previous)
	_play_cue(_swallow, SWALLOW_START, previous)
	if previous < LUNGE_START and _elapsed >= LUNGE_START and _elapsed < LUNGE_END:
		_impact.play()
	_play_cue(_waking_breath, WAKE_BREATH_START, previous)
	if previous < WAKE_GREETING and _elapsed >= WAKE_GREETING:
		_waking.greet_after_waking(player_name)
	if _elapsed >= WAKE_AUDIO_END:
		set_process(false)


func _skip_nightmare() -> void:
	if _skipping or _ending or _elapsed >= WAKE_BREATH_START:
		return
	_skipping = true
	_skip.hide()
	var fade := create_tween().set_parallel(true)
	fade.tween_property(_blackout, "color:a", 1.0, .18)
	for player in _audio_players:
		if player.playing:
			fade.tween_property(player, "volume_db", minf(player.volume_db, -60.0), .18)
	fade.chain().tween_callback(_resume_at_wake)


func _resume_at_wake() -> void:
	if _ending:
		return
	for player in _audio_players:
		player.stop()
	# 從驚醒音效前接回正常時間軸，避免補播已略過的音效。
	_elapsed = WAKE_BREATH_START - .01
	_held = 0.0
	_skipping = false
	_blackout.color.a = 0.0
	_update_frame()


func _unhandled_key_input(event: InputEvent) -> void:
	if Controls.matches(event, &"cancel"):
		if not _ending:
			get_viewport().set_input_as_handled()
			_close_story()


func _update_frame() -> void:
	modulate.a = smoothstep(0.0, .55, _elapsed)
	_update_shot(_street, DARK_HOLD, STREET_END - .25, 1.4, 1.55)
	if _street.visible:
		(_street.material as ShaderMaterial).set_shader_parameter("elapsed", _elapsed - DARK_HOLD)
	_update_final_shots()
	_update_blinks()
	_update_caption()
	_update_audio_levels()
	var progress := clampf(_held / SKIP_HOLD, 0.0, 1.0)
	_skip.visible = _elapsed < WAKE_BREATH_START - .01
	_skip.modulate.a = .38 + .45 * progress
	_skip_bar.size = Vector2(98.0 * progress, 1.0)


func _make_shot(node_name: String, texture: Texture2D) -> TextureRect:
	var picture := TextureRect.new()
	picture.name = node_name
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# 兩幕各自以畫中的焦點裁切，窄視窗也看得到牆上的爪影。
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	var lighting := ShaderMaterial.new()
	lighting.shader = Firelight
	picture.material = lighting
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return picture


func _update_shot(picture: TextureRect, start: float, end: float, fade_in: float, fade_out: float) -> void:
	var opacity := _opacity_between(start, end, fade_in, fade_out)
	picture.modulate.a = opacity
	picture.visible = opacity > .001


func _update_final_shots() -> void:
	var gap_reveal := smoothstep(HIDING_START, HIDING_START + .85, _elapsed)
	_hiding_place.modulate.a = gap_reveal
	_hiding_place.visible = gap_reveal > .001 and _elapsed < LUNGE_START

	_lunge.visible = _elapsed >= LUNGE_START and _elapsed < LUNGE_END
	if _lunge.visible:
		_lunge_material.set_shader_parameter("elapsed", _elapsed - LUNGE_START)

	_waking.visible = _elapsed >= WAKE_START
	if _waking.visible:
		_waking.modulate.a = smoothstep(WAKE_START, WAKE_START + .62, _elapsed)
		_waking.sit_up(_elapsed - WAKE_START)


func _update_blinks() -> void:
	var closure := 0.0
	for blink: Vector3 in BLINKS:
		var end := blink.x + blink.y + BLINK_HOLD + blink.z
		closure = maxf(closure, _opacity_between(blink.x, end, blink.y, blink.z))
	_eyelids.visible = closure > .001
	if _eyelids.visible:
		(_eyelids.material as ShaderMaterial).set_shader_parameter("closure", closure)


func _update_audio_levels() -> void:
	var ambience_end := NightSound.get_length()
	var ambience_fade := 1.0 - smoothstep(ambience_end - 1.1, ambience_end, _elapsed)
	_sound.volume_db = linear_to_db(maxf(.0001, ambience_fade))
	var approach := smoothstep(FOOTSTEPS_START, FOOTSTEPS_STOP - .12, _elapsed)
	var cut := 1.0 - smoothstep(FOOTSTEPS_STOP - .12, FOOTSTEPS_STOP, _elapsed)
	_footsteps.volume_db = lerpf(FOOTSTEPS_DISTANT_DB, FOOTSTEPS_NEAR_DB, approach) + linear_to_db(maxf(.0001, cut))


func _update_caption() -> void:
	var cue := SCREAMS_CUE
	var line := SCREAMS
	var fade := CAPTION_FADE
	if _elapsed >= CAUGHT_CUE.x:
		cue = CAUGHT_CUE
		line = CAUGHT
		fade = .25
	elif _elapsed >= FOOTSTEPS_CUE.x:
		cue = FOOTSTEPS_CUE
		line = FOOTSTEPS
	var opacity := _opacity_between(cue.x, cue.y, fade, fade)
	_caption.modulate.a = opacity
	_caption.visible = opacity > .001
	if _caption.visible and _caption.text != line:
		_caption.text = line


func _opacity_between(start: float, end: float, fade_in: float, fade_out: float) -> float:
	return smoothstep(start, start + fade_in, _elapsed) * (1.0 - smoothstep(end - fade_out, end, _elapsed))


func _fill(tint: Color) -> ColorRect:
	var fill := ColorRect.new()
	fill.color = tint
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return fill


func _make_player(node_name: String, stream: AudioStream, gain_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.stream = stream
	player.volume_db = gain_db
	add_child(player)
	_audio_players.append(player)
	return player


func _play_cue(player: AudioStreamPlayer, cue: float, previous: float) -> void:
	if previous < cue and _elapsed >= cue:
		var offset := _elapsed - cue
		if offset < player.stream.get_length():
			player.play(offset)


func _close_story() -> void:
	if _ending:
		return
	_ending = true
	_skip.hide()
	_waking.set_active(false)
	_waking.fade_room_sound()
	set_process(false)
	var fade := create_tween().set_parallel(true)
	fade.tween_property(_blackout, "color:a", 1.0, .42)
	for player in _audio_players:
		if player.playing:
			fade.tween_property(player, "volume_db", minf(player.volume_db, -48.0), .42)
	fade.chain().tween_callback(_complete)


func _complete() -> void:
	_ending = true
	set_process(false)
	set_process_unhandled_key_input(false)
	for player in _audio_players:
		player.stop()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit()
