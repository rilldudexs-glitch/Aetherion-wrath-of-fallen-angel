# Karakter pemain low-poly bersudut (baju biru, syal merah). Menghadap -Z.
# Nama node LeftLeg, RightLeg, WeaponArmPivot dipakai vertical_slice.gd.
extends RefCounted

const SKIN := Color(0.91, 0.71, 0.56)
const HAIR := Color(0.16, 0.11, 0.10)
const SHIRT := Color(0.20, 0.38, 0.75)
const SLEEVE := Color(0.27, 0.45, 0.82)
const PANTS := Color(0.19, 0.21, 0.32)
const BOOT := Color(0.30, 0.20, 0.15)
const GOLD := Color(0.85, 0.63, 0.29)
const SCARF := Color(0.86, 0.22, 0.30)
const STEEL := Color(0.80, 0.86, 0.96)

static func build(parent: Node3D) -> Node3D:
	var v := Node3D.new()
	parent.add_child(v)
	# pinggul, dada (bahu lebar, pinggang ramping), sabuk
	_prism(v, Vector3(0, 0.78, 0), Vector2(0.36, 0.23), Vector2(0.34, 0.22), 0.16, PANTS)
	_prism(v, Vector3(0, 0.89, 0), Vector2(0.37, 0.24), Vector2(0.37, 0.24), 0.07, GOLD)
	_prism(v, Vector3(0, 1.20, 0), Vector2(0.56, 0.30), Vector2(0.34, 0.22), 0.56, SHIRT)
	# kepala berahang: dagu sempit, dahi lebar
	_prism(v, Vector3(0, 1.62, 0), Vector2(0.27, 0.25), Vector2(0.16, 0.18), 0.14, SKIN)
	_prism(v, Vector3(0, 1.76, 0), Vector2(0.27, 0.26), Vector2(0.27, 0.25), 0.14, SKIN)
	for x: float in [-0.062, 0.062]:
		_box(v, Vector3(x, 1.73, -0.133), Vector3(0.05, 0.035, 0.012), HAIR)
	# rambut: topi bersudut, belakang, dan tiga jambul
	_prism(v, Vector3(0, 1.87, 0.01), Vector2(0.24, 0.24), Vector2(0.31, 0.30), 0.10, HAIR)
	_box(v, Vector3(0, 1.74, 0.14), Vector3(0.29, 0.24, 0.06), HAIR)
	for i in 3:
		var tuft := _prism(v, Vector3(-0.09 + i * 0.09, 1.91, -0.11), Vector2(0.01, 0.01), Vector2(0.09, 0.08), 0.16, HAIR)
		tuft.rotation = Vector3(-1.1, 0, 0.35 - i * 0.3)
	# syal dan ekornya
	_prism(v, Vector3(0, 1.51, 0), Vector2(0.25, 0.25), Vector2(0.34, 0.29), 0.11, SCARF)
	var at := Vector3(0.06, 1.50, 0.18)
	for i in 4:
		var flap := _box(v, at + Vector3(0, -0.05 * i, 0.13 * i), Vector3(0.13 - i * 0.02, 0.035, 0.16), SCARF)
		flap.rotation.x = 0.35
	for side: float in [-1.0, 1.0]:
		var leg := _pivot(v, "LeftLeg" if side < 0 else "RightLeg", Vector3(0.12 * side, 0.76, 0))
		_prism(leg, Vector3(0, -0.18, 0), Vector2(0.18, 0.19), Vector2(0.13, 0.14), 0.36, PANTS)
		_prism(leg, Vector3(0, -0.50, 0), Vector2(0.14, 0.15), Vector2(0.11, 0.12), 0.30, PANTS)
		_prism(leg, Vector3(0, -0.68, -0.01), Vector2(0.14, 0.16), Vector2(0.17, 0.19), 0.14, BOOT)
		_box(leg, Vector3(0, -0.72, -0.10), Vector3(0.15, 0.08, 0.14), BOOT)
	var left := _pivot(v, "LeftArm", Vector3(-0.34, 1.41, 0))
	left.rotation.z = -0.14
	_arm(left)
	var right := _pivot(v, "WeaponArmPivot", Vector3(0.34, 1.41, 0))
	_arm(right)
	# pedang: gagang di genggaman, bilah maju ke -Z agak turun
	var sword := _pivot(right, "Sword", Vector3(0, -0.60, 0))
	sword.rotation.x = -0.35
	_box(sword, Vector3(0, 0, 0.02), Vector3(0.045, 0.05, 0.22), BOOT)
	_box(sword, Vector3(0, 0, -0.11), Vector3(0.07, 0.22, 0.045), GOLD)
	_box(sword, Vector3(0, 0, -0.55), Vector3(0.03, 0.10, 0.84), STEEL)
	var tip := _prism(sword, Vector3(0, 0, -1.04), Vector2(0.004, 0.004), Vector2(0.03, 0.10), 0.14, STEEL)
	tip.rotation.x = -PI / 2
	# origin CharacterBody3D ada di tengah kapsul: turunkan supaya kaki menapak
	for c: Node3D in v.get_children():
		c.position.y -= 0.96
	return v

static func _arm(p: Node3D) -> void:
	_prism(p, Vector3(0, 0.0, 0), Vector2(0.14, 0.17), Vector2(0.17, 0.19), 0.11, SHIRT)
	_prism(p, Vector3(0, -0.17, 0), Vector2(0.13, 0.14), Vector2(0.10, 0.11), 0.26, SLEEVE)
	_prism(p, Vector3(0, -0.43, 0), Vector2(0.11, 0.12), Vector2(0.08, 0.09), 0.26, SKIN)
	_box(p, Vector3(0, -0.60, 0), Vector3(0.09, 0.11, 0.11), SKIN)

static func _pivot(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = label
	n.position = at
	parent.add_child(n)
	return n

static func _box(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	return _prism(parent, at, Vector2(size.x, size.z), Vector2(size.x, size.z), size.y, tint)

# prisma terpancung bersisi datar: top/bottom = (lebar x, tebal z)
static func _prism(parent: Node3D, at: Vector3, top: Vector2, bottom: Vector2, height: float, tint: Color) -> MeshInstance3D:
	var p: Array[Vector3] = []
	for level: Array in [[bottom, -height / 2], [top, height / 2]]:
		var s: Vector2 = level[0] / 2.0
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(Vector3(c.x * s.x, level[1], c.y * s.y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for f: Array in [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		for i: int in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(p[f[i]])
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.85
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m
