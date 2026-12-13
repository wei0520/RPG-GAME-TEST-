extends Resource

# 所有角色共用唯讀定義。玩家做過的選擇另存在每趟冒險的「人物紀錄」。
@export var id: String
@export var display_name: String
@export var age: int
@export_multiline var background: String
@export var portraits: Dictionary
@export var portrait_motion: Script
@export var routine: Dictionary
@export_file("*.json") var dialogue_file: String

var _scenes: Dictionary


func portrait(expression: String) -> Texture2D:
	return portraits.get(expression, portraits.get("平常"))


func scene(key: String) -> Dictionary:
	if _scenes.is_empty():
		var file := JSON.new()
		if file.parse(FileAccess.get_file_as_string(dialogue_file)) != OK or not file.data is Dictionary:
			push_error("%s 第 %d 行劇本格式錯誤" % [dialogue_file, file.get_error_line()])
			return {}
		_scenes = file.data
	if not _scenes.has(key):
		push_error("%s 缺少對話 %s" % [dialogue_file, key])
	return _scenes.get(key, {})
