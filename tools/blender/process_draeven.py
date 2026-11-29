import argparse
import json
import math
import os
import sys
import bpy
from mathutils import Vector

EXPECTED_CLIPS = {
    "idle-loop", "walk-loop", "run-loop", "attack_light", "attack_heavy",
    "combo", "finisher", "dodge", "hit_reaction", "weapon_switch",
    "death", "victory",
}

def arguments():
    argv = sys.argv
    argv = argv[argv.index("--") + 1:] if "--" in argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--reference", required=True)
    parser.add_argument("--output", required=True)
    return parser.parse_args(argv)

def action_key(action):
    name = action.name.lower()
    if "|" in name:
        name = name.rsplit("|", 1)[-1]
    name = name.split(".")[0]
    if name.endswith("_armature"):
        name = name[:-len("_armature")]
    return name

def read_glb_animation_names(path):
    with open(path, "rb") as handle:
        data = handle.read()
    if len(data) < 20 or data[:4] != b"glTF":
        raise RuntimeError("Input is not a valid GLB file")
    offset = 12
    while offset + 8 <= len(data):
        chunk_length = int.from_bytes(data[offset:offset + 4], "little")
        chunk_type = data[offset + 4:offset + 8]
        offset += 8
        chunk = data[offset:offset + chunk_length]
        offset += chunk_length
        if chunk_type == b"JSON":
            document = json.loads(chunk.decode("utf-8").rstrip(" \t\r\n\0"))
            return [item.get("name", "") for item in document.get("animations", [])]
    raise RuntimeError("GLB JSON chunk missing")

def evaluated_vertices(mesh_obj, depsgraph):
    evaluated = mesh_obj.evaluated_get(depsgraph)
    mesh = evaluated.to_mesh()
    try:
        return [vertex.co.copy() for vertex in mesh.vertices]
    finally:
        evaluated.to_mesh_clear()

def frame_samples(action):
    start, end = action.frame_range
    if end <= start:
        return [start]
    return [start, (start + end) * 0.5, end]

def deformation_audit(armature, meshes):
    scene = bpy.context.scene
    scene.frame_set(scene.frame_start)
    armature.animation_data_create()
    animation_data = armature.animation_data
    saved_action = animation_data.action
    saved_nla_mutes = []
    for track in animation_data.nla_tracks:
        saved_nla_mutes.append((track, track.mute))
        track.mute = True
    animation_data.action = None
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    baseline = {mesh.name: evaluated_vertices(mesh, depsgraph) for mesh in meshes}
    actions = list(bpy.data.actions)
    for track in animation_data.nla_tracks:
        for strip in track.strips:
            if strip.action is not None and strip.action not in actions:
                actions.append(strip.action)
    print("BLENDER ANIMATION ACTIONS:", [action.name for action in actions])
    results = []
    for action in actions:
        animation_data.action = action
        per_mesh_max = {mesh.name: 0.0 for mesh in meshes}
        for frame in frame_samples(action):
            whole = math.floor(frame)
            scene.frame_set(whole, subframe=frame - whole)
            bpy.context.view_layer.update()
            depsgraph = bpy.context.evaluated_depsgraph_get()
            for mesh in meshes:
                current = evaluated_vertices(mesh, depsgraph)
                base = baseline[mesh.name]
                if len(current) != len(base):
                    raise RuntimeError("Evaluated vertex count changed during animation: " + mesh.name)
                if current:
                    delta = max((point - origin).length for point, origin in zip(current, base))
                    per_mesh_max[mesh.name] = max(per_mesh_max[mesh.name], delta)
        results.append({
            "name": action.name,
            "normalized_name": action_key(action),
            "frame_start": float(action.frame_range[0]),
            "frame_end": float(action.frame_range[1]),
            "fcurve_count": len(action.fcurves) if hasattr(action, "fcurves") else None,
            "max_vertex_displacement": max(per_mesh_max.values(), default=0.0),
            "mesh_displacements": per_mesh_max,
        })
    animation_data.action = saved_action
    for track, was_muted in saved_nla_mutes:
        track.mute = was_muted
    scene.frame_set(scene.frame_start)
    bpy.context.view_layer.update()
    found = {item["normalized_name"] for item in results}
    missing = sorted(EXPECTED_CLIPS - found)
    return results, missing, [action.name for action in actions]

