extends Node3D

var player: CharacterBody3D
var camera: Camera3D
var camera_rig: Node3D
var joystick_base: Panel
var joystick_knob: Panel
var joystick_vector := Vector2.ZERO
var joystick_active := false
var enemy: CharacterBody3D
var player_visual: Node3D
var enemy_visual: Node3D
var boss_hp_label: Label
var zone_label: Label
var boss_active := false
var boss_phase := 1
var boss_phase_transitioned := false
var boss_attack_pattern := 0
var boss_pattern_timer := 0.0
var boss_windup := 0.0
var boss_phase_banner_timer := 0.0
var camera_shake_timer := 0.0
var camera_shake_strength := 0.0
var skill_synergy_timer := 0.0
var counter_synergy_timer := 0.0
var enemy_strafe_timer := 0.0
var enemy_strafe_sign := 1.0
var enemy_attack_style := 0
var boss_reward_claimed := false
var dungeon_active := false
var dungeon_wave := 0
var dungeon_total_waves := 3
var player_arm: Node3D
var player_left_leg: Node3D
var player_right_leg: Node3D
var player_torso: Node3D
var enemy_arm: Node3D
var sword: MeshInstance3D
var status_label: Label
var health_label: Label
var quest_tracker_label: Label
var inventory_panel: PanelContainer
var inventory_text: Label
var attribute_text: Label
var loadout_text: Label
var equipment_list_container: VBoxContainer
var equipment_preview_text: Label
var equipment_action_button: Button
var inventory_panel_open := false
var talk_button: Button
var npc_panel: PanelContainer
var npc_dialogue_label: Label
var npc_quest_list: VBoxContainer
var mira_world_position := Vector3(3.0, 0.0, 12.0)
var npc_panel_open := false
var touch_dirs := {"up": false, "down": false, "left": false, "right": false}
var attack_requested := false
var dodge_requested := false
var attack_key_was_down := false
var heavy_requested := false
var skill_requested := false
var parry_key_was_down := false
var ultimate_key_was_down := false
var parry_requested := false
var ultimate_requested := false
var guard_timer := 0.0
var perfect_dodge_ready := false
var enemy_stagger_timer := 0.0
var boss_stagger_timer := 0.0
var enemy_break_gauge := 0.0
var boss_break_gauge := 0.0
var ultimate_meter := 0.0
var combat_state_label: Label
var skill_key_was_down := false
var heavy_key_was_down := false
var heavy_charge := 0.0
var heavy_charge_ready := false
var heavy_touch_charging := false
var attack_buffer_timer := 0.0
var dodge_buffer_timer := 0.0
var parry_buffer_timer := 0.0
var parry_anim := 0.0
var dodge_counter_timer := 0.0
var weapon_swap_cooldown := 0.0
var current_weapon_family := "blade"
var combo_step := 0
var combo_window := 0.0
var enemy_hit_stun := 0.0
var dodge_key_was_down := false
var jump_requested := false
var player_hp := 100.0
var cached_max_health := 100
var enemy_hp := 60.0
var boss_max_hp := 420.0
var attack_cooldown := 0.0
var attack_anim := 0.0
var attack_anim_total := 0.24
var attack_style := 0
var dodge_timer := 0.0
var enemy_attack_timer := 0.0
var enemy_windup := 0.0
var enemy_recovery := 0.0
var enemy_defeated := false
var elapsed := 0.0
const MOVE_SPEED := 5.2
const JUMP_VELOCITY := 5.0
const GRAVITY := 14.0
const PLAYER_ATTACK_RANGE := 2.35
const PLAYER_ATTACK_DAMAGE := 20.0
const ENEMY_ATTACK_RANGE := 1.65

func _ready() -> void:
	_build_world()
	_build_player()
	_build_enemy()
	_build_hud()

func _build_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.72, 0.82)
	env.ambient_light_energy = 0.7
	environment.environment = env
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = false
	add_child(sun)

	var ground := StaticBody3D.new()
	ground.name = "TrainingGround"
	var ground_mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(150, 1, 150)
	ground_mesh.mesh = plane
	ground_mesh.material_override = _material(Color(0.25, 0.42, 0.25))
	ground.add_child(ground_mesh)
	var ground_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = plane.size
	ground_shape.shape = box
	ground.add_child(ground_shape)
	ground.position.y = -0.5
	add_child(ground)

	_add_block(Vector3(0, 1, -12), Vector3(8, 2, 2), Color(0.42, 0.46, 0.52))
	_add_block(Vector3(-10, 1.2, -7), Vector3(3, 2.4, 3), Color(0.52, 0.39, 0.25))
	_add_block(Vector3(10, 0.8, -9), Vector3(4, 1.6, 4), Color(0.48, 0.48, 0.43))
	_add_hearthstead_village()
	_add_marker(Vector3(0, 0.1, -20), "OLD WATCHFIELD")
	_add_dungeon_arena()

func _add_hearthstead_village() -> void:
	_add_marker(Vector3(0, 0.12, 18), "HEARTHSTEAD — STARTER VILLAGE")
	_add_block(Vector3(0, 0.03, 4), Vector3(5, 0.06, 42), Color(0.52, 0.44, 0.31))
	_add_village_house(Vector3(-9, 0, 15), Color(0.68, 0.48, 0.31))
	_add_village_house(Vector3(9, 0, 18), Color(0.55, 0.42, 0.32))
	_add_village_house(Vector3(-12, 0, 31), Color(0.62, 0.52, 0.38))
	for point in [Vector3(-19, 0, 8), Vector3(19, 0, 9), Vector3(-21, 0, 23), Vector3(21, 0, 27), Vector3(-18, 0, 39), Vector3(17, 0, 42), Vector3(-28, 0, 31), Vector3(29, 0, 16)]:
		_add_tree(point)
	_add_hearthstead_guide()

func _add_hearthstead_guide() -> void:
	var mira := Node3D.new()
	mira.name = "MiraFrontierGuide"
	mira.position = mira_world_position
	add_child(mira)
	_build_humanoid(mira, Color(0.24, 0.48, 0.42), Color(0.91, 0.76, 0.38), true)
	var name_tag := Label3D.new()
	name_tag.text = "MIRA  •  FRONTIER GUIDE"
	name_tag.position = Vector3(0, 2.55, 0)
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_tag.font_size = 28
	mira.add_child(name_tag)
	_add_marker(mira_world_position + Vector3(0, 0.08, 0), "QUEST GUIDE")

func _add_village_house(at: Vector3, wall_color: Color) -> void:
	_add_block(at + Vector3(0, 1.25, 0), Vector3(6, 2.5, 5), wall_color)
	_add_block(at + Vector3(0, 2.85, 0), Vector3(6.8, 0.7, 5.8), Color(0.31, 0.22, 0.2))
	_add_block(at + Vector3(0, 0.8, -2.56), Vector3(1.2, 1.6, 0.12), Color(0.25, 0.17, 0.12))

