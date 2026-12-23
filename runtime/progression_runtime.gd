extends Node

signal progression_changed(level: int, current_exp: int, next_exp: int, currency: int)
signal level_up(new_level: int)
signal inventory_changed(item_id: String, total_count: int)
signal attributes_changed(points_left: int)

const SAVE_PATH := "user://progression_state.json"
const ITEMS_PATH := "res://data/items-materials.json"
const ENEMIES_PATH := "res://data/enemies.json"
const BOSSES_PATH := "res://data/bosses.json"
const REWARDS_PATH := "res://data/reward-tables.json"
const MAX_LEVEL := 30
var level: int = 1
var current_exp: int = 0
var total_exp: int = 0
var currency: int = 0
var attribute_points: int = 0
var skill_points: int = 0
var attributes := {"vitality": 0, "power": 0, "technique": 0, "endurance": 0}
var inventory: Dictionary = {}
var pending_claims: Dictionary = {}
var item_catalog: Dictionary = {}
var enemy_reward_table: Dictionary = {}
var boss_catalog: Dictionary = {}
var reward_catalog: Dictionary = {}
var reward_sequence: int = 0
var applied_reward_ids: Array[String] = []
var cleared_bosses: Array[String] = []
var drop_pity_counters: Dictionary = {}

func _ready() -> void:
	_load_catalogs()
	_load_save()
	QuestRuntime.quest_reward_ready.connect(_on_quest_reward_ready)
	_emit_state()

func exp_to_next_level(for_level: int = -1) -> int:
	var target_level := level if for_level < 1 else for_level
	return maxi(1, int(ceil(90.0 * pow(float(target_level), 1.42))))

func get_max_health() -> int:
	return 100 + int(attributes["vitality"] + LoadoutRuntime.get_equipment_stat("vitality")) * 12

func get_melee_damage_bonus() -> float:
	return float(attributes["power"] + LoadoutRuntime.get_equipment_stat("power")) * 1.5

func get_max_energy_bonus() -> int:
	return int(attributes["endurance"]) * 8 + LoadoutRuntime.get_equipment_stat("energy")

func get_damage_reduction_ratio() -> float:
	var defense := maxi(0, LoadoutRuntime.get_equipment_stat("defense"))
	return minf(0.4, float(defense) / (100.0 + float(defense)))

func get_incoming_damage(raw_damage: float) -> float:
	return maxf(1.0, raw_damage * (1.0 - get_damage_reduction_ratio()))

func add_exp(amount: int, _source_id: String = "unknown") -> void:
	var safe_amount := maxi(0, amount)
	if safe_amount == 0 or level >= MAX_LEVEL:
		return
	total_exp += safe_amount
	current_exp += safe_amount
	while level < MAX_LEVEL and current_exp >= exp_to_next_level():
		current_exp -= exp_to_next_level()
		level += 1
		attribute_points += 3
		skill_points += 1
		level_up.emit(level)
	QuestRuntime.set_player_level(level)
	_save()
	_emit_state()
	attributes_changed.emit(attribute_points)

func add_currency(amount: int) -> void:
	currency += maxi(0, amount)
	_save()
	_emit_state()

func add_item(item_id: String, amount: int) -> void:
	if item_id.is_empty() or amount <= 0 or not item_catalog.has(item_id):
		return
	var cap := int(item_catalog[item_id].get("stack_limit", 99))
	var current := int(inventory.get(item_id, 0))
	var accepted := mini(amount, maxi(0, cap - current))
	if accepted > 0:
		inventory[item_id] = current + accepted
		inventory_changed.emit(item_id, int(inventory[item_id]))
	var overflow := amount - accepted
	if overflow > 0:
		pending_claims[item_id] = int(pending_claims.get(item_id, 0)) + overflow
	_save()

func claim_pending(item_id: String) -> bool:
	var amount := int(pending_claims.get(item_id, 0))
	if amount <= 0 or not item_catalog.has(item_id):
		return false
	var cap := int(item_catalog[item_id].get("stack_limit", 99))
	var current := int(inventory.get(item_id, 0))
	var accepted := mini(amount, maxi(0, cap - current))
	if accepted <= 0:
		return false
	inventory[item_id] = current + accepted
	var remaining := amount - accepted
	if remaining > 0:
		pending_claims[item_id] = remaining
	else:
		pending_claims.erase(item_id)
	inventory_changed.emit(item_id, int(inventory[item_id]))
	_save()
	return true