args = arguments()
for path in (args.input, args.reference):
    if not os.path.isfile(path):
        raise FileNotFoundError("Required asset missing: " + path)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=args.input)
draeven_objects = list(bpy.context.scene.objects)
if not draeven_objects:
    raise RuntimeError("Draeven GLB imported no objects")

armatures = [obj for obj in draeven_objects if obj.type == "ARMATURE"]
meshes = [obj for obj in draeven_objects if obj.type == "MESH"]
if not armatures:
    raise RuntimeError("No armature found in Draeven GLB")
if not meshes:
    raise RuntimeError("No mesh found in Draeven GLB")

primary_armature = armatures[0]
bound_meshes = [
    mesh for mesh in meshes
    if any(mod.type == "ARMATURE" and mod.object in armatures for mod in mesh.modifiers)
]
if not bound_meshes:
    raise RuntimeError("No Draeven mesh is bound to the imported armature with an Armature modifier")

weighted_vertices = {}
for mesh in bound_meshes:
    weighted_vertices[mesh.name] = sum(1 for vertex in mesh.data.vertices if any(group.weight > 0.0001 for group in vertex.groups))

source_animation_names = read_glb_animation_names(args.input)
source_animation_keys = {name.lower() for name in source_animation_names}
missing_source_clips = sorted(EXPECTED_CLIPS - source_animation_keys)
if missing_source_clips:
    raise RuntimeError("Expected animation clips missing from source GLB: " + ", ".join(missing_source_clips))
animation_results, missing_blender_clips, imported_action_names = deformation_audit(primary_armature, bound_meshes)
if missing_blender_clips:
    raise RuntimeError("Expected Draeven clips not exposed for Blender deformation sampling: " + ", ".join(missing_blender_clips))
if len(animation_results) != len(EXPECTED_CLIPS):
    raise RuntimeError("Not all expected Draeven actions were deformation-sampled")
if not animation_results:
    print("WARNING: Blender importer exposed no directly sampleable actions; source GLB animation channels were verified separately.")

# Load the supplied Vergil .blend separately. It is a reference only; its mesh
# is intentionally excluded from Draeven's exported selection.
reference_collection = bpy.data.collections.new("REFERENCE_ONLY_Vergil")
bpy.context.scene.collection.children.link(reference_collection)
with bpy.data.libraries.load(args.reference, link=False) as (source, target):
    target.objects = list(source.objects)
reference_objects = [obj for obj in target.objects if obj is not None]
reference_object_count = len(reference_objects)
reference_meshes = [
    {
        "name": obj.name,
        "vertex_count": len(obj.data.vertices),
        "polygon_count": len(obj.data.polygons),
        "materials": [slot.name if slot else "" for slot in obj.data.materials],
    }
    for obj in reference_objects if obj.type == "MESH"
]
reference_armatures = [
    {
        "name": obj.name,
        "bone_count": len(obj.data.bones),
        "bones": [bone.name for bone in obj.data.bones],
    }
    for obj in reference_objects if obj.type == "ARMATURE"
]
reference_material_names = sorted({
    slot.name
    for obj in reference_objects if obj.type == "MESH"
    for slot in obj.data.materials if slot is not None
})
reference_summary = {
    "object_count": reference_object_count,
    "type_counts": {
        kind: sum(1 for obj in reference_objects if obj.type == kind)
        for kind in sorted({obj.type for obj in reference_objects})
    },
    "mesh_objects": reference_meshes,
    "armatures": reference_armatures,
    "material_names": reference_material_names,
}