func _add_tree(at: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 2.2
	trunk.mesh = trunk_mesh
	trunk.material_override = _material(Color(0.3, 0.2, 0.12))
	trunk.position = at + Vector3(0, 1.1, 0)
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.35
	crown_mesh.height = 2.5
	crown.mesh = crown_mesh
	crown.material_override = _material(Color(0.18, 0.42, 0.2))
	crown.position = at + Vector3(0, 2.55, 0)
	add_child(crown)

func _add_dungeon_arena() -> void:
	_add_block(Vector3(0, 0.1, -38), Vector3(20, 0.2, 28), Color(0.24, 0.25, 0.29))
	_add_block(Vector3(-10, 2.5, -38), Vector3(1, 5, 28), Color(0.31, 0.32, 0.37))
	_add_block(Vector3(10, 2.5, -38), Vector3(1, 5, 28), Color(0.31, 0.32, 0.37))
	_add_block(Vector3(0, 2.5, -52), Vector3(20, 5, 1), Color(0.31, 0.32, 0.37))
	_add_block(Vector3(-6, 0.8, -48), Vector3(2, 1.6, 2), Color(0.42, 0.39, 0.31))
	_add_block(Vector3(6, 0.8, -48), Vector3(2, 1.6, 2), Color(0.42, 0.39, 0.31))
	_add_marker(Vector3(0, 0.15, -27), "QUIET SHRINE — DUNGEON")

func _material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	return material

func _add_block(at: Vector3, dimensions: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material(tint)
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _add_marker(at: Vector3, caption: String) -> void:
	var marker := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.8
	mesh.bottom_radius = 0.8
	mesh.height = 0.18
	marker.mesh = mesh
	marker.material_override = _material(Color(0.95, 0.72, 0.24))
	marker.position = at
	add_child(marker)
	var label := Label3D.new()
	label.text = caption
	label.position = at + Vector3(0, 1.5, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 32
	add_child(label)

func _make_capsule(parent: Node3D, at: Vector3, radius: float, height: float, tint: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material(tint)
	mesh_instance.position = at
	parent.add_child(mesh_instance)
	return mesh_instance

func _build_humanoid(parent: Node3D, main_color: Color, accent: Color, enemy_style: bool) -> Node3D:
	var visual := Node3D.new()
	parent.add_child(visual)
	_make_capsule(visual, Vector3(0, 1.05, 0), 0.34, 0.95, main_color)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.27
	head_mesh.height = 0.54
	head.mesh = head_mesh
	head.position = Vector3(0, 1.78, 0)
	head.material_override = _material(Color(0.91, 0.72, 0.58) if not enemy_style else Color(0.38, 0.47, 0.34))
	visual.add_child(head)
	var hair := MeshInstance3D.new()
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.285
	hair_mesh.height = 0.32
	hair.mesh = hair_mesh
	hair.position = Vector3(0, 1.98, -0.025)
	hair.material_override = _material(accent)
	visual.add_child(hair)
	var left_leg := Node3D.new()
	left_leg.name = "LeftLeg"
	left_leg.position = Vector3(-0.16, 0.72, 0)
	visual.add_child(left_leg)
	_make_capsule(left_leg, Vector3(0, -0.34, 0), 0.13, 0.72, Color(0.12, 0.15, 0.22))
	var right_leg := Node3D.new()
	right_leg.name = "RightLeg"
	right_leg.position = Vector3(0.16, 0.72, 0)
	visual.add_child(right_leg)
	_make_capsule(right_leg, Vector3(0, -0.34, 0), 0.13, 0.72, Color(0.12, 0.15, 0.22))
	var left_arm := _make_capsule(visual, Vector3(-0.43, 1.1, 0), 0.12, 0.72, accent)
	left_arm.rotation.z = -0.18
	var arm_pivot := Node3D.new()
	arm_pivot.name = "WeaponArmPivot"
	arm_pivot.position = Vector3(0.43, 1.42, 0)
	visual.add_child(arm_pivot)
	_make_capsule(arm_pivot, Vector3(0, -0.28, 0), 0.12, 0.68, accent)
	if not enemy_style:
		var blade := MeshInstance3D.new()
		var blade_mesh := BoxMesh.new()
		blade_mesh.size = Vector3(0.09, 0.78, 0.16)
		blade.mesh = blade_mesh
		blade.position = Vector3(0.03, -0.56, -0.16)
		blade.rotation.x = -0.22
		blade.material_override = _material(Color(0.72, 0.83, 0.92))
		arm_pivot.add_child(blade)
		var grip := MeshInstance3D.new()
		var grip_mesh := BoxMesh.new()
		grip_mesh.size = Vector3(0.2, 0.07, 0.12)
		grip.mesh = grip_mesh
		grip.position = Vector3(0.02, -0.22, -0.03)
		grip.material_override = _material(Color(0.48, 0.27, 0.13))
		arm_pivot.add_child(grip)
	else:
		_make_capsule(arm_pivot, Vector3(0, -0.3, -0.04), 0.13, 0.7, accent)
	return arm_pivot

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.1, 3)
	var collider := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.36
	capsule_shape.height = 1.9
	collider.shape = capsule_shape
	player.add_child(collider)
	player_visual = _build_humanoid(player, Color(0.16, 0.38, 0.72), Color(0.88, 0.88, 0.94), false)
	player_arm = player_visual.get_node("WeaponArmPivot")
	player_left_leg = player_visual.get_node("LeftLeg")
	player_right_leg = player_visual.get_node("RightLeg")
	player_torso = player_visual
	add_child(player)

	camera_rig = Node3D.new()
	camera_rig.name = "CameraRig"
	camera_rig.global_position = player.global_position
	add_child(camera_rig)
	camera = Camera3D.new()
	camera.name = "FollowCamera"
	camera.position = Vector3(0, 4.6, 8.2)
	camera.current = true
	camera_rig.add_child(camera)
	camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)

func _build_enemy() -> void:
	enemy = CharacterBody3D.new()
	enemy.name = "ShrineGuardian"
	enemy.position = Vector3(2.5, 1.0, -18.0)
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.8
	collider.shape = shape
	enemy.add_child(collider)
	enemy_visual = _build_humanoid(enemy, Color(0.31, 0.39, 0.25), Color(0.62, 0.69, 0.43), true)
	enemy_arm = enemy_visual.get_child(enemy_visual.get_child_count() - 1)
	add_child(enemy)
	var tag := Label3D.new()
	tag.text = "FIELD STALKER  •  LV.1"
	tag.position = Vector3(0, 2.5, 0)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 24
	enemy.add_child(tag)

func _physics_process(delta: float) -> void:
	elapsed += delta
	if player == null or camera == null:
		return
	_update_player(delta)
	_update_enemy(delta)
	_update_camera(delta)
	_update_visual_animation()
	_update_hud()

func _update_player(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	combo_window = maxf(0.0, combo_window - delta)
	if combo_window <= 0.0:
		combo_step = 0
	attack_anim = maxf(0.0, attack_anim - delta)
	parry_anim = maxf(0.0, parry_anim - delta)
	attack_buffer_timer = maxf(0.0, attack_buffer_timer - delta)
	dodge_buffer_timer = maxf(0.0, dodge_buffer_timer - delta)
	parry_buffer_timer = maxf(0.0, parry_buffer_timer - delta)
	dodge_timer = maxf(0.0, dodge_timer - delta)
	guard_timer = maxf(0.0, guard_timer - delta)
	dodge_counter_timer = maxf(0.0, dodge_counter_timer - delta)
	weapon_swap_cooldown = maxf(0.0, weapon_swap_cooldown - delta)
	enemy_stagger_timer = maxf(0.0, enemy_stagger_timer - delta)
	boss_stagger_timer = maxf(0.0, boss_stagger_timer - delta)
	boss_phase_banner_timer = maxf(0.0, boss_phase_banner_timer - delta)
	camera_shake_timer = maxf(0.0, camera_shake_timer - delta)
	skill_synergy_timer = maxf(0.0, skill_synergy_timer - delta)
	counter_synergy_timer = maxf(0.0, counter_synergy_timer - delta)
	enemy_strafe_timer = maxf(0.0, enemy_strafe_timer - delta)
	var input_vector := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	input_vector += joystick_vector
	input_vector = input_vector.limit_length(1.0)
	var forward := -camera.global_basis.z
	var right := camera.global_basis.x
	forward.y = 0
	right.y = 0
	var direction := (right.normalized() * input_vector.x + forward.normalized() * -input_vector.y).normalized()
	if direction.length() > 0.05:
		player.velocity.x = direction.x * MOVE_SPEED
		player.velocity.z = direction.z * MOVE_SPEED
		player.rotation.y = atan2(-direction.x, -direction.z)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, MOVE_SPEED * 7.0 * delta)
		player.velocity.z = move_toward(player.velocity.z, 0.0, MOVE_SPEED * 7.0 * delta)
	if not player.is_on_floor():
		player.velocity.y -= GRAVITY * delta
	elif jump_requested or Input.is_action_just_pressed("ui_accept"):
		player.velocity.y = JUMP_VELOCITY
	jump_requested = false
	var dodge_key_down := Input.is_key_pressed(KEY_SHIFT)
	if dodge_requested or (dodge_key_down and not dodge_key_was_down):
		_start_dodge(direction)
	dodge_key_was_down = dodge_key_down
	dodge_requested = false
	var attack_key_down := Input.is_key_pressed(KEY_J)
	if attack_requested or (attack_key_down and not attack_key_was_down):
		_try_player_attack()
	attack_key_was_down = attack_key_down
	attack_requested = false
	var parry_key_down := Input.is_key_pressed(KEY_G)
	if parry_requested or (parry_key_down and not parry_key_was_down):
		_start_parry()
	parry_key_was_down = parry_key_down
	parry_requested = false
	var ultimate_key_down := Input.is_key_pressed(KEY_L)
	if ultimate_requested or (ultimate_key_down and not ultimate_key_was_down):
		_try_ultimate()
	ultimate_key_was_down = ultimate_key_down
	ultimate_requested = false
	var heavy_key_down := Input.is_key_pressed(KEY_K)
	if heavy_key_down or heavy_touch_charging:
		heavy_charge = minf(1.25, heavy_charge + delta)
		if heavy_charge >= 0.65 and not heavy_charge_ready:
			heavy_charge_ready = true
			status_label.text = "HEAVY CHARGED — release to strike"
	elif heavy_key_was_down:
		_try_heavy_attack(heavy_charge)
		heavy_charge = 0.0
		heavy_charge_ready = false
	if heavy_requested:
		_try_heavy_attack(heavy_charge)
		heavy_charge = 0.0
		heavy_charge_ready = false
	heavy_key_was_down = heavy_key_down
	heavy_requested = false
	_process_combat_buffers(direction)
	player.move_and_slide()
	if player_hp <= 0:
		player_hp = float(ProgressionRuntime.get_max_health())
		if dungeon_active:
			dungeon_active = false
			boss_active = false
			boss_hp_label.visible = false
			enemy_defeated = false
			enemy_hp = 60.0
			enemy.scale = Vector3.ONE
			enemy.global_position = Vector3(2.5, 1.0, -18.0)
			enemy.visible = true
			status_label.text = "Dungeon failed. Returned to Greenwake."
		else:
			status_label.text = "You recovered at the training field."
		player.global_position = Vector3(0, 1.1, 3)
		GameEvents.publish("player", "training_recovered")

func _start_dodge(direction: Vector3) -> void:
	if dodge_timer > 0.0:
		return
	if attack_anim > 0.0:
		if attack_anim > attack_anim_total * 0.42:
			dodge_buffer_timer = 0.22
			return
		attack_anim = 0.0
		attack_cooldown = minf(attack_cooldown, 0.12)
		combo_window = maxf(combo_window, 0.28)
	dodge_timer = 0.38
	perfect_dodge_ready = (enemy_windup > 0.0 and enemy_windup <= 0.3) or (boss_windup > 0.0 and boss_windup <= 0.3)
	var dodge_direction := direction
	if dodge_direction.length() < 0.1:
		dodge_direction = -player.global_basis.z
	player.velocity.x = dodge_direction.x * 10.0
	player.velocity.z = dodge_direction.z * 10.0

func _get_weapon_profile() -> Dictionary:
	var equipped_id := str(LoadoutRuntime.equipped.get("weapon", "gear_wayfarer_blade"))
	match equipped_id:
		"gear_emberwatch_edge":
			return {"family": "greatblade", "chain": 2, "damage": [27.0, 39.0], "cooldown": 0.38, "window": 1.05, "reach": 2.75, "break": [18.0, 27.0], "heavy": 52.0, "heavy_break": 48.0, "heavy_reach": 3.0}
		"gear_ridge_polearm":
			return {"family": "polearm", "chain": 3, "damage": [19.0, 22.0, 34.0], "cooldown": 0.29, "window": 0.94, "reach": 3.15, "break": [11.0, 14.0, 23.0], "heavy": 39.0, "heavy_break": 32.0, "heavy_reach": 3.8}
		_:
			return {"family": "blade", "chain": 3, "damage": [20.0, 23.0, 30.0], "cooldown": 0.24, "window": 0.88, "reach": 2.35, "break": [9.0, 13.0, 18.0], "heavy": 36.0, "heavy_break": 28.0, "heavy_reach": 2.65}

func _try_player_attack() -> void:
	if weapon_swap_cooldown > 0.0:
		return
	if dodge_timer > 0.0 or parry_anim > 0.0 or guard_timer > 0.0:
		attack_buffer_timer = 0.5
		return
	if attack_cooldown > 0.0:
		attack_buffer_timer = 0.5
		return
	var profile := _get_weapon_profile()
	var chain_length := int(profile.get("chain", 3))
	if combo_window <= 0.0:
		combo_step = 0
	combo_step = mini(combo_step + 1, chain_length)
	combo_window = float(profile.get("window", 0.88))
	attack_cooldown = float(profile.get("cooldown", 0.24))
	attack_anim = 0.27 if str(profile.family) == "greatblade" else 0.24
	attack_anim_total = attack_anim
	attack_style = combo_step
	var airborne := not player.is_on_floor()
	var damage: float = float(profile.damage[combo_step - 1])
	var break_power: float = float((profile.get("break", []) as Array)[combo_step - 1])
	var synergy_finisher := false
	if skill_synergy_timer > 0.0 and combo_step == chain_length:
		damage *= 1.18
		break_power *= 1.15
		skill_synergy_timer = 0.0
		synergy_finisher = true
	var reach := float(profile.reach)
	if airborne:
		damage *= 1.25
		break_power *= 1.15
		reach += 0.2
		attack_style = 5
	var counter_bonus := 1.0
	if dodge_counter_timer > 0.0:
		counter_bonus = 1.35
		dodge_counter_timer = 0.0
	var mastery_bonus := MasteryRuntime.get_equipped_weapon_effect("light_damage")
	var branch_passive := WeaponSkillRuntime.get_selected_branch_passive()
	if str(branch_passive.get("effect", "")) == "light_damage":
		mastery_bonus += float(branch_passive.get("value", 0.0))
	_apply_player_hit(damage * (1.0 + mastery_bonus) * counter_bonus, 2.0 + float(combo_step) * 0.35, break_power * counter_bonus, reach)
	if combo_step == chain_length and not airborne and str(profile.family) != "greatblade":
		if enemy != null and not enemy_defeated and enemy.global_position.distance_to(player.global_position) <= reach + 0.3:
			enemy.velocity.y = maxf(enemy.velocity.y, 3.0)
			enemy_hit_stun = maxf(enemy_hit_stun, 0.38)
	status_label.text = "%s combo %d/%d%s%s" % [str(profile.family).capitalize(), combo_step, chain_length, " • dodge counter" if counter_bonus > 1.0 else "", " • SKILL SYNERGY" if synergy_finisher else ""]

func _try_heavy_attack(charge_seconds: float = 0.0) -> void:
	if weapon_swap_cooldown > 0.0:
		return
	if attack_cooldown > 0.0:
		status_label.text = "Heavy queued — finish the current move first."
		return
	combo_step = 0
	combo_window = 0.0
	var profile := _get_weapon_profile()
	var charge_scale := 1.0 + clampf(charge_seconds / 1.25, 0.0, 1.0) * 0.65
	attack_cooldown = 0.88 if charge_seconds >= 0.65 else 0.72
	attack_anim = 0.48
	attack_anim_total = 0.48
	attack_style = 4
	var heavy_bonus := MasteryRuntime.get_equipped_weapon_effect("heavy_damage")
	var branch_passive := WeaponSkillRuntime.get_selected_branch_passive()
	if str(branch_passive.get("effect", "")) == "heavy_damage":
		heavy_bonus += float(branch_passive.get("value", 0.0))
	var damage := float(profile.heavy) * charge_scale
	var break_power := float(profile.heavy_break) * charge_scale
	var counter_synergy := counter_synergy_timer > 0.0
	if counter_synergy_timer > 0.0:
		damage *= 1.2
		break_power *= 1.2
		counter_synergy_timer = 0.0
	var counter_scale := 1.0
	if dodge_counter_timer > 0.0:
		counter_scale = 1.2
		dodge_counter_timer = 0.0
	_apply_player_hit(damage * (1.0 + heavy_bonus) * counter_scale, 4.8, break_power * counter_scale, float(profile.heavy_reach))
	status_label.text = "%s heavy%s%s" % [str(profile.family).capitalize(), " • charged" if charge_seconds >= 0.65 else "", " • COUNTER SYNERGY" if counter_synergy else ""]
 
func _cycle_weapon() -> void:
	if attack_anim > 0.0 or dodge_timer > 0.0 or weapon_swap_cooldown > 0.0:
		status_label.text = "Weapon swap: finish current action first."
		return
	var candidates: Array[String] = []
	for item_value in LoadoutRuntime.owned_equipment:
		var item_id := str(item_value)
		var definition: Dictionary = LoadoutRuntime.equipment_catalog.get(item_id, {})
		if str(definition.get("slot", "")) == "weapon" and ProgressionRuntime.level >= int(definition.get("level_requirement", 1)):
			candidates.append(item_id)
	candidates.sort()
	if candidates.size() < 2:
		status_label.text = "No second weapon owned yet."
		return
	var current := str(LoadoutRuntime.equipped.get("weapon", ""))
	var index := candidates.find(current)
	var next_id := candidates[(index + 1) % candidates.size()]
	if LoadoutRuntime.equip(next_id):
		weapon_swap_cooldown = 0.32
		attack_anim = 0.22
		attack_anim_total = 0.22
		attack_style = 6
		combo_step = 0
		combo_window = 0.0
		status_label.text = "Weapon equipped: %s" % str(LoadoutRuntime.equipment_catalog[next_id].get("name", next_id))

func _apply_player_hit(damage: float, knockback: float, break_power: float = 10.0, reach: float = PLAYER_ATTACK_RANGE, includes_melee_bonus: bool = false) -> void:
	if enemy_defeated:
		return
	var offset := enemy.global_position - player.global_position
	var distance := offset.length()
	var facing := -player.global_basis.z
	if distance <= reach + 0.15 and distance > 0.01 and facing.dot(offset.normalized()) > 0.1:
		var final_damage: float = damage if includes_melee_bonus else damage + ProgressionRuntime.get_melee_damage_bonus()
		enemy_hp = maxf(0.0, enemy_hp - final_damage)
		var critical_feedback := attack_style == 4 or attack_style == 6 or (combo_step >= int(_get_weapon_profile().get("chain", 3)) and combo_step > 0)
		CombatFeedbackRuntime.show_damage(get_tree().current_scene as Node3D, enemy.global_position + Vector3(0, 2.15, 0), roundi(final_damage), critical_feedback)
		CombatFeedbackRuntime.spawn_impact(get_tree().current_scene as Node3D, enemy.global_position + Vector3(0, 0.95, 0), critical_feedback)
		_trigger_camera_shake(0.075 if boss_active or critical_feedback else 0.035)
		ultimate_meter = minf(100.0, ultimate_meter + 8.0)
		if boss_active:
			boss_break_gauge += break_power
			if boss_break_gauge >= 130.0:
				boss_break_gauge = 0.0
				boss_stagger_timer = 1.15
				boss_windup = 0.0
				status_label.text = "GUARDIAN BROKEN — punish window!"
		else:
			enemy_break_gauge += break_power
			if enemy_break_gauge >= 50.0:
				enemy_break_gauge = 0.0
				enemy_stagger_timer = 1.0
				enemy_windup = 0.0
				status_label.text = "ENEMY STAGGERED — follow up!"
		enemy.velocity = -facing * knockback
		enemy_hit_stun = 0.28
		if enemy_hp <= 0.0:
			if boss_active:
				_defeat_boss()
			else:
				_defeat_enemy()

func _trigger_camera_shake(strength: float) -> void:
	camera_shake_timer = maxf(camera_shake_timer, 0.16)
	camera_shake_strength = maxf(camera_shake_strength, strength)

func _start_dungeon() -> void:
	if dungeon_active or boss_active:
		status_label.text = "You are already inside the dungeon."
		return
	dungeon_active = true
	dungeon_wave = 1
	boss_active = false
	boss_phase = 1
	boss_phase_transitioned = false
	boss_reward_claimed = false
	enemy_defeated = false
	enemy_hp = 60.0
	enemy.scale = Vector3.ONE
	enemy.global_position = Vector3(0, 1.0, -39.5)
	enemy.visible = true
	enemy.set_physics_process(true)
	player.global_position = Vector3(0, 1.1, -29.0)
	player.velocity = Vector3.ZERO
	status_label.text = "QUIET SHRINE — Wave 1 / 3"

func _advance_dungeon_wave() -> void:
	if not dungeon_active:
		return
	dungeon_wave += 1
	if dungeon_wave > dungeon_total_waves:
		boss_active = true
		boss_phase = 1
		boss_phase_transitioned = false
		enemy_defeated = false
		enemy_hp = boss_max_hp
		enemy.scale = Vector3(1.45, 1.45, 1.45)
		enemy.global_position = Vector3(0, 1.0, -39.5)
		enemy.visible = true
		enemy.set_physics_process(true)
		boss_pattern_timer = 1.0
		boss_windup = 0.0
		boss_phase_banner_timer = 0.0
		boss_hp_label.visible = true
		status_label.text = "BOSS ROOM — SHRINE GUARDIAN"
		_update_boss_hp_label()
		return
	enemy_defeated = false
	var wave_health := 60.0 + float(dungeon_wave - 1) * 15.0
	if dungeon_wave == 3:
		wave_health *= 1.35
		enemy.scale = Vector3(1.12, 1.12, 1.12)
		status_label.text = "ELITE FIELD STALKER — final wave!"
	else:
		enemy.scale = Vector3.ONE
	enemy_hp = wave_health
	enemy.global_position = Vector3(0, 1.0, -39.5)
	enemy.visible = true
	enemy.set_physics_process(true)
	if dungeon_wave == 3:
		status_label.text = "ELITE FIELD STALKER — Wave 3 / %d" % dungeon_total_waves
	else:
		status_label.text = "QUIET SHRINE — Wave %d / %d" % [dungeon_wave, dungeon_total_waves]

func _update_boss_ai(delta: float) -> void:
	if boss_phase == 1 and enemy_hp <= boss_max_hp * 0.66:
		_enter_boss_phase(2)
	elif boss_phase == 2 and enemy_hp <= boss_max_hp * 0.32:
		_enter_boss_phase(3)
	var offset := player.global_position - enemy.global_position
	var distance := offset.length()
	if distance > 0.05:
		enemy.rotation.y = atan2(-offset.normalized().x, -offset.normalized().z)
	boss_pattern_timer = maxf(0.0, boss_pattern_timer - delta)
	if boss_windup > 0.0:
		boss_windup = maxf(0.0, boss_windup - delta)
		if boss_windup <= 0.0:
			var attack_range: float = [3.6, 5.2, 6.4][boss_attack_pattern]
			if guard_timer > 0.0 and distance <= ENEMY_ATTACK_RANGE + 0.3:
				guard_timer = 0.0
				boss_stagger_timer = 1.35
				ultimate_meter = minf(100.0, ultimate_meter + 35.0)
				counter_synergy_timer = 2.0
				status_label.text = "BOSS PARRIED! Major punish window."
			elif distance <= attack_range and dodge_timer <= 0.0:
				var base_damage: float = [18.0, 22.0, 27.0][boss_attack_pattern]
				var phase_scale := 1.0 + float(boss_phase - 1) * 0.16
				player_hp = maxf(0.0, player_hp - ProgressionRuntime.get_incoming_damage(base_damage * phase_scale))
				var attack_name: String = ["slam", "sweep", "rush"][boss_attack_pattern]
				status_label.text = "Guardian %s connected!" % attack_name
			elif perfect_dodge_ready:
				perfect_dodge_ready = false
				boss_stagger_timer = 0.55
				ultimate_meter = minf(100.0, ultimate_meter + 25.0)
				dodge_counter_timer = 0.72
				counter_synergy_timer = 2.0
				status_label.text = "PERFECT DODGE! Guardian exposed — counter ready."
			else:
				status_label.text = "Guardian attack missed."
			boss_pattern_timer = [1.15, 0.92, 0.72][boss_phase - 1]
	elif boss_pattern_timer <= 0.0 and boss_stagger_timer <= 0.0 and boss_phase_banner_timer <= 0.0:
		boss_attack_pattern = (boss_attack_pattern + 1) % 3
		boss_windup = [0.92, 0.76, 0.62][boss_phase - 1]
		status_label.text = "GUARDIAN PHASE %d: %s — DODGE!" % [boss_phase, ["HEAVY SLAM", "WIDE SWEEP", "RUSH STRIKE"][boss_attack_pattern]]
	var desired_speed: float = [1.8, 2.35, 2.9][boss_phase - 1]
	if boss_stagger_timer > 0.0 or boss_phase_banner_timer > 0.0:
		enemy.velocity.x = move_toward(enemy.velocity.x, 0.0, 16.0 * delta)
		enemy.velocity.z = move_toward(enemy.velocity.z, 0.0, 16.0 * delta)
	elif distance > 2.5 and boss_windup <= 0.0:
		var direction := offset.normalized()
		var approach_speed: float = desired_speed * (1.45 if boss_attack_pattern == 2 else 1.0)
		enemy.velocity.x = direction.x * approach_speed
		enemy.velocity.z = direction.z * approach_speed
	else:
		enemy.velocity.x = move_toward(enemy.velocity.x, 0.0, 10.0 * delta)
		enemy.velocity.z = move_toward(enemy.velocity.z, 0.0, 10.0 * delta)
	enemy.velocity.y -= GRAVITY * delta
	enemy.move_and_slide()
	_update_boss_hp_label()

func _enter_boss_phase(next_phase: int) -> void:
	boss_phase = clampi(next_phase, 1, 3)
	boss_phase_banner_timer = 2.0
	boss_windup = 0.0
	boss_pattern_timer = 1.35
	boss_stagger_timer = 0.0
	boss_attack_pattern = (boss_attack_pattern + 1) % 3
	status_label.text = "GUARDIAN ENRAGED — PHASE %d" % boss_phase
	_update_boss_hp_label()

func _update_boss_hp_label() -> void:
	if boss_hp_label != null:
		boss_hp_label.text = "SHRINE GUARDIAN  •  PHASE %d  •  HP %d / %d" % [boss_phase, int(enemy_hp), int(boss_max_hp)]

func _defeat_boss() -> void:
	if boss_reward_claimed:
		return
	boss_reward_claimed = true
	enemy_defeated = true
	enemy.visible = false
	enemy.set_physics_process(false)
	boss_hp_label.visible = false
	boss_active = false
	ProgressionRuntime.award_boss_clear("boss_shrine_guardian")
	MasteryRuntime.award_boss_clear("boss_shrine_guardian")
	status_label.text = "Shrine Guardian defeated! First-clear rewards claimed."
	await get_tree().create_timer(4.0).timeout
	if dungeon_active:
		dungeon_active = false
		player.global_position = Vector3(0, 1.1, 3)
		status_label.text = "Quiet Shrine cleared! Returned to Greenwake."
	enemy.scale = Vector3.ONE
	enemy_hp = 60.0
	enemy.global_position = Vector3(2.5, 1.0, -18.0)
	enemy.visible = true
	enemy.set_physics_process(true)
	enemy_defeated = false
	boss_phase = 1
	boss_phase_transitioned = false

func _defeat_enemy() -> void:
	if enemy_defeated:
		return
	enemy_defeated = true
	enemy.visible = false
	enemy.set_physics_process(false)
	GameEvents.publish("defeat", "enemy_field_stalker")
	var world_event_result: Dictionary = {"ok": false}
	if not dungeon_active:
		world_event_result = WorldEventRuntime.register_enemy_defeat("enemy_field_stalker")
	ProgressionRuntime.award_enemy_defeat("enemy_field_stalker")
	MasteryRuntime.award_enemy_defeat("enemy_field_stalker", "enemy_field_stalker:" + str(ProgressionRuntime.reward_sequence))
	status_label.text = "Field Stalker defeated! Loot added to inventory."
	if bool(world_event_result.get("completed", false)):
		status_label.text = "World event cleared! Reward claimed."
	elif bool(world_event_result.get("ok", false)):
		if world_event_result.has("defeats"):
			status_label.text = "FIELD EVENT — Wave %d enemies %d/%d" % [int(world_event_result.get("wave", 1)), int(world_event_result.get("defeats", 0)), int(world_event_result.get("required", 3))]
		else:
			status_label.text = "FIELD EVENT — Wave %d/%d" % [int(world_event_result.get("wave", 1)), int(world_event_result.get("wave_count", 2))]
	if dungeon_active:
		await get_tree().create_timer(1.3).timeout
		_advance_dungeon_wave()
		return
	await get_tree().create_timer(3.0).timeout
	enemy_hp = 60.0
	enemy.global_position = Vector3(2.5, 1.0, -18.0)
	enemy.visible = true
	enemy.set_physics_process(true)
	enemy_defeated = false
	enemy_windup = 0.0
	enemy_recovery = 0.0

func _update_enemy(delta: float) -> void:
	if enemy_defeated or player_hp <= 0.0:
		return
	if boss_active:
		_update_boss_ai(delta)
		return
	enemy_recovery = maxf(0.0, enemy_recovery - delta)
	enemy_hit_stun = maxf(0.0, enemy_hit_stun - delta)
	enemy_attack_timer = maxf(0.0, enemy_attack_timer - delta)
	var offset := player.global_position - enemy.global_position
	var distance := offset.length()
	if distance > 0.05:
		enemy.rotation.y = atan2(-offset.normalized().x, -offset.normalized().z)
	if enemy_windup > 0.0:
		enemy_windup = maxf(0.0, enemy_windup - delta)
		if enemy_windup == 0.0:
			if guard_timer > 0.0 and distance <= ENEMY_ATTACK_RANGE + 0.3:
				guard_timer = 0.0
				enemy_stagger_timer = 1.25
				enemy_recovery = 0.9
				ultimate_meter = minf(100.0, ultimate_meter + 30.0)
				counter_synergy_timer = 2.0
				status_label.text = "PARRY! Enemy staggered."
			elif distance <= ENEMY_ATTACK_RANGE + 0.3 and dodge_timer <= 0.0:
				var stalker_damage: float = [14.0, 9.0, 12.0][enemy_attack_style]
				var resolved_damage := ProgressionRuntime.get_incoming_damage(stalker_damage)
				player_hp = maxf(0.0, player_hp - resolved_damage)
				CombatFeedbackRuntime.show_damage(get_tree().current_scene, player.global_position + Vector3(0, 2.0, 0), roundi(resolved_damage), false)
				_trigger_camera_shake(0.045)
			elif perfect_dodge_ready:
				perfect_dodge_ready = false
				enemy_stagger_timer = 0.75
				ultimate_meter = minf(100.0, ultimate_meter + 22.0)
				dodge_counter_timer = 0.72
				counter_synergy_timer = 2.0
				status_label.text = "PERFECT DODGE! Counter window."
			enemy_recovery = 0.65
	elif enemy_stagger_timer > 0.0:
		enemy.velocity.x = move_toward(enemy.velocity.x, 0.0, 14.0 * delta)
		enemy.velocity.z = move_toward(enemy.velocity.z, 0.0, 14.0 * delta)
	elif enemy_hit_stun > 0.0:
		enemy.velocity.x = move_toward(enemy.velocity.x, 0.0, 5.0 * delta)
		enemy.velocity.z = move_toward(enemy.velocity.z, 0.0, 5.0 * delta)
	elif distance > ENEMY_ATTACK_RANGE and distance < 13.0 and enemy_recovery <= 0.0:
		var direction := offset.normalized()
		var approach := 2.2
		if distance < 4.8:
			if enemy_strafe_timer <= 0.0:
				enemy_strafe_sign *= -1.0
				enemy_strafe_timer = 1.1
			var lateral := Vector3(-direction.z, 0.0, direction.x) * enemy_strafe_sign
			var blend := clampf((4.8 - distance) / 2.6, 0.0, 0.55)
			var tactical := (direction * (1.0 - blend) + lateral * blend).normalized()
			enemy.velocity.x = tactical.x * approach
			enemy.velocity.z = tactical.z * approach
		else:
			enemy.velocity.x = direction.x * approach
			enemy.velocity.z = direction.z * approach
	else:
		enemy.velocity.x = move_toward(enemy.velocity.x, 0.0, 12.0 * delta)
		enemy.velocity.z = move_toward(enemy.velocity.z, 0.0, 12.0 * delta)
	if enemy_windup <= 0.0 and enemy_recovery <= 0.0 and enemy_attack_timer <= 0.0 and distance <= ENEMY_ATTACK_RANGE:
		enemy_attack_style = (enemy_attack_style + 1) % 3
		enemy_windup = [0.72, 0.48, 0.9][enemy_attack_style]
		enemy_attack_timer = [1.9, 2.15, 2.4][enemy_attack_style]
		status_label.text = "Field Stalker: %s" % ["heavy bite — parry or dodge", "quick claw — watch the timing", "delayed feint — don't dodge early"][enemy_attack_style]
	enemy.velocity.y -= GRAVITY * delta
	enemy.move_and_slide()

func _update_camera(delta: float) -> void:
	if camera_rig == null or player == null:
		return
	var follow_weight := 1.0 - exp(-8.0 * delta)
	var shake := Vector3.ZERO
	if camera_shake_timer > 0.0:
		var phase := elapsed * 72.0
		shake = Vector3(sin(phase), cos(phase * 0.83), 0.0) * camera_shake_strength * (camera_shake_timer / 0.16)
	else:
		camera_shake_strength = 0.0
	camera.position = Vector3(0, 4.6, 8.2) + shake
	camera_rig.global_position = camera_rig.global_position.lerp(player.global_position, follow_weight)
	camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)

func _update_visual_animation() -> void:
	var horizontal_speed := Vector2(player.velocity.x, player.velocity.z).length()
	var moving := horizontal_speed > 0.5
	var stride_phase := elapsed * (8.0 + minf(horizontal_speed, MOVE_SPEED) * 1.35)
	var stride := sin(stride_phase) * clampf(horizontal_speed / MOVE_SPEED, 0.0, 1.0)
	var airborne := not player.is_on_floor()
	var dodge_blend := clampf(dodge_timer / 0.38, 0.0, 1.0)
	var attack_blend := clampf(attack_anim / maxf(0.01, attack_anim_total), 0.0, 1.0)
	if player_left_leg != null and player_right_leg != null:
		player_left_leg.rotation.x = stride * 0.62 if moving and not airborne else (-0.28 if airborne else 0.0)
		player_right_leg.rotation.x = -stride * 0.62 if moving and not airborne else (0.28 if airborne else 0.0)
	if player_arm != null:
		var arm_swing := stride * 0.28 if moving else 0.0
		if parry_anim > 0.0:
			player_arm.rotation = Vector3(-1.15, 0.0, 0.72)
		elif attack_anim > 0.0:
			var attack_phase := 1.0 - attack_blend
			match attack_style:
				1:
					player_arm.rotation = Vector3(-1.25 + attack_phase * 0.35, -0.15, -0.85 * sin(attack_phase * PI))
				2:
					player_arm.rotation = Vector3(-1.0 + attack_phase * 0.25, 0.25, 0.95 * sin(attack_phase * PI))
				3:
					player_arm.rotation = Vector3(-1.65 + attack_phase * 0.4, 0.0, 0.15)
				5:
					player_arm.rotation = Vector3(-2.1 + attack_phase * 0.25, 0.0, 0.2)
				6:
					player_arm.rotation = Vector3(-2.4 + attack_phase * 0.8, 0.0, -0.35)
				_:
					player_arm.rotation = Vector3(-1.8 + attack_phase * 0.55, 0.0, 0.0)
		else:
			player_arm.rotation = Vector3(arm_swing, 0.0, 0.0)
	if enemy_arm != null:
		enemy_arm.rotation.x = -0.8 if enemy_windup > 0.0 else 0.0
	if player_visual != null:
		var run_bob := absf(sin(stride_phase * 2.0)) * 0.045 if moving else 0.0
		var jump_pose := 0.08 if airborne else 0.0
		player_visual.position.y = run_bob + jump_pose - dodge_blend * 0.16
		player_visual.rotation.z = (-player.velocity.x * 0.025 if moving else 0.0) + (0.18 if parry_anim > 0.0 else 0.0) - dodge_blend * 0.12

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ProgressionRuntime.progression_changed.connect(_on_progression_changed)
	ProgressionRuntime.attributes_changed.connect(_on_attributes_changed)
	LoadoutRuntime.loadout_changed.connect(_on_loadout_changed)
	cached_max_health = ProgressionRuntime.get_max_health()
	player_hp = float(cached_max_health)
	var title := Label.new()
	title.text = "WAYFARER  /  HEARTHSTEAD — GREENWAKE ISLE"
	title.position = Vector2(20, 14)
	title.add_theme_font_size_override("font_size", 19)
	layer.add_child(title)
	boss_hp_label = Label.new()
	boss_hp_label.position = Vector2(20, 94)
	boss_hp_label.add_theme_font_size_override("font_size", 16)
	boss_hp_label.visible = false
	layer.add_child(boss_hp_label)
	zone_label = Label.new()
	zone_label.position = Vector2(20, 43)
	zone_label.add_theme_font_size_override("font_size", 16)
	layer.add_child(zone_label)
	health_label = Label.new()
	health_label.position = Vector2(20, 64)
	health_label.add_theme_font_size_override("font_size", 16)
	layer.add_child(health_label)
	status_label = Label.new()
	status_label.text = "Move • Attack J • Hold K heavy • Dodge Shift • Parry G • Ultimate L • Swap button"
	status_label.position = Vector2(20, 88)
	status_label.add_theme_font_size_override("font_size", 14)
	layer.add_child(status_label)
	quest_tracker_label = Label.new()
	combat_state_label = Label.new()
	combat_state_label.position = Vector2(20, 142)
	combat_state_label.add_theme_font_size_override("font_size", 15)
	layer.add_child(combat_state_label)
	quest_tracker_label.position = Vector2(20, 166)
	quest_tracker_label.custom_minimum_size = Vector2(430, 42)
	quest_tracker_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_tracker_label.add_theme_font_size_override("font_size", 15)
	layer.add_child(quest_tracker_label)

	_build_virtual_joystick(layer)
	_add_action_button(layer, "JUMP", Vector2(-170, -205), _request_jump)
	_add_action_button(layer, "DODGE", Vector2(-170, -140), _request_dodge)
	_add_action_button(layer, "ATTACK", Vector2(-170, -75), _request_attack)
	_add_heavy_action_button(layer)
	_add_action_button(layer, "BAG", Vector2(-310, -140), _toggle_inventory_panel)
	_add_action_button(layer, "SKILL", Vector2(-310, -205), _request_skill)
	_add_action_button(layer, "PARRY", Vector2(-450, -140), _request_parry)
	_add_action_button(layer, "ULTIMATE", Vector2(-450, -205), _request_ultimate)
	_add_action_button(layer, "SWAP", Vector2(-450, -75), _cycle_weapon)
	_add_action_button(layer, "SHRINE TRIAL", Vector2(-470, -75), _start_dungeon)
	_add_action_button(layer, "FIELD EVENT", Vector2(-470, -10), _start_greenwake_event)
	var discover := Button.new()
	discover.text = "DISCOVER"
	discover.position = Vector2(-170, -10)
	discover.size = Vector2(145, 48)
	discover.anchor_left = 1.0
	discover.anchor_right = 1.0
	discover.anchor_top = 1.0
	discover.anchor_bottom = 1.0
	discover.pressed.connect(_discover_watchfield)
	layer.add_child(discover)
	_build_inventory_panel(layer)
	MasteryRuntime.mastery_changed.connect(_on_mastery_changed)
	talk_button = Button.new()
	talk_button.text = "TALK"
	talk_button.position = Vector2(-320, -10)
	talk_button.size = Vector2(130, 48)
	talk_button.anchor_left = 1.0
	talk_button.anchor_right = 1.0
	talk_button.anchor_top = 1.0
	talk_button.anchor_bottom = 1.0
	talk_button.pressed.connect(_interact_with_mira)
	layer.add_child(talk_button)
	_build_npc_panel(layer)
	QuestRuntime.quest_state_changed.connect(_on_quest_state_changed)

func _add_heavy_action_button(layer: CanvasLayer) -> void:
	var button := Button.new()
	button.text = "HEAVY"
	button.position = Vector2(-310, -75)
	button.size = Vector2(130, 48)
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.button_down.connect(_on_heavy_touch_down)
	button.button_up.connect(_on_heavy_touch_up)
	layer.add_child(button)

func _on_heavy_touch_down() -> void:
	heavy_touch_charging = true

func _on_heavy_touch_up() -> void:
	heavy_touch_charging = false
	heavy_requested = true

func _build_npc_panel(layer: CanvasLayer) -> void:
	npc_panel = PanelContainer.new()
	npc_panel.position = Vector2(250, 112)
	npc_panel.size = Vector2(460, 300)
	npc_panel.visible = false
	layer.add_child(npc_panel)
	var content := VBoxContainer.new()
	npc_panel.add_child(content)
	var heading := Label.new()
	heading.text = "MIRA  /  FRONTIER GUIDE"
	heading.add_theme_font_size_override("font_size", 19)
	content.add_child(heading)
	npc_dialogue_label = Label.new()
	npc_dialogue_label.text = "The roads beyond Hearthstead have grown dangerous. Speak with me when you're ready to help."
	npc_dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	npc_dialogue_label.custom_minimum_size = Vector2(420, 56)
	content.add_child(npc_dialogue_label)
	npc_quest_list = VBoxContainer.new()
	content.add_child(npc_quest_list)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(_close_npc_panel)
	content.add_child(close_button)

func _interact_with_mira() -> void:
	if dungeon_active:
		status_label.text = "Mira is back in Hearthstead."
		return
	var distance := Vector2(player.global_position.x - mira_world_position.x, player.global_position.z - mira_world_position.z).length()
	if distance > 4.5:
		status_label.text = "Get closer to Mira in Hearthstead to talk."
		return
	npc_panel_open = true
	npc_panel.visible = true
	_refresh_npc_panel()

func _close_npc_panel() -> void:
	npc_panel_open = false
	npc_panel.visible = false

func _refresh_npc_panel() -> void:
	if npc_quest_list == null:
		return
	for child in npc_quest_list.get_children():
		child.queue_free()
	var quest_ids := QuestRuntime.quest_by_id.keys()
	quest_ids.sort()
	var visible_count := 0
	for quest_value in quest_ids:
		var quest_id := str(quest_value)
		var quest: Dictionary = QuestRuntime.get_quest(quest_id)
		if str(quest.get("giver_npc_id", "")) != "npc_hub_guide":
			continue
		var state := QuestRuntime.get_state(quest_id)
		if state == "locked":
			continue
		visible_count += 1
		var quest_name := quest_id.trim_prefix("quest_").replace("_", " ").capitalize()
		if state == "available":
			var accept_button := Button.new()
			accept_button.text = "ACCEPT  •  " + quest_name
			accept_button.pressed.connect(_accept_npc_quest.bind(quest_id))
			npc_quest_list.add_child(accept_button)
		elif state == "active":
			var current := int(QuestRuntime.objective_progress.get(quest_id, 0))
			var required := int(quest.get("target_count", 1))
			var active_label := Label.new()
			active_label.text = "ACTIVE  •  %s  (%d/%d)" % [quest_name, current, required]
			npc_quest_list.add_child(active_label)
		elif state == "completed":
			var claim_button := Button.new()
			claim_button.text = "CLAIM REWARD  •  " + quest_name
			claim_button.pressed.connect(_claim_npc_quest.bind(quest_id))
			npc_quest_list.add_child(claim_button)
		else:
			var done_label := Label.new()
			done_label.text = "CLAIMED  •  " + quest_name
			npc_quest_list.add_child(done_label)
	if visible_count == 0:
		var empty_label := Label.new()
		empty_label.text = "No new tasks yet. Explore Greenwake and return later."
		npc_quest_list.add_child(empty_label)

func _accept_npc_quest(quest_id: String) -> void:
	if QuestRuntime.start_quest(quest_id):
		status_label.text = "Quest accepted: %s" % quest_id.trim_prefix("quest_").replace("_", " ").capitalize()
		npc_dialogue_label.text = "Good. Check your quest progress, then return when the task is complete."
	else:
		status_label.text = "Quest requirements are not met."
	_refresh_npc_panel()

func _claim_npc_quest(quest_id: String) -> void:
	if QuestRuntime.claim_quest(quest_id):
		status_label.text = "Quest reward claimed: %s" % quest_id.trim_prefix("quest_").replace("_", " ").capitalize()
		npc_dialogue_label.text = "Well done. Your reward is yours. I'll have another task when you're ready."
	else:
		status_label.text = "There is no reward ready for this quest."
	_refresh_npc_panel()

func _on_quest_state_changed(_quest_id: String, _state: String) -> void:
	if npc_panel_open:
		_refresh_npc_panel()

func _build_virtual_joystick(layer: CanvasLayer) -> void:
	joystick_base = Panel.new()
	joystick_base.name = "VirtualJoystick"
	joystick_base.position = Vector2(28, -178)
	joystick_base.size = Vector2(150, 150)
	joystick_base.anchor_top = 1.0
	joystick_base.anchor_bottom = 1.0
	joystick_base.mouse_filter = Control.MOUSE_FILTER_STOP
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.10, 0.14, 0.20, 0.48)
	base_style.corner_radius_top_left = 75
	base_style.corner_radius_top_right = 75
	base_style.corner_radius_bottom_left = 75
	base_style.corner_radius_bottom_right = 75
	base_style.border_width_left = 2
	base_style.border_width_top = 2
	base_style.border_width_right = 2
	base_style.border_width_bottom = 2
	base_style.border_color = Color(0.72, 0.82, 0.94, 0.45)
	joystick_base.add_theme_stylebox_override("panel", base_style)
	layer.add_child(joystick_base)

	joystick_knob = Panel.new()
	joystick_knob.name = "JoystickKnob"
	joystick_knob.size = Vector2(58, 58)
	joystick_knob.position = Vector2(46, 46)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.72, 0.82, 0.94, 0.88)
	knob_style.corner_radius_top_left = 29
	knob_style.corner_radius_top_right = 29
	knob_style.corner_radius_bottom_left = 29
	knob_style.corner_radius_bottom_right = 29
	joystick_knob.add_theme_stylebox_override("panel", knob_style)
	joystick_base.add_child(joystick_knob)
	joystick_base.gui_input.connect(_on_joystick_gui_input)

