extends Node

signal progression_changed(level: int, current_exp: int, next_exp: int, currency: int)
signal level_up(new_level: int)
signal inventory_changed(item_id: String, total_count: int)

const SAVE_PATH := "user://progression_state.json"
const PROGRESSION_PATH := "res://data/progression.json"
const ITEMS_PATH := "res://data/items-materials.json"
const MAX_LEVEL := 30
var level: int = 1
var current_exp: int = 0
var total_exp: int = 0
var currency: int = 0
var inventory: Dictionary = {}
var item_catalog: Dictionary = {}
var reward_sequence: int = 0
var applied_reward_ids: Array[String] = []

func _ready() -> void:
	_load_item_catalog()
	_load_save()
	QuestRuntime.quest_reward_ready.connect(_on_quest_reward_ready)
	_emit_state()

func exp_to_next_level(for_level: int = -1) -> int:
	var target_level := level if for_level < 1 else for_level
	var curve := 90.0 * pow(float(target_level), 1.42)
	return maxi(1, int(ceil(curve)))

func add_exp(amount: int, source_id: String = "unknown") -> void:
	var safe_amount := maxi(0, amount)
	if safe_amount == 0 or level >= MAX_LEVEL:
		return
	total_exp += safe_amount
	current_exp += safe_amount
	while level < MAX_LEVEL and current_exp >= exp_to_next_level():
		current_exp -= exp_to_next_level()
		level += 1
		level_up.emit(level)
	QuestRuntime.set_player_level(level)
	_save()
	_emit_state()

func add_currency(amount: int) -> void:
	currency += maxi(0, amount)
	_save()
	_emit_state()

func add_item(item_id: String, amount: int) -> void:
	if item_id.is_empty() or amount <= 0 or not item_catalog.has(item_id):
		return
	var definition: Dictionary = item_catalog[item_id]
	var cap := int(definition.get("stack_limit", 99))
	var current := int(inventory.get(item_id, 0))
	var accepted := mini(amount, maxi(0, cap - current))
	if accepted <= 0:
		return
	inventory[item_id] = current + accepted
	inventory_changed.emit(item_id, int(inventory[item_id]))
	_save()

func award_enemy_defeat(enemy_id: String, exp_amount: int, currency_amount: int, item_id: String, item_amount: int) -> void:
	reward_sequence += 1
	var reward_id := "field_defeat_%s_%d" % [enemy_id, reward_sequence]
	if applied_reward_ids.has(reward_id):
		return
	applied_reward_ids.append(reward_id)
	if applied_reward_ids.size() > 100:
		applied_reward_ids.pop_front()
	add_exp(exp_amount, reward_id)
	add_currency(currency_amount)
	add_item(item_id, item_amount)
	_save()

func _on_quest_reward_ready(_quest_id: String, exp_amount: int, currency_amount: int, item_ids: Array) -> void:
	add_exp(exp_amount, "quest")
	add_currency(currency_amount)
	for item_value in item_ids:
		add_item(str(item_value), 1)

func _load_item_catalog() -> void:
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

func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary:
		push_warning("Progression save invalid; using fresh progress.")
		return
	level = clampi(int(parsed.get("level", 1)), 1, MAX_LEVEL)
	current_exp = maxi(0, int(parsed.get("current_exp", 0)))
	total_exp = maxi(0, int(parsed.get("total_exp", 0)))
	currency = maxi(0, int(parsed.get("currency", 0)))
	inventory = parsed.get("inventory", {})
	reward_sequence = maxi(0, int(parsed.get("reward_sequence", 0)))
	applied_reward_ids.assign(parsed.get("applied_reward_ids", []))
	while level < MAX_LEVEL and current_exp >= exp_to_next_level():
		current_exp -= exp_to_next_level()
		level += 1
	QuestRuntime.set_player_level(level)

func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({
			"level": level,
			"current_exp": current_exp,
			"total_exp": total_exp,
			"currency": currency,
			"inventory": inventory,
			"reward_sequence": reward_sequence,
			"applied_reward_ids": applied_reward_ids
		}))

func _emit_state() -> void:
	progression_changed.emit(level, current_exp, exp_to_next_level(), currency)
