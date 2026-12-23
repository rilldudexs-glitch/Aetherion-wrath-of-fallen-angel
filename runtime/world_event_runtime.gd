extends Node

signal event_changed(event_id: String, state: String, wave: int)

const DATA_PATH := "res://data/world-events.json"
const SAVE_PATH := "user://world_event_state.json"

var event_catalog: Dictionary = {}
var cooldown_until: Dictionary = {}
var completed_events: Array[String] = []
var active_event_id := ""
var active_wave := 0
var wave_defeats := 0
var active_started_at := 0

func _ready() -> void:
	_load_catalog()
	_load_state()

func _load_catalog() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_error("World event catalog missing.")
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not parsed is Dictionary:
		push_error("World event catalog is invalid.")
		return
	for entry in parsed.get("events", []):
		if entry is Dictionary and entry.has("id"):
			event_catalog[str(entry.id)] = entry

func _load_state() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary:
		return
	cooldown_until = parsed.get("cooldown_until", {})
	completed_events.assign(parsed.get("completed_events", []))
	active_event_id = str(parsed.get("active_event_id", ""))
	active_wave = int(parsed.get("active_wave", 0))
	wave_defeats = int(parsed.get("wave_defeats", 0))
	active_started_at = int(parsed.get("active_started_at", 0))

func _save_state() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({
			"cooldown_until": cooldown_until,
			"completed_events": completed_events,
			"active_event_id": active_event_id,
			"active_wave": active_wave,
			"wave_defeats": wave_defeats,
			"active_started_at": active_started_at
		}))

func start_event(event_id: String) -> Dictionary:
	if not event_catalog.has(event_id):
		return {"ok": false, "reason": "World event tidak ditemukan."}
	if not active_event_id.is_empty():
		return {"ok": false, "reason": "Selesaikan event aktif terlebih dahulu."}
	var definition: Dictionary = event_catalog[event_id]
	var now := int(Time.get_unix_time_from_system())
	if now < int(cooldown_until.get(event_id, 0)):
		return {"ok": false, "reason": "Event masih cooldown."}
	for requirement in definition.get("unlock_condition", []):
		var token := str(requirement)
		if token.begins_with("quest:") and QuestRuntime.get_state(token.trim_prefix("quest:")) != "claimed":
			return {"ok": false, "reason": "Selesaikan dan klaim quest pembuka terlebih dahulu."}
	active_event_id = event_id
	active_wave = 1
	wave_defeats = 0
	active_started_at = now
	_save_state()
	event_changed.emit(active_event_id, "started", active_wave)
	return {"ok": true, "event_id": event_id, "wave": active_wave, "wave_count": int(definition.get("encounter", {}).get("waves", 1))}

func register_enemy_defeat(enemy_id: String) -> Dictionary:
	if active_event_id.is_empty():
		return {"ok": false, "reason": "Tidak ada event aktif."}
	var definition: Dictionary = event_catalog.get(active_event_id, {})
	var duration := int(definition.get("duration_seconds", 0))
	if duration > 0 and int(Time.get_unix_time_from_system()) - active_started_at > duration:
		abort_active_event()
		return {"ok": false, "reason": "World event expired."}
	var encounter: Dictionary = definition.get("encounter", {})
	if str(encounter.get("enemy_id", "")) != enemy_id:
		return {"ok": false, "reason": "Musuh ini bukan target event."}
	wave_defeats += 1
	var required := maxi(1, int(encounter.get("enemy_count_per_wave", 1)))
	if wave_defeats < required:
		event_changed.emit(active_event_id, "wave_progress", active_wave)
		_save_state()
		return {"ok": true, "wave": active_wave, "defeats": wave_defeats, "required": required}
	wave_defeats = 0
	active_wave += 1
	var total_waves := maxi(1, int(encounter.get("waves", 1)))
	if active_wave > total_waves:
		return _complete_active_event()
	_save_state()
	event_changed.emit(active_event_id, "wave_cleared", active_wave)
	return {"ok": true, "wave": active_wave, "wave_count": total_waves, "message": "Wave cleared."}

func _complete_active_event() -> Dictionary:
	var event_id := active_event_id
	var definition: Dictionary = event_catalog.get(event_id, {})
	var reward_id := str(definition.get("completion", {}).get("reward_table_id", ""))
	var run_key := "%s:%d" % [event_id, active_started_at]
	if not reward_id.is_empty() and not completed_events.has(run_key):
		ProgressionRuntime._award_reward_table(reward_id, "world_event:" + run_key)
		completed_events.append(run_key)
	var cooldown := int(definition.get("trigger", {}).get("cooldown_seconds", 0))
	cooldown_until[event_id] = int(Time.get_unix_time_from_system()) + cooldown
	active_event_id = ""
	active_wave = 0
	wave_defeats = 0
	active_started_at = 0
	_save_state()
	event_changed.emit(event_id, "completed", 0)
	return {"ok": true, "completed": true, "event_id": event_id, "reward_table_id": reward_id}

func abort_active_event() -> void:
	if active_event_id.is_empty():
		return
	var event_id := active_event_id
	var definition: Dictionary = event_catalog.get(event_id, {})
	cooldown_until[event_id] = int(Time.get_unix_time_from_system()) + int(definition.get("trigger", {}).get("cooldown_seconds", 0))
	active_event_id = ""
	active_wave = 0
	wave_defeats = 0
	active_started_at = 0
	_save_state()
	event_changed.emit(event_id, "failed", 0)

func get_status() -> Dictionary:
	if active_event_id.is_empty():
		return {"active": false}
	var definition: Dictionary = event_catalog.get(active_event_id, {})
	var encounter: Dictionary = definition.get("encounter", {})
	return {
		"active": true,
		"event_id": active_event_id,
		"name": str(definition.get("name", active_event_id)),
		"wave": active_wave,
		"waves": int(encounter.get("waves", 1)),
		"defeats": wave_defeats,
		"required": int(encounter.get("enemy_count_per_wave", 1))
	}