func spend_attribute(attribute_id: String) -> bool:
	if attribute_points <= 0 or not attributes.has(attribute_id):
		return false
	attributes[attribute_id] = int(attributes[attribute_id]) + 1
	attribute_points -= 1
	_save()
	attributes_changed.emit(attribute_points)
	return true

func get_inventory_summary() -> String:
	var lines: PackedStringArray = []
	var ids := inventory.keys()
	ids.sort()
	for item_id in ids:
		var definition: Dictionary = item_catalog.get(str(item_id), {})
		lines.append("%s  x%d" % [str(definition.get("display_name", item_id)), int(inventory[item_id])])
	if lines.is_empty():
		lines.append("Inventory masih kosong.")
	if not pending_claims.is_empty():
		lines.append("")
		lines.append("PENDING CLAIMS")
		var pending_ids := pending_claims.keys()
		pending_ids.sort()
		for item_id in pending_ids:
			lines.append("%s  x%d  [belum diklaim]" % [str(item_catalog.get(str(item_id), {}).get("display_name", item_id)), int(pending_claims[item_id])])
	return "\n".join(lines)

func get_attribute_summary() -> String:
	return "Attribute Points: %d  |  Skill Points: %d\nVitality: %d  (+%d HP)\nPower: %d  (+%.1f melee)\nTechnique: %d\nEndurance: %d  (+%d energy)\nGear bonuses: +%d HP  |  Defense +%d" % [
		attribute_points, skill_points,
		attributes["vitality"], int(attributes["vitality"]) * 12,
		attributes["power"], float(attributes["power"]) * 1.5,
		attributes["technique"],
		attributes["endurance"], int(attributes["endurance"]) * 8 + LoadoutRuntime.get_equipment_stat("energy"),
		LoadoutRuntime.get_equipment_stat("vitality") * 12,
		LoadoutRuntime.get_equipment_stat("defense")
	]

func award_enemy_defeat(enemy_id: String) -> void:
	var table_id := str(enemy_reward_table.get(enemy_id, ""))
	if not reward_catalog.has(table_id):
		push_warning("No reward table mapped for enemy: " + enemy_id)
		return
	reward_sequence += 1
	var reward_id := "enemy:%s:%d" % [enemy_id, reward_sequence]
	if applied_reward_ids.has(reward_id):
		return
	applied_reward_ids.append(reward_id)
	if applied_reward_ids.size() > 200:
		applied_reward_ids.pop_front()
	var reward: Dictionary = reward_catalog[table_id]
	add_exp(int(reward.get("guaranteed_exp", 0)), reward_id)
	var min_currency := int(reward.get("guaranteed_currency_min", 0))
	var max_currency := maxi(min_currency, int(reward.get("guaranteed_currency_max", min_currency)))
	add_currency(randi_range(min_currency, max_currency))
	for drop in reward.get("guaranteed_materials", []):
		if drop is Dictionary:
			var minimum := int(drop.get("min", 0))
			var maximum := maxi(minimum, int(drop.get("max", minimum)))
			add_item(str(drop.get("item_id", "")), randi_range(minimum, maximum))
	var optional_drops: Array = reward.get("weighted_optional_rewards", [])
	var total_weight := 0.0
	for drop in optional_drops:
		total_weight += maxf(0.0, float(drop.get("weight", 0.0)))
	if total_weight > 0.0:
		var roll := randf() * total_weight
		for drop in optional_drops:
			roll -= maxf(0.0, float(drop.get("weight", 0.0)))
			if roll <= 0.0:
				add_item(str(drop.get("item_id", "")), 1)
				break
	_save()

func award_boss_clear(boss_id: String) -> void:
	if not boss_catalog.has(boss_id):
		push_warning("Unknown boss reward: " + boss_id)
		return
	var definition: Dictionary = boss_catalog[boss_id]
	var first_clear := not cleared_bosses.has(boss_id)
	var table_id := str(definition.get("reward_table_id", "") if first_clear else definition.get("repeat_reward_table_id", ""))
	if table_id.is_empty() or not reward_catalog.has(table_id):
		push_warning("Missing reward table for boss: " + boss_id)
		return
	if not first_clear:
		reward_sequence += 1
	var reward_id := "boss:%s:%s" % [boss_id, "first" if first_clear else "repeat:%d" % reward_sequence]
	if applied_reward_ids.has(reward_id):
		return
	if first_clear:
		cleared_bosses.append(boss_id)
	_award_reward_table(table_id, reward_id)
	if first_clear:
		var guaranteed_equipment := str(definition.get("first_clear_equipment_id", ""))
		if not guaranteed_equipment.is_empty() and not LoadoutRuntime.own_equipment(guaranteed_equipment):
			push_warning("Boss first-clear equipment is missing: " + guaranteed_equipment)
	_save()


