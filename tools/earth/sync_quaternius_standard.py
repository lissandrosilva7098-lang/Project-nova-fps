#!/usr/bin/env python3
"""Install the selected CC0 Quaternius Modular SciFi MegaKit Standard assets.

Usage: python3 tools/earth/sync_quaternius_standard.py /path/"Modular SciFi MegaKit[Standard]"
The game keeps the authentic mesh/binary geometry, not the rest of the ZIP.
Shared atlases are re-linked in glTF and downsampled once for these Android rooms.
"""
from __future__ import annotations

import hashlib
import json
import shutil
import sys
from pathlib import Path
from typing import Any

from PIL import Image


STANDARD = {
    "Platforms": [
        "Door_Frame_SquareTall", "Door_Frame_Square", "Door_DarkMetal",
        "Platform_Simple", "Platform_Simple2", "Platform_CenterPlate",
        "Platform_Metal2", "Platform_DarkPlates", "Platform_Squares",
        "Platform_X", "Platform_Window_Wide",
    ],
    "Walls": [
        "BottomMetal_Straight", "WallAstra_Straight_Flat", "WallBand_Straight",
        "WallWindow_Straight", "TopSimple_Straight", "TopCables_Straight",
        "TopPlastic_Straight", "TopWindow_Straight", "ShortWall_DarkMetal2_Straight",
    ],
    "Columns": ["Column_Pipes", "Column_Round", "Column_Astra", "Column_Simple", "Column_MetalSupport_Curve"],
    "Props": [
        "Prop_Computer", "Prop_Chest", "Prop_Crate3", "Prop_Crate4",
        "Prop_Barrel_Large", "Prop_ItemHolder", "Prop_Light_Small",
        "Prop_Light_Wide", "Prop_Vent_Big", "Prop_AccessPoint", "Prop_Fan_Small",
        "Prop_Rail_Round_Big",
    ],
}

# Neutral metal and authentic blue atlas variants from the same free archive.
COLORS = {
    "T_Trim_01_BaseColor_Red.png": "T_Trim_01_BaseColor.png",
    "T_Trim_02_BaseColor_Red.png": "T_Trim_02_BaseColor_Blue.png",
}


def source_hash(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def strip_brand_decals(doc: dict[str, Any]) -> None:
    """Discard only optional decal primitives, which share a branded atlas."""
    originals = doc.get("materials", [])
    for mesh in doc.get("meshes", []):
        mesh["primitives"] = [
            p for p in mesh.get("primitives", [])
            if "decal" not in originals[p.get("material", 0)].get("name", "").lower()
        ]
        if not mesh["primitives"]:
            raise ValueError("Selected geometry cannot consist solely of decals")
    kept = sorted({p["material"] for mesh in doc["meshes"] for p in mesh["primitives"]})
    remap = {old: new for new, old in enumerate(kept)}
    doc["materials"] = [originals[i] for i in kept]
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            primitive["material"] = remap[primitive["material"]]

    def texture_slots(data: dict[str, Any]):
        for key, value in data.items():
            if isinstance(value, dict):
                if key.endswith("Texture") and "index" in value:
                    yield value
                yield from texture_slots(value)

    slots = [slot for material in doc["materials"] for slot in texture_slots(material)]
    textures = doc.get("textures", [])
    used_textures = sorted({slot["index"] for slot in slots})
    if used_textures:
        doc["textures"] = [textures[i] for i in used_textures]
        texmap = {old: new for new, old in enumerate(used_textures)}
        for slot in slots:
            slot["index"] = texmap[slot["index"]]
        original_images = doc["images"]
        used_images = sorted({t["source"] for t in doc["textures"]})
        remap_images = {old: new for new, old in enumerate(used_images)}
        doc["images"] = [original_images[i] for i in used_images]
        for tex in doc["textures"]:
            tex["source"] = remap_images[tex["source"]]
    else:
        for key in ["textures", "images", "samplers"]:
            doc.pop(key, None)


def export(source: Path, target: Path) -> None:
    manifest: dict[str, str] = {}
    images: set[str] = set()
    for category, names in STANDARD.items():
        dest = target / category
        dest.mkdir(parents=True, exist_ok=True)
        for name in names:
            path = source / "glTF" / category / f"{name}.gltf"
            data = json.loads(path.read_text(encoding="utf-8"))
            strip_brand_decals(data)
            for entry in data.get("images", []):
                uri = COLORS.get(entry["uri"], entry["uri"])
                entry["uri"] = "../Textures/" + uri
                images.add(uri)
            for buffer in data.get("buffers", []):
                uri = buffer["uri"]
                buffer_src = path.parent / uri
                shutil.copyfile(buffer_src, dest / uri)
                manifest[str(buffer_src.relative_to(source))] = source_hash(buffer_src)
            (dest / path.name).write_text(json.dumps(data, separators=(",", ":"), ensure_ascii=False) + "\n",
                                          encoding="utf-8")
            manifest[str(path.relative_to(source))] = source_hash(path)
    textures = target / "Textures"
    textures.mkdir(exist_ok=True)
    for name in sorted(images):
        origin = source / "Textures" / name
        with Image.open(origin) as img:
            size = 1536 if "BaseColor" in name or "Cables" in name else 1024
            img.thumbnail((size, size), Image.Resampling.LANCZOS)
            img.save(textures / name, optimize=True)
        manifest[str(origin.relative_to(source))] = source_hash(origin)
    license_file = source / "License_Standard.txt"
    shutil.copyfile(license_file, target / license_file.name)
    manifest[license_file.name] = source_hash(license_file)
    content = "source_sha256\tsource_path\n" + "".join(f"{digest}\t{path}\n" for path, digest in sorted(manifest.items()))
    (target / "SOURCE-MANIFEST.tsv").write_text(content, encoding="utf-8")
    print(f"{sum(map(len, STANDARD.values()))} original modules; {len(images)} shared optimized atlases")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    root = Path(__file__).resolve().parents[2]
    export(Path(sys.argv[1]).resolve(), root / "assets/thirdparty/quaternius_megakit")
