extends Node
signal quest_state_changed(quest_id: String, state: String)
signal objective_progress_changed(quest_id: String, current: int, required: int)
signal quest_reward_ready(quest_id: String, exp: int, currency: int, item_ids: Array)
signal quest_unlocked(quest_id: String)

const QUESTS_PATH := "res://data/quests.json"
const SAVE_PATH := "user://quest_state.json"
var quest_by_id: Dictionary = {}
var active_ids: Array[String] = []
var completed_ids: Array[String] = []
var claimed_ids: Array[String] = []
var objective_progress: Dictionary = {}
var player_level: int = 1

func _ready() -> void:
	_load_catalog()
	GameEvents.gameplay_event.connect(_on_gameplay_event)
	_load_save()
	_refresh_unlocks()

func _load_catalog() -> void:
	var parsed := _read_json(QUESTS_PATH)
	for entry in parsed.get("quests", []):
		if entry is Dictionary and entry.has("id"):
			quest_by_id[str(entry.id)] = entry

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Missing data file: " + path)
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_error("Invalid JSON data: " + path)
	return {}

func set_player_level(value: int) -> void:
	player_level = maxi(1, value)
	_refresh_unlocks()

func get_quest(quest_id: String) -> Dictionary:
	return quest_by_id.get(quest_id, {}).duplicate(true)

func get_state(quest_id: String) -> String:
	if claimed_ids.has(quest_id):
		return "claimed"
	if completed_ids.has(quest_id):
		return "completed"
	if active_ids.has(quest_id):
		return "active"
	return "available" if _requirements_met(quest_id) else "locked"

func get_available_quests() -> Array[String]:
	var result: Array[String] = []
	for quest_id in quest_by_id:
		if get_state(quest_id) == "available":
			result.append(quest_id)
	result.sort()
	return result

func start_quest(quest_id: String) -> bool:
	if not quest_by_id.has(quest_id) or get_state(quest_id) != "available":
		return false
	active_ids.append(quest_id)
	objective_progress[quest_id] = 0
	quest_state_changed.emit(quest_id, "active")
	_save()
	return true

func _requirements_met(quest_id: String) -> bool:
	if not quest_by_id.has(quest_id):
		return false
	var quest: Dictionary = quest_by_id[quest_id]
	if player_level < int(quest.get("required_level", 1)):
		return false
	for prerequisite in quest.get("prerequisite_quest_ids", []):
		if not claimed_ids.has(str(prerequisite)):
			return false
	return true

func _refresh_unlocks() -> void:
	for quest_id in quest_by_id:
		if get_state(quest_id) == "available":
			quest_unlocked.emit(quest_id)

func _on_gameplay_event(event_type: String, target_id: String, amount: int) -> void:
	for quest_id in active_ids.duplicate():
		var quest: Dictionary = quest_by_id.get(quest_id, {})
		if str(quest.get("objective_type", "")) != event_type or str(quest.get("target_id", "")) != target_id:
			continue
		var current := mini(int(objective_progress.get(quest_id, 0)) + amount, maxi(1, int(quest.get("target_count", 1))))
		objective_progress[quest_id] = current
		objective_progress_changed.emit(quest_id, current, maxi(1, int(quest.get("target_count", 1))))
		if current >= int(quest.get("target_count", 1)):
			_complete_quest(quest_id)

func _complete_quest(quest_id: String) -> void:
	if not active_ids.has(quest_id) or completed_ids.has(quest_id):
		return
	var quest: Dictionary = quest_by_id[quest_id]
	active_ids.erase(quest_id)
	completed_ids.append(quest_id)
	quest_state_changed.emit(quest_id, "completed")
	var exp := int(quest.get("reward_exp", 0))
	var currency := int(quest.get("reward_currency", 0))
	var items: Array = quest.get("reward_item_ids", [])
	GameEvents.quest_completed.emit(quest_id, exp, currency, items)
	_save()

