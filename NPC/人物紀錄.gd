extends RefCounted

signal starved
signal received(item_id: StringName, amount: int)

# 本趟旅程共用實際物品。gifts 只記錄曾收到的數量，不用來還原餘額。
var loadout := preload("res://裝備配置.gd").new()
var gifts: Dictionary[StringName, int] = {}
var _claimed := {}


func _init() -> void:
	loadout.life.started = false


func claimed(id: String, event: String, index: int) -> bool:
	return _claimed.has([id, event, index])


func grant_once(id: String, event: String, index: int, items: Dictionary) -> bool:
	var key := [id, event, index]
	if _claimed.has(key): return true
	if not loadout.receive_gifts(items): return false
	_claimed[key] = true
	for item in items:
		var amount := int(items[item])
		if amount > 0:
			var item_id := StringName(item)
			gifts[item_id] = gifts.get(item_id, 0) + amount
			received.emit(item_id, amount)
	return true

# 以角色 ID 隔開交情、單次事件、對話選擇。轉換場景時沿用，同一角色可跨場景回想。
var _people: Dictionary = {}
var history: Array[Dictionary] = []


func _person(id: String) -> Dictionary:
	if not _people.has(id):
		_people[id] = {"好感": 0, "記憶": {}, "事件": {}}
	return _people[id]


func affinity(id: String) -> int:
	return _person(id)["好感"]


func remember(id: String, key: String, value: String) -> void:
	_person(id)["記憶"][key] = value


func recall(id: String, key: String) -> String:
	return _person(id)["記憶"].get(key, "")


func completed(id: String, event: String) -> bool:
	return _person(id)["事件"].has(event)


func complete(id: String, event: String, reward: int) -> void:
	if completed(id, event):
		return
	var person := _person(id)
	person["事件"][event] = true
	if id == "002" and event == "送行":
		loadout.life.started = true
	person["好感"] += reward


func record(speaker: String, words: String, speaker_id := "") -> void:
	history.append({"speaker": speaker, "words": words, "speaker_id": speaker_id})
	if history.size() > 120:
		history.pop_front()
