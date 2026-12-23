extends SceneTree

const SAVE_PATH := "user://progression_state.json"

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	_remove_save_files()
	var runtime: Variant = root.get_node_or_null("ProgressionRuntime")
	if runtime == null:
		_check(false, "ProgressionRuntime autoload is available to regression tests.")
		quit(1)
		return

	var known_item_ids: Array = runtime.item_catalog.keys()
	known_item_ids.sort()
	# butuh item yang bisa ditumpuk: tes ini menyimpan 2 buah
	var known_item_id := ""
	for id in known_item_ids:
		if int(runtime.item_catalog[id].get("stack_limit", 99)) >= 2:
			known_item_id = str(id)
			break
	_check(not known_item_id.is_empty(), "Progression item catalog contains a test item.")

	runtime.currency = 1234
	runtime.inventory = {known_item_id: 2} if not known_item_id.is_empty() else {}
	runtime.pending_claims = {}
	runtime._save()
	_check(FileAccess.file_exists(SAVE_PATH), "Progression save writes a primary file.")

	runtime.currency = 9999
	runtime._save()
	_check(FileAccess.file_exists(SAVE_PATH + ".bak"), "A previous progression save is retained as backup.")

	var corrupt_file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if corrupt_file != null:
		corrupt_file.store_string("{ broken json")
		corrupt_file.flush()
		corrupt_file = null
	else:
		_check(false, "Test can corrupt the primary save to simulate interruption.")

	runtime.currency = 0
	runtime.inventory = {}
	runtime._load_save()
	_check(runtime.currency == 1234, "Corrupt primary save restores the previous currency value.")
	_check(not known_item_id.is_empty() and int(runtime.inventory.get(known_item_id, 0)) == 2, "Backup recovery restores inventory counts.")
	_check(not FileAccess.file_exists(SAVE_PATH + ".tmp"), "Completed save operations leave no temporary file behind.")

	var stack_limit := int(runtime.item_catalog[known_item_id].get("stack_limit", 99))
	var sanitized_inventory: Dictionary = runtime._sanitize_count_map({known_item_id: 999, "unknown_item": 5, "negative_item": -4}, true)
	var sanitized_pending: Dictionary = runtime._sanitize_count_map({known_item_id: 999}, false)
	_check(int(sanitized_inventory.get(known_item_id, 0)) == stack_limit and not sanitized_inventory.has("unknown_item"), "Loaded inventory counts are capped to catalog stack limits and unknown items are removed.")
	_check(int(sanitized_pending.get(known_item_id, 0)) == 999, "Pending overflow claims retain amounts above a normal inventory stack limit.")
	var negative_inventory: Dictionary = runtime._sanitize_count_map({known_item_id: -4}, true)
	_check(not negative_inventory.has(known_item_id), "Negative inventory counts are discarded.")

	# Simulate a quest claim being retried after the progression save committed
	# but before the separate quest-state save completed.
	runtime.level = 1
	runtime.current_exp = 0
	runtime.total_exp = 0
	runtime.currency = 0
	runtime.attribute_points = 0
	runtime.skill_points = 0
	runtime.inventory = {}
	runtime.pending_claims = {}
	runtime.applied_reward_ids.clear()
	var first_grant: bool = runtime.apply_quest_reward("regression_quest", 40, 25, [known_item_id])
	_check(first_grant, "A new quest reward is granted once.")
	var saved_currency := int(runtime.currency)
	var saved_exp := int(runtime.total_exp)
	var saved_item_count := int(runtime.inventory.get(known_item_id, 0))
	runtime.currency = 0
	runtime.total_exp = 0
	runtime.inventory = {}
	runtime.applied_reward_ids.clear()
	runtime._load_save()
	var retry_grant: bool = runtime.apply_quest_reward("regression_quest", 40, 25, [known_item_id])
	_check(not retry_grant, "A quest reward retry is rejected after save recovery.")
	_check(runtime.currency == saved_currency and runtime.total_exp == saved_exp and int(runtime.inventory.get(known_item_id, 0)) == saved_item_count, "A retried quest claim does not duplicate currency, EXP, or items.")

	_remove_save_files()
	if failures == 0:
		print("PROGRESSION_RUNTIME_TESTS: PASS")
		quit(0)
	else:
		push_error("PROGRESSION_RUNTIME_TESTS: %d failure(s)." % failures)
		quit(1)

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func _remove_save_files() -> void:
	for path in [SAVE_PATH, SAVE_PATH + ".tmp", SAVE_PATH + ".bak"]:
		var absolute_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(absolute_path)