func claim_quest(quest_id: String) -> bool:
	if not completed_ids.has(quest_id) or claimed_ids.has(quest_id):
		return false
	var quest: Dictionary = quest_by_id.get(quest_id, {})
	var exp := int(quest.get("reward_exp", 0))
	var currency := int(quest.get("reward_currency", 0))
	var items: Array = quest.get("reward_item_ids", [])
	claimed_ids.append(quest_id)
	quest_reward_ready.emit(quest_id, exp, currency, items)
	quest_state_changed.emit(quest_id, "claimed")
	_refresh_unlocks()
	_save()
	return true

func _load_save() -> void:
	var parsed: Variant = _read_save_payload(SAVE_PATH)
	if not parsed is Dictionary and FileAccess.file_exists(SAVE_PATH + ".bak"):
		parsed = _read_save_payload(SAVE_PATH + ".bak")
		if parsed is Dictionary:
			push_warning("Quest save recovered from backup.")
	if not parsed is Dictionary:
		if FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(SAVE_PATH + ".bak"):
			push_warning("Quest save and backup are invalid; starting with fresh quest progress.")
		return

	active_ids = _sanitize_quest_ids(parsed.get("active_quest_ids", []))
	completed_ids = _sanitize_quest_ids(parsed.get("completed_quest_ids", []))
	claimed_ids = _sanitize_quest_ids(parsed.get("claimed_quest_ids", parsed.get("completed_quest_ids", [])))
	for quest_id in claimed_ids:
		if not completed_ids.has(quest_id):
			completed_ids.append(quest_id)
	for quest_id in completed_ids:
		active_ids.erase(quest_id)

	objective_progress.clear()
	var saved_progress: Variant = parsed.get("objective_progress", {})
	if saved_progress is Dictionary:
		for key in saved_progress:
			var quest_id := str(key)
			if not active_ids.has(quest_id):
				continue
			var quest: Dictionary = quest_by_id.get(quest_id, {})
			var required := maxi(1, int(quest.get("target_count", 1)))
			objective_progress[quest_id] = clampi(int(saved_progress[key]), 0, required)

func _read_save_payload(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else null

func _sanitize_quest_ids(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if not value is Array:
		return result
	for entry in value:
		var quest_id := str(entry)
		if quest_by_id.has(quest_id) and not result.has(quest_id):
			result.append(quest_id)
	return result

func _save() -> void:
	var payload := JSON.stringify({
		"active_quest_ids": active_ids,
		"completed_quest_ids": completed_ids,
		"claimed_quest_ids": claimed_ids,
		"objective_progress": objective_progress
	})
	var temp_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_error("Could not open temporary quest save.")
		return
	file.store_string(payload)
	file.flush()
	var write_error: Error = file.get_error()
	file = null
	if write_error != OK or not _read_save_payload(temp_path) is Dictionary:
		push_error("Temporary quest save failed verification.")
		return

	var save_absolute := ProjectSettings.globalize_path(SAVE_PATH)
	var temp_absolute := ProjectSettings.globalize_path(temp_path)
	var backup_absolute := ProjectSettings.globalize_path(SAVE_PATH + ".bak")
	if FileAccess.file_exists(backup_absolute):
		var remove_error := DirAccess.remove_absolute(backup_absolute)
		if remove_error != OK:
			push_error("Could not rotate quest save backup.")
			return
	var had_previous := FileAccess.file_exists(save_absolute)
	if had_previous:
		var backup_error := DirAccess.rename_absolute(save_absolute, backup_absolute)
		if backup_error != OK:
			push_error("Could not preserve previous quest save.")
			return
	var replace_error := DirAccess.rename_absolute(temp_absolute, save_absolute)
	if replace_error != OK:
		if had_previous:
			DirAccess.rename_absolute(backup_absolute, save_absolute)
		push_error("Could not replace quest save.")
