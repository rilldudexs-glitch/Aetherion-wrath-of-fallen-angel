extends Node

signal loadout_changed
signal energy_changed(current: int, maximum: int)

const SAVE_PATH := "user://loadout_state.json"
const EQUIPMENT_PATH := "res://data/equipment.json"
const SKILLS_PATH := "res://data/skills.json"
const WEAPONS_PATH := "res://data/weapons.json"
const MAX_ENERGY := 100

var equipment_catalog: Dictionary = {}
var skill_catalog: Dictionary = {}
var weapon_skill_catalog: Dictionary = {}
var owned_equipment: Array[String] = ["gear_wayfarer_blade"]
var equipped: Dictionary = {"weapon": "gear_wayfarer_blade"}
var unlocked_skills: Array[String] = ["skill_rising_arc"]
var energy := 100
var energy_regen_accumulator := 0.0
var skill_cooldowns: Dictionary = {}

func _ready() -> void:
	_load_catalogs()
	_load_save()

func _process(delta: float) -> void:
	energy_regen_accumulator += 8.0 * delta
	if energy_regen_accumulator >= 1.0:
		var whole_energy := int(energy_regen_accumulator)
		energy = mini(MAX_ENERGY, energy + whole_energy)
		energy_regen_accumulator -= float(whole_energy)
	for skill_id in skill_cooldowns.keys():
		skill_cooldowns[skill_id] = maxf(0.0, float(skill_cooldowns[skill_id]) - delta)
	emit_signal("energy_changed", energy, MAX_ENERGY)

func _load_catalogs() -> void:
	var gear_data = _read_json(EQUIPMENT_PATH)
	for entry in gear_data.get("equipment", []):
		if entry is Dictionary and entry.has("id"):
			equipment_catalog[str(entry.id)] = entry
	var skill_data = _read_json(SKILLS_PATH)
	for entry in skill_data.get("skills", []):
		if entry is Dictionary and entry.has("id"):
			skill_catalog[str(entry.id)] = entry
	var weapon_data = _read_json(WEAPONS_PATH)
	for entry in weapon_data.get("weapon_skills", []):
		if entry is Dictionary and entry.has("id"):
			weapon_skill_catalog[str(entry.id)] = entry

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("Missing loadout data: " + path)
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

func own_equipment(item_id: String) -> bool:
	if not equipment_catalog.has(item_id):
		return false
	if not owned_equipment.has(item_id):
		owned_equipment.append(item_id)
		_save()
		loadout_changed.emit()
	return true

func equip(item_id: String) -> bool:
	if not owned_equipment.has(item_id) or not equipment_catalog.has(item_id):
		return false
	var definition: Dictionary = equipment_catalog[item_id]
	if ProgressionRuntime.level < int(definition.get("level_requirement", 1)):
		return false
	var slot := str(definition.get("slot", ""))
	if slot.is_empty():
		return false
	equipped[slot] = item_id
	_save()
	loadout_changed.emit()
	return true

func get_equipment_summary() -> String:
	var lines: PackedStringArray = ["EQUIPPED GEAR"]
	for slot in ["weapon", "head", "body", "hands", "legs", "feet", "relic_a", "relic_b"]:
		var item_id := str(equipped.get(slot, ""))
		var item_name := "Empty"
		if equipment_catalog.has(item_id):
			item_name = str(equipment_catalog[item_id].get("name", item_id))
		lines.append("%s: %s" % [slot.capitalize(), item_name])
	lines.append("")
	lines.append("OWNED EQUIPMENT")
	for item_id in owned_equipment:
		var gear: Dictionary = equipment_catalog.get(item_id, {})
		lines.append("%s  (Lv.%d)" % [str(gear.get("name", item_id)), int(gear.get("level_requirement", 1))])
	return "\n".join(lines)

func get_equipment_stat(stat_id: String) -> int:
	var total := 0
	for item_id in equipped.values():
		var gear: Dictionary = equipment_catalog.get(str(item_id), {})
		var stats: Dictionary = gear.get("stats", {})
		total += int(stats.get(stat_id, 0))
	return total

func try_cast_skill(skill_id: String) -> Dictionary:
	if not skill_catalog.has(skill_id) or not unlocked_skills.has(skill_id):
		return {"ok": false, "reason": "Skill belum terbuka."}
	var skill: Dictionary = skill_catalog[skill_id]
	if float(skill_cooldowns.get(skill_id, 0.0)) > 0.0:
		return {"ok": false, "reason": "Skill masih cooldown."}
	var cost := int(skill.get("resource_cost", 0))
	if energy < cost:
		return {"ok": false, "reason": "Energy tidak cukup."}
	energy -= cost
	skill_cooldowns[skill_id] = float(skill.get("cooldown_seconds", 1.0))
	_save()
	energy_changed.emit(energy, MAX_ENERGY)
	return {"ok": true, "role": str(skill.get("role", "focused")), "damage": 28 + ProgressionRuntime.get_melee_damage_bonus() * 1.5, "name": str(skill.get("display_name", skill_id))}

func unlock_skill(skill_id: String) -> bool:
	if not skill_catalog.has(skill_id) or unlocked_skills.has(skill_id):
		return false
	var skill: Dictionary = skill_catalog[skill_id]
	if ProgressionRuntime.level < int(skill.get("unlock_level", 1)):
		return false
	if MasteryRuntime.get_track_level("mastery_wayfarer") < int(skill.get("mastery_required", 0)):
		return false
	if ProgressionRuntime.skill_points < 1:
		return false
	for prerequisite_id in skill.get("prerequisite_skill_ids", []):
		if not unlocked_skills.has(str(prerequisite_id)):
			return false
	ProgressionRuntime.skill_points -= 1
	unlocked_skills.append(skill_id)
	ProgressionRuntime._save()
	ProgressionRuntime.attributes_changed.emit(ProgressionRuntime.attribute_points)
	_save()
	loadout_changed.emit()
	return true

func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_save()
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary:
		return
	owned_equipment.assign(parsed.get("owned_equipment", ["gear_wayfarer_blade"]))
	equipped = parsed.get("equipped", {"weapon": "gear_wayfarer_blade"})
	unlocked_skills.assign(parsed.get("unlocked_skills", ["skill_rising_arc"]))
	energy = clampi(int(parsed.get("energy", MAX_ENERGY)), 0, MAX_ENERGY)
	for item_id in equipped.values():
		if not equipment_catalog.has(str(item_id)):
			equipped.erase(str(item_id))

func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({
			"owned_equipment": owned_equipment,
			"equipped": equipped,
			"unlocked_skills": unlocked_skills,
			"energy": energy
		}))
