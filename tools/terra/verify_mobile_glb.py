"""Validate actual embedded textures, renderable materials and triangle budgets."""
import json
import struct
import sys
from pathlib import Path

base = Path(sys.argv[1])
for name, (limit, min_materials) in {
    "tree_small_02": (15100, 3), "conifer": (8550, 1),
    "deciduous": (8550, 1), "boulder": (2750, 1),
}.items():
    path = base / f"{name}.glb"
    if len(sys.argv) > 2 and name not in sys.argv[2:]:
        continue
    with path.open("rb") as file:
        magic, version, file_length, chunk_length, chunk_type = struct.unpack("<4sIIII", file.read(20))
        assert (magic, version, file_length, chunk_type) == (b"glTF", 2, path.stat().st_size, 0x4E4F534A)
        gltf = json.loads(file.read(chunk_length))
    meshes = [p for m in gltf["meshes"] for p in m["primitives"]]
    assert all("TEXCOORD_0" in p["attributes"] and p.get("mode", 4) == 4 for p in meshes), name
    assert len({p["material"] for p in meshes}) >= min_materials, name
    assert all("bufferView" in image for image in gltf["images"]) and gltf["images"], name
    assert any("baseColorTexture" in m.get("pbrMetallicRoughness", {}) for m in gltf["materials"]), name
    triangles = sum(gltf["accessors"][p.get("indices", p["attributes"]["POSITION"])]["count"] // 3 for p in meshes)
    assert 70 <= triangles <= limit, (name, triangles, limit)
    if name != "boulder":
        leaves = [m for m in gltf["materials"] if m.get("alphaMode") == "MASK"]
        assert leaves and all(m.get("doubleSided") and "normalTexture" in m for m in leaves), name
    print(f"{name}: {triangles} triangles, {len(gltf['images'])} embedded maps, {path.stat().st_size} bytes")

