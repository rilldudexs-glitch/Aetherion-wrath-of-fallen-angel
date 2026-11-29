#!/usr/bin/env python3
"""Inspect every GLB in the uploaded archive and extract the A-pose source."""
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
    offset, document = 12, None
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
    nodes, accessors = doc.get("nodes", []), doc.get("accessors", [])
    meshes, skins = doc.get("meshes", []), doc.get("skins", [])
    animations = doc.get("animations", [])
    vertices = indices = 0
    for mesh in meshes:
        for primitive in mesh.get("primitives", []):
            pos = primitive.get("attributes", {}).get("POSITION")
            if isinstance(pos, int) and pos < len(accessors):
                vertices += accessors[pos].get("count", 0)
            idx = primitive.get("indices")
            if isinstance(idx, int) and idx < len(accessors):
                indices += accessors[idx].get("count", 0)
    skin_info = []
    for skin in skins:
        joints = [nodes[i].get("name", f"node_{i}") for i in skin.get("joints", []) if isinstance(i, int) and 0 <= i < len(nodes)]
        root = skin.get("skeleton")
        skin_info.append({
            "name": skin.get("name", ""),
            "joint_count": len(skin.get("joints", [])),
            "skeleton_root": nodes[root].get("name", "") if isinstance(root, int) and 0 <= root < len(nodes) else None,
            "joints": joints,
        })
    animation_info = []
    for animation in animations:
        targets = set()
        for channel in animation.get("channels", []):
            idx = channel.get("target", {}).get("node")
            if isinstance(idx, int) and 0 <= idx < len(nodes):
                targets.add(nodes[idx].get("name", f"node_{idx}"))
        animation_info.append({
            "name": animation.get("name", ""),
            "channels": len(animation.get("channels", [])),
            "samplers": len(animation.get("samplers", [])),
            "target_node_count": len(targets),
            "target_nodes": sorted(targets),
        })
    return {
        "file": name, "size_bytes": size,
        "asset_generator": doc.get("asset", {}).get("generator"),
        "gltf_version": doc.get("asset", {}).get("version"),
        "scene_count": len(doc.get("scenes", [])),
        "node_count": len(nodes), "mesh_count": len(meshes),
        "primitive_count": sum(len(m.get("primitives", [])) for m in meshes),
        "position_vertex_count_total": vertices, "index_count_total": indices,
        "material_count": len(doc.get("materials", [])),
        "texture_count": len(doc.get("textures", [])),
        "image_count": len(doc.get("images", [])),
        "skin_count": len(skins), "skins": skin_info,
        "animation_count": len(animations), "animations": animation_info,
        "node_names": [n.get("name", f"node_{i}") for i, n in enumerate(nodes)],
    }

def main():
    if len(sys.argv) != 3:
        raise SystemExit("usage: inspect_glb_archive.py en.zip output_dir")
    archive, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    results, failures = [], []
    with zipfile.ZipFile(archive) as zf:
        glb_names = [n for n in zf.namelist() if n.lower().endswith(".glb") and not n.endswith("/")]
        for name in sorted(glb_names):
            try:
                raw = zf.read(name)
                results.append(describe(name, len(raw), parse_glb(raw)))
            except Exception as exc:
                failures.append({"file": name, "error": str(exc)})
        candidates = [n for n in glb_names if "apose" in Path(n).name.lower()]
        exact = [n for n in candidates if Path(n).name.lower() == "draeven_apose.glb"]
        chosen = exact[0] if exact else (candidates[0] if len(candidates) == 1 else None)
        if chosen is not None:
            (out / "draeven_Apose.glb").write_bytes(zf.read(chosen))
    payload = {
        "archive": archive.name, "glb_count": len(glb_names),
        "inspected_count": len(results), "failures": failures, "models": results,
        "selected_apose": chosen,
    }
    (out / "archive_inspection.json").write_text(json.dumps(payload, indent=2), encoding="utf-8")
    lines = [
        f"Archive: {archive.name}", f"GLB files found: {len(glb_names)}",
        f"Successfully inspected: {len(results)}", f"Inspection failures: {len(failures)}", "",
    ]
    for model in results:
        lines += [
            f"## {model['file']}",
            f"Size: {model['size_bytes']} bytes | Nodes: {model['node_count']} | Meshes: {model['mesh_count']} | Primitives: {model['primitive_count']}",
            f"Vertices (sum of POSITION accessors): {model['position_vertex_count_total']} | Indices: {model['index_count_total']}",
            f"Materials: {model['material_count']} | Textures: {model['texture_count']} | Images: {model['image_count']}",
            f"Skins: {model['skin_count']} | Animations: {model['animation_count']}",
        ]
        for skin in model["skins"]:
            lines += [f"  Skin {skin['name']!r}: {skin['joint_count']} joints; root={skin['skeleton_root']}", "  Joints: " + ", ".join(skin["joints"])]
        for animation in model["animations"]:
            lines.append(f"  Animation {animation['name']!r}: {animation['channels']} channels, {animation['samplers']} samplers, {animation['target_node_count']} target nodes")
        lines += ["  Nodes: " + ", ".join(model["node_names"]), ""]
    for failure in failures:
        lines.append(f"FAILED {failure['file']}: {failure['error']}")
    (out / "archive_inspection.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines))
    if chosen is None:
        raise SystemExit("Could not uniquely identify Draeven A-pose GLB in archive.")
    print(f"SELECTED_APOSE={chosen}")

if __name__ == "__main__":
    main()
