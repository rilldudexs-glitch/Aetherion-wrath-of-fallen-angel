extends Node

signal loadout_changed
signal energy_changed(current: int, maximum: int)

const SAVE_PATH := "user://loadout_state.json"
const EQUIPMENT_PATH := "res://data/equipment.json"
const SKILLS_PATH := "res://data/skills.json"
const WEAPONS_PATH := "res://data/weapons.json"
const EQUIPMENT_PROGRESSION_PATH := "res://data/equipment-progression.json"
const MAX_ENERGY := 100

var equipment_catalog: Dictionary = {}
var skill_catalog: Dictionary = {}
var weapon_skill_catalog: Dictionary = {}
var equipment_progression_catalog: Dictionary = {}
var enchantment_catalog: Dictionary = {}
var owned_equipment: Array[String] = ["gear_wayfarer_blade"]
var equipped: Dictionary = {"weapon": "gear_wayfarer_blade"}
var unlocked_skills: Array[String] = ["skill_rising_arc"]
var energy := 100
var energy_regen_accumulator := 0.0
var skill_cooldowns: Dictionary = {}
var equipment_progression: Dictionary = {}
var upgrade_ranks: Dictionary = {}
var enchantment_ranks: Dictionary = {}
var socketed_gems: Dictionary = {}

func _ready() -> void:
	_load_catalogs()
	_load_save()

func _process(delta: float) -> void:
	energy_regen_accumulator += 8.0 * delta
	if energy_regen_accumulator >= 1.0:
		var whole_energy := int(energy_regen_accumulator)
		energy = mini(get_max_energy(), energy + whole_energy)
		energy_regen_accumulator -= float(whole_energy)
	for skill_id in skill_cooldowns.keys():
		skill_cooldowns[skill_id] = maxf(0.0, float(skill_cooldowns[skill_id]) - delta)
	emit_signal("energy_changed", energy, get_max_energy())

func _load_catalogs() -> void:
	var gear_data = _read_json(EQUIPMENT_PATH)
	for entry in gear_data.get("equipment", []):
		if entry is Dictionary and entry.has("id"):
			equipment_catalog[str(entry.id)] = entry
	var skill_data = _read_json(SKILLS_PATH)
	for entry in skill_data.get("skills", []):
		if entry is Dictionary and entry.has("id"):
			skill_catalog[str(entry.id)] = entry
	equipment_progression_catalog = _read_json(EQUIPMENT_PROGRESSION_PATH)
	for entry in equipment_progression_catalog.get("enchantments", []):
		if entry is Dictionary and entry.has("id"):
			enchantment_catalog[str(entry.id)] = entry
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
	var active_sets := get_active_set_bonuses()
	lines.append("")
	lines.append("ACTIVE SET BONUSES")
	if active_sets.is_empty():
		lines.append("No active set bonus.")
	else:
		for bonus in active_sets:
			lines.append("%s (%d/%d) - %s" % [str(bonus.get("set_id", "")).replace("set_", "").capitalize(), int(bonus.get("equipped_pieces", 0)), int(bonus.get("pieces", 0)), str(bonus.get("display", "Bonus active"))])
	lines.append("")
	lines.append("OWNED EQUIPMENT")
	for item_id in owned_equipment:
		var gear: Dictionary = equipment_catalog.get(item_id, {})
		lines.append("%s  (Lv.%d, +%d)" % [str(gear.get("name", item_id)), int(gear.get("level_requirement", 1)), int(upgrade_ranks.get(item_id, 0))])
	return "\n".join(lines)

func get_max_energy() -> int:
	return MAX_ENERGY + ProgressionRuntime.get_max_energy_bonus()

func get_equipment_stat(stat_id: String) -> int:
	return _get_equipment_stat_for_loadout(stat_id, equipped)

