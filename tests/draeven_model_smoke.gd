extends SceneTree

func _initialize() -> void:
    var visual_script := load("res://scripts/player/draeven_visual.gd") as Script
    if visual_script == null:
        _fail("Godot could not parse draeven_visual.gd.")
        return

    var visual := Node3D.new()
    visual.set_script(visual_script)
    visual.set("skinned_model_path", "res://assets/characters/draeven/draeven_Apose.glb")
    get_root().add_child(visual)
    await process_frame

    if not bool(visual.get("using_skinned_model")):
        visual.queue_free()
        _fail("DraevenVisual did not load the skinned GLB.")
        return

    var skeleton := _find_skeleton(visual)
    var animation_player := _find_animation_player(visual)
    if skeleton == null or animation_player == null:
        visual.queue_free()
        _fail("Loaded Draeven is missing Skeleton3D or AnimationPlayer.")
        return
    if skeleton.get_bone_count() != 58 or skeleton.find_bone("Sword") < 0:
        visual.queue_free()
        _fail("Draeven rig does not expose 58 bones and the Sword attachment bone.")
        return

    var expected_clips := ["idle-loop", "walk-loop", "run-loop", "attack_light", "attack_heavy", "combo", "finisher", "dodge", "hit_reaction", "weapon_switch", "death", "victory"]
    for clip in expected_clips:
        var resolved_clip := String(visual.call("_resolve_model_clip", clip))
        if resolved_clip.is_empty():
            visual.queue_free()
            _fail("Draeven is missing animation clip: " + clip)
            return

    var socket := visual.call("get_weapon_socket") as Marker3D
    if socket == null or not socket.get_parent() is BoneAttachment3D:
        visual.queue_free()
        _fail("Soul Arms socket was not attached to a bone.")
        return
    var attachment := socket.get_parent() as BoneAttachment3D
    if attachment.bone_name != &"Sword":
        visual.queue_free()
        _fail("Soul Arms socket is not attached to the dedicated Sword bone.")
        return

    visual.call("play_move", true)
    if not _expect_clip(animation_player, "walk-loop"):
        visual.queue_free()
        return
    visual.call("play_run")
    if not _expect_clip(animation_player, "run-loop"):
        visual.queue_free()
        return
    visual.call("play_attack", 3, false, 0)
    if not _expect_clip(animation_player, "finisher"):
        visual.queue_free()
        return
    visual.call("play_dodge", Vector3.RIGHT)
    if not _expect_clip(animation_player, "dodge"):
        visual.queue_free()
        return
    visual.call("set_weapon_form", 1)
    if not _expect_clip(animation_player, "weapon_switch"):
        visual.queue_free()
        return
    visual.call("play_hit_reaction")
    if not _expect_clip(animation_player, "hit_reaction"):
        visual.queue_free()
        return
    visual.call("play_victory")
    if not _expect_clip(animation_player, "victory"):
        visual.queue_free()
        return
    visual.call("play_death")
    if not _expect_clip(animation_player, "death"):
        visual.queue_free()
        return

    print("DRAEVEN_GODOT_RUNTIME_PASS")
    print("Skinned GLB loaded | 58 bones | 12 clips | weapon socket attached to Sword")
    visual.queue_free()
    quit(0)

func _expect_clip(player: AnimationPlayer, expected: String) -> bool:
    var current := String(player.current_animation)
    if current != expected:
        _fail("Expected animation '%s', got '%s'." % [expected, current])
        return false
    return true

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
