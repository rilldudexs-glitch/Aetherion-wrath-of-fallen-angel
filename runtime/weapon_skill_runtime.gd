extends Node
signal weapon_skill_cast(weapon_id: String, skill_id: String, damage: float)
signal branch_selected(weapon_id: String, branch_id: String)
const WEAPONS_PATH := "res://data/weapons.json"
const EVOLUTION_PATH := "res://data/weapon-skill-evolution.json"
const SAVE_PATH := "user://weapon_skill_state.json"
var weapon_catalog: Dictionary = {}
var skill_catalog: Dictionary = {}
var evolution_catalog: Dictionary = {}
var selected_branches: Dictionary = {}
var cooldown_until: Dictionary = {}
func _ready() -> void:
	_load_catalog()
	_load_save()
func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
func _load_catalog() -> void:
	var parsed = _read_json(WEAPONS_PATH)
	for weapon in parsed.get("weapons", []): weapon_catalog[str(weapon.get("id", ""))] = weapon
	for skill in parsed.get("weapon_skills", []): skill_catalog[str(skill.get("id", ""))] = skill
	for entry in _read_json(EVOLUTION_PATH).get("weapons", []): evolution_catalog[str(entry.get("weapon_id", ""))] = entry
func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH): _save(); return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if parsed is Dictionary: selected_branches = parsed.get("selected_branches", {})
func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file: file.store_string(JSON.stringify({"selected_branches": selected_branches}))
func get_equipped_weapon_id() -> String:
	var equipment_id := str(LoadoutRuntime.equipped.get("weapon", ""))
	for weapon_id in weapon_catalog:
		if str(weapon_catalog[weapon_id].get("equipment_id", "")) == equipment_id: return str(weapon_id)
	return ""
func _track_for_weapon(weapon_id: String) -> String:
	var family_id := str(weapon_catalog.get(weapon_id, {}).get("family_id", ""))
	return "" if family_id.is_empty() else "mastery_" + family_id.trim_prefix("family_")
func get_branch_options(weapon_id: String) -> Array:
	var result: Array = []
	if not evolution_catalog.has(weapon_id): return result
	var mastery_level := MasteryRuntime.get_track_level(_track_for_weapon(weapon_id))
	for branch in evolution_catalog[weapon_id].get("branches", []):
		result.append({"id":str(branch.get("id","")),"name":str(branch.get("name","")),"mastery_required":int(branch.get("mastery_required",0)),"unlocked":mastery_level >= int(branch.get("mastery_required",0)),"selected":str(selected_branches.get(weapon_id,"")) == str(branch.get("id","")),"passive":branch.get("passive",{})})
	return result
func select_branch(weapon_id: String, branch_id: String) -> Dictionary:
	if weapon_id != get_equipped_weapon_id(): return {"ok":false,"reason":"Equip weapon yang sesuai terlebih dahulu."}
	if not evolution_catalog.has(weapon_id): return {"ok":false,"reason":"Weapon tidak memiliki jalur evolution."}
	for branch in evolution_catalog[weapon_id].get("branches", []):
		if str(branch.get("id","")) == branch_id:
			if MasteryRuntime.get_track_level(_track_for_weapon(weapon_id)) < int(branch.get("mastery_required",0)): return {"ok":false,"reason":"Weapon mastery belum cukup."}
			selected_branches[weapon_id] = branch_id
			_save()
			branch_selected.emit(weapon_id,branch_id)
			return {"ok":true,"branch":branch}
	return {"ok":false,"reason":"Branch tidak ditemukan."}
func get_selected_branch(weapon_id: String) -> Dictionary:
	for branch in evolution_catalog.get(weapon_id, {}).get("branches", []):
		if str(branch.get("id","")) == str(selected_branches.get(weapon_id,"")): return branch
	return {}
func get_selected_branch_passive() -> Dictionary:
	return get_selected_branch(get_equipped_weapon_id()).get("passive",{})
func get_equipped_skill_quote() -> Dictionary:
	var weapon_id := get_equipped_weapon_id()
	if weapon_id.is_empty(): return {"ok":false,"reason":"Weapon ini belum memiliki weapon skill."}
	var ids: Array = weapon_catalog[weapon_id].get("weapon_skill_ids",[])
	if ids.is_empty() or not skill_catalog.has(str(ids[0])): return {"ok":false,"reason":"Weapon skill belum tersedia."}
	var skill: Dictionary = skill_catalog[str(ids[0])]
	var branch: Dictionary = get_selected_branch(weapon_id)
	var modifier: Dictionary = branch.get("skill_modifier",{})
	var cooldown := float(skill.get("cooldown",8.0)) * float(modifier.get("cooldown_multiplier",1.0))
	var now := float(Time.get_ticks_msec()) / 1000.0
	return {"ok":true,"weapon_id":weapon_id,"skill_id":str(ids[0]),"name":str(skill.get("name",ids[0])),"energy_cost":int(skill.get("energy_cost",0)),"cooldown":cooldown,"cooldown_left":maxf(0.0,float(cooldown_until.get(str(ids[0]),0.0))-now),"damage_scale":float(skill.get("damage_scale",1.0)),"branch_bonus":float(modifier.get("damage_bonus",0.0))}
func cast_equipped_skill() -> Dictionary:
	var quote := get_equipped_skill_quote()
	if not bool(quote.get("ok",false)): return quote
	if float(quote.cooldown_left) > 0.0: return {"ok":false,"reason":"Weapon skill cooldown %.1fs." % float(quote.cooldown_left)}
	if LoadoutRuntime.energy < int(quote.energy_cost): return {"ok":false,"reason":"Energy tidak cukup."}
	var skill_id := str(quote.skill_id)
	LoadoutRuntime.energy -= int(quote.energy_cost)
	cooldown_until[skill_id] = float(Time.get_ticks_msec()) / 1000.0 + float(quote.cooldown)
	LoadoutRuntime._save()
	LoadoutRuntime.energy_changed.emit(LoadoutRuntime.energy,LoadoutRuntime.get_max_energy())
	var mastery_bonus := MasteryRuntime.get_equipped_weapon_effect("weapon_skill_damage") + MasteryRuntime.get_equipped_weapon_effect("skill_damage")
	var weapon_equipment := str(LoadoutRuntime.equipped.get("weapon",""))
	var awakening_multiplier := LoadoutRuntime.get_awakening_skill_damage_multiplier(weapon_equipment)
	var damage := float(ProgressionRuntime.get_melee_damage_bonus() + LoadoutRuntime.get_equipment_stat("power")) * float(quote.damage_scale) * (1.0 + mastery_bonus + float(quote.branch_bonus)) * awakening_multiplier
	weapon_skill_cast.emit(str(quote.weapon_id),skill_id,damage)
	return {"ok":true,"name":str(quote.name),"damage":damage,"skill_id":skill_id,"weapon_id":str(quote.weapon_id)}