func _get_equipment_stat_for_loadout(stat_id: String, loadout: Dictionary) -> int:
	var total := 0
	for item_value in loadout.values():
		var item_id := str(item_value)
		var gear: Dictionary = equipment_catalog.get(item_id, {})
		var stats: Dictionary = gear.get("stats", {})
		var base_value := int(stats.get(stat_id, 0))
		var rank := int(upgrade_ranks.get(item_id, 0))
		total += base_value + int(floor(float(base_value) * 0.05 * float(rank)))
		for enchant_id in enchantment_ranks.get(item_id, {}).keys():
			var enchant: Dictionary = enchantment_catalog.get(str(enchant_id), {})
			if str(enchant.get("stat", "")) == stat_id:
				total += int(enchant.get("value_per_rank", 0)) * int(enchantment_ranks[item_id][enchant_id])
		for gem_id in socketed_gems.get(item_id, []):
			total += _gem_stat_bonus(str(gem_id), stat_id)
	var set_counts: Dictionary = {}
	for item_value in loadout.values():
		var gear: Dictionary = equipment_catalog.get(str(item_value), {})
		var set_id := str(gear.get("set_id", ""))
		if not set_id.is_empty():
			set_counts[set_id] = int(set_counts.get(set_id, 0)) + 1
	for bonus in equipment_progression_catalog.get("set_bonuses", []):
		if bonus is Dictionary and str(bonus.get("effect", "")) == "stat_bonus" and str(bonus.get("stat", "")) == stat_id:
			if int(set_counts.get(str(bonus.get("set_id", "")), 0)) >= int(bonus.get("pieces", 999)):
				total += int(bonus.get("value", 0))
	return total

func get_equipment_comparison(item_id: String) -> Dictionary:
	if not equipment_catalog.has(item_id) or not owned_equipment.has(item_id):
		return {"ok": false, "reason": "Equipment tidak dimiliki atau tidak ditemukan."}
	var gear: Dictionary = equipment_catalog[item_id]
	var slot := str(gear.get("slot", ""))
	if slot.is_empty():
		return {"ok": false, "reason": "Equipment tidak memiliki slot valid."}
	if ProgressionRuntime.level < int(gear.get("level_requirement", 1)):
		return {"ok": false, "reason": "Level belum memenuhi syarat equipment."}
	var before := equipped.duplicate(true)
	var after := equipped.duplicate(true)
	after[slot] = item_id
	var stats := ["vitality", "power", "technique", "endurance", "defense", "energy"]
	var changes: Dictionary = {}
	for stat_id in stats:
		var old_value := _get_equipment_stat_for_loadout(stat_id, before)
		var new_value := _get_equipment_stat_for_loadout(stat_id, after)
		var delta := new_value - old_value
		if delta != 0:
			changes[stat_id] = delta
	var previous_id := str(before.get(slot, ""))
	return {
		"ok": true,
		"item_id": item_id,
		"item_name": str(gear.get("name", item_id)),
		"slot": slot,
		"replaces_item_id": previous_id,
		"replaces_item_name": str(equipment_catalog.get(previous_id, {}).get("name", "Empty")),
		"stat_changes": changes,
		"set_bonuses_after": _get_active_set_bonuses_for_loadout(after)
	}

func _get_active_set_bonuses_for_loadout(loadout: Dictionary) -> Array[Dictionary]:
	var active: Array[Dictionary] = []
	var counts: Dictionary = {}
	for item_value in loadout.values():
		var gear: Dictionary = equipment_catalog.get(str(item_value), {})
		var set_id := str(gear.get("set_id", ""))
		if not set_id.is_empty():
			counts[set_id] = int(counts.get(set_id, 0)) + 1
	for entry in equipment_progression_catalog.get("set_bonuses", []):
		if not entry is Dictionary:
			continue
		var set_id := str(entry.get("set_id", ""))
		var required := int(entry.get("pieces", 0))
		var equipped_count := int(counts.get(set_id, 0))
		if not set_id.is_empty() and required > 0 and equipped_count >= required:
			var bonus: Dictionary = entry.duplicate(true)
			bonus["equipped_pieces"] = equipped_count
			active.append(bonus)
	return active

