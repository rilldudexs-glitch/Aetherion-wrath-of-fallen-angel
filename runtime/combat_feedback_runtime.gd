extends Node

const MAX_FLOATERS := 8

var active_floaters := 0
var active_impacts := 0

func show_damage(parent: Node3D, world_position: Vector3, amount: int, critical: bool = false) -> void:
	if parent == null or active_floaters >= MAX_FLOATERS:
		return
	var label := Label3D.new()
	label.text = ("CRIT  " if critical else "") + str(amount)
	label.position = world_position
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 30 if critical else 23
	label.outline_size = 5
	label.modulate = Color(1.0, 0.78, 0.28, 1.0) if critical else Color(0.92, 0.96, 1.0, 1.0)
	parent.add_child(label)
	active_floaters += 1
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position", world_position + Vector3(0, 1.15, 0), 0.52)
	tween.tween_property(label, "modulate:a", 0.0, 0.52)
	tween.chain().tween_callback(func() -> void:
		active_floaters = maxi(0, active_floaters - 1)
		label.queue_free()
	)

func spawn_impact(parent: Node3D, world_position: Vector3, heavy: bool = false) -> void:
	if parent == null or active_impacts >= 8:
		return
	var pulse := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.24
	sphere.height = 0.48
	pulse.mesh = sphere
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.72, 0.3, 0.72)
	pulse.material_override = material
	pulse.position = world_position
	pulse.scale = Vector3.ONE * 0.25
	parent.add_child(pulse)
	active_impacts += 1
	var tween := pulse.create_tween()
	tween.set_parallel(true)
	tween.tween_property(pulse, "scale", Vector3.ONE * (1.65 if heavy else 1.05), 0.2)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.2)
	tween.chain().tween_callback(func() -> void:
		active_impacts = maxi(0, active_impacts - 1)
		pulse.queue_free()
	)