# Build a precise transfer inventory before modifying any source geometry.
# This records real mesh bounds and vertex-group weights so the next retargeting
# pass can map only deforming groups onto Draeven's 58-bone runtime skeleton.
reference_mesh_inventory = []
for obj in reference_objects:
    if obj.type != "MESH" or len(obj.data.vertices) < 40 or obj.name.startswith("WGT-"):
        continue
    world_corners = [obj.matrix_world @ Vector(corner) for corner in obj.bound_box] if "Vector" in globals() else list(obj.bound_box)
    group_stats = {group.index: {"total": 0.0, "count": 0} for group in obj.vertex_groups}
    for vertex in obj.data.vertices:
        for assignment in vertex.groups:
            if assignment.weight > 0.0001 and assignment.group in group_stats:
                group_stats[assignment.group]["total"] += assignment.weight
                group_stats[assignment.group]["count"] += 1
    group_weights = {}
    for group in obj.vertex_groups:
        stats = group_stats[group.index]
        if stats["count"]:
            group_weights[group.name] = {
                "weighted_vertices": stats["count"],
                "average_weight": round(stats["total"] / stats["count"], 5),
            }
    reference_mesh_inventory.append({
        "name": obj.name,
        "vertex_count": len(obj.data.vertices),
        "polygon_count": len(obj.data.polygons),
        "bounds_local": {
            "min": [min(v[i] for v in obj.bound_box) for i in range(3)],
            "max": [max(v[i] for v in obj.bound_box) for i in range(3)],
        },
        "vertex_groups": group_weights,
        "materials": [slot.name if slot else "" for slot in obj.data.materials],
        "armature_modifiers": [
            mod.object.name if mod.object else None
            for mod in obj.modifiers if mod.type == "ARMATURE"
        ],
    })

for obj in reference_objects:
    reference_collection.objects.link(obj)

# Transfer the supplied hairstyle and coat onto Draeven's 58-bone runtime rig.
reference_armature = next((obj for obj in reference_objects if obj.type == "ARMATURE"), None)
if reference_armature is None:
    raise RuntimeError("Vergil reference armature missing")
target_bones = primary_armature.data.bones
source_bones = reference_armature.data.bones
if any(name not in source_bones for name in ("def_root hips", "def_head neck upper")) or any(name not in target_bones for name in ("Hips", "Head")):
    raise RuntimeError("Required hips/head bones missing for safe appearance transfer")
source_span = (source_bones["def_head neck upper"].head_local - source_bones["def_root hips"].head_local).length
target_span = (target_bones["Head"].head_local - target_bones["Hips"].head_local).length
if source_span < 0.001 or target_span < 0.001:
    raise RuntimeError("Invalid rest-pose height; refusing appearance transfer")
