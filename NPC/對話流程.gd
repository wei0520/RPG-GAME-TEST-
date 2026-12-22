extends RefCounted

const Profile = preload("res://NPC/角色資料.gd")
const Memory = preload("res://NPC/人物紀錄.gd")

var npc: Profile
var journal: Memory
var player_name: String
var event: String
var index := 0
var line: Dictionary
var _lines: Array
var _reward: int
var _stop_after_line := false
var quest_notice := ""
var _recorded := false
var _mood := "平常"


func _init(person: Profile, state: Memory, hero: String, key: String) -> void:
	npc = person
	journal = state
	player_name = hero
	event = key
	var scene := person.scene(key)
	_reward = int(scene.get("首次交談好感", 0))
	var branches: Dictionary = scene.get("分支", {})
	var previous := state.recall(person.id, scene.get("依記憶", ""))
	_lines = branches.get(previous, scene.get("台詞", []))
	_set_line(_lines[0] if not _lines.is_empty() else {})


func _set_line(data: Dictionary) -> void:
	line = data
	# 一次交談只在情緒轉折時換圖，選項回應也能沿用問句的表情。
	if not data.get("主角", false) and data.has("表情"):
		var mood: String = data["表情"]
		_mood = mood if npc.portraits.has(mood) else "平常"


func speaker() -> String:
	if line.get("無署名", false):
		return ""
	return player_name if line.get("主角", false) else npc.display_name


func speaker_id() -> String:
	return "" if line.get("主角", false) or line.get("無署名", false) else npc.id


func words(data: Dictionary) -> String:
	return str(data.get("文字", "")).replace("（主角名）", player_name)


func expression() -> String:
	return "" if line.get("主角", false) or line.get("無署名", false) else _mood


func picture() -> Texture2D:
	var mood := expression()
	return null if mood.is_empty() else npc.portrait(mood)


func options() -> Array:
	return line.get("選項", [])


func finish_line() -> void:
	if not _recorded:
		journal.record(speaker(), words(line), speaker_id())
		_recorded = true


func answer(position: int) -> void:
	var choice: Dictionary = options()[position]
	finish_line()
	journal.record(player_name, words(choice))
	if line.has("記憶"):
		journal.remember(npc.id, line["記憶"], choice["識別"])
	# 回應接在問題之後，結束時自然回到下一句，無須複製後半段劇本。
	if choice.get("結束", false):
		_set_line({})
		return
	var response: Dictionary = choice["回應"]
	if choice.has("檢查空間") and not journal.loadout.quests.has_space(choice["檢查空間"], journal.loadout):
		response = choice["背包已滿"]
		quest_notice = "背包空間不足，無法接取任務。"
		_stop_after_line = true
	_set_line(response)
	_recorded = false


func has_gift_scene() -> bool:
	return not str(line.get("贈禮演出", "")).is_empty() and not line.get("贈禮", {}).is_empty() \
		and not journal.claimed(npc.id, event, index)


func advance() -> bool:
	if line.is_empty():
		return false
	finish_line()
	if _stop_after_line: return false
	if line.has("接取"):
		var id: String = line["接取"]
		var quests = journal.loadout.quests
		if not quests.accept(id, journal.loadout):
			quest_notice = "背包空間不足，無法接取任務。"
			return false
		quest_notice = "接取%s　·　%s" % [quests.definitions[id].kind, id]
	if line.has("贈禮"):
		if not journal.grant_once(npc.id, event, index, line["贈禮"]):
			quest_notice = "背包空間不足，整理後再來領取贈禮。"
			return false
	if index + 1 == _lines.size():
		journal.complete(npc.id, event, _reward)
		return false
	index += 1
	_set_line(_lines[index])
	_recorded = false
	return true
