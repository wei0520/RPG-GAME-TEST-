extends SceneTree

const Ui = preload("res://共用/介面主題.gd")
var failures := 0


class Story extends "res://開場劇情.gd":
	# 無視窗測試只驗證時間軸，略過需要實際渲染器的火光取樣。
	func _make_shot(node_name: String, texture: Texture2D) -> TextureRect:
		if DisplayServer.get_name() != "headless":
			return super._make_shot(node_name, texture)
		var shot := TextureRect.new()
		shot.material = ShaderMaterial.new()
		add_child(shot)
		return shot


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var story := Story.new()
	story.theme = Ui.build()
	root.add_child(story)
	story.size = Vector2(1280, 720)
	story.set_process(false)
	Input.action_press(&"skip_intro")
	story._process(.65)
	_check(story._skip.visible and story._skip_bar.size.x > 0, "按住才顯示進度")
	_check(absf(story._skip.get_rect().get_center().x - 640.0) < 1, "置中")
	Input.action_release(&"skip_intro")
	story._process(.05)
	_check(story._held == 0 and not story._skipping, "放開取消")
	story._process(28.0)
	Input.action_press(&"skip_intro")
	story._process(.95)
	_check(not story._skipping and story._hiding_place.visible, "進度不累加")
	story._process(.26)
	await create_timer(.32).timeout
	_check(not story._skip.visible and not story._skipping, "完成轉場")
	for player in story._audio_players:
		_check(not player.playing, "停止惡夢音效")
	story._process(.25)
	_check(story._waking.visible and not story._waking._dialogue.visible, "先醒來")
	story._process(1.65)
	Input.action_release(&"skip_intro")
	_check(story._waking._dialogue.visible and story._waking._seated, "留在床上開始交談")
	story._waking._dialogue._close()
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc, true)
	_check(not story._ending and story._waking._active, "探索時 Esc 不會直接離開孤兒院")
	story._close_story()
	await create_timer(.65).timeout
	story.queue_free()
	await create_timer(.15).timeout
	print("Opening skip regression: %d failed" % failures)
	quit(1 if failures else 0)


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)
