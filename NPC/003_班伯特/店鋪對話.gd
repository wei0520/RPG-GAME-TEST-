extends "res://NPC/對話流程.gd"

const Quest = preload("res://任務紀錄.gd")
const Gear = preload("res://裝備配置.gd")
signal cue(action: String)

static func start(state: Memory, hero: String):
	var person := Profile.new()
	person.id = "003"
	person.display_name = "班伯特"
	person.age = 47
	person.portraits = {"平常": preload("res://NPC/003_班伯特/日常.png")}
	person.dialogue_file = "res://NPC/003_班伯特/鐵匠鋪.json"
	return new(person,state,hero,"招呼")

func options() -> Array:
	var choices := super.options()
	var book := journal.loadout.quests
	if not choices.is_empty() and not (book.at_step(Quest.KNIVES,0) or book.at_step(Quest.KNIVES,1)):
		return choices.slice(1)
	return choices

func answer(position: int) -> void:
	var choice: Dictionary = options()[position]
	if choice.get("結束",false):
		super.answer(position)
		return
	finish_line()
	journal.record(player_name,words(choice))
	event = choice["去向"]
	if event == "磨刀" and not journal.loadout.has_old_knife():
		event = "缺刀"
	_lines = npc.scene(event)["台詞"]
	index = 0
	_recorded = false
	_set_line(_lines[0])

func advance() -> bool:
	if not super.advance(): return false
	var action: String = line.get("演出","")
	if action == "交還":
		if not journal.loadout.sharpen_knife(): return false
		journal.received.emit(Gear.Icons.CLEAN_KNIVES,1)
	if action != "": cue.emit(action)
	return true