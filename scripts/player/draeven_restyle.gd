extends Node
class_name DraevenRestyle

## Gives Draeven his own look: black-crimson coat with violet aether embroidery
## and dark ash-violet hair. Replaces the imported textures at runtime so the
## source model/pipeline stays untouched. Separate node, no dependency on the visual script.

const COAT_MAIN := preload("res://assets/characters/draeven/skins/coat_main.png")
const COAT_AUX := preload("res://assets/characters/draeven/skins/coat_aux.png")
const HAIR := preload("res://assets/characters/draeven/skins/hair.png")

@export var visual_path: NodePath = ^"../VisualRoot"
@export var skin_color: Color = Color(0.93, 0.84, 0.80)
@export var iris_color: Color = Color(0.85, 0.2, 0.3)
## Native Draeven clothing that duplicates the transferred Vergil coat/hair.
## Hidden by dropping those surfaces, otherwise you see two coats / two arms.
@export var hidden_native_materials: PackedStringArray = ["Coat", "Hair", "Armor", "Shirt", "Trim"]
## The transferred hair sits behind the native head; move it forward (mesh space).
@export var vergil_hair_offset: Vector3 = Vector3(0.0, 0.0, 0.025)
@export var trim_color: Color = Color(0.55, 0.25, 0.85)

func _ready() -> void:
	call_deferred("_apply")

func _apply() -> void:
	var visual := get_node_or_null(visual_path)
	if visual == null:
		return
	for node in visual.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		_rebuild_mesh(mi)
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as StandardMaterial3D
			if mat == null:
				continue
			var tex_name := ""
			if mat.albedo_texture:
				tex_name = mat.albedo_texture.resource_path.get_file()
			var replacement := _replacement_for(mat, tex_name)
			if replacement != null:
				mi.set_surface_override_material(s, replacement)

func _rebuild_mesh(mi: MeshInstance3D) -> void:
	var source := mi.mesh
	var drop := false
	for s in source.get_surface_count():
		var m := source.surface_get_material(s)
		if m != null and hidden_native_materials.has(m.resource_name):
			drop = true
		if m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture \
				and (m as BaseMaterial3D).albedo_texture.resource_path.get_file().contains("Tex_0133"):
			drop = true
	if not drop:
		return
	var rebuilt := ArrayMesh.new()
	for s in source.get_surface_count():
		var mat := source.surface_get_material(s)
		if mat != null and hidden_native_materials.has(mat.resource_name):
			continue
		var arrays := source.surface_get_arrays(s)
		var tex_name := ""
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture:
			tex_name = (mat as BaseMaterial3D).albedo_texture.resource_path.get_file()
		if tex_name.contains("Tex_0133") and vergil_hair_offset != Vector3.ZERO:
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in verts.size():
				verts[i] += vergil_hair_offset
			arrays[Mesh.ARRAY_VERTEX] = verts
		rebuilt.add_surface_from_arrays(source.surface_get_primitive_type(s), arrays, [], {}, source.surface_get_format(s))
		rebuilt.surface_set_material(rebuilt.get_surface_count() - 1, mat)
	rebuilt.custom_aabb = source.get_aabb()
	mi.mesh = rebuilt

func _replacement_for(mat: StandardMaterial3D, tex_name: String) -> StandardMaterial3D:
	var tex: Texture2D = null
	var color := mat.albedo_color
	if tex_name.contains("Tex_0065"):
		tex = COAT_MAIN
	elif tex_name.contains("Tex_0061"):
		tex = COAT_AUX
	elif tex_name.contains("Tex_0133"):
		tex = HAIR
	elif mat.resource_name == "Coat":
		color = Color(0.10, 0.03, 0.05)
	elif mat.resource_name == "Hair":
		color = Color(0.16, 0.13, 0.22)
	elif mat.resource_name == "Iris":
		color = iris_color
	elif mat.resource_name == "Trim":
		color = trim_color
	elif mat.resource_name == "Skin":
		color = skin_color
	else:
		return null
	var out := mat.duplicate() as StandardMaterial3D
	if tex != null:
		out.albedo_texture = tex
	else:
		out.albedo_color = color
	return out
