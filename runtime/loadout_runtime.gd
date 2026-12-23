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
var refinement_ranks: Dictionary = {}
var awakening_stages: Dictionary = {}
var awakening_catalog: Dictionary = {}
var claimed_collection_rewards: Array[String] = []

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
	var awakening_data := _read_json("res://data/weapon-awakening.json")
	for path_entry in awakening_data.get("weapon_paths", []):
		if path_entry is Dictionary and path_entry.has("weapon_id"):
			awakening_catalog[str(path_entry.weapon_id)] = path_entry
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


func _get_awakening_data() -> Dictionary:
	return _read_json("res://data/weapon-awakening.json")

func get_refinement_quote(item_id: String) -> Dictionary:
	if not equipment_catalog.has(item_id) or not owned_equipment.has(item_id):
		return {"ok": false, "reason": "Equipment tidak dimiliki."}
	var current := int(refinement_ranks.get(item_id, 0))
	if current >= 5:
		return {"ok": false, "reason": "Refinement sudah maksimum."}
	var next_rank := current + 1
	var shard_cost := next_rank * 2
	var fiber_cost := next_rank * 3
	var silver_cost := next_rank * 75
	return {"ok": true, "item_id": item_id, "next_rank": next_rank, "materials": [{"item_id": "material_resonance_shard", "count": shard_cost}, {"item_id": "material_woven_fiber", "count": fiber_cost}], "currency_cost": silver_cost}

func refine_equipment(item_id: String) -> Dictionary:
	var quote := get_refinement_quote(item_id)
	if not bool(quote.get("ok", false)):
		return quote
	for ingredient in quote.materials:
		if int(ProgressionRuntime.inventory.get(str(ingredient.item_id), 0)) < int(ingredient.count):
			return {"ok": false, "reason": "Material refinement tidak cukup."}
	if ProgressionRuntime.currency < int(quote.currency_cost):
		return {"ok": false, "reason": "Silver Marks tidak cukup."}
	for ingredient in quote.materials:
		var material_id := str(ingredient.item_id)
		var remaining := int(ProgressionRuntime.inventory.get(material_id, 0)) - int(ingredient.count)
		if remaining > 0:
			ProgressionRuntime.inventory[material_id] = remaining
		else:
			ProgressionRuntime.inventory.erase(material_id)
		ProgressionRuntime.inventory_changed.emit(material_id, maxi(0, remaining))
	ProgressionRuntime.currency -= int(quote.currency_cost)
	refinement_ranks[item_id] = int(quote.next_rank)
	ProgressionRuntime._save()
	ProgressionRuntime._emit_state()
	_save()
	loadout_changed.emit()
	return {"ok": true, "rank": int(quote.next_rank), "message": "Refinement berhasil."}

func get_awakening_quote(item_id: String) -> Dictionary:
	if not equipment_catalog.has(item_id) or not owned_equipment.has(item_id):
		return {"ok": false, "reason": "Weapon tidak dimiliki."}
	if str(equipment_catalog[item_id].get("slot", "")) != "weapon":
		return {"ok": false, "reason": "Awakening hanya tersedia untuk weapon."}
	var awakening_data := _get_awakening_data()
	var rules: Dictionary = awakening_data.get("awakening", {})
	if ProgressionRuntime.level < 12:
		return {"ok": false, "reason": "Awakening terbuka mulai level 12."}
	var required_quest := "quest_skyforge_path"
	if QuestRuntime.get_state(required_quest) not in ["completed", "claimed"]:
		return {"ok": false, "reason": "Selesaikan quest Skyforge Path terlebih dahulu."}
	var current := int(awakening_stages.get(item_id, 0))
	var stages: Array = awakening_data.get("stages", [])
	if current >= stages.size():
		return {"ok": false, "reason": "Awakening sudah maksimum."}
	var stage: Dictionary = stages[current]
	var costs: Dictionary = stage.get("cost", {})
	var materials: Array = costs.get("materials", [])
	for ingredient in materials:
		if int(ProgressionRuntime.inventory.get(str(ingredient.item_id), 0)) < int(ingredient.count):
			return {"ok": false, "reason": "Material awakening tidak cukup."}
	var currency_cost := int(costs.get("currency", 0))
	if ProgressionRuntime.currency < currency_cost:
		return {"ok": false, "reason": "Silver Marks tidak cukup."}
	return {"ok": true, "item_id": item_id, "next_stage": current + 1, "stage": stage, "materials": materials, "currency_cost": currency_cost}

