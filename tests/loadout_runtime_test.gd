extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var runtime: Variant = root.get_node_or_null("LoadoutRuntime")
	if runtime == null:
		_check(false, "LoadoutRuntime autoload is available.")
		quit(1)
		return

	var starter_id := "gear_wayfarer_blade"
	var rare_id := ""
	for item_id in runtime.equipment_catalog:
		if str(runtime.equipment_catalog[item_id].get("rarity", "")) in ["rare", "epic", "mythic"]:
			rare_id = str(item_id)
			break
	var enchant_id := str(runtime.enchantment_catalog.keys()[0]) if not runtime.enchantment_catalog.is_empty() else ""
	var gem_id := str(runtime.equipment_progression_catalog.get("sockets", {}).get("gem_ids", [""])[0])

	var invalid_save := {
		"owned_equipment": [starter_id, starter_id, "gear_missing", rare_id],
		"equipped": {
			"weapon": starter_id,
			"body": starter_id,
			"head": "gear_missing",
			"unknown_slot": rare_id
		},
		"unlocked_skills": ["skill_rising_arc", "skill_missing", "skill_rising_arc"],
		"energy": 999999,
		"upgrade_ranks": {starter_id: 999, "gear_missing": 5},
		"refinement_ranks": {starter_id: -8, "gear_missing": 4},
		"awakening_stages": {starter_id: 999, rare_id: 999},
		"enchantment_ranks": {
			starter_id: {enchant_id: 999, "enchant_missing": 3},
			"gear_missing": {enchant_id: 2}
		},
		"socketed_gems": {
			starter_id: [gem_id, "gem_missing"],
			rare_id: [gem_id, "gem_missing", gem_id]
		},
		"claimed_collection_rewards": ["collection_test", "collection_test", ""]
	}
	runtime._sanitize_loadout_state(invalid_save)

	_check(runtime.owned_equipment.size() == 2 and runtime.owned_equipment.has(starter_id) and runtime.owned_equipment.has(rare_id), "Owned equipment keeps known IDs and removes duplicates/unknown IDs.")
	_check(runtime.equipped.get("weapon", "") == starter_id and not runtime.equipped.has("body") and not runtime.equipped.has("unknown_slot"), "Equipped items must be owned and match their declared slot.")
	_check(runtime.unlocked_skills.size() == 1 and runtime.unlocked_skills.has("skill_rising_arc"), "Unlocked skills are filtered and deduplicated.")
	_check(runtime.energy == runtime.get_max_energy(), "Saved energy is clamped to the current maximum.")
	_check(int(runtime.upgrade_ranks.get(starter_id, -1)) == int(runtime.equipment_catalog[starter_id].get("upgrade_max", 0)) and not runtime.upgrade_ranks.has("gear_missing"), "Upgrade ranks are clamped and unknown equipment ranks are discarded.")
	_check(int(runtime.refinement_ranks.get(starter_id, -1)) == 0 and not runtime.refinement_ranks.has("gear_missing"), "Refinement ranks cannot be negative or reference unowned gear.")
	_check(int(runtime.awakening_stages.get(starter_id, -1)) == runtime._get_awakening_data().get("stages", []).size() and (not runtime.awakening_stages.has(rare_id) or str(runtime.equipment_catalog[rare_id].get("slot", "")) == "weapon"), "Awakening state is limited to owned weapons.")
	_check(not runtime.enchantment_ranks.has("gear_missing") and not runtime.enchantment_ranks.get(starter_id, {}).has("enchant_missing"), "Unknown enchantments and unowned gear enchantments are discarded.")
	_check(not runtime.socketed_gems.has(starter_id), "Gear without socket capacity cannot retain socketed gems.")
	_check(runtime.claimed_collection_rewards.size() == 1, "Claimed collection IDs are deduplicated and empty values are removed.")

	if failures == 0:
		print("LOADOUT_RUNTIME_TESTS: PASS")
		quit(0)
	else:
		push_error("LOADOUT_RUNTIME_TESTS: %d failure(s)." % failures)
		quit(1)

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)