func _award_reward_table(table_id: String, reward_id: String) -> void:
	if not reward_catalog.has(table_id) or applied_reward_ids.has(reward_id):
		return
	applied_reward_ids.append(reward_id)
	if applied_reward_ids.size() > 200:
		applied_reward_ids.pop_front()
	var reward: Dictionary = reward_catalog[table_id]
	add_exp(int(reward.get("guaranteed_exp", 0)), reward_id)
	var equipment_message := _roll_equipment_drop(reward)
	var minimum := int(reward.get("guaranteed_currency_min", 0))
	var maximum := maxi(minimum, int(reward.get("guaranteed_currency_max", minimum)))
	add_currency(randi_range(minimum, maximum))
	for drop in reward.get("guaranteed_materials", []):
		if drop is Dictionary:
			var low := int(drop.get("min", 0))
			var high := maxi(low, int(drop.get("max", low)))
			add_item(str(drop.get("item_id", "")), randi_range(low, high))
	var optional_drops: Array = reward.get("weighted_optional_rewards", [])
	var total_weight := 0.0
	for drop in optional_drops:
		total_weight += maxf(0.0, float(drop.get("weight", 0.0)))
	if total_weight > 0.0:
		var roll := randf() * total_weight
		for drop in optional_drops:
			roll -= maxf(0.0, float(drop.get("weight", 0.0)))
			if roll <= 0.0:
				add_item(str(drop.get("item_id", "")), 1)
				break

func _roll_equipment_drop(reward: Dictionary) -> String:
	var base_chance := clampf(float(reward.get("equipment_drop_chance", 0.0)), 0.0, 1.0)
	if base_chance <= 0.0:
		return ""
	var pity_group := str(reward.get("pity_group_id", ""))
	var pity_count := int(drop_pity_counters.get(pity_group, 0)) if not pity_group.is_empty() else 0
	var pity_step := maxf(0.0, float(reward.get("pity_chance_step", 0.0)))
	var pity_limit := maxi(0, int(reward.get("pity_guarantee_after", 0)))
	var chance := minf(1.0, base_chance + float(pity_count) * pity_step)
	var guaranteed := pity_limit > 0 and pity_count >= pity_limit
	var pool: Array = reward.get("equipment_drop_pool", [])
	var total_weight := 0.0
	var rarity_multipliers: Dictionary = reward.get("rarity_weight_multipliers", {})
	for entry in pool:
		if entry is Dictionary:
			var candidate_id := str(entry.get("item_id", ""))
			if LoadoutRuntime.equipment_catalog.has(candidate_id):
				var candidate_rarity := str(LoadoutRuntime.equipment_catalog[candidate_id].get("rarity", "common"))
				var rarity_multiplier := maxf(0.0, float(rarity_multipliers.get(candidate_rarity, 1.0)))
				total_weight += maxf(0.0, float(entry.get("weight", 0.0))) * rarity_multiplier
	if total_weight <= 0.0:
		return ""
	if not guaranteed and randf() > chance:
		if not pity_group.is_empty():
			drop_pity_counters[pity_group] = pity_count + 1
		return ""
	var roll := randf() * total_weight
	for entry in pool:
		if not entry is Dictionary:
			continue
		var item_id := str(entry.get("item_id", ""))
		if not LoadoutRuntime.equipment_catalog.has(item_id):
			continue
		var candidate_rarity := str(LoadoutRuntime.equipment_catalog[item_id].get("rarity", "common"))
		var rarity_multiplier := maxf(0.0, float(rarity_multipliers.get(candidate_rarity, 1.0)))
		roll -= maxf(0.0, float(entry.get("weight", 0.0))) * rarity_multiplier
		if roll <= 0.0:
			if not pity_group.is_empty():
				drop_pity_counters[pity_group] = 0
			if LoadoutRuntime.owned_equipment.has(item_id):
				var rarity := str(LoadoutRuntime.equipment_catalog[item_id].get("rarity", "common"))
				var salvage := {"common": 8, "uncommon": 14, "rare": 25, "epic": 50, "mythic": 100}
				add_currency(int(salvage.get(rarity, 8)))
				return "Duplicate %s converted to Silver Marks." % rarity.capitalize()
			LoadoutRuntime.own_equipment(item_id)
			return str(LoadoutRuntime.equipment_catalog[item_id].get("name", item_id)) + " acquired!"
	return ""