func awaken_weapon(item_id: String) -> Dictionary:
	var quote := get_awakening_quote(item_id)
	if not bool(quote.get("ok", false)):
		return quote
	for ingredient in quote.materials:
		var material_id := str(ingredient.item_id)
		var remaining := int(ProgressionRuntime.inventory.get(material_id, 0)) - int(ingredient.count)
		if remaining < 0:
			return {"ok": false, "reason": "Material awakening tidak cukup."}
	for ingredient in quote.materials:
		var material_id := str(ingredient.item_id)
		var remaining := int(ProgressionRuntime.inventory.get(material_id, 0)) - int(ingredient.count)
		if remaining > 0:
			ProgressionRuntime.inventory[material_id] = remaining
		else:
			ProgressionRuntime.inventory.erase(material_id)
		ProgressionRuntime.inventory_changed.emit(material_id, maxi(0, remaining))
	ProgressionRuntime.currency -= int(quote.currency_cost)
	awakening_stages[item_id] = int(quote.next_stage)
	ProgressionRuntime._save()
	ProgressionRuntime._emit_state()
	_save()
	loadout_changed.emit()
	return {"ok": true, "stage": int(quote.next_stage), "message": "Weapon awakening berhasil."}

func get_awakening_skill_damage_multiplier(item_id: String) -> float:
	var stage_index := int(awakening_stages.get(item_id, 0))
	if stage_index <= 0:
		return 1.0
	var stages: Array = _get_awakening_data().get("stages", [])
	if stage_index > stages.size():
		return 1.0
	return float(stages[stage_index - 1].get("bonus", {}).get("skill_damage_multiplier", 1.0))

func get_weapon_awakening_passive(item_id: String) -> Dictionary:
	if not awakening_catalog.has(item_id) or int(awakening_stages.get(item_id, 0)) <= 0:
		return {"active": false}
	var path: Dictionary = awakening_catalog[item_id]
	return {"active": true, "path_id": str(path.get("path_id", "")), "name": str(path.get("name", "")), "passive_id": str(path.get("passive_id", "")), "effect": str(path.get("effect", "")), "value": float(path.get("value", 0.0)), "stage": int(awakening_stages[item_id])}

func get_equipment_collection_summary() -> Dictionary:
	var collections: Array = _read_json("res://data/equipment-collections.json").get("collections", [])
	var result: Array = []
	for collection in collections:
		var members: Array = collection.get("equipment_ids", [])
		var owned_count := 0
		for item_id in members:
			if owned_equipment.has(str(item_id)):
				owned_count += 1
		result.append({"id": str(collection.get("id", "")), "name": str(collection.get("name", "Collection")), "owned": owned_count, "total": members.size(), "complete": not members.is_empty() and owned_count == members.size(), "reward_claimed": claimed_collection_rewards.has(str(collection.get("id", "")))})
	return {"collections": result, "owned_total": owned_equipment.size(), "catalog_total": equipment_catalog.size()}