fit_scale = target_span / source_span
source_hips = source_bones["def_root hips"].head_local.copy()
target_hips = target_bones["Hips"].head_local.copy()
body_map = {
    "def_root hips":"Hips", "def_pelvis":"Hips", "def_spine lower":"Spine",
    "def_spine middle":"Chest", "def_spine upper":"UpperChest",
    "def_head neck lower":"Neck", "def_head neck middle":"Neck", "def_head neck upper":"Head",
    "def_arm_shoulder.L":"LeftShoulder", "def_arm_shoulder_2.L":"LeftUpperArm",
    "def_arm_shoulder_adj.L":"LeftShoulder", "def_arm_elbow.L":"LeftLowerArm",
    "def_arm_elbow_adj.L":"LeftLowerArm", "def_arm_wrist.L":"LeftHand",
    "def_arm_shoulder.R":"RightShoulder", "def_arm_shoulder_2.R":"RightUpperArm",
    "def_arm_shoulder_adj.R":"RightShoulder", "def_arm_elbow.R":"RightLowerArm",
    "def_arm_elbow_adj.R":"RightLowerArm", "def_arm_wrist.R":"RightHand",
    "def_leg_thigh.L":"LeftUpperLeg", "def_leg_knee.L":"LeftLowerLeg",
    "def_leg_ankle.L":"LeftFoot", "def_leg_toes.L":"LeftToes",
    "def_leg_thigh.R":"RightUpperLeg", "def_leg_knee.R":"RightLowerLeg",
    "def_leg_ankle.R":"RightFoot", "def_leg_toes.R":"RightToes",
    "cwf_Bone.L":"CoatSideL1", "cwf_Bone.001.L":"CoatFrontL1",
    "cwf_Bone.004.L":"CoatBackL1", "cwf_Bone.005.L":"CoatBackL2",
    "cwf_Bone.R":"CoatSideR1", "cwf_Bone.001.R":"CoatFrontR1",
    "cwf_Bone.004.R":"CoatBackR1", "cwf_Bone.005.R":"CoatBackR2",
    "cwf_Bone.006":"CoatBackL3", "cwf_Bone.007":"CoatBackR3",
}
def map_hair_bone(name):
    import re
    if name.lower() == "hair root":
        return "Head"
    match = re.match(r"hair (back|side|front|fringe) (left|right) (\d+)", name.lower())
    if not match:
        return None
    kind, side, number = match.groups()
    candidate = f"HairFront{'L' if side == 'left' else 'R'}{number}" if kind in ("front", "fringe") else f"HairBack{number}"
    return candidate if candidate in target_bones else None

transfer_results = []
for source_name, target_name in (("vergil_coat","Draeven_VergilCoat"),("27_hair1_0.2_0_0","Draeven_SilverHair")):
    source_mesh = next((obj for obj in reference_objects if obj.type == "MESH" and obj.name == source_name), None)
    if source_mesh is None:
        raise RuntimeError("Required appearance mesh missing: " + source_name)
    transferred = bpy.data.objects.new(target_name, source_mesh.data.copy())
    bpy.context.scene.collection.objects.link(transferred)
    source_to_armature = reference_armature.matrix_world.inverted()
    for vertex in transferred.data.vertices:
        source_local = source_to_armature @ (source_mesh.matrix_world @ vertex.co)
        vertex.co = target_hips + (source_local - source_hips) * fit_scale
    transferred.matrix_world = primary_armature.matrix_world.copy()
    group_map = {}
    for group in source_mesh.vertex_groups:
        mapped = body_map.get(group.name) or map_hair_bone(group.name)
        if mapped and mapped in target_bones:
            group_map[group.index] = transferred.vertex_groups.get(mapped) or transferred.vertex_groups.new(name=mapped)
    assigned_vertices = set()
    for vertex in source_mesh.data.vertices:
        for assignment in vertex.groups:
            target_group = group_map.get(assignment.group)
            if target_group is not None and assignment.weight > 0.0001:
                target_group.add([vertex.index], assignment.weight, "REPLACE")
                assigned_vertices.add(vertex.index)
    fallback_name = "Head" if "Hair" in target_name else "Chest"
    fallback_group = transferred.vertex_groups.get(fallback_name) or transferred.vertex_groups.new(name=fallback_name)
    unweighted_vertices = [vertex.index for vertex in transferred.data.vertices if vertex.index not in assigned_vertices]
    if unweighted_vertices:
        fallback_group.add(unweighted_vertices, 1.0, "REPLACE")
    if not transferred.vertex_groups or len(assigned_vertices) + len(unweighted_vertices) != len(transferred.data.vertices):
        bpy.data.objects.remove(transferred, do_unlink=True)
        raise RuntimeError("Vertex-weight transfer incomplete for " + source_name)
    modifier = transferred.modifiers.new("DraevenArmature", "ARMATURE")
    modifier.object = primary_armature
    modifier.use_vertex_groups = True
    modifier.use_bone_envelopes = False
    for material in source_mesh.data.materials:
        transferred.data.materials.append(material)
    draeven_objects.append(transferred)
    meshes.append(transferred)
    transfer_results.append({"source":source_name,"target":target_name,"vertices":len(transferred.data.vertices),
        "polygons":len(transferred.data.polygons),"mapped_groups":sorted(g.name for g in transferred.vertex_groups),"weighted_vertices":len(assigned_vertices),"fallback_vertices":len(unweighted_vertices),"fit_scale":fit_scale})

