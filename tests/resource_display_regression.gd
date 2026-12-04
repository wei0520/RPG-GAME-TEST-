extends SceneTree

const Game = preload("res://遊戲流程.gd")
const GameScene = preload("res://遊戲主場景.tscn")
const Encounter = preload("res://戰鬥與讀條.gd")
const Lesson = preload("res://武器教學.gd")
const Arena = preload("res://戰場座標與路徑.gd")

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := GameScene.instantiate() as Game
	root.add_child(game)
	game.set_physics_process(false)
	game.selected_weapon = Encounter.Weapon.STAFF
	game.start_forest()

	var player := game.encounter
	player.max_health = 247.148148
	player.health = player.max_health
	player.max_mana = 105.0
	player.mana = player.max_mana
	game._sync_field()
	_expect(game.player_line.text == "247.1 / 247.1", "Combat HUD shows maximum HP above 100")
	_expect(game.mana_line.text == "105/105", "Combat HUD shows full mana above 100")
	_expect(is_equal_approx(game.player_bar.max_value, player.max_health) and is_equal_approx(game.player_bar.ratio, 1.0),
		"Full HP fills its bar at the player's current maximum")
	_expect(is_equal_approx(game.mana_bar.max_value, player.max_mana) and is_equal_approx(game.mana_bar.ratio, 1.0),
		"Full MP fills its bar at the player's current maximum")

	player.health = player.max_health * 0.5
	player.mana = 104.99
	game._sync_field()
	await process_frame
	_expect(game.player_line.text == "123.6 / 247.1", "Combat HUD shows damaged HP with its maximum")
	_expect(is_equal_approx(game.player_bar.ratio, 0.5), "Half HP fills half its bar")
	_expect(game.mana_line.text == "104.9/105", "Mana display does not round up to full")
	_expect(is_equal_approx(game.mana_bar.ratio, 104.99 / 105.0), "Partial mana uses its actual fraction")
	_expect(game.player_line.get_line_count() == 1 and game.mana_line.get_line_count() == 1,
		"Three-digit resource displays fit the combat HUD")

	player.max_mana = 0.0
	player.mana = 0.0
	game._sync_field()
	_expect(game.mana_line.text == "0/0" and is_zero_approx(game.mana_bar.ratio),
		"Zero maximum MP has an empty bar")

	player.max_mana = 105.0
	player.mana = 105.0
	player.quest_ready = true
	player.player = Arena.CAMP
	game._try_report()
	_expect(game.screen == "report", "Quest report opens from the camp")
	_expect(_has_label(game.view, "123.6 / 247.1"), "Quest report shows the player's HP and maximum")
	_expect(_has_label(game.view, "魔力　105 / 105"), "Quest report shows full mana above 100")
	var has_health_bar := false
	for bar: ProgressBar in game.view.find_children("*", "ProgressBar", true, false):
		if is_equal_approx(bar.max_value, player.max_health) and is_equal_approx(bar.ratio, 0.5):
			has_health_bar = true
	_expect(has_health_bar, "Quest report uses the player's maximum for the HP bar")

	game.show_lesson()
	var lesson := game.view as Lesson
	lesson.set_physics_process(false)
	lesson._practice.max_mana = 105.0
	lesson._practice.mana = 4.99
	lesson._refresh()
	_expect(lesson._mana_label.text == "魔力  4.9／105 MP", "Tutorial shows available MP and its maximum")

	for failure in failures:
		push_error(failure)
	print("Resource display regression: %d failed" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _has_label(view: Control, text: String) -> bool:
	for label: Label in view.find_children("*", "Label", true, false):
		if label.text == text:
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
