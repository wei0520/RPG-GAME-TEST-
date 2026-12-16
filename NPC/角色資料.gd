extends Resource

# 所有角色共用唯讀定義。玩家做過的選擇另存在每趟冒險的「人物紀錄」。
@export var id: String
@export var display_name: String
@export var age: int = -1 # 未設定，不顯示。
@export_multiline var background: String
@export var portraits: Dictionary
@export var portrait_motion: Script
@export var scene_motion: Script
@export var scene_texture: Texture2D
@export var interaction_range: float
@export var hit_box: Rect2
@export var collision_box: Rect2
@export var routine: Dictionary
@export_file("*.json") var dialogue_file: String

var _scenes: Dictionary
var _loaded := false


func portrait(expression: String) -> Texture2D:
	return portraits.get(expression, portraits.get("平常"))


func scene(key: String) -> Dictionary:
	if key.is_empty() or dialogue_file.is_empty():
		return {}
	if not _loaded:
		_loaded = true
		var file := JSON.new()
		if not FileAccess.file_exists(dialogue_file):
			push_warning("%s 找不到劇本" % dialogue_file)
		elif file.parse(FileAccess.get_file_as_string(dialogue_file)) != OK or not file.data is Dictionary:
			push_warning("%s 第 %d 行劇本格式錯誤" % [dialogue_file, file.get_error_line()])
		else:
			_scenes = file.data
	var data = _scenes.get(key)
	return data if data is Dictionary else {}
