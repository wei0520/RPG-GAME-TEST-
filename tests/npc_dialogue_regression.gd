extends SceneTree

const Triss = preload("res://NPC/001_崔絲/角色資料.tres")
const Flow = preload("res://NPC/對話流程.gd")
const Memory = preload("res://NPC/人物紀錄.gd")
const Motion = preload("res://NPC/001_崔絲/場景動作.gd")
const COMMON_MOODS := ["平常", "難過", "安撫", "擔憂", "開心", "生氣"]
const PORTRAIT_SIZE := Vector2(160, 192)
const BLINK_ROWS := 3
const MAIN_MOODS := ["", "難過", "難過", "安撫", "擔憂", "平常", "平常"]
const CHOICE_MOODS := ["擔憂", "安撫", "安撫"]

var failures := 0


func _initialize() -> void:
	var replies := {}
	var later := {}
	var portraits := {}
	for mood in COMMON_MOODS:
		_check(Triss.portraits.has(mood) and Motion.POSES.has(mood), "立繪與房間動作皆有設定：" + mood)
		var face := Triss.portrait(mood) as AtlasTexture
		_check(face != null and face.atlas != null, "可載入立繪：" + mood)
		if face != null and face.atlas != null:
			var column := COMMON_MOODS.find(mood)
			_check(face.region == Rect2(Vector2(column * PORTRAIT_SIZE.x, 0), PORTRAIT_SIZE), "表情欄位與原尺寸：" + mood)
			_check(face.atlas.get_size() == PORTRAIT_SIZE * Vector2(COMMON_MOODS.size(), BLINK_ROWS), "三段眨眼不超出圖集：" + mood)
			portraits[str(face.atlas.get_instance_id(), "/", face.region)] = true
	_check(portraits.size() == COMMON_MOODS.size() and portraits.size() == Triss.portraits.size(), "只使用共用的六種情緒")
	_check(Triss.portrait("平常") == Triss.portrait("未設定"), "預設為平常表情")
	for choice in range(3):
		var state := Memory.new()
		var scene := Flow.new(Triss, state, "小霧", "驚醒")
		_check(scene.speaker() == "小霧" and scene.picture() == null, "主角的驚醒")
		for i in range(4):
			_check(scene.advance(), "開場第 %d 句" % i)
			_check(scene.expression() == MAIN_MOODS[i + 1], "床邊的表情與台詞一致")
			if i == 0:
				_check(scene.words(scene.line) == "小霧！你還好嗎？", "帶入取名與全形標點")
				_check(scene.picture() == Triss.portraits["難過"], "難過")
		_check(scene.picture() == Triss.portraits["擔憂"], "擔憂")
		if scene.options().size() != 3:
			_check(false, "找不到三種回應")
			continue
		scene.finish_line()
		scene.finish_line()
		_check(state.history.size() == 5, "補完文字時不重複記錄")
		_check(not state.completed(Triss.id, "驚醒"), "中途離開不計為完成")
		var answer: Dictionary = scene.options()[choice]
		scene.answer(choice)
		_check(scene.expression() == CHOICE_MOODS[choice], "回應使用對應的表情")
		_check(is_equal_approx(scene.line.get("開口前停頓", 0.0), .45 if choice == 2 else 0.0), "只有沉默時停一拍")
		_check(state.recall(Triss.id, "惡夢") == answer["識別"], "選擇記憶")
		_check(state.recall("other", "惡夢").is_empty(), "不同人物記憶獨立")
		_check(scene.options().is_empty(), "回覆不會重問")
		replies[scene.words(scene.line)] = true
		_check(scene.advance() and scene.words(scene.line).contains("院長"), "回到同一段劇本")
		_check(scene.expression() == MAIN_MOODS[5], "轉達院長的話時回到平常")
		_check(scene.advance() and scene.expression() == MAIN_MOODS[6] and not scene.advance(), "日常微笑後結束對話")
		_check(state.history.size() == 9, "七句原文、玩家回答和崔絲回應")
		for entry in state.history:
			var words: String = entry.words
			_check(words.find("（主角名）") == -1, "對話紀錄已帶入名字")
			_check(not words.replace("……", "").contains("…"), "刪節號成對")
			for mark in [".", "!", "?", ",", "(", ")"]:
				_check(not words.contains(mark), "對話紀錄使用全形標點")
		_check(state.completed(Triss.id, "驚醒") and state.affinity(Triss.id) == 1, "首次交談")
		state.complete(Triss.id, "驚醒", 1)
		_check(state.affinity(Triss.id) == 1, "同一事件只記一次")
		var visit := Flow.new(Triss, state, "小霧", "再聊")
		_check(visit.expression() == ["平常", "安撫", "安撫"][choice], "再聊時沿用共用情緒")
		later[visit.words(visit.line)] = true
	_check(replies.size() == 3 and later.size() == 3, "當下回應和回訪都會隨回答改變")
	var fresh := Flow.new(Triss, Memory.new(), "旅人", "再聊")
	_check(not later.has(fresh.words(fresh.line)) and fresh.journal.history.is_empty(), "新遊戲沒有前一輪記憶")
	print("NPC dialogue regression: %d failed" % failures)
	quit(1 if failures else 0)


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)
