extends SceneTree

# 一次跑完 tests/ 下所有 *_regression.gd，並以結束碼回報結果。
#
#   godot --headless --path . --script res://tests/run_all.gd
#   godot --headless --path . --script res://tests/run_all.gd -- quest smith
#
# 「--」後面的文字是篩選關鍵字，只跑檔名含有任一關鍵字的測試。
# 每支測試各開一個子程序，逾時會被終止，不會讓整批測試卡住。
# 全部通過結束碼為 0，有失敗或逾時為 1，找不到測試為 2。

const TEST_DIR := "res://tests"
const TIMEOUT_SECONDS := 120.0
const POLL_MSEC := 50
const SHOWN_ERRORS := 20
const SHOWN_TAIL := 6


func _initialize() -> void:
	var names := _discover(OS.get_cmdline_user_args())
	if names.is_empty():
		printerr("找不到符合的測試")
		quit(2)
		return
	var log_dir := OS.get_cache_dir().path_join("rpg-regression-logs")
	DirAccess.make_dir_recursive_absolute(log_dir)
	var failed: Array[String] = []
	var started := Time.get_ticks_msec()
	for test_name in names:
		var result := _run(test_name, log_dir)
		print("%s  %-34s %5.1f 秒%s" % [
			"通過" if result.ok else "失敗", test_name, result.seconds, result.note])
		if not result.ok:
			failed.append(test_name)
			_show_log(result.log_path)
	print("")
	print("共 %d 項，通過 %d，失敗 %d，費時 %.1f 秒" % [
		names.size(), names.size() - failed.size(), failed.size(),
		(Time.get_ticks_msec() - started) / 1000.0])
	if not failed.is_empty():
		print("未通過：" + "、".join(failed))
	quit(1 if not failed.is_empty() else 0)


func _discover(filters: PackedStringArray) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(TEST_DIR):
		if not file.ends_with("_regression.gd"):
			continue
		if _matches(file, filters):
			found.append(file)
	found.sort()
	return found


func _matches(file: String, filters: PackedStringArray) -> bool:
	if filters.is_empty():
		return true
	for word in filters:
		if file.contains(word):
			return true
	return false


func _run(test_name: String, log_dir: String) -> Dictionary:
	var log_path := log_dir.path_join(test_name.get_basename() + ".log")
	DirAccess.remove_absolute(log_path)
	var args := PackedStringArray([
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", TEST_DIR.path_join(test_name), "--log-file", log_path])
	var begin := Time.get_ticks_msec()
	var pid := OS.create_process(OS.get_executable_path(), args)
	var result := {"ok": false, "seconds": 0.0, "note": "", "log_path": log_path}
	if pid <= 0:
		result.note = "（無法啟動）"
		return result
	var timed_out := false
	while OS.is_process_running(pid):
		if (Time.get_ticks_msec() - begin) / 1000.0 > TIMEOUT_SECONDS:
			OS.kill(pid)
			timed_out = true
			break
		OS.delay_msec(POLL_MSEC)
	result.seconds = (Time.get_ticks_msec() - begin) / 1000.0
	if timed_out:
		result.note = "（逾時 %d 秒，已終止）" % int(TIMEOUT_SECONDS)
		# 即使子程序尚未輸出，CI 仍有可識別的逾時紀錄。
		var mode := FileAccess.READ_WRITE if FileAccess.file_exists(log_path) else FileAccess.WRITE
		var log_file := FileAccess.open(log_path, mode)
		if log_file:
			log_file.seek_end()
			log_file.store_line("\n%s %s" % [test_name, result.note])
			log_file.close()
		return result
	var code := OS.get_process_exit_code(pid)
	result.ok = code == 0
	if code != 0:
		result.note = "（結束碼 %d）" % code
	return result


# 有錯誤行就列出錯誤行，沒有（例如逾時）就列出日誌最後幾行。
func _show_log(path: String) -> void:
	if not FileAccess.file_exists(path):
		print("    沒有日誌：" + path)
		return
	var lines := FileAccess.get_file_as_string(path).split("\n", false)
	var shown := 0
	for line in lines:
		if shown < SHOWN_ERRORS and (line.contains("ERROR") or line.contains("failed")):
			print("    " + line.strip_edges())
			shown += 1
	if shown == 0:
		for i in range(maxi(0, lines.size() - SHOWN_TAIL), lines.size()):
			print("    " + lines[i].strip_edges())
	print("    完整日誌：" + path)
