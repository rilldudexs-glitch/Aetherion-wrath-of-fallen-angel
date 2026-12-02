extends Node

## Autoload "SaveManager": persistent player progression, kept out of combat code.
## Gameplay scripts read and change progression through this node.

signal progression_changed

const SAVE_PATH: String = "user://aetherion_progress.cfg"
const ELEMENT_NAMES: Array[String] = ProgressionRules.ELEMENT_NAMES
const WEAPON_COUNT: int = ProgressionRules.WEAPON_COUNT
const WEAPON_MAX_LEVEL: int = ProgressionRules.WEAPON_MAX_LEVEL

var save_path: String = SAVE_PATH
var soul_shards: int = 0
var unlocked_elements: Array[String] = ["flame", "frost"]
var equipped_elements: Array[String] = ["flame", "frost"]
var weapon_levels: Array[int] = [1, 1, 1, 1]
var active_element_slot: int = 0

func _ready() -> void:
	load_progression()

func reset_progression() -> void:
	soul_shards = 0
	unlocked_elements = ["flame", "frost"]
	equipped_elements = ["flame", "frost"]
	weapon_levels = [1, 1, 1, 1]
	active_element_slot = 0

func load_progression() -> void:
	reset_progression()
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		return
	soul_shards = maxi(0, int(config.get_value("progression", "soul_shards", 0)))
	var saved_unlocked: Array = config.get_value("progression", "unlocked_elements", ["flame", "frost"])
	unlocked_elements.clear()
	for element in saved_unlocked:
		var element_name := String(element)
		if ELEMENT_NAMES.has(element_name) and not unlocked_elements.has(element_name):
			unlocked_elements.append(element_name)
	if not unlocked_elements.has("flame"):
		unlocked_elements.push_front("flame")
	var saved_equipped: Array = config.get_value("progression", "equipped_elements", ["flame", "frost"])
	equipped_elements.clear()
	for element in saved_equipped:
		var element_name := String(element)
		if unlocked_elements.has(element_name) and not equipped_elements.has(element_name) and equipped_elements.size() < 2:
			equipped_elements.append(element_name)
	while equipped_elements.size() < 2:
		var fallback := "flame" if equipped_elements.is_empty() else "frost"
		if not unlocked_elements.has(fallback):
			fallback = unlocked_elements[0]
		equipped_elements.append(fallback)
	var saved_levels: Array = config.get_value("progression", "weapon_levels", [1, 1, 1, 1])
	for i in range(mini(saved_levels.size(), weapon_levels.size())):
		weapon_levels[i] = clampi(int(saved_levels[i]), 1, WEAPON_MAX_LEVEL)
	active_element_slot = clampi(int(config.get_value("progression", "active_element_slot", 0)), 0, 1)
	progression_changed.emit()

func save_progression() -> void:
	var config := ConfigFile.new()
	config.set_value("progression", "soul_shards", soul_shards)
	config.set_value("progression", "unlocked_elements", unlocked_elements)
	config.set_value("progression", "equipped_elements", equipped_elements)
	config.set_value("progression", "weapon_levels", weapon_levels)
	config.set_value("progression", "active_element_slot", active_element_slot)
	config.save(save_path)
	progression_changed.emit()

## Story reward hook: call this when Draeven discovers an elemental source.
func unlock_element(element_name: String) -> bool:
	if not ELEMENT_NAMES.has(element_name) or unlocked_elements.has(element_name):
		return false
	unlocked_elements.append(element_name)
	save_progression()
	return true

## Equip one of the two combat slots with an element already discovered.
func equip_element(slot: int, element_name: String) -> bool:
	if slot < 0 or slot > 1 or not unlocked_elements.has(element_name):
		return false
	if equipped_elements.size() > 1 and equipped_elements[1 - slot] == element_name:
		return false
	while equipped_elements.size() < 2:
		equipped_elements.append("flame")
	equipped_elements[slot] = element_name
	active_element_slot = slot
	save_progression()
	return true

func grant_soul_shards(amount: int) -> void:
	if amount <= 0:
		return
	soul_shards += amount
	save_progression()

func get_weapon_upgrade_cost(form: int) -> int:
	return 0 if weapon_levels[form] >= WEAPON_MAX_LEVEL else 3 + weapon_levels[form] * 2

## Upgrades one Soul Arms form; there is no character stat tree.
func upgrade_weapon(form: int) -> bool:
	if form < 0 or form >= weapon_levels.size():
		return false
	var cost := get_weapon_upgrade_cost(form)
	if cost == 0 or soul_shards < cost:
		return false
	soul_shards -= cost
	weapon_levels[form] += 1
	save_progression()
	return true
