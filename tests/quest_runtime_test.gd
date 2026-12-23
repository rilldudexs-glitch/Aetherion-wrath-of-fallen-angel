extends SceneTree

const SAVE_PATH := "user://quest_state.json"

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	_remove_save_files()
	var runtime: Variant = root.get_node_or_null("QuestRuntime")
	if runtime == null:
		_check(false, "QuestRuntime autoload is available to regression tests.")
		quit(1)
		return

	var quest_ids: Array = runtime.quest_by_id.keys()
	quest_ids.sort()
	var quest_id := str(quest_ids[0]) if not quest_ids.is_empty() else ""
	_check(not quest_id.is_empty(), "Quest catalog contains a test quest.")
	if quest_id.is_empty():
		quit(1)
		return

	runtime.active_ids.assign([quest_id])
	runtime.completed_ids.clear()
	runtime.claimed_ids.clear()
	runtime.objective_progress = {quest_id: 1}
	runtime._save()
	_check(FileAccess.file_exists(SAVE_PATH), "Quest progress writes a primary save.")

	runtime.objective_progress[quest_id] = 0
	runtime._save()
	_check(FileAccess.file_exists(SAVE_PATH + ".bak"), "A previous quest save is retained as backup.")

	var corrupt_file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if corrupt_file != null:
		corrupt_file.store_string("{ invalid quest json")
		corrupt_file.flush()
		corrupt_file = null
	else:
		_check(false, "Test can corrupt the primary quest save.")

	runtime.active_ids.clear()
	runtime.objective_progress.clear()
	runtime._load_save()
	_check(runtime.active_ids.has(quest_id), "Corrupt quest save restores active quest state from backup.")
	_check(int(runtime.objective_progress.get(quest_id, 0)) == 1, "Backup recovery restores objective progress.")
	var sanitized: Array[String] = runtime._sanitize_quest_ids(["unknown_quest", quest_id, quest_id])
	_check(sanitized.size() == 1 and sanitized[0] == quest_id, "Quest ID validation removes unknown and duplicate entries.")
	_check(not FileAccess.file_exists(SAVE_PATH + ".tmp"), "Completed quest saves leave no temporary file behind.")

	_remove_save_files()
	if failures == 0:
		print("QUEST_RUNTIME_TESTS: PASS")
		quit(0)
	else:
		push_error("QUEST_RUNTIME_TESTS: %d failure(s)." % failures)
		quit(1)

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func _remove_save_files() -> void:
	for path in [SAVE_PATH, SAVE_PATH + ".tmp", SAVE_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
