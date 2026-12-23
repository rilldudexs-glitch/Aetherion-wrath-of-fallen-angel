extends Node

signal record_changed(mode_id: String, record: Dictionary)

const DATA_PATH := "res://data/endgame.json"
const SAVE_PATH := "user://endgame_records.json"
const SAVE_SCHEMA_VERSION := 1

var mode_catalog: Dictionary = {}
var records: Dictionary = {}

func _ready() -> void:
	_load_catalog()
	_load_records()

func _load_catalog() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_error("Endgame catalog missing.")
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not parsed is Dictionary:
		push_error("Endgame catalog is invalid.")
		return
	var modes_value: Variant = parsed.get("modes", [])
	if not modes_value is Array:
		push_error("Endgame catalog modes must be an array.")
		return
	for entry in modes_value:
		if entry is Dictionary and entry.has("id"):
			var mode_id: String = str(entry.get("id", ""))
			if not mode_id.is_empty():
				mode_catalog[mode_id] = entry

func _load_records() -> void:
	var primary: Dictionary = _read_records_file(SAVE_PATH)
	if bool(primary.get("valid", false)):
		records = primary.get("records", {})
		return

	var backup_path: String = SAVE_PATH + ".bak"
	var backup: Dictionary = _read_records_file(backup_path)
	if bool(backup.get("valid", false)):
		records = backup.get("records", {})
		push_warning("Endgame save recovered from backup.")
	elif FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(backup_path):
		push_warning("Endgame save and backup are invalid; starting with empty records.")

func _read_records_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"valid": false, "records": {}}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {"valid": false, "records": {}}
	if int(parsed.get("schema_version", 0)) != SAVE_SCHEMA_VERSION:
		return {"valid": false, "records": {}}
	var saved: Variant = parsed.get("records", null)
	if not saved is Dictionary:
		return {"valid": false, "records": {}}
	for mode_id in saved:
		if not saved[mode_id] is Dictionary:
			return {"valid": false, "records": {}}
	return {"valid": true, "records": saved.duplicate(true)}

func _save_records() -> bool:
	var payload: Dictionary = {
		"schema_version": SAVE_SCHEMA_VERSION,
		"records": records
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload))
	file.flush()
	var write_error: Error = file.get_error()
	file = null
	if write_error != OK:
		return false

	var save_path: String = ProjectSettings.globalize_path(SAVE_PATH)
	var temp_path: String = ProjectSettings.globalize_path(SAVE_PATH + ".tmp")
	var backup_path: String = ProjectSettings.globalize_path(SAVE_PATH + ".bak")
	if FileAccess.file_exists(backup_path):
		var remove_error: Error = DirAccess.remove_absolute(backup_path)
		if remove_error != OK:
			return false

	var had_previous: bool = FileAccess.file_exists(save_path)
	if had_previous:
		var backup_error: Error = DirAccess.rename_absolute(save_path, backup_path)
		if backup_error != OK:
			return false

	var replace_error: Error = DirAccess.rename_absolute(temp_path, save_path)
	if replace_error != OK:
		if had_previous:
			DirAccess.rename_absolute(backup_path, save_path)
		return false
	return true

func get_record(mode_id: String) -> Dictionary:
	var value: Variant = records.get(mode_id, {})
	if value is Dictionary:
		return value.duplicate(true)
	return {}

func record_highest_floor(mode_id: String, floor_number: int) -> Dictionary:
	if not _is_mode(mode_id) or floor_number < 0:
		return {"ok": false, "reason": "Invalid mode or floor."}
	var current: Dictionary = get_record(mode_id)
	var previous: int = int(current.get("highest_floor", 0))
	if floor_number <= previous:
		return {"ok": true, "updated": false, "highest_floor": previous}
	current["highest_floor"] = floor_number
	current["updated_at"] = int(Time.get_unix_time_from_system())
	records[mode_id] = current
	if not _save_records():
		return {"ok": false, "reason": "Could not persist endgame record."}
	record_changed.emit(mode_id, current.duplicate(true))
	return {"ok": true, "updated": true, "highest_floor": floor_number}

func record_best_time(mode_id: String, clear_time_seconds: float) -> Dictionary:
	if not _is_mode(mode_id) or clear_time_seconds <= 0.0:
		return {"ok": false, "reason": "Invalid mode or clear time."}
	var current: Dictionary = get_record(mode_id)
	var previous: float = float(current.get("best_time_seconds", 0.0))
	if previous > 0.0 and clear_time_seconds >= previous:
		return {"ok": true, "updated": false, "best_time_seconds": previous}
	current["best_time_seconds"] = clear_time_seconds
	current["updated_at"] = int(Time.get_unix_time_from_system())
	records[mode_id] = current
	if not _save_records():
		return {"ok": false, "reason": "Could not persist endgame record."}
	record_changed.emit(mode_id, current.duplicate(true))
	return {"ok": true, "updated": true, "best_time_seconds": clear_time_seconds}

func record_medals(mode_id: String, medal_ids: Array) -> Dictionary:
	if not _is_mode(mode_id):
		return {"ok": false, "reason": "Unknown endgame mode."}
	var current: Dictionary = get_record(mode_id)
	var stored_value: Variant = current.get("medal_ids", [])
	var stored: Array = stored_value if stored_value is Array else []
	var changed: bool = false
	for medal_id in medal_ids:
		var key: String = str(medal_id)
		if not key.is_empty() and not stored.has(key):
			stored.append(key)
			changed = true
	if not changed:
		return {"ok": true, "updated": false, "medal_count": stored.size()}
	current["medal_ids"] = stored
	current["updated_at"] = int(Time.get_unix_time_from_system())
	records[mode_id] = current
	if not _save_records():
		return {"ok": false, "reason": "Could not persist endgame record."}
	record_changed.emit(mode_id, current.duplicate(true))
	return {"ok": true, "updated": true, "medal_count": stored.size()}

func mark_mode_clear(mode_id: String) -> Dictionary:
	if not _is_mode(mode_id):
		return {"ok": false, "reason": "Unknown endgame mode."}
	var current: Dictionary = get_record(mode_id)
	current["clear_count"] = int(current.get("clear_count", 0)) + 1
	current["cleared"] = true
	current["updated_at"] = int(Time.get_unix_time_from_system())
	records[mode_id] = current
	if not _save_records():
		return {"ok": false, "reason": "Could not persist endgame record."}
	record_changed.emit(mode_id, current.duplicate(true))
	return {"ok": true, "clear_count": int(current["clear_count"])}

func _is_mode(mode_id: String) -> bool:
	return mode_catalog.has(mode_id)
