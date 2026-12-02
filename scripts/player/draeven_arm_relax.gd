extends Node
class_name DraevenArmRelax

## The source animations leave Draeven's arms in the wide A-pose of the rest skeleton.
## This lowers both upper arms toward a natural stance after every animation update.
## The correction fades out as an animation moves an arm away from its rest pose
## (attacks, dodges), so deliberate arm motion is kept.
## It is a separate node so it does not depend on the visual script internals.

@export var visual_path: NodePath = ^"../VisualRoot"
@export var arm_relax_degrees: float = 62.0
@export var fade_degrees: float = 35.0

var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var arm_bones: Array[Dictionary] = []

func _ready() -> void:
	# The visual builds its model in its own _ready; look for it afterwards.
	call_deferred("_setup")

func _setup() -> void:
	var visual := get_node_or_null(visual_path)
	if visual == null:
		return
	var skeletons := visual.find_children("*", "Skeleton3D", true, false)
	var players := visual.find_children("*", "AnimationPlayer", true, false)
	if skeletons.is_empty() or players.is_empty():
		return # procedural fallback visual: nothing to correct
	skeleton = skeletons[0] as Skeleton3D
	animation_player = players[0] as AnimationPlayer
	# Left arm points to +X and right arm to -X; a rotation about Z lowers each.
	for entry in [["LeftUpperArm", -1.0], ["RightUpperArm", 1.0]]:
		var bone_index := skeleton.find_bone(entry[0])
		if bone_index < 0:
			continue
		arm_bones.append({
			"index": bone_index,
			"sign": entry[1],
			"rest": skeleton.get_bone_global_rest(bone_index).basis.orthonormalized(),
		})
	if not arm_bones.is_empty():
		animation_player.mixer_applied.connect(_apply)

func _apply() -> void:
	if not is_instance_valid(skeleton):
		return
	for entry in arm_bones:
		var bone_index: int = entry["index"]
		var rest_basis: Basis = entry["rest"]
		var current: Basis = skeleton.get_bone_global_pose(bone_index).basis.orthonormalized()
		var moved := rad_to_deg((rest_basis.inverse() * current).get_rotation_quaternion().get_angle())
		var weight := 1.0 - clampf(moved / maxf(fade_degrees, 0.001), 0.0, 1.0)
		if weight <= 0.001:
			continue
		var corrected := Basis(Vector3.BACK, deg_to_rad(arm_relax_degrees) * float(entry["sign"]) * weight) * current
		var parent_basis := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone_index)).basis.orthonormalized()
		var local_basis := parent_basis.inverse() * corrected
		var rest_local := skeleton.get_bone_rest(bone_index).basis.orthonormalized()
		skeleton.set_bone_pose_rotation(bone_index, (rest_local.inverse() * local_basis).get_rotation_quaternion())