func get_equipped_set_counts() -> Dictionary:
	var counts: Dictionary = {}
	for item_value in equipped.values():
		var item_id := str(item_value)
		var gear: Dictionary = equipment_catalog.get(item_id, {})
		var set_id := str(gear.get("set_id", ""))
		if not set_id.is_empty():
			counts[set_id] = int(counts.get(set_id, 0)) + 1
	return counts

func get_active_set_bonuses() -> Array[Dictionary]:
	var active: Array[Dictionary] = []
	var counts := get_equipped_set_counts()
	for entry in equipment_progression_catalog.get("set_bonuses", []):
		if not entry is Dictionary:
			continue
		var set_id := str(entry.get("set_id", ""))
		var required := int(entry.get("pieces", 0))
		var equipped_count := int(counts.get(set_id, 0))
		if not set_id.is_empty() and required > 0 and equipped_count >= required:
			var bonus: Dictionary = entry.duplicate(true)
			bonus["equipped_pieces"] = equipped_count
			active.append(bonus)
	return active

func _get_upgrade_material(next_rank: int) -> Dictionary:
	for entry in equipment_progression_catalog.get("upgrade", {}).get("materials_by_rank", []):
		if int(entry.get("rank", -1)) == next_rank:
			return entry
	return {}

func get_upgrade_quote(item_id: String) -> Dictionary:
	if not equipment_catalog.has(item_id) or not owned_equipment.has(item_id):
		return {"ok": false, "reason": "Equipment tidak dimiliki."}
	var gear: Dictionary = equipment_catalog[item_id]
	var rarity := str(gear.get("rarity", "common"))
	var caps: Dictionary = equipment_progression_catalog.get("upgrade", {}).get("max_rank_by_rarity", {})
	var cap := int(caps.get(rarity, gear.get("upgrade_max", 0)))
	var current_rank := int(upgrade_ranks.get(item_id, 0))
	var next_rank := current_rank + 1
	if next_rank > cap:
		return {"ok": false, "reason": "Rank equipment sudah maksimum."}
	var material: Dictionary = _get_upgrade_material(next_rank)
	if material.is_empty():
		return {"ok": false, "reason": "Material untuk rank ini belum tersedia."}
	var material_id := str(material.get("item_id", ""))
	var material_count := int(material.get("count", 0))
	var silver_cost := int(ceil(30.0 * pow(float(next_rank), 1.35)))
	return {"ok": true, "item_id": item_id, "next_rank": next_rank, "silver_cost": silver_cost, "material_id": material_id, "material_count": material_count}

func upgrade_equipment(item_id: String) -> Dictionary:
	var quote := get_upgrade_quote(item_id)
	if not bool(quote.get("ok", false)):
		return quote
	var material_id := str(quote.material_id)
	var material_count := int(quote.material_count)
	var silver_cost := int(quote.silver_cost)
	if ProgressionRuntime.currency < silver_cost:
		return {"ok": false, "reason": "Silver Marks tidak cukup."}
	if int(ProgressionRuntime.inventory.get(material_id, 0)) < material_count:
		return {"ok": false, "reason": "Material tidak cukup."}
	ProgressionRuntime.currency -= silver_cost
	ProgressionRuntime.inventory[material_id] = int(ProgressionRuntime.inventory[material_id]) - material_count
	if int(ProgressionRuntime.inventory[material_id]) <= 0:
		ProgressionRuntime.inventory.erase(material_id)
	ProgressionRuntime._save()
	ProgressionRuntime._emit_state()
	upgrade_ranks[item_id] = int(quote.next_rank)
	_save()
	loadout_changed.emit()
	return {"ok": true, "rank": int(upgrade_ranks[item_id]), "message": "Upgrade berhasil."}