func _on_quest_reward_ready(quest_id: String, exp_amount: int, currency_amount: int, item_ids: Array) -> void:
	apply_quest_reward(quest_id, exp_amount, currency_amount, item_ids)

func apply_quest_reward(quest_id: String, exp_amount: int, currency_amount: int, item_ids: Array) -> bool:
	if quest_id.is_empty():
		return false
	var reward_id := "quest:" + quest_id
	if applied_reward_ids.has(reward_id):
		return false

	# Persist the idempotency key together with the reward payload in one save.
	# If QuestRuntime retries after a restart, this key prevents a second grant.
	applied_reward_ids.append(reward_id)
	if applied_reward_ids.size() > 1000:
		applied_reward_ids.pop_front()

	var safe_exp := maxi(0, exp_amount)
	if safe_exp > 0 and level < MAX_LEVEL:
		total_exp += safe_exp
		current_exp += safe_exp
		while level < MAX_LEVEL and current_exp >= exp_to_next_level():
			current_exp -= exp_to_next_level()
			level += 1
			attribute_points += 3
			skill_points += 1
			level_up.emit(level)
		QuestRuntime.set_player_level(level)

	currency += maxi(0, currency_amount)
	for item_value in item_ids:
		var item_id := str(item_value)
		if item_id.is_empty() or not item_catalog.has(item_id):
			continue
		var cap := int(item_catalog[item_id].get("stack_limit", 99))
		var current := int(inventory.get(item_id, 0))
		if current < cap:
			inventory[item_id] = current + 1
			inventory_changed.emit(item_id, int(inventory[item_id]))
		else:
			pending_claims[item_id] = int(pending_claims.get(item_id, 0)) + 1

	_save()
	_emit_state()
	attributes_changed.emit(attribute_points)
	return true

func _load_catalogs() -> void:
	_load_items()
	_load_rewards()

func _load_items() -> void:
	if not FileAccess.file_exists(ITEMS_PATH):
		push_error("Missing item catalog: " + ITEMS_PATH)
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(ITEMS_PATH))
	if not parsed is Dictionary:
		push_error("Invalid item catalog JSON.")
		return
	for entry in parsed.get("items", []):
		if entry is Dictionary and entry.has("id"):
			item_catalog[str(entry.id)] = entry

func _load_rewards() -> void:
	if FileAccess.file_exists(REWARDS_PATH):
		var reward_data = JSON.parse_string(FileAccess.get_file_as_string(REWARDS_PATH))
		if reward_data is Dictionary:
			for entry in reward_data.get("reward_tables", []):
				if entry is Dictionary and entry.has("id"):
					reward_catalog[str(entry.id)] = entry
	if FileAccess.file_exists(BOSSES_PATH):
		var boss_data = JSON.parse_string(FileAccess.get_file_as_string(BOSSES_PATH))
		if boss_data is Dictionary:
			for entry in boss_data.get("bosses", []):
				if entry is Dictionary and entry.has("id"):
					boss_catalog[str(entry.id)] = entry
	if FileAccess.file_exists(ENEMIES_PATH):
		var enemy_data = JSON.parse_string(FileAccess.get_file_as_string(ENEMIES_PATH))
		if enemy_data is Dictionary:
			for entry in enemy_data.get("enemy_archetypes", []):
				if entry is Dictionary:
					enemy_reward_table[str(entry.get("id", ""))] = str(entry.get("reward_table_id", ""))

