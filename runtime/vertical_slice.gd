extends Node3D

var player: CharacterBody3D
var camera: Camera3D
var touch_dirs := {"up": false, "down": false, "left": false, "right": false}
var status_label: Label
const MOVE_SPEED := 5.2
const JUMP_VELOCITY := 5.0
const GRAVITY := 14.0

func _ready() -> void:
	_build_world()
	_build_player()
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
	add_child(sun)

	var ground := StaticBody3D.new()
	ground.name = "TrainingGround"
	var ground_mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(80, 1, 80)
	ground_mesh.mesh = plane
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.25, 0.42, 0.25)
	ground_mesh.material_override = grass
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
	_add_marker(Vector3(0, 0.1, -20), "OLD WATCHFIELD")

func _add_block(at: Vector3, dimensions: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	mesh_instance.material_override = material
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
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.95, 0.72, 0.24)
	marker.material_override = material
	marker.position = at
	add_child(marker)
	var label := Label3D.new()
	label.text = caption
	label.position = at + Vector3(0, 1.5, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 32
	add_child(label)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.1, 3)
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	var body_mesh := MeshInstance3D.new()
	body_mesh.mesh = capsule
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.18, 0.48, 0.82)
	body_mesh.material_override = body_material
	body_mesh.position.y = 0.05
	player.add_child(body_mesh)
	var collider := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.42
	capsule_shape.height = 1.8
	collider.shape = capsule_shape
	player.add_child(collider)
	add_child(player)

	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position = Vector3(0, 1.0, 0)
	player.add_child(pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 4.2, 7.5)
	camera.rotation_degrees = Vector3(-22, 0, 0)
	camera.current = true
	pivot.add_child(camera)

func _physics_process(delta: float) -> void:
	if player == null or camera == null:
		return
	var input_vector := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	input_vector += Vector2(
		(1.0 if touch_dirs["right"] else 0.0) - (1.0 if touch_dirs["left"] else 0.0),
		(1.0 if touch_dirs["down"] else 0.0) - (1.0 if touch_dirs["up"] else 0.0)
	)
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
	elif Input.is_action_just_pressed("ui_accept"):
		player.velocity.y = JUMP_VELOCITY
	player.move_and_slide()
	var desired_camera := player.global_position + Vector3(0, 4.6, 8.2)
	camera.global_position = camera.global_position.lerp(desired_camera, 5.0 * delta)
	camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var title := Label.new()
	title.text = "WAYFARER  /  GREENWAKE TRAINING FIELD"
	title.position = Vector2(20, 16)
	title.add_theme_font_size_override("font_size", 20)
	layer.add_child(title)
	status_label = Label.new()
	status_label.text = "Move: WASD / arrows or touch pad  •  Jump: Space"
	status_label.position = Vector2(20, 48)
	status_label.add_theme_font_size_override("font_size", 15)
	layer.add_child(status_label)

	_add_touch_button(layer, "▲", Vector2(92, -150), "up")
	_add_touch_button(layer, "▼", Vector2(92, -54), "down")
	_add_touch_button(layer, "◀", Vector2(20, -102), "left")
	_add_touch_button(layer, "▶", Vector2(164, -102), "right")
	var discover := Button.new()
	discover.text = "DISCOVER"
	discover.position = Vector2(-170, -76)
	discover.size = Vector2(145, 54)
	discover.anchor_left = 1.0
	discover.anchor_right = 1.0
	discover.anchor_top = 1.0
	discover.anchor_bottom = 1.0
	discover.pressed.connect(_discover_watchfield)
	layer.add_child(discover)

func _add_touch_button(layer: CanvasLayer, caption: String, offset: Vector2, direction: String) -> void:
	var button := Button.new()
	button.text = caption
	button.size = Vector2(66, 66)
	button.position = Vector2(24, -220) + offset
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.add_theme_font_size_override("font_size", 24)
	button.button_down.connect(func(): touch_dirs[direction] = true)
	button.button_up.connect(func(): touch_dirs[direction] = false)
	layer.add_child(button)

func _discover_watchfield() -> void:
	GameEvents.publish("interact", "landmark_old_watchfield")
	status_label.text = "Discovery event sent: Old Watchfield. Quest progress is handled by QuestRuntime."
