extends Node
class_name DraevenMotionPolish

## Procedural motion layered on top of the baked clips, applied after every
## animation update (AnimationPlayer.mixer_applied):
##  - spring (lagging) motion for coat and hair bones
##  - torso lean into movement with the head counter-rotating, and gentle breathing
##  - stride matching: walk/run clip speed follows real ground speed (less foot sliding)
## Separate node, only needs the model Skeleton3D / AnimationPlayer under VisualRoot.

@export var visual_path: NodePath = ^"../VisualRoot"
@export var body_path: NodePath = ^".."
@export_group("Spring bones")
@export var spring_enabled: bool = true
@export var spring_stiffness: float = 55.0
@export var spring_damping: float = 7.5
@export var coat_gain: float = 0.55
@export var hair_gain: float = 0.8
@export var max_bone_angle: float = 0.55
@export_group("Body")
@export var lean_enabled: bool = true
@export var max_lean: float = 0.16
@export var breathing: float = 0.012
@export_group("Stride")
@export var stride_match_enabled: bool = true
@export var walk_clip_speed: float = 2.6
@export var run_clip_speed: float = 6.7
@export var min_speed_scale: float = 0.7
@export var max_speed_scale: float = 1.6

var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var body: CharacterBody3D
var spring_bones: Array[Dictionary] = []
var spine_i := -1
var chest_i := -1
var head_i := -1
var lag := Vector3.ZERO
var lag_vel := Vector3.ZERO
var lean := Vector3.ZERO
var smoothed_velocity := Vector3.ZERO
var last_hips_world := Vector3.ZERO
var have_last := false
var time := 0.0
# Bones we modified last frame: if the clip does not key a bone, its pose persists,
# so undo our previous offset before applying a new one (otherwise it accumulates).
var base_rotations: Dictionary = {}
var applied_rotations: Dictionary = {}

func _ready() -> void:
	call_deferred("_setup")

func _setup() -> void:
	var visual := get_node_or_null(visual_path)
	body = get_node_or_null(body_path) as CharacterBody3D
	if visual == null:
		return
	var skeletons := visual.find_children("*", "Skeleton3D", true, false)
	var players := visual.find_children("*", "AnimationPlayer", true, false)
	if skeletons.is_empty() or players.is_empty():
		return
	skeleton = skeletons[0] as Skeleton3D
	animation_player = players[0] as AnimationPlayer
	spine_i = skeleton.find_bone("Spine")
	chest_i = skeleton.find_bone("UpperChest")
	head_i = skeleton.find_bone("Head")
	for i in skeleton.get_bone_count():
		var bone_name := skeleton.get_bone_name(i)
		var is_coat := bone_name.begins_with("Coat")
		var is_hair := bone_name.begins_with("Hair")
		if not (is_coat or is_hair):
			continue
		var level := int(bone_name.substr(bone_name.length() - 1))
		var child := -1
		for c in skeleton.get_bone_children(i):
			child = c
			break
		spring_bones.append({
			"index": i,
			"child": child,
			"gain": (hair_gain if is_hair else coat_gain) / 3.0 * (0.6 + 0.2 * float(level)),
			"delay": 1.0 / (1.0 + 0.35 * float(level)),
			"state": Vector3.ZERO,
			"vel": Vector3.ZERO,
		})
	animation_player.mixer_applied.connect(_apply)

func _process(delta: float) -> void:
	time += delta
	if animation_player == null or body == null or not stride_match_enabled:
		return
	var horizontal := Vector2(body.velocity.x, body.velocity.z).length()
	var current := String(animation_player.current_animation)
	if current == "walk" and horizontal > 0.2:
		animation_player.speed_scale = clampf(horizontal / walk_clip_speed, min_speed_scale, max_speed_scale)
	elif current == "run" and horizontal > 0.2:
		animation_player.speed_scale = clampf(horizontal / run_clip_speed, min_speed_scale, max_speed_scale)
	else:
		animation_player.speed_scale = 1.0