func _on_joystick_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		joystick_active = event.pressed
		if joystick_active:
			_update_joystick_position(event.position)
		else:
			_reset_joystick()
	elif event is InputEventScreenDrag and joystick_active:
		_update_joystick_position(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		joystick_active = event.pressed
		if joystick_active:
			_update_joystick_position(event.position)
		else:
			_reset_joystick()
	elif event is InputEventMouseMotion and joystick_active and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_update_joystick_position(event.position)

func _update_joystick_position(local_position: Vector2) -> void:
	var center := joystick_base.size * 0.5
	var offset := (local_position - center).limit_length(48.0)
	joystick_vector = Vector2(offset.x / 48.0, offset.y / 48.0)
	joystick_knob.position = center + offset - joystick_knob.size * 0.5

func _reset_joystick() -> void:
	joystick_active = false
	joystick_vector = Vector2.ZERO
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5

func _build_inventory_panel(layer: CanvasLayer) -> void:
	inventory_panel = PanelContainer.new()
	inventory_panel.position = Vector2(250, 105)
	inventory_panel.size = Vector2(460, 330)
	inventory_panel.visible = false
	layer.add_child(inventory_panel)
	var content := VBoxContainer.new()
	inventory_panel.add_child(content)
	var heading := Label.new()
	heading.text = "WAYFARER  /  INVENTORY & ATTRIBUTES"
	content.add_child(heading)
	inventory_text = Label.new()
	inventory_text.custom_minimum_size = Vector2(420, 130)
	inventory_text.text = ProgressionRuntime.get_inventory_summary()
	content.add_child(inventory_text)
	var pending_button := Button.new()
	pending_button.text = "CLAIM PENDING ITEMS"
	pending_button.pressed.connect(_claim_pending_items)
	content.add_child(pending_button)
	attribute_text = Label.new()
	attribute_text.text = ProgressionRuntime.get_attribute_summary()
	content.add_child(attribute_text)
	var attribute_row := HBoxContainer.new()
	content.add_child(attribute_row)
	for attribute_id in ["vitality", "power", "technique", "endurance"]:
		var button := Button.new()
		button.text = "+ " + str(attribute_id).capitalize()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_spend_attribute.bind(attribute_id))
		attribute_row.add_child(button)
	var gear_button := Button.new()
	gear_button.text = "EQUIP STARTER BLADE"
	gear_button.pressed.connect(_equip_starter_blade)
	content.add_child(gear_button)
	var equipment_heading := Label.new()
	equipment_heading.text = "EQUIPMENT INVENTORY  /  COMPARE & EQUIP"
	content.add_child(equipment_heading)
	equipment_preview_text = Label.new()
	equipment_preview_text.text = "Select owned equipment to preview stat changes."
	equipment_preview_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(equipment_preview_text)
	var equipment_scroll := ScrollContainer.new()
	equipment_scroll.custom_minimum_size = Vector2(420, 110)
	equipment_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(equipment_scroll)
	equipment_list_container = VBoxContainer.new()
	equipment_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipment_scroll.add_child(equipment_list_container)
	var upgrade_button := Button.new()
	upgrade_button.text = "UPGRADE EQUIPPED WEAPON"
	upgrade_button.pressed.connect(_upgrade_equipped_weapon)
	content.add_child(upgrade_button)
	var enchant_button := Button.new()
	enchant_button.text = "ENCHANT POWER"
	enchant_button.pressed.connect(_enchant_equipped_weapon)
	content.add_child(enchant_button)
	var socket_button := Button.new()
	socket_button.text = "SOCKET EMBER CORE"
	socket_button.pressed.connect(_socket_equipped_weapon)
	content.add_child(socket_button)
	var skill_button := Button.new()
	skill_button.text = "UNLOCK / CAST RISING ARC"
	skill_button.pressed.connect(_unlock_and_cast_rising_arc)
	content.add_child(skill_button)
	var guarded_button := Button.new()
	guarded_button.text = "UNLOCK / CAST GUARDED STEP (LV.5)"
	guarded_button.pressed.connect(_unlock_and_cast_guarded_step)
	content.add_child(guarded_button)
	loadout_text = Label.new()
	loadout_text.text = LoadoutRuntime.get_equipment_summary()
	content.add_child(loadout_text)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(_toggle_inventory_panel)
	content.add_child(close_button)

