extends SceneTree

## Checks the progression save, data resources and collision layers.
## Run: godot --headless --path . --script res://tests/foundation_smoke.gd

var failures: int = 0

func check(condition: bool, label: String) -> void:
	if condition:
		print("ok   - ", label)
	else:
		failures += 1
		print("FAIL - ", label)

func _initialize() -> void:
	var save := root.get_node_or_null("SaveManager")
	check(save != null, "SaveManager autoload is registered")
	if save == null:
		quit(1)
		return

	# Save/load round trip on a temporary file, never the player's real save.
	save.save_path = "user://foundation_smoke_progress.cfg"
	save.reset_progression()
	save.grant_soul_shards(20)
	check(save.soul_shards == 20, "grant_soul_shards adds shards")
	check(save.unlock_element("storm"), "unlock_element unlocks a new element")
	check(not save.unlock_element("storm"), "unlock_element rejects duplicates")
	check(not save.unlock_element("not_an_element"), "unlock_element rejects unknown names")
	check(save.equip_element(1, "storm"), "equip_element equips an unlocked element")
	check(not save.equip_element(0, "storm"), "equip_element rejects the same element in both slots")
	check(save.upgrade_weapon(0), "upgrade_weapon spends shards and levels up")
	check(save.weapon_levels[0] == 2 and save.soul_shards == 20 - 5, "upgrade cost is 3 + level * 2")
	var shards_before: int = save.soul_shards
	save.load_progression()
	check(save.soul_shards == shards_before and save.weapon_levels[0] == 2, "progression survives save and reload")
	check(save.equipped_elements[1] == "storm", "equipped elements survive save and reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://foundation_smoke_progress.cfg"))
	save.reset_progression()

	# Data resources.
	for id in ProgressionRules.ELEMENT_NAMES:
		var element := load("res://resources/elements/%s.tres" % id) as ElementData
		check(element != null and element.element_id == id and element.radius > 0.0, "element resource '%s' loads" % id)
	var forms := 0
	for path in DirAccess.get_files_at("res://resources/weapons"):
		if path.ends_with(".tres"):
			var form := load("res://resources/weapons/" + path) as WeaponFormData
			check(form != null and form.damage_multiplier > 0.0, "weapon form '%s' loads" % path)
			forms += 1
	check(forms == ProgressionRules.WEAPON_COUNT, "one weapon form resource per Soul Arms form")

	# Collision layers on the real scenes.
	var player := (load("res://scenes/player/draeven.tscn") as PackedScene).instantiate() as CharacterBody3D
	var enemy := (load("res://scenes/enemies/ashen_raider.tscn") as PackedScene).instantiate() as CharacterBody3D
	check(player.collision_layer == PhysicsLayers.PLAYER, "player is on the player layer")
	check(player.collision_mask == (PhysicsLayers.WORLD | PhysicsLayers.ENEMY), "player collides with world and enemies")
	check(enemy.collision_layer == PhysicsLayers.ENEMY, "enemy is on the enemy layer")
	check(enemy.collision_mask == (PhysicsLayers.WORLD | PhysicsLayers.PLAYER | PhysicsLayers.ENEMY), "enemy collides with world, player and enemies")
	player.free()
	enemy.free()

	# Combat controller reads progression through SaveManager and uses the data resources.
	var scene := (load("res://scenes/world/regions/forsaken_outskirts.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene # combat VFX attach to the current scene
	await process_frame
	await process_frame
	var controller = scene.find_child("PlayerCombatController", true, false)
	check(controller != null, "PlayerCombatController is in the main scene")
	if controller != null:
		save.grant_soul_shards(7)
		check(controller.soul_shards == save.soul_shards, "controller.soul_shards mirrors SaveManager")
		check(controller.weapon_forms.size() == ProgressionRules.WEAPON_COUNT, "controller loaded all weapon forms")
		check(controller.get_current_weapon_upgrade_cost() == 5, "upgrade cost comes from SaveManager")
		save.reset_progression()

		# Attacks still hit enemies now that hit queries only look at the enemy layer.
		var player_body := scene.get_node("Draeven") as Node3D
		var raider := scene.get_node("FirstEncounterRaider") as Node3D
		raider.set_physics_process(false)
		raider.global_position = player_body.global_position + Vector3(0.0, 0.0, -1.1)
		var raider_combat = raider.get_node("CombatComponent")
		var start_health: float = raider_combat.current_health
		await physics_frame
		controller._perform_attack(false)
		for i in 30:
			await physics_frame
		check(raider_combat.current_health < start_health, "light attack damages an enemy on the enemy layer")
		var after_attack: float = raider_combat.current_health
		controller.soul_energy = 100.0
		controller.elemental_skill_timer = 0.0
		controller._cast_elemental_skill()
		check(raider_combat.current_health < after_attack, "elemental skill damages an enemy in range")
	scene.queue_free()
	await process_frame

	print("FOUNDATION SMOKE ", "PASSED" if failures == 0 else "FAILED (%d)" % failures)
	quit(1 if failures > 0 else 0)
