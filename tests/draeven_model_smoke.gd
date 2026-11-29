extends SceneTree

const EXPECTED_CLIPS: Array[String] = [
    "idle-loop", "walk-loop", "run-loop",
    "attack_light", "attack_heavy", "combo", "finisher",
    "dodge", "hit_reaction", "weapon_switch", "death", "victory",
]

func _initialize() -> void:
    var packed_model := load("res://draeven_Apose.glb") as PackedScene
    if packed_model == null:
        _fail("Godot could not import draeven_Apose.glb as a PackedScene.")
        return

    var instance := packed_model.instantiate()
    var skeleton := _find_skeleton(instance)
    var animation_player := _find_animation_player(instance)

    if skeleton == null:
        instance.free()
        _fail("Imported Draeven GLB has no Skeleton3D.")
        return
    if animation_player == null:
        instance.free()
        _fail("Imported Draeven GLB has no AnimationPlayer.")
        return
    if skeleton.get_bone_count() != 58:
        instance.free()
        _fail("Expected 58 bones, found %d." % skeleton.get_bone_count())
        return
    if skeleton.find_bone("Sword") < 0:
        instance.free()
        _fail("Dedicated Sword attachment bone is missing.")
        return

    var available_clips := animation_player.get_animation_list()
    print("IMPORTED_DRAEVEN_CLIPS: ", available_clips)
    var missing: Array[String] = []
    for clip in EXPECTED_CLIPS:
        if not animation_player.has_animation(clip):
            missing.append(clip)
    if not missing.is_empty():
        instance.free()
        _fail("Missing animation clips in Godot import: " + ", ".join(missing))
        return

    print("DRAEVEN_GODOT_IMPORT_PASS")
    print("Bones: %d | Animation clips: %d | Sword bone: %d" % [
        skeleton.get_bone_count(),
        animation_player.get_animation_list().size(),
        skeleton.find_bone("Sword"),
    ])
    instance.free()
    quit(0)

func _find_skeleton(node: Node) -> Skeleton3D:
    if node is Skeleton3D:
        return node as Skeleton3D
    for child in node.get_children():
        var found := _find_skeleton(child)
        if found != null:
            return found
    return null

func _find_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for child in node.get_children():
        var found := _find_animation_player(child)
        if found != null:
            return found
    return null

func _fail(message: String) -> void:
    push_error(message)
    quit(1)
