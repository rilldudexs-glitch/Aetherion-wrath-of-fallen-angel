extends Node

signal chest_opened(chest_id: String, reward_table_id: String)
signal chest_unavailable(chest_id: String, reason: String)

const CHESTS_PATH := "res://data/exploration.json"
const SAVE_PATH := "user://exploration_loot_state.json"

var chest_catalog: Dictionary = {}
var opened_cycles: Dictionary = {}

func _ready() -> void:
	_load_catalog()
	_load_save()

func _load_catalog() -> void:
	if not FileAccess.file_exists(CHESTS_PATH):
		push_error("Missing exploration catalog: " + CHESTS_PATH)
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(CHESTS_PATH))
	if not parsed is Dictionary:
		push_error("Invalid exploration catalog JSON.")
		return
	for entry in parsed.get("treasure_chests", []):
		if entry is Dictionary and entry.has("id"):
			chest_catalog[str(entry.id)] = entry

func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if parsed is Dictionary:
		opened_cycles = parsed.get("opened_cycles", {})

func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"opened_cycles": opened_cycles}))

func _get_cycle_key(chest: Dictionary, run_id: String) -> String:
	var chest_id := str(chest.get("id", ""))
	match str(chest.get("respawn", "never")):
		"daily":
			return "%s:day:%d" % [chest_id, int(floor(Time.get_unix_time_from_system() / 86400.0))]
		"per_run":
			if run_id.is_empty():
				return ""
			return "%s:run:%s" % [chest_id, run_id]
		_:
			return chest_id + ":once"

func can_open_chest(chest_id: String, run_id: String = "") -> Dictionary:
	if not chest_catalog.has(chest_id):
		return {"ok": false, "reason": "Chest tidak ditemukan."}
	var chest: Dictionary = chest_catalog[chest_id]
	if str(chest.get("respawn", "never")) == "per_run" and run_id.is_empty():
		return {"ok": false, "reason": "Chest dungeon hanya bisa dibuka dalam sesi dungeon aktif."}
	var cycle_key := _get_cycle_key(chest, run_id)
	if cycle_key.is_empty():
		return {"ok": false, "reason": "Konteks dungeon tidak valid."}
	if opened_cycles.has(cycle_key):
		return {"ok": false, "reason": "Chest ini sudah dibuka pada siklus ini."}
	return {"ok": true, "cycle_key": cycle_key, "reward_table_id": str(chest.get("reward_table_id", ""))}

func open_chest(chest_id: String, run_id: String = "") -> Dictionary:
	var check := can_open_chest(chest_id, run_id)
	if not bool(check.get("ok", false)):
		chest_unavailable.emit(chest_id, str(check.get("reason", "Tidak bisa dibuka.")))
		return check
	var reward_id := "chest:%s" % str(check.cycle_key)
	ProgressionRuntime._award_reward_table(str(check.reward_table_id), reward_id)
	opened_cycles[str(check.cycle_key)] = int(Time.get_unix_time_from_system())
	_save()
	chest_opened.emit(chest_id, str(check.reward_table_id))
	return {"ok": true, "chest_id": chest_id, "reward_table_id": str(check.reward_table_id), "message": "Treasure berhasil dibuka."}

func get_chest_status(chest_id: String, run_id: String = "") -> String:
	var result := can_open_chest(chest_id, run_id)
	return "Available" if bool(result.get("ok", false)) else str(result.get("reason", "Unavailable"))