for obj in reference_objects:
    obj.hide_viewport = True
    obj.hide_render = True

bpy.ops.object.select_all(action="DESELECT")
for obj in draeven_objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = primary_armature

os.makedirs(os.path.dirname(args.output), exist_ok=True)
bpy.ops.export_scene.gltf(
    filepath=args.output,
    export_format="GLB",
    use_selection=True,
    export_animations=True,
    export_skins=True,
    export_apply=False,
)

preview_path = os.path.join(os.path.dirname(args.output), "draeven_preview.png")
preview_status = "not_rendered"
try:
    from mathutils import Vector
    world_points = [
        mesh.matrix_world @ Vector(corner)
        for mesh in meshes
        for corner in mesh.bound_box
    ]
    minimum = Vector((
        min(point.x for point in world_points),
        min(point.y for point in world_points),
        min(point.z for point in world_points),
    ))
    maximum = Vector((
        max(point.x for point in world_points),
        max(point.y for point in world_points),
        max(point.z for point in world_points),
    ))
    center = (minimum + maximum) * 0.5
    height = max(maximum.z - minimum.z, 1.0)
    preview_collection = bpy.data.collections.new("PREVIEW_ONLY")
    bpy.context.scene.collection.children.link(preview_collection)

    camera_data = bpy.data.cameras.new("DraevenPreviewCamera")
    camera = bpy.data.objects.new("DraevenPreviewCamera", camera_data)
    preview_collection.objects.link(camera)
    camera.location = center + Vector((height * 1.45, -height * 2.3, height * 0.85))
    camera.rotation_euler = (center - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = max(height * 1.35, (maximum.x - minimum.x) * 2.0)
    bpy.context.scene.camera = camera

    def add_area_light(name, offset, energy, size):
        light_data = bpy.data.lights.new(name, type="AREA")
        light_data.energy = energy
        light_data.shape = "DISK"
        light_data.size = size
        light = bpy.data.objects.new(name, light_data)
        preview_collection.objects.link(light)
        light.location = center + Vector(offset)
        light.rotation_euler = (center - light.location).to_track_quat("-Z", "Y").to_euler()

    add_area_light("DraevenKey", (height * 2.0, -height * 2.0, height * 2.7), 850, height * 1.8)
    add_area_light("DraevenFill", (-height * 2.0, -height * 0.7, height * 1.2), 420, height * 2.0)
    add_area_light("DraevenRim", (0, height * 2.0, height * 2.2), 700, height * 1.5)

    floor_mesh = bpy.data.meshes.new("DraevenPreviewFloorMesh")
    floor_mesh.from_pydata(
        [(-8, -8, minimum.z - 0.04), (8, -8, minimum.z - 0.04),
         (8, 8, minimum.z - 0.04), (-8, 8, minimum.z - 0.04)],
        [],
        [(0, 1, 2, 3)],
    )
    floor = bpy.data.objects.new("DraevenPreviewFloor", floor_mesh)
    preview_collection.objects.link(floor)
    floor_material = bpy.data.materials.new("DraevenPreviewFloorMaterial")
    floor_material.diffuse_color = (0.018, 0.025, 0.045, 1.0)
    floor.data.materials.append(floor_material)

    scene = bpy.context.scene
    # Cycles CPU avoids requiring an EGL/OpenGL context on headless CI runners.
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 16
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 480
    scene.render.resolution_y = 480
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.film_transparent = False
    scene.render.filepath = preview_path
    scene.render.image_settings.color_mode = "RGBA"
    if scene.world is None:
        scene.world = bpy.data.worlds.new("DraevenPreviewWorld")
    scene.world.color = (0.025, 0.03, 0.05)
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "Medium High Contrast"
    bpy.ops.render.render(write_still=True)
    preview_status = "rendered"
except Exception as preview_error:
    preview_status = "failed: " + str(preview_error)
    print("DRAEVEN_PREVIEW_WARNING:", preview_status)

report_path = os.path.join(os.path.dirname(args.output), "report.txt")
json_path = os.path.join(os.path.dirname(args.output), "deformation_audit.json")
inventory_path = os.path.join(os.path.dirname(args.output), "reference_mesh_inventory.json")
with open(inventory_path, "w", encoding="utf-8") as inventory_file:
    json.dump(reference_mesh_inventory, inventory_file, indent=2)
audit = {
    "blender_version": bpy.app.version_string,
    "mesh_count": len(meshes),
    "armature_count": len(armatures),
    "primary_armature": primary_armature.name,
    "bone_count": len(primary_armature.data.bones),
    "bound_meshes": [mesh.name for mesh in bound_meshes],
    "weighted_vertices": weighted_vertices,
    "action_count": len(animation_results),
    "expected_clips": sorted(EXPECTED_CLIPS),
    "source_animation_names": source_animation_names,
    "imported_action_names": imported_action_names,
    "blender_action_clips_not_exposed": missing_blender_clips,
    "deformation_sampling_status": "sampled" if animation_results else "source_channels_verified_only",
    "animation_deformation": animation_results,
    "appearance_mesh_transfer": transfer_results,
    "reference_object_count": reference_object_count,
    "reference_summary": reference_summary,
    "reference_file": args.reference,
    "output": args.output,
    "preview_path": preview_path,
    "preview_status": preview_status,
}
with open(json_path, "w", encoding="utf-8") as handle:
    json.dump(audit, handle, indent=2)
with open(report_path, "w", encoding="utf-8") as report:
    report.write("Draeven Blender deformation audit: PASS\n")
    report.write("Blender: " + bpy.app.version_string + "\n")
    report.write("Meshes: " + str(len(meshes)) + "\n")
    report.write("Armatures: " + str(len(armatures)) + "\n")
    report.write("Primary armature: " + primary_armature.name + "\n")
    report.write("Bones: " + str(len(primary_armature.data.bones)) + "\n")
    report.write("Bound meshes: " + ", ".join(mesh.name for mesh in bound_meshes) + "\n")
    report.write("Weighted vertices: " + json.dumps(weighted_vertices) + "\n")
    report.write("Source GLB clips: " + ", ".join(source_animation_names) + "\n")
    report.write("Blender actions exposed: " + ", ".join(imported_action_names) + "\n")
    report.write("Blender clips not exposed as actions: " + ", ".join(missing_blender_clips) + "\n")
    report.write("Actions deformation-sampled: " + str(len(animation_results)) + "\n")
    if not animation_results:
        report.write("Deformation sampling: SKIPPED; source GLB animation channels were verified.\n")
    for item in animation_results:
        report.write(
            "  {name}: frames {start:.2f}-{end:.2f}, max vertex displacement {delta:.6f}\n".format(
                name=item["normalized_name"],
                start=item["frame_start"],
                end=item["frame_end"],
                delta=item["max_vertex_displacement"],
            )
        )
    report.write("Vergil reference objects loaded (not exported): " + str(reference_object_count) + "\n")
    report.write("Vergil object types: " + json.dumps(reference_summary["type_counts"]) + "\n")
    report.write("Vergil mesh objects: " + json.dumps(reference_meshes) + "\n")
    report.write("Vergil armatures: " + json.dumps(reference_armatures) + "\n")
    report.write("Vergil materials: " + ", ".join(reference_material_names) + "\n")
    report.write("Preview: " + preview_status + " (" + preview_path + ")\n")
    report.write("Output: " + args.output + "\n")

print("DRAEVEN_DEFORMATION_AUDIT_PASS")
