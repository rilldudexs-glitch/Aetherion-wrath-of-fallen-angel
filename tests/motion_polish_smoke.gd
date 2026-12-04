extends SceneTree

func _fail(msg: String) -> void:
	push_error("MOTION POLISH FAILED: " + msg)
	quit(1)

func _initialize() -> void:
	var p := (load("res://scenes/player/draeven.tscn") as PackedScene).instantiate()
	root.add_child(p)
	for i in 10:
		await process_frame
	var polish = p.get_node_or_null("MotionPolish")
	if polish == null or polish.skeleton == null:
		_fail("MotionPolish missing or no skeleton")
		return
	if polish.spring_bones.size() < 20:
		_fail("too few spring bones: %d" % polish.spring_bones.size())
		return
	var sk: Skeleton3D = polish.skeleton
	var coat := sk.find_bone("CoatBackL2")
	var base := sk.get_bone_pose_rotation(coat)
	var max_angle := 0.0
	for i in 60:
		p.velocity = Vector3(0, 0, -6.0)
		await process_frame
		var rot := sk.get_bone_pose_rotation(coat)
		if not rot.is_normalized():
			_fail("non-normalized rotation")
			return
		max_angle = maxf(max_angle, base.angle_to(rot))
	for i in sk.get_bone_count():
		var o := sk.get_bone_global_pose(i).origin
		if is_nan(o.x) or is_nan(o.y) or is_nan(o.z):
			_fail("NaN bone " + sk.get_bone_name(i))
			return
	print("coat bone max deviation (rad): ", max_angle)
	if max_angle < 0.02:
		_fail("spring bones did not move")
		return
	print("MOTION POLISH SMOKE PASSED")
	quit()