func _load_save() -> void:
	var source_path := SAVE_PATH
	var parsed: Variant = _read_save_payload(source_path)
	if not parsed is Dictionary and FileAccess.file_exists(SAVE_PATH + ".bak"):
		source_path = SAVE_PATH + ".bak"
		parsed = _read_save_payload(source_path)
		if parsed is Dictionary:
			push_warning("Progression save recovered from backup.")
	if not parsed is Dictionary:
		if FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(SAVE_PATH + ".bak"):
			push_warning("Progression save and backup are invalid; using fresh progress.")
		return
	level = clampi(int(parsed.get("level", 1)), 1, MAX_LEVEL)
	current_exp = maxi(0, int(parsed.get("current_exp", 0)))
	total_exp = maxi(0, int(parsed.get("total_exp", 0)))
	currency = maxi(0, int(parsed.get("currency", 0)))
	attribute_points = maxi(0, int(parsed.get("attribute_points", 0)))
	# Older saves predate Skill Points; grant the equivalent earned-level balance once.
	skill_points = maxi(0, int(parsed.get("skill_points", maxi(0, level - 1))))
	var saved_attributes: Variant = parsed.get("attributes", {})
	if saved_attributes is Dictionary:
		for key in attributes:
			attributes[key] = maxi(0, int(saved_attributes.get(key, 0)))
	inventory = _sanitize_count_map(parsed.get("inventory", {}), true)
	pending_claims = _sanitize_count_map(parsed.get("pending_claims", {}))
	reward_sequence = maxi(0, int(parsed.get("reward_sequence", 0)))
	var saved_rewards: Variant = parsed.get("applied_reward_ids", [])
	applied_reward_ids.assign(saved_rewards if saved_rewards is Array else [])
	var saved_bosses: Variant = parsed.get("cleared_bosses", [])
	cleared_bosses.assign(saved_bosses if saved_bosses is Array else [])
	var saved_pity: Variant = parsed.get("drop_pity_counters", {})
	drop_pity_counters = saved_pity if saved_pity is Dictionary else {}
	while level < MAX_LEVEL and current_exp >= exp_to_next_level():
		current_exp -= exp_to_next_level()
		level += 1
		attribute_points += 3
		skill_points += 1
	QuestRuntime.set_player_level(level)

func _read_save_payload(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else null

func _sanitize_count_map(value: Variant, enforce_stack_limit: bool = false) -> Dictionary:
	var result: Dictionary = {}
	if not value is Dictionary:
		return result
	for key in value:
		var item_id := str(key)
		if not item_catalog.has(item_id):
			continue
		var count := maxi(0, int(value[key]))
		if enforce_stack_limit:
			var stack_limit := maxi(1, int(item_catalog[item_id].get("stack_limit", 99)))
			count = mini(count, stack_limit)
		if count > 0:
			result[item_id] = count
	return result

func _save() -> void:
	var payload: Dictionary = {
		"level": level,
		"current_exp": current_exp,
		"total_exp": total_exp,
		"currency": currency,
		"attribute_points": attribute_points,
		"skill_points": skill_points,
		"attributes": attributes,
		"inventory": inventory,
		"pending_claims": pending_claims,
		"reward_sequence": reward_sequence,
		"applied_reward_ids": applied_reward_ids,
		"cleared_bosses": cleared_bosses,
		"drop_pity_counters": drop_pity_counters
	}
	var temp_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_error("Could not open temporary progression save.")
		return
	file.store_string(JSON.stringify(payload))
	file.flush()
	var write_error: Error = file.get_error()
	file = null
	if write_error != OK or not _read_save_payload(temp_path) is Dictionary:
		push_error("Temporary progression save failed verification.")
		return

	var save_absolute := ProjectSettings.globalize_path(SAVE_PATH)
	var temp_absolute := ProjectSettings.globalize_path(temp_path)
	var backup_absolute := ProjectSettings.globalize_path(SAVE_PATH + ".bak")
	if FileAccess.file_exists(backup_absolute):
		var remove_error := DirAccess.remove_absolute(backup_absolute)
		if remove_error != OK:
			push_error("Could not rotate progression save backup.")
			return
	var had_previous := FileAccess.file_exists(save_absolute)
	if had_previous:
		var backup_error := DirAccess.rename_absolute(save_absolute, backup_absolute)
		if backup_error != OK:
			push_error("Could not preserve previous progression save.")
			return
	var replace_error := DirAccess.rename_absolute(temp_absolute, save_absolute)
	if replace_error != OK:
		if had_previous:
			DirAccess.rename_absolute(backup_absolute, save_absolute)
		push_error("Could not replace progression save.")

func _emit_state() -> void:
	progression_changed.emit(level, current_exp, exp_to_next_level(), currency)