func claim_equipment_collection_reward(collection_id: String) -> Dictionary:
	var collections: Array = _read_json("res://data/equipment-collections.json").get("collections", [])
	for collection in collections:
		if str(collection.get("id", "")) != collection_id:
			continue
		if claimed_collection_rewards.has(collection_id):
			return {"ok": false, "reason": "Reward collection sudah diklaim."}
		var members: Array = collection.get("equipment_ids", [])
		for item_id in members:
			if not owned_equipment.has(str(item_id)):
				return {"ok": false, "reason": "Collection belum lengkap."}
		var reward: Dictionary = collection.get("reward", {})
		var item_id := str(reward.get("item_id", ""))
		var count := int(reward.get("count", 0))
		if not item_id.is_empty() and count > 0:
			ProgressionRuntime.add_item(item_id, count)
		ProgressionRuntime.add_currency(int(reward.get("currency", 0)))
		claimed_collection_rewards.append(collection_id)
		ProgressionRuntime._save()
		_save()
		return {"ok": true, "message": "Collection reward berhasil diklaim.", "reward": reward}
	return {"ok": false, "reason": "Collection tidak ditemukan."}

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
		var refined := int(refinement_ranks.get(item_id, 0))
		var awakened := int(awakening_stages.get(item_id, 0))
		var base_multiplier := 1.0
		if awakened > 0:
			var stages: Array = _get_awakening_data().get("stages", [])
			for stage in stages:
				if int(str(stage.get("id", "")).get_slice("_", 2)) == awakened:
					base_multiplier = float(stage.get("bonus", {}).get("base_stat_multiplier", 1.0))
					break
		var refinement_bonus := refined if not stats.is_empty() and str(stats.keys()[0]) == stat_id else 0
		total += int(round(float(base_value) * base_multiplier)) + int(floor(float(base_value) * 0.05 * float(rank))) + refinement_bonus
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

