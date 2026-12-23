extends Node

signal mastery_changed(track_id: String, level: int, current_xp: int, next_xp: int)
signal mastery_level_up(track_id: String, new_level: int)

const DATA_PATH := "res://data/mastery-system.json"
const SAVE_PATH := "user://mastery_state.json"
const ENEMIES_PATH := "res://data/enemies.json"
const BOSSES_PATH := "res://data/bosses.json"
const ACTIVITIES_PATH := "res://data/activities.json"
const MAX_TRACK_LEVEL := 30

var track_catalog: Dictionary = {}
var track_state: Dictionary = {}
var weapon_family_by_equipment: Dictionary = {}
var enemy_mastery_xp: Dictionary = {}
var boss_mastery_xp: Dictionary = {}
var activity_mastery_xp: Dictionary = {}
var applied_event_ids: Array[String] = []
var boss_event_sequence: int = 0

func _ready() -> void:
	_load_catalog()
	_load_save()

func _load_catalog() -> void:
	_load_tracks()
	_load_weapon_families()
	_load_source_xp(ENEMIES_PATH, "enemy_archetypes", enemy_mastery_xp)
	_load_source_xp(BOSSES_PATH, "bosses", boss_mastery_xp)
	_load_source_xp(ACTIVITIES_PATH, "activities", activity_mastery_xp)

func _load_tracks() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_error("Missing mastery catalog: " + DATA_PATH)
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not parsed is Dictionary:
		push_error("Invalid mastery catalog JSON.")
		return
	for entry in parsed.get("tracks", []):
		if entry is Dictionary and entry.has("id"):
			var track_id := str(entry.id)
			track_catalog[track_id] = entry
			track_state[track_id] = {"level": 0, "xp": 0}

func _load_weapon_families() -> void:
	var path := "res://data/weapons.json"
	if not FileAccess.file_exists(path):
		push_warning("Weapon catalog missing; family mastery will be unavailable.")
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return
	for weapon in parsed.get("weapons", []):
		if weapon is Dictionary and weapon.get("equipment_id") != null:
			weapon_family_by_equipment[str(weapon.equipment_id)] = str(weapon.get("family_id", ""))

func _load_source_xp(path: String, collection_key: String, target: Dictionary) -> void:
	if not FileAccess.file_exists(path):
		push_warning("Mastery source catalog missing: " + path)
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_warning("Invalid mastery source catalog: " + path)
		return
	for entry in parsed.get(collection_key, []):
		if entry is Dictionary and entry.has("id"):
			target[str(entry.id)] = maxi(0, int(entry.get("mastery_xp", 0)))

func get_xp_required(track_id: String, for_level: int = -1) -> int:
	if not track_catalog.has(track_id):
		return 0
	var track: Dictionary = track_catalog[track_id]
	var curve: Dictionary = track.get("xp_curve", {})
	var current_level := int(track_state.get(track_id, {}).get("level", 0))
	var target_level := current_level if for_level < 0 else for_level
	return maxi(1, int(ceil(float(curve.get("base", 80)) * pow(float(target_level + 1), float(curve.get("exponent", 1.2))))))

func award_enemy_defeat(enemy_id: String, event_id: String) -> void:
	_award_source_xp(enemy_id, enemy_mastery_xp, event_id)

func award_boss_clear(boss_id: String) -> void:
	boss_event_sequence += 1
	_award_source_xp(boss_id, boss_mastery_xp, "boss:%s:%d" % [boss_id, boss_event_sequence])

func award_activity_clear(activity_id: String, event_id: String) -> void:
	_award_source_xp(activity_id, activity_mastery_xp, event_id)

