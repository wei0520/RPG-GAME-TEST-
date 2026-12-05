extends Control

signal finished

const BurningStreet = preload("res://素材/序章/門框外的火街（夜色）.jpg")
const WoodpileGap = preload("res://素材/序章/柴堆縫隙（夜色）.jpg")
const NightSound = preload("res://素材/序章/夜火與哭聲.ogg")
const Footsteps = preload("res://素材/序章/腳步接近.ogg")
const Firelight = preload("res://開場火光.gdshader")
const DARK_HOLD := 3.8
const STREET_END := 15.8
const SCREAMS_CUE := Vector2(20.2, 23.1)
const FOOTSTEPS_CUE := Vector2(23.45, 25.7)
const FOOTSTEPS_START := 22.4
const CAPTION_FADE := .42
const HIDING_START := 26.35
const HIDING_END := 30.65
const FINAL_FADE := 1.3
const DURATION := HIDING_END + .25
const SCREAMS := "街道充斥著 尖叫 哭喊 與血腥。"
const FOOTSTEPS := "腳步聲越來越近了。"

var _elapsed := 0.0
var _ending := false
var _street: TextureRect
var _hiding_place: TextureRect
var _caption: Label
var _skip: Button
var _blackout: ColorRect
var _sound: AudioStreamPlayer
var _footsteps: AudioStreamPlayer
var _footsteps_played := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fill(Color.BLACK)
	_street = _make_shot("BurningStreet", BurningStreet)
	var firelight := ShaderMaterial.new()
	firelight.shader = Firelight
	_street.material = firelight
	_hiding_place = _make_shot("WoodpileGap", WoodpileGap)
	_caption = Label.new()
	_caption.name = "BlackScreenCaption"
	_caption.theme_type_variation = &"JourneyHeading"
	_caption.add_theme_font_size_override("font_size", 34)
	_caption.add_theme_color_override("font_color", Color("#e1d9c9"))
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
	_skip.text = "略過序章 [Esc]"
	_skip.flat = true
	_skip.add_theme_font_size_override("font_size", 17)
	_skip.add_theme_color_override("font_color", Color("#c8bbab"))
	_skip.pressed.connect(_skip_story)
	add_child(_skip)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip.offset_left = -170.0
	_skip.offset_right = -25.0
	_skip.offset_top = -57.0
	_skip.offset_bottom = -24.0
	_blackout = _fill(Color.TRANSPARENT)

	_sound = AudioStreamPlayer.new()
	_sound.name = "NightAmbience"
	_sound.stream = NightSound
	add_child(_sound)
	_sound.play()

	_footsteps = AudioStreamPlayer.new()
	_footsteps.name = "Footsteps"
	_footsteps.stream = Footsteps
	_footsteps.volume_db = -2.0
	add_child(_footsteps)

	_update_frame()


func _process(delta: float) -> void:
	_elapsed = minf(_elapsed + delta, DURATION)
	_update_frame()
	if _elapsed >= DURATION:
		_complete()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if not _ending:
			get_viewport().set_input_as_handled()
			_skip_story()


func _update_frame() -> void:
	modulate.a = smoothstep(0.0, .55, _elapsed)
	_update_shot(_street, DARK_HOLD, STREET_END - .25, 1.4, 1.55)
	if _street.visible:
		(_street.material as ShaderMaterial).set_shader_parameter("elapsed", _elapsed - DARK_HOLD)
	_update_shot(_hiding_place, HIDING_START, HIDING_END, .85, FINAL_FADE)
	_update_caption()
	var sound_fade := 1.0 - smoothstep(HIDING_END - FINAL_FADE, HIDING_END, _elapsed)
	_sound.volume_db = linear_to_db(maxf(.0001, sound_fade))
	if not _footsteps_played and _elapsed >= FOOTSTEPS_START:
		_footsteps_played = true
		_footsteps.play()
	var skip_alpha := maxf(_opacity_between(DARK_HOLD + .7, STREET_END - 1.8, .75, .22),
		_opacity_between(HIDING_START + .55, DURATION - 1.45, .55, .24))
	_skip.modulate.a = skip_alpha * .78
	_skip.visible = skip_alpha > .001


func _make_shot(node_name: String, texture: Texture2D) -> TextureRect:
	var picture := TextureRect.new()
	picture.name = node_name
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return picture


func _update_shot(picture: TextureRect, start: float, end: float, fade_in: float, fade_out: float) -> void:
	var opacity := _opacity_between(start, end, fade_in, fade_out)
	picture.modulate.a = opacity
	picture.visible = opacity > .001


func _update_caption() -> void:
	var footsteps := _elapsed >= FOOTSTEPS_CUE.x
	var cue := FOOTSTEPS_CUE if footsteps else SCREAMS_CUE
	var opacity := _opacity_between(cue.x, cue.y, CAPTION_FADE, CAPTION_FADE)
	_caption.modulate.a = opacity
	_caption.visible = opacity > .001
	if _caption.visible:
		_caption.text = FOOTSTEPS if footsteps else SCREAMS


func _opacity_between(start: float, end: float, fade_in: float, fade_out: float) -> float:
	return smoothstep(start, start + fade_in, _elapsed) * (1.0 - smoothstep(end - fade_out, end, _elapsed))


func _fill(tint: Color) -> ColorRect:
	var fill := ColorRect.new()
	fill.color = tint
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return fill


func _skip_story() -> void:
	if _ending:
		return
	_ending = true
	_skip.hide()
	set_process(false)
	var fade := create_tween().set_parallel(true)
	fade.tween_property(_blackout, "color:a", 1.0, .42)
	fade.tween_property(_sound, "volume_db", -42.0, .42)
	if _footsteps.playing:
		fade.tween_property(_footsteps, "volume_db", -42.0, .42)
	fade.chain().tween_callback(_complete)


func _complete() -> void:
	set_process(false)
	set_process_unhandled_key_input(false)
	_sound.stop()
	_footsteps.stop()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit()