func _toggle_inventory_panel() -> void:
	inventory_panel_open = not inventory_panel_open
	inventory_panel.visible = inventory_panel_open
	if inventory_panel_open:
		_refresh_inventory_panel()

func _refresh_inventory_panel() -> void:
	if inventory_text != null:
		inventory_text.text = ProgressionRuntime.get_inventory_summary()
	if attribute_text != null:
		attribute_text.text = ProgressionRuntime.get_attribute_summary()
	if loadout_text != null:
		loadout_text.text = LoadoutRuntime.get_equipment_summary() + "\n\nDISCIPLINE MASTERY\n" + MasteryRuntime.get_track_summary("mastery_wayfarer")

	if equipment_list_container != null:
		for child in equipment_list_container.get_children():
			child.queue_free()
		var item_ids: Array = LoadoutRuntime.owned_equipment.duplicate()
		item_ids.sort()
		for item_value in item_ids:
			var item_id := str(item_value)
			var gear: Dictionary = LoadoutRuntime.equipment_catalog.get(item_id, {})
			var item_button := Button.new()
			item_button.text = "%s  [%s]" % [str(gear.get("name", item_id)), str(gear.get("rarity", "common")).to_upper()]
			item_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item_button.pressed.connect(_preview_equipment.bind(item_id))
			equipment_list_container.add_child(item_button)