func _sanitize_loadout_state(parsed: Dictionary) -> void:
	var clean_owned: Array[String] = []
	var raw_owned: Variant = parsed.get("owned_equipment", ["gear_wayfarer_blade"])
	if raw_owned is Array:
		for value in raw_owned:
			var item_id := str(value)
			if equipment_catalog.has(item_id) and not clean_owned.has(item_id):
				clean_owned.append(item_id)
	if clean_owned.is_empty() and equipment_catalog.has("gear_wayfarer_blade"):
		clean_owned.append("gear_wayfarer_blade")
	owned_equipment = clean_owned

	var valid_slots := ["weapon", "head", "body", "hands", "legs", "feet", "relic_a", "relic_b"]
	var clean_equipped: Dictionary = {}
	var used_equipment: Dictionary = {}
	var raw_equipped: Variant = parsed.get("equipped", {"weapon": "gear_wayfarer_blade"})
	if raw_equipped is Dictionary:
		for slot_value in valid_slots:
			var slot := str(slot_value)
			var item_id := str(raw_equipped.get(slot, ""))
			if item_id.is_empty() or not owned_equipment.has(item_id) or not equipment_catalog.has(item_id):
				continue
			var definition: Dictionary = equipment_catalog[item_id]
			if str(definition.get("slot", "")) != slot or used_equipment.has(item_id):
				continue
			clean_equipped[slot] = item_id
			used_equipment[item_id] = true
	equipped = clean_equipped

	var clean_skills: Array[String] = []
	var raw_skills: Variant = parsed.get("unlocked_skills", ["skill_rising_arc"])
	if raw_skills is Array:
		for value in raw_skills:
			var skill_id := str(value)
			if skill_catalog.has(skill_id) and not clean_skills.has(skill_id):
				clean_skills.append(skill_id)
	if clean_skills.is_empty() and skill_catalog.has("skill_rising_arc"):
		clean_skills.append("skill_rising_arc")
	unlocked_skills = clean_skills

	energy = clampi(int(parsed.get("energy", MAX_ENERGY)), 0, get_max_energy())

	upgrade_ranks = {}
	var raw_upgrades: Variant = parsed.get("upgrade_ranks", {})
	if raw_upgrades is Dictionary:
		for key in raw_upgrades:
			var item_id := str(key)
			if not owned_equipment.has(item_id):
				continue
			var gear: Dictionary = equipment_catalog[item_id]
			var caps: Dictionary = equipment_progression_catalog.get("upgrade", {}).get("max_rank_by_rarity", {})
			var cap := int(caps.get(str(gear.get("rarity", "common")), gear.get("upgrade_max", 0)))
			upgrade_ranks[item_id] = clampi(int(raw_upgrades[key]), 0, maxi(0, cap))

	refinement_ranks = {}
	var raw_refinements: Variant = parsed.get("refinement_ranks", {})
	if raw_refinements is Dictionary:
		for key in raw_refinements:
			var item_id := str(key)
			if owned_equipment.has(item_id):
				refinement_ranks[item_id] = clampi(int(raw_refinements[key]), 0, 5)

	var awakening_data := _get_awakening_data()
	var awakening_stage_list: Array = awakening_data.get("stages", [])
	var awakening_max := awakening_stage_list.size()
	awakening_stages = {}
	var raw_awakenings: Variant = parsed.get("awakening_stages", {})
	if raw_awakenings is Dictionary:
		for key in raw_awakenings:
			var item_id := str(key)
			if owned_equipment.has(item_id) and equipment_catalog.has(item_id) and str(equipment_catalog[item_id].get("slot", "")) == "weapon":
				awakening_stages[item_id] = clampi(int(raw_awakenings[key]), 0, awakening_max)

	enchantment_ranks = {}
	var raw_enchantments: Variant = parsed.get("enchantment_ranks", {})
	if raw_enchantments is Dictionary:
		for key in raw_enchantments:
			var item_id := str(key)
			if not owned_equipment.has(item_id) or not raw_enchantments[key] is Dictionary:
				continue
			var clean_enchants: Dictionary = {}
			for enchant_key in raw_enchantments[key]:
				var enchant_id := str(enchant_key)
				if not enchantment_catalog.has(enchant_id):
					continue
				var max_rank := int(enchantment_catalog[enchant_id].get("max_rank", 1))
				var rank := clampi(int(raw_enchantments[key][enchant_key]), 0, maxi(0, max_rank))
				if rank > 0:
					clean_enchants[enchant_id] = rank
			if not clean_enchants.is_empty():
				enchantment_ranks[item_id] = clean_enchants

	socketed_gems = {}
	var raw_sockets: Variant = parsed.get("socketed_gems", {})
	var valid_gems: Array = equipment_progression_catalog.get("sockets", {}).get("gem_ids", [])
	var socket_caps: Dictionary = equipment_progression_catalog.get("sockets", {}).get("max_sockets", {})
	if raw_sockets is Dictionary:
		for key in raw_sockets:
			var item_id := str(key)
			if not owned_equipment.has(item_id) or not equipment_catalog.has(item_id) or not raw_sockets[key] is Array:
				continue
			var gear: Dictionary = equipment_catalog[item_id]
			var max_sockets := int(socket_caps.get(str(gear.get("rarity", "common")), 0))
			if max_sockets <= 0:
				continue
			var clean_gems: Array[String] = []
			var source_gems: Array = raw_sockets[key]
			for index in range(mini(source_gems.size(), max_sockets)):
				var gem_id := str(source_gems[index])
				clean_gems.append(gem_id if valid_gems.has(gem_id) else "")
			if not clean_gems.is_empty():
				socketed_gems[item_id] = clean_gems

	claimed_collection_rewards = []
	var raw_claimed: Variant = parsed.get("claimed_collection_rewards", [])
	if raw_claimed is Array:
		for value in raw_claimed:
			var collection_id := str(value)
			if not collection_id.is_empty() and not claimed_collection_rewards.has(collection_id):
				claimed_collection_rewards.append(collection_id)

func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_save()
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary:
		return
	_sanitize_loadout_state(parsed)
	_save()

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
			"socketed_gems": socketed_gems,
			"refinement_ranks": refinement_ranks,
			"awakening_stages": awakening_stages,
			"claimed_collection_rewards": claimed_collection_rewards
		}))