func enchant_equipment(item_id: String, enchant_id: String) -> Dictionary:
	if not owned_equipment.has(item_id) or not equipment_catalog.has(item_id):
		return {"ok": false, "reason": "Equipment tidak dimiliki."}
	if not enchantment_catalog.has(enchant_id):
		return {"ok": false, "reason": "Enchant tidak ditemukan."}
	var enchant: Dictionary = enchantment_catalog[enchant_id]
	var current: Dictionary = enchantment_ranks.get(item_id, {})
	var rank := int(current.get(enchant_id, 0))
	if rank >= int(enchant.get("max_rank", 1)):
		return {"ok": false, "reason": "Enchant sudah maksimum."}
	var material_id := str(enchant.get("material_id", ""))
	if int(ProgressionRuntime.inventory.get(material_id, 0)) < 1:
		return {"ok": false, "reason": "Material enchant tidak cukup."}
	ProgressionRuntime.inventory[material_id] = int(ProgressionRuntime.inventory[material_id]) - 1
	if int(ProgressionRuntime.inventory[material_id]) <= 0:
		ProgressionRuntime.inventory.erase(material_id)
	ProgressionRuntime._save()
	ProgressionRuntime._emit_state()
	current[enchant_id] = rank + 1
	enchantment_ranks[item_id] = current
	_save()
	loadout_changed.emit()
	return {"ok": true, "rank": rank + 1}

func socket_gem(item_id: String, gem_id: String, socket_index: int = 0) -> Dictionary:
	if not owned_equipment.has(item_id) or not equipment_catalog.has(item_id):
		return {"ok": false, "reason": "Equipment tidak dimiliki."}
	var gear: Dictionary = equipment_catalog[item_id]
	var rarity := str(gear.get("rarity", "common"))
	var socket_caps: Dictionary = equipment_progression_catalog.get("sockets", {}).get("max_sockets", {})
	var socket_count := int(socket_caps.get(rarity, 0))
	if socket_count <= 0 or socket_index < 0 or socket_index >= socket_count:
		return {"ok": false, "reason": "Equipment ini tidak memiliki socket yang tersedia."}
	var valid_gems: Array = equipment_progression_catalog.get("sockets", {}).get("gem_ids", [])
	if not valid_gems.has(gem_id):
		return {"ok": false, "reason": "Gem tidak valid."}
	if int(ProgressionRuntime.inventory.get(gem_id, 0)) < 1:
		return {"ok": false, "reason": "Gem tidak tersedia."}
	var slots: Array = socketed_gems.get(item_id, [])
	while slots.size() < socket_count:
		slots.append("")
	var previous := str(slots[socket_index])
	ProgressionRuntime.inventory[gem_id] = int(ProgressionRuntime.inventory[gem_id]) - 1
	if int(ProgressionRuntime.inventory[gem_id]) <= 0:
		ProgressionRuntime.inventory.erase(gem_id)
	if not previous.is_empty():
		ProgressionRuntime.add_item(previous, 1)
	slots[socket_index] = gem_id
	socketed_gems[item_id] = slots
	ProgressionRuntime._save()
	ProgressionRuntime._emit_state()
	_save()
	loadout_changed.emit()
	return {"ok": true, "replaced_gem": previous}

func _gem_stat_bonus(gem_id: String, stat_id: String) -> int:
	match gem_id:
		"gem_verdant_core":
			return 3 if stat_id == "vitality" else (2 if stat_id == "defense" else 0)
		"gem_ember_core":
			return 3 if stat_id == "power" else 0
		"gem_sky_core":
			return 3 if stat_id == "technique" else 0
		_:
			return 0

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
	energy_changed.emit(energy, get_max_energy())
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
	energy = clampi(int(parsed.get("energy", MAX_ENERGY)), 0, get_max_energy())
	upgrade_ranks = parsed.get("upgrade_ranks", {})
	enchantment_ranks = parsed.get("enchantment_ranks", {})
	socketed_gems = parsed.get("socketed_gems", {})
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
			"energy": energy,
			"upgrade_ranks": upgrade_ranks,
			"enchantment_ranks": enchantment_ranks,
			"socketed_gems": socketed_gems
		}))