func _preview_equipment(item_id: String) -> void:
	var result: Dictionary = LoadoutRuntime.get_equipment_comparison(item_id)
	if equipment_preview_text == null:
		return
	if not bool(result.get("ok", false)):
		equipment_preview_text.text = str(result.get("reason", "Comparison unavailable."))
		return
	var lines: PackedStringArray = []
	lines.append("%s  →  %s" % [str(result.get("replaces_item_name", "Empty")), str(result.get("item_name", item_id))])
	var changes: Dictionary = result.get("stat_changes", {})
	if changes.is_empty():
		lines.append("No net stat change.")
	else:
		for stat_id in ["vitality", "power", "technique", "endurance", "defense", "energy"]:
			if changes.has(stat_id):
				var delta := int(changes[stat_id])
				lines.append("%s: %s%d" % [str(stat_id).capitalize(), "+" if delta > 0 else "", delta])
	var set_bonuses: Array = result.get("set_bonuses_after", [])
	if not set_bonuses.is_empty():
		lines.append("Set bonuses after equip:")
		for bonus_value in set_bonuses:
			var bonus: Dictionary = bonus_value
			lines.append("- " + str(bonus.get("display", bonus.get("id", "Set bonus"))))
	equipment_preview_text.text = "\n".join(lines)
	if equipment_action_button != null and is_instance_valid(equipment_action_button):
		equipment_action_button.queue_free()
	equipment_action_button = Button.new()
	equipment_action_button.text = "EQUIP " + str(result.get("item_name", item_id)).to_upper()
	equipment_action_button.pressed.connect(_equip_from_inventory.bind(item_id))
	equipment_list_container.add_child(equipment_action_button)

