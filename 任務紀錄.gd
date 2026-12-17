extends RefCounted

signal changed(id: String, state: String)
const KNIVES := "老舊的刀具"
# starts / ends 為旅程秒數，limit 從接取起算。未公開的事件不列入任務本。
var definitions := {
	KNIVES: {
		"kind": "主線", "icon": &"old_knives", "giver": "赫爾歐伯斯", "slots": 1,
		"abandon": false, "retry": false,
		"steps": [
			["前往廚房取得老舊的菜刀。", "穿過餐廳左邊的門就是廚房。院長說，那把缺了口的菜刀就放在砧板上。"],
			["把老舊的菜刀帶到村裡的鐵匠鋪。", "菜刀收好了。院長已經付過錢，直接拿去給鐵匠換就行。"]
		]
	}
}
var entries := {}

func available(id: String, now: float) -> bool:
	var spec: Dictionary = definitions[id]
	var state: String = entries.get(id, {}).get("state", "")
	return (state == "" or (state == "放棄" and spec.get("retry", false))) \
		and now >= spec.get("starts", 0) and now < spec.get("ends", INF)

func has_space(id: String, gear) -> bool:
	return gear.bag_capacity() - gear.bag_used() >= definitions[id].get("slots", 0)

func accept(id: String, gear) -> bool:
	var now: float = gear.life.now
	var spec: Dictionary = definitions[id]
	if not available(id, now) or not has_space(id, gear):
		return false
	entries[id] = {"state": "進行中", "step": 0, "deadline": minf(spec.get("ends", INF), now + spec.get("limit", INF))}
	changed.emit(id, "接取")
	return true

func at_step(id: String, step: int) -> bool:
	return entries.has(id) and entries[id].state == "進行中" and entries[id].step == step

func advance(id: String, expected: int) -> bool:
	if not at_step(id, expected) or expected + 1 >= definitions[id].steps.size():
		return false
	entries[id].step += 1
	changed.emit(id, "更新")
	return true

func finish(id: String, result := "已完成") -> bool:
	if not entries.has(id) or entries[id].state != "進行中":
		return false
	var spec: Dictionary = definitions[id]
	if result == "放棄" and not spec.get("abandon", false): return false
	if result == "已完成" and entries[id].step != spec.steps.size() - 1: return false
	if result not in ["已完成", "放棄", "逾期"]: return false
	entries[id].state = result
	changed.emit(id, result)
	return true

func tick(now: float) -> void:
	for id in entries.keys():
		if entries[id].state == "進行中" and now >= entries[id].deadline:
			finish(id, "逾期")
