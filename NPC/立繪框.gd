extends Control

# 固定裁切範圍，角色的呼吸不影響姓名、文字和點擊區。
var _image := TextureRect.new()
var _motion: Node2D
var texture: Texture2D:
	get: return _image.texture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	add_child(_image)
	_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func present(picture: Texture2D, motion_script: Script, expression: String) -> void:
	_image.texture = picture
	if _motion != null and _motion.get_script() != motion_script:
		_image.remove_child(_motion)
		_motion.queue_free()
		_motion = null
		_image.material = null
		_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if picture == null or motion_script == null:
		return
	if _motion == null:
		_motion = motion_script.new()
		_image.add_child(_motion)
	_motion.cue(expression)