func _equip_from_inventory(item_id: String) -> void:
	if LoadoutRuntime.equip(item_id):
		status_label.text = "Equipped: " + str(LoadoutRuntime.equipment_catalog.get(item_id, {}).get("name", item_id))
	else:
		status_label.text = "Equipment gagal dipasang."
	_refresh_inventory_panel()

func _on_mastery_changed(_track_id: String, _level: int, _current_xp: int, _next_xp: int) -> void:
	if inventory_panel_open:
		_refresh_inventory_panel()

func _get_equipped_weapon_id() -> String:
	return str(LoadoutRuntime.equipped.get("weapon", ""))

func _upgrade_equipped_weapon() -> void:
	var item_id := _get_equipped_weapon_id()
	var result: Dictionary = LoadoutRuntime.upgrade_equipment(item_id)
	status_label.text = str(result.get("message", result.get("reason", "Upgrade tidak berhasil.")))
	_refresh_inventory_panel()

func _enchant_equipped_weapon() -> void:
	var result: Dictionary = LoadoutRuntime.enchant_equipment(_get_equipped_weapon_id(), "enchant_power")
	status_label.text = "Power enchant rank %d" % int(result.get("rank", 0)) if bool(result.get("ok", false)) else str(result.get("reason", "Enchant gagal."))
	_refresh_inventory_panel()