func _apply() -> void:
	if skeleton == null:
		return
	var delta := get_process_delta_time()
	if delta <= 0.0 or delta > 0.1:
		return
	_restore_previous()
	var to_skel := skeleton.global_transform.basis.orthonormalized().inverse()
	var world_vel := body.velocity if body != null else Vector3.ZERO
	var prev := smoothed_velocity
	smoothed_velocity = smoothed_velocity.lerp(world_vel, clampf(delta * 8.0, 0.0, 1.0))
	var accel := (smoothed_velocity - prev) / delta
	var vel_skel := to_skel * smoothed_velocity
	var accel_skel := to_skel * accel
	if lean_enabled:
		_apply_lean(vel_skel, accel_skel, delta)
	if spring_enabled:
		_apply_springs(vel_skel, accel_skel, delta)

func _restore_previous() -> void:
	for bone in applied_rotations.keys():
		var current := skeleton.get_bone_pose_rotation(bone)
		if current.is_equal_approx(applied_rotations[bone]):
			skeleton.set_bone_pose_rotation(bone, base_rotations[bone])
	applied_rotations.clear()

func _rotate_global(bone: int, rotation: Quaternion) -> void:
	var parent := skeleton.get_bone_parent(bone)
	var global_pose := skeleton.get_bone_global_pose(bone)
	var new_global := Transform3D(Basis(rotation) * global_pose.basis, global_pose.origin)
	var parent_global := skeleton.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
	var local := parent_global.affine_inverse() * new_global
	base_rotations[bone] = skeleton.get_bone_pose_rotation(bone)
	var result := local.basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, result)
	applied_rotations[bone] = skeleton.get_bone_pose_rotation(bone)

func _apply_lean(vel_skel: Vector3, accel_skel: Vector3, delta: float) -> void:
	var flat := Vector3(vel_skel.x, 0.0, vel_skel.z)
	var flat_accel := Vector3(accel_skel.x, 0.0, accel_skel.z)
	# Lean toward velocity and a bit toward acceleration, so starts and stops read.
	var target := flat * 0.018 + flat_accel * 0.006
	if target.length() > max_lean:
		target = target.normalized() * max_lean
	lean = lean.lerp(target, clampf(delta * 6.0, 0.0, 1.0))
	if lean.length() > 0.001:
		var axis := Vector3.UP.cross(lean.normalized())
		var q := Quaternion(axis.normalized(), lean.length())
		if spine_i >= 0:
			_rotate_global(spine_i, q)
		if head_i >= 0:
			# Keep the gaze level: undo most of the torso lean at the head.
			_rotate_global(head_i, Quaternion(axis.normalized(), -lean.length() * 0.7))
	if chest_i >= 0 and breathing > 0.0:
		var breath := sin(time * 2.2) * breathing
		_rotate_global(chest_i, Quaternion(Vector3.RIGHT, breath))

func _apply_springs(vel_skel: Vector3, accel_skel: Vector3, delta: float) -> void:
	# Trailing displacement target: opposite to velocity, plus inertia from acceleration.
	var wind := Vector3(sin(time * 1.7), 0.0, cos(time * 1.3)) * 0.015
	var target := -vel_skel * 0.10 - accel_skel * 0.012 + wind
	for entry in spring_bones:
		var state: Vector3 = entry["state"]
		var vel: Vector3 = entry["vel"]
		var delay: float = entry["delay"]
		var force := spring_stiffness * delay * (target - state) - spring_damping * vel
		vel += force * delta
		state += vel * delta
		entry["state"] = state
		entry["vel"] = vel
		var bone: int = entry["index"]
		var child: int = entry["child"]
		var pose := skeleton.get_bone_global_pose(bone)
		var direction: Vector3
		if child >= 0:
			direction = skeleton.get_bone_global_pose(child).origin - pose.origin
		else:
			var parent := skeleton.get_bone_parent(bone)
			direction = pose.origin - skeleton.get_bone_global_pose(parent).origin
		if direction.length() < 0.0001:
			continue
		direction = direction.normalized()
		var desired := (direction + state * float(entry["gain"]) * 2.2).normalized()
		var rot := Quaternion(direction, desired)
		var angle := rot.get_angle()
		if angle > max_bone_angle:
			rot = Quaternion.IDENTITY.slerp(rot, max_bone_angle / angle)
		_rotate_global(bone, rot)
