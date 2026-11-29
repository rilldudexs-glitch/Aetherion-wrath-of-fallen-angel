#!/usr/bin/env python3
"""Inspect every GLB stored in en.zip without requiring Blender."""
import json
import struct
import sys
import zipfile
from pathlib import Path

MAGIC = b"glTF"
JSON_CHUNK = b"JSON"

def parse_glb(data):
    if len(data) < 20:
        raise ValueError("GLB too small")
    magic, version, declared_length = struct.unpack_from("<4sII", data, 0)
    if magic != MAGIC:
        raise ValueError("not a GLB file")
    if version != 2:
        raise ValueError(f"unsupported GLB version: {version}")
    if declared_length > len(data):
        raise ValueError("GLB declared length exceeds actual data")
    offset = 12
    document = None
    while offset + 8 <= declared_length:
        chunk_length, chunk_type = struct.unpack_from("<I4s", data, offset)
        offset += 8
        chunk = data[offset:offset + chunk_length]
        offset += chunk_length
        if chunk_type == JSON_CHUNK:
            document = json.loads(chunk.decode("utf-8").rstrip(" \t\r\n\0"))
            break
    if document is None:
        raise ValueError("GLB JSON chunk missing")
    return document

def describe(name, size, doc):
    nodes = doc.get("nodes", [])
    accessors = doc.get("accessors", [])
    meshes = doc.get("meshes", [])
    skins = doc.get("skins", [])
    animations = doc.get("animations", [])
    primitive_count = sum(len(m.get("primitives", [])) for m in meshes)
    vertex_count = 0
    index_count = 0
    for mesh in meshes:
        for primitive in mesh.get("primitives", []):
            attrs = primitive.get("attributes", {})
            pos = attrs.get("POSITION")
            if isinstance(pos, int) and pos < len(accessors):
                vertex_count += accessors[pos].get("count", 0)
            idx = primitive.get("indices")
            if isinstance(idx, int) and idx < len(accessors):
                index_count += accessors[idx].get("count", 0)
    skin_info = []
    for skin in skins:
        joint_names = []
        for idx in skin.get("joints", []):
            if 0 <= idx < len(nodes):
                joint_names.append(nodes[idx].get("name", f"node_{idx}"))
        skin_info.append({
            "name": skin.get("name", ""),
            "joint_count": len(skin.get("joints", [])),
            "skeleton_root": nodes[skin["skeleton"]].get("name", "") if isinstance(skin.get("skeleton"), int) and skin["skeleton"] < len(nodes) else None,
            "joints": joint_names,
        })
    animation_info = []
    for animation in animations:
        target_nodes = set()
        for channel in animation.get("channels", []):
            node_idx = channel.get("target", {}).get("node")
            if isinstance(node_idx, int) and 0 <= node_idx < len(nodes):
                target_nodes.add(nodes[node_idx].get("name", f"node_{node_idx}"))
        animation_info.append({
            "name": animation.get("name", ""),
            "channels": len(animation.get("channels", [])),
            "samplers": len(animation.get("samplers", [])),
            "target_node_count": len(target_nodes),
            "target_nodes": sorted(target_nodes),
        })
    return {
        "file": name,
        "size_bytes": size,
        "asset_generator": doc.get("asset", {}).get("generator"),
        "gltf_version": doc.get("asset", {}).get("version"),
        "scene_count": len(doc.get("scenes", [])),
        "node_count": len(nodes),
        "mesh_count": len(meshes),
        "primitive_count": primitive_count,
        "position_vertex_count_total": vertex_count,
        "index_count_total": index_count,
        "material_count": len(doc.get("materials", [])),
        "texture_count": len(doc.get("textures", [])),
        "image_count": len(doc.get("images", [])),
        "skin_count": len(skins),
        "skins": skin_info,
        "animation_count": len(animations),
        "animations": animation_info,
        "node_names": [node.get("name", f"node_{i}") for i, node in enumerate(nodes)],
    }

def main():
    if len(sys.argv) != 3:
        raise SystemExit("usage: inspect_glb_archive.py en.zip output_dir")
    archive = Path(sys.argv[1])
    out = Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    results = []
    failures = []
    with zipfile.ZipFile(archive) as zf:
        glb_names = [n for n in zf.namelist() if n.lower().endswith(".glb") and not n.endswith("/")]
        for name in sorted(glb_names):
            try:
                raw = zf.read(name)
                results.append(describe(name, len(raw), parse_glb(raw)))
            except Exception as exc:
                failures.append({"file": name, "error": str(exc)})
    payload = {"archive": archive.name, "glb_count": len(glb_names), "inspected_count": len(results), "failures": failures, "models": results}
    (out / "archive_inspection.json").write_text(json.dumps(payload, indent=2), encoding="utf-8")
    lines = [
        f"Archive: {archive.name}",
        f"GLB files found: {len(glb_names)}",
        f"Successfully inspected: {len(results)}",
        f"Inspection failures: {len(failures)}",
        "",
    ]
    for model in results:
        lines.extend([
            f"## {model['file']}",
            f"Size: {model['size_bytes']} bytes | Nodes: {model['node_count']} | Meshes: {model['mesh_count']} | Primitives: {model['primitive_count']}",
            f"Vertices (sum of POSITION accessors): {model['position_vertex_count_total']} | Indices: {model['index_count_total']}",
            f"Materials: {model['material_count']} | Textures: {model['texture_count']} | Images: {model['image_count']}",
            f"Skins: {model['skin_count']} | Animations: {model['animation_count']}",
        ])
        for skin in model["skins"]:
            lines.append(f"  Skin {skin['name']!r}: {skin['joint_count']} joints; root={skin['skeleton_root']}")
            lines.append("  Joint names: " + ", ".join(skin["joints"]))
        for animation in model["animations"]:
            lines.append(f"  Animation {animation['name']!r}: {animation['channels']} channels, {animation['samplers']} samplers, {animation['target_node_count']} target nodes")
        lines.append("  Nodes: " + ", ".join(model["node_names"]))
        lines.append("")
    for failure in failures:
        lines.append(f"FAILED {failure['file']}: {failure['error']}")
    (out / "archive_inspection.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines))
    # Select a unique A-pose candidate for the downstream Blender validation.
    candidates = [n for n in glb_names if "apose" in Path(n).name.lower()]
    exact = [n for n in candidates if Path(n).name.lower() == "draeven_apose.glb"]
    chosen = exact[0] if exact else (candidates[0] if len(candidates) == 1 else None)
    if chosen is None:
        raise SystemExit("Could not uniquely identify Draeven A-pose GLB. Inspect archive_inspection.txt and choose the source explicitly.")
    target = out / "draeven_Apose.glb"
    target.write_bytes(zf.read(chosen))
    print(f"SELECTED_APOSE={chosen}")
    print(f"EXTRACTED_APOSE={target}")

if __name__ == "__main__":
    main()
