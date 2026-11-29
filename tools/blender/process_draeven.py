import argparse
import os
import sys
import bpy

def arguments():
    argv = sys.argv
    argv = argv[argv.index("--") + 1:] if "--" in argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--reference", required=True)
    parser.add_argument("--output", required=True)
    return parser.parse_args(argv)

args = arguments()
for path in (args.input, args.reference):
    if not os.path.isfile(path):
        raise FileNotFoundError("Required asset missing: " + path)

# Import Draeven as the actual working asset.
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=args.input)
draeven_objects = list(bpy.context.scene.objects)
if not draeven_objects:
    raise RuntimeError("Draeven GLB imported no objects")

armatures = [o for o in draeven_objects if o.type == "ARMATURE"]
meshes = [o for o in draeven_objects if o.type == "MESH"]
if not armatures:
    raise RuntimeError("No armature found in Draeven GLB")
if not meshes:
    raise RuntimeError("No mesh found in Draeven GLB")

# Load the supplied .blend as a separate, hidden reference collection.
reference_collection = bpy.data.collections.new("REFERENCE_ONLY_Vergil")
bpy.context.scene.collection.children.link(reference_collection)
with bpy.data.libraries.load(args.reference, link=False) as (source, target):
    target.objects = list(source.objects)
for obj in target.objects:
    if obj is not None:
        reference_collection.objects.link(obj)
        obj.hide_viewport = True
        obj.hide_render = True

# Keep the reference out of the exported selection. This stage is deliberately
# non-destructive: it validates the source rig and produces a clean GLB copy.
bpy.ops.object.select_all(action="DESELECT")
for obj in draeven_objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = armatures[0]

os.makedirs(os.path.dirname(args.output), exist_ok=True)
bpy.ops.export_scene.gltf(
    filepath=args.output,
    export_format="GLB",
    use_selection=True,
    export_animations=True,
    export_skins=True,
    export_apply=False,
)

report_path = os.path.join(os.path.dirname(args.output), "report.txt")
with open(report_path, "w", encoding="utf-8") as report:
    report.write("Draeven Blender pipeline: PASS\n")
    report.write("Blender: " + bpy.app.version_string + "\n")
    report.write("Meshes: " + str(len(meshes)) + "\n")
    report.write("Armatures: " + str(len(armatures)) + "\n")
    for armature in armatures:
        report.write("Armature: " + armature.name + "\n")
        report.write("Bones: " + str(len(armature.data.bones)) + "\n")
        report.write("Actions: " + str(len(bpy.data.actions)) + "\n")
    report.write("Reference loaded separately: " + args.reference + "\n")
    report.write("Output: " + args.output + "\n")

print("DRAEVEN_PIPELINE_PASS")
