extends SceneTree

const EndgameRuntimeScript = preload("res://runtime/endgame_runtime.gd")
const SAVE_PATH := "user://endgame_records.json"
const TEST_MODE_ID := "endgame_echo_tower"

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	_remove_save_files()
	var runtime: Variant = EndgameRuntimeScript.new()
	root.add_child(runtime)

	_check(runtime.mode_catalog.has(TEST_MODE_ID), "Catalog loads known endgame modes.")

	var first_floor: Dictionary = runtime.record_highest_floor(TEST_MODE_ID, 3)
	_check(bool(first_floor.get("ok", false)) and bool(first_floor.get("updated", false)), "Highest floor accepts a new record.")
	var lower_floor: Dictionary = runtime.record_highest_floor(TEST_MODE_ID, 2)
	_check(not bool(lower_floor.get("updated", true)) and int(lower_floor.get("highest_floor", 0)) == 3, "Highest floor never moves backwards.")

	var best_time: Dictionary = runtime.record_best_time(TEST_MODE_ID, 42.5)
	_check(bool(best_time.get("updated", false)), "Best clear time accepts a valid first time.")
	var slower_time: Dictionary = runtime.record_best_time(TEST_MODE_ID, 48.0)
	_check(not bool(slower_time.get("updated", true)), "A slower clear time does not replace the best time.")
	_check(int(runtime.get_record(TEST_MODE_ID).get("clear_count", 0)) == 0, "Recording a best time does not count a separate clear event.")

	var medals: Dictionary = runtime.record_medals(TEST_MODE_ID, ["bronze", "silver", "bronze", ""])
	_check(bool(medals.get("updated", false)) and int(medals.get("medal_count", 0)) == 2, "Medals are stored uniquely.")
	var duplicate_medals: Dictionary = runtime.record_medals(TEST_MODE_ID, ["bronze", "silver"])
	_check(not bool(duplicate_medals.get("updated", true)), "Duplicate medals do not cause another save.")

	var first_clear: Dictionary = runtime.mark_mode_clear(TEST_MODE_ID)
	var second_clear: Dictionary = runtime.mark_mode_clear(TEST_MODE_ID)
	_check(int(first_clear.get("clear_count", 0)) == 1 and int(second_clear.get("clear_count", 0)) == 2, "Clear count increments once per clear event.")

	var saved_record: Dictionary = runtime.get_record(TEST_MODE_ID)
	_check(float(saved_record.get("best_time_seconds", 0.0)) == 42.5, "Best time persists in the current runtime.")
	_check(saved_record.get("medal_ids", []).size() == 2, "Medal collection persists in the current runtime.")

	runtime.free()
	_corrupt_primary_save()

	var recovered_runtime: Variant = EndgameRuntimeScript.new()
	root.add_child(recovered_runtime)
	var recovered: Dictionary = recovered_runtime.get_record(TEST_MODE_ID)
	_check(int(recovered.get("highest_floor", 0)) == 3, "Corrupt primary save recovers highest floor from backup.")
	_check(recovered.get("medal_ids", []).size() == 2, "Corrupt primary save recovers medals from backup.")

	recovered_runtime.free()
	_remove_save_files()

	if failures == 0:
		print("ENDGAME_RUNTIME_TESTS: PASS")
		quit(0)
	else:
		push_error("ENDGAME_RUNTIME_TESTS: %d failure(s)." % failures)
		quit(1)

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func _corrupt_primary_save() -> void:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		_check(false, "Test can open primary save to simulate corruption.")
		return
	file.store_string("{ invalid json")
	file.flush()
	file = null

func _remove_save_files() -> void:
	for path in [SAVE_PATH, SAVE_PATH + ".tmp", SAVE_PATH + ".bak"]:
		var absolute_path: String = ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(absolute_path)