func _award_source_xp(source_id: String, source_catalog: Dictionary, event_id: String) -> void:
	if source_id.is_empty() or event_id.is_empty() or applied_event_ids.has(event_id):
		return
	var amount := int(source_catalog.get(source_id, 0))
	if amount <= 0:
		push_warning("No mastery XP configured for source: " + source_id)
		return
	applied_event_ids.append(event_id)
	if applied_event_ids.size() > 500:
		applied_event_ids.pop_front()
	var track_ids: Array[String] = ["mastery_wayfarer"]
	var equipped_id := str(LoadoutRuntime.equipped.get("weapon", ""))
	var family_id := str(weapon_family_by_equipment.get(equipped_id, ""))
	var family_track_id := "mastery_" + family_id.trim_prefix("family_")
	if not family_id.is_empty() and track_catalog.has(family_track_id):
		track_ids.append(family_track_id)
	for track_id in track_ids:
		_add_track_xp(track_id, amount)
	_save()

func _add_track_xp(track_id: String, amount: int) -> void:
	if not track_catalog.has(track_id) or not track_state.has(track_id):
		return
	var track: Dictionary = track_catalog[track_id]
	var state: Dictionary = track_state[track_id]
	var cap := int(track.get("max_level", MAX_TRACK_LEVEL))
	var level := int(state.get("level", 0))
	if level >= cap:
		return
	var xp := int(state.get("xp", 0)) + maxi(0, amount)
	while level < cap and xp >= get_xp_required(track_id, level):
		xp -= get_xp_required(track_id, level)
		level += 1
		mastery_level_up.emit(track_id, level)
	if level >= cap:
		xp = 0
	state["level"] = level
	state["xp"] = xp
	track_state[track_id] = state
	mastery_changed.emit(track_id, level, xp, get_xp_required(track_id, level))

func get_track_level(track_id: String) -> int:
	return int(track_state.get(track_id, {}).get("level", 0))

func get_track_summary(track_id: String) -> String:
	if not track_catalog.has(track_id):
		return "Unknown mastery track."
	var state: Dictionary = track_state.get(track_id, {"level": 0, "xp": 0})
	var cap := int(track_catalog[track_id].get("max_level", MAX_TRACK_LEVEL))
	var level := int(state.get("level", 0))
	var xp := int(state.get("xp", 0))
	return "%s  Lv.%d/%d  XP %d/%d" % [str(track_catalog[track_id].get("name", track_id)), level, cap, xp, 0 if level >= cap else get_xp_required(track_id, level)]

func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary:
		push_warning("Mastery save invalid; using fresh mastery state.")
		return
	var saved_tracks: Dictionary = parsed.get("tracks", {})
	for track_id in track_catalog.keys():
		var saved: Dictionary = saved_tracks.get(track_id, {})
		var cap := int(track_catalog[track_id].get("max_level", MAX_TRACK_LEVEL))
		var level := clampi(int(saved.get("level", 0)), 0, cap)
		var xp := maxi(0, int(saved.get("xp", 0)))
		if level >= cap:
			xp = 0
		track_state[track_id] = {"level": level, "xp": xp}
	applied_event_ids.assign(parsed.get("applied_event_ids", []))
	boss_event_sequence = maxi(0, int(parsed.get("boss_event_sequence", 0)))

func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({
			"tracks": track_state,
			"applied_event_ids": applied_event_ids,
			"boss_event_sequence": boss_event_sequence
		}))

func get_effect_bonus(track_id: String, effect_id: String) -> float:
	if not track_catalog.has(track_id):
		return 0.0
	var level := get_track_level(track_id)
	var total := 0.0
	for bonus in track_catalog[track_id].get("bonuses", []):
		if bonus is Dictionary and str(bonus.get("effect", "")) == effect_id and level >= int(bonus.get("level", 999)):
			total += float(bonus.get("value", 0.0))
	return total

func get_equipped_weapon_track_id() -> String:
	var equipment_id := str(LoadoutRuntime.equipped.get("weapon", ""))
	var family_id := str(weapon_family_by_equipment.get(equipment_id, ""))
	return "" if family_id.is_empty() else "mastery_" + family_id.trim_prefix("family_")

func get_equipped_weapon_effect(effect_id: String) -> float:
	return get_effect_bonus(get_equipped_weapon_track_id(), effect_id)