func _socket_equipped_weapon() -> void:
	var result: Dictionary = LoadoutRuntime.socket_gem(_get_equipped_weapon_id(), "gem_ember_core", 0)
	status_label.text = "Ember Core terpasang." if bool(result.get("ok", false)) else str(result.get("reason", "Socket gagal."))
	_refresh_inventory_panel()

func _equip_starter_blade() -> void:
	LoadoutRuntime.equip("gear_wayfarer_blade")
	_refresh_inventory_panel()

func _unlock_and_cast_rising_arc() -> void:
	LoadoutRuntime.unlock_skill("skill_rising_arc")
	_try_cast_skill()
	_refresh_inventory_panel()

func _request_parry() -> void:
	_start_parry()

func _start_parry() -> void:
	if attack_anim > 0.0:
		if attack_anim > attack_anim_total * 0.42:
			parry_buffer_timer = 0.22
			return
		attack_anim = 0.0
		attack_cooldown = minf(attack_cooldown, 0.1)
	combo_step = 0
	combo_window = 0.0
	parry_anim = 0.24
	guard_timer = 0.32
	status_label.text = "Parry stance — time it with the enemy strike."

func _request_ultimate() -> void:
	ultimate_requested = true

func _try_ultimate() -> void:
	if ultimate_meter < 100.0:
		status_label.text = "Ultimate meter needs 100% charge."
		return
	ultimate_meter = 0.0
	attack_anim = 0.72
	attack_anim_total = 0.72
	attack_style = 6
	_apply_player_hit(58.0 + ProgressionRuntime.get_melee_damage_bonus() * 2.0, 8.0, 55.0, 4.0, true)
	status_label.text = "FALLEN STAR — Ultimate unleashed!"

func _request_skill() -> void:
	skill_requested = true

func _try_cast_skill() -> void:
	var weapon_result: Dictionary = WeaponSkillRuntime.cast_equipped_skill()
	if bool(weapon_result.get("ok", false)):
		_apply_player_hit(float(weapon_result.get("damage", 0.0)), 5.5, 24.0, PLAYER_ATTACK_RANGE + 0.35, true)
		skill_synergy_timer = 3.0
		status_label.text = "%s!  •  %.0f damage" % [str(weapon_result.get("name", "Weapon Skill")), float(weapon_result.get("damage", 0.0))]
		return
	var result: Dictionary = LoadoutRuntime.try_cast_skill("skill_rising_arc")
	if not bool(result.get("ok", false)):
		status_label.text = str(result.get("reason", weapon_result.get("reason", "Skill gagal.")))
		return
	var mastery_bonus := MasteryRuntime.get_equipped_weapon_effect("skill_damage")
	_apply_player_hit(float(result.get("damage", 28.0)) * (1.0 + mastery_bonus), 5.5)
	skill_synergy_timer = 3.0
	status_label.text = "%s!  •  %.0f damage" % [str(result.get("name", "Skill")), float(result.get("damage", 28.0))]

func _unlock_and_cast_guarded_step() -> void:
	LoadoutRuntime.unlock_skill("skill_guarded_step")
	var result: Dictionary = LoadoutRuntime.try_cast_skill("skill_guarded_step")
	if not bool(result.get("ok", false)):
		status_label.text = str(result.get("reason", "Skill gagal."))
		return
	dodge_timer = 0.72
	var retreat := -player.global_basis.z
	player.velocity.x = retreat.x * 7.0
	player.velocity.z = retreat.z * 7.0
	status_label.text = "Guarded Step!  •  defensive reposition"
	_refresh_inventory_panel()

func _spend_attribute(attribute_id: String) -> void:
	if ProgressionRuntime.spend_attribute(attribute_id):
		_refresh_inventory_panel()

func _claim_pending_items() -> void:
	for item_id in ProgressionRuntime.pending_claims.keys():
		ProgressionRuntime.claim_pending(str(item_id))
	_refresh_inventory_panel()

func _on_progression_changed(_level: int, _current: int, _next: int, _currency: int) -> void:
	_refresh_inventory_panel()

func _on_loadout_changed() -> void:
	LoadoutRuntime.energy = mini(LoadoutRuntime.energy, LoadoutRuntime.get_max_energy())
	LoadoutRuntime.energy_changed.emit(LoadoutRuntime.energy, LoadoutRuntime.get_max_energy())
	var updated_max := ProgressionRuntime.get_max_health()
	player_hp = clampf(player_hp + float(updated_max - cached_max_health), 0.0, float(updated_max))
	cached_max_health = updated_max
	_refresh_inventory_panel()

func _on_attributes_changed(_points_left: int) -> void:
	var updated_max: int = ProgressionRuntime.get_max_health()
	player_hp = clampf(player_hp + float(updated_max - cached_max_health), 0.0, float(updated_max))
	cached_max_health = updated_max
	_refresh_inventory_panel()

func _add_touch_button(layer: CanvasLayer, caption: String, offset: Vector2, direction: String) -> void:
	var button := Button.new()
	button.text = caption
	button.size = Vector2(60, 60)
	button.position = Vector2(20, -205) + offset
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.add_theme_font_size_override("font_size", 22)
	button.button_down.connect(func(): touch_dirs[direction] = true)
	button.button_up.connect(func(): touch_dirs[direction] = false)
	layer.add_child(button)

func _add_action_button(layer: CanvasLayer, caption: String, offset: Vector2, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.size = Vector2(130, 52)
	button.position = offset
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.pressed.connect(callback)
	layer.add_child(button)

func _process_combat_buffers(direction: Vector3) -> void:
	if dodge_buffer_timer > 0.0 and (attack_anim <= 0.0 or attack_anim <= attack_anim_total * 0.42):
		dodge_buffer_timer = 0.0
		_start_dodge(direction)
		return
	if parry_buffer_timer > 0.0 and (attack_anim <= 0.0 or attack_anim <= attack_anim_total * 0.42):
		parry_buffer_timer = 0.0
		_start_parry()
		return
	if attack_buffer_timer > 0.0 and attack_cooldown <= 0.0 and attack_anim <= 0.0 and dodge_timer <= 0.0 and parry_anim <= 0.0 and guard_timer <= 0.0:
		attack_buffer_timer = 0.0
		_try_player_attack()

func _request_attack() -> void:
	attack_requested = true

func _request_heavy() -> void:
	heavy_requested = true

func _request_dodge() -> void:
	dodge_requested = true

func _request_jump() -> void:
	jump_requested = true

func _start_greenwake_event() -> void:
	if dungeon_active or boss_active:
		status_label.text = "World events cannot start inside a dungeon."
		return
	var result: Dictionary = WorldEventRuntime.start_event("event_greenwake_field_patrol")
	status_label.text = str(result.get("reason", "Unusual Field Patrol started — defeat the marked Field Stalkers."))

func _discover_watchfield() -> void:
	var landmark_position := Vector3(0.0, 0.0, -20.0)
	var distance := Vector2(player.global_position.x - landmark_position.x, player.global_position.z - landmark_position.z).length()
	if distance > 5.5:
		status_label.text = "Travel to the Old Watchfield marker to discover this area."
		return
	GameEvents.publish("interact", "landmark_old_watchfield")
	status_label.text = "Old Watchfield discovered! Quest progress updated."

func _get_world_zone_name() -> String:
	if dungeon_active:
		return "INSTANCE  /  QUIET SHRINE"
	var position := player.global_position
	if position.z > 7.0 and absf(position.x) < 38.0:
		return "HEARTHSTEAD  /  SAFE VILLAGE"
	if position.z > -15.0:
		return "MEADOW PATH  /  EXPLORATION"
	if position.z > -25.0:
		return "OLD WATCHFIELD  /  LEVEL 1–5"
	if position.z > -35.0:
		return "STONEWAKE APPROACH  /  LEVEL 4–8"
	return "GREENWAKE WILDS  /  EXPLORE"

func _update_hud() -> void:
	zone_label.text = _get_world_zone_name()
	health_label.text = "HP %d/%d   LV.%d   EXP %d/%d   SILVER %d" % [roundi(player_hp), ProgressionRuntime.get_max_health(), ProgressionRuntime.level, ProgressionRuntime.current_exp, ProgressionRuntime.exp_to_next_level(), ProgressionRuntime.currency]
	if combat_state_label != null:
		combat_state_label.text = "ULTIMATE %d%%   |   BREAK %d%%" % [roundi(ultimate_meter), roundi((boss_break_gauge / 130.0 if boss_active else enemy_break_gauge / 50.0) * 100.0)]
	_update_quest_tracker()

func _update_quest_tracker() -> void:
	if quest_tracker_label == null:
		return
	var quest_ids := QuestRuntime.quest_by_id.keys()
	quest_ids.sort()
	for quest_value in quest_ids:
		var quest_id := str(quest_value)
		var quest: Dictionary = QuestRuntime.get_quest(quest_id)
		if str(quest.get("giver_npc_id", "")) != "npc_hub_guide":
			continue
		var state := QuestRuntime.get_state(quest_id)
		var quest_name := quest_id.trim_prefix("quest_").replace("_", " ").capitalize()
		if state == "active":
			var current := int(QuestRuntime.objective_progress.get(quest_id, 0))
			var required := int(quest.get("target_count", 1))
			quest_tracker_label.text = "QUEST  •  %s  (%d/%d)" % [quest_name, current, required]
			return
		if state == "completed":
			quest_tracker_label.text = "QUEST COMPLETE  •  Return to Mira in Hearthstead to claim your reward."
			return
	for candidate_value in quest_ids:
		var candidate_id := str(candidate_value)
		var candidate_quest: Dictionary = QuestRuntime.get_quest(candidate_id)
		if str(candidate_quest.get("giver_npc_id", "")) == "npc_hub_guide" and QuestRuntime.get_state(candidate_id) == "available":
			quest_tracker_label.text = "NEXT TASK  •  Talk to Mira in Hearthstead."
			return
	quest_tracker_label.text = "QUEST  •  No active task. Return to Mira when you're ready."
