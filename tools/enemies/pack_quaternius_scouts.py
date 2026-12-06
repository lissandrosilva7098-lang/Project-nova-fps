#!/usr/bin/env python3
"""Rebuild the two free CC0 enemy GLBs from the original, SHA-pinned archives.

Usage: python3 tools/enemies/pack_quaternius_scouts.py models.zip textures.zip
Requires Pillow. Original downloads and authorship: assets/models/enemies/quaternius/ATTRIBUTION.md.
"""
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
import struct
import sys
from zipfile import ZipFile

from PIL import Image, ImageOps

MODELS = "f5cb9382a029730f9fa8f93e7fdb103c1aaaec094a22b1397833ce0e48bd1016"
TEXTURES = "d80b61c7be7200c68e584f25292df6d0620516d5eb4d2043aec2cc54decb1e55"
DEST = Path(__file__).resolve().parents[2] / "assets/models/enemies/quaternius"
CLIPS = {
    "Idle": "idle", "Walk": "walk", "Run": "run",
    "Attack": "attack", "Hit": "hurt", "TurnOff": "hurt_heavy",
}


def zip_checked(filename: str, expected: str) -> ZipFile:
    if sha256(Path(filename).read_bytes()).hexdigest() != expected:
        raise ValueError(f"Unexpected SHA256 for {filename}")
    return ZipFile(filename)


def pad(data: bytes, byte: bytes) -> bytes:
    return data + byte * (-len(data) % 4)


def make_png(z: ZipFile, tag: str, aspect: str, pixels: int) -> bytes:
    with Image.open(BytesIO(z.read(f"Textures/T_Enemies{tag}_{aspect}.png"))) as original:
        image = ImageOps.contain(original.convert("RGB"), (pixels, pixels), Image.Resampling.LANCZOS)
    out = BytesIO()
    image.save(out, format="PNG", optimize=True)
    return out.getvalue()


def model(m: ZipFile, textures: ZipFile, name: str, slug: str, tag: str, pixels: int) -> None:
    doc = json.loads(m.read(f"glTF/Enemy_{name}.gltf"))
    mesh_and_animation = bytearray(m.read(f"glTF/Enemy_{name}.bin"))
    doc["animations"] = [anim for anim in doc["animations"] if anim["name"] in CLIPS]
    for anim in doc["animations"]:
        anim["name"] = CLIPS[anim["name"]]
    # Rebuild authored but broken base-color paths. The licensed texture ZIP
    # contains the 4 matching channels; the shipped model needs no external files.
    images = []
    for channel in ("Normal", "BaseColor", "ORM", "Emissive"):
        mesh_and_animation.extend(b"\x00" * (-len(mesh_and_animation) % 4))
        png = make_png(textures, tag, channel, pixels)
        view_index = len(doc["bufferViews"])
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(mesh_and_animation), "byteLength": len(png)})
        images.append({"name": f"Nova{slug}_{channel}", "bufferView": view_index, "mimeType": "image/png"})
        mesh_and_animation.extend(png)
    doc["images"] = images
    spare_texture = len(doc["textures"])
    doc["textures"].append({"sampler": 0, "source": 3})
    material = doc["materials"][0]
    material["emissiveTexture"] = {"index": spare_texture}
    material["emissiveFactor"] = [0.85, 0.76, 0.72]
    material["occlusionTexture"] = {"index": 2}
    doc["buffers"] = [{"byteLength": len(mesh_and_animation)}]
    doc["asset"]["generator"] = "Quaternius Sci-Fi Essentials / NOVA CC0 asset packer"
    js = pad(json.dumps(doc, separators=(",", ":")).encode(), b" ")
    blob = pad(bytes(mesh_and_animation), b"\x00")
    payload = struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob))
    payload += struct.pack("<II", len(js), 0x4E4F534A) + js
    payload += struct.pack("<II", len(blob), 0x004E4942) + blob
    (DEST / f"{slug}.glb").write_bytes(payload)


def main() -> None:
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    DEST.mkdir(parents=True, exist_ok=True)
    with zip_checked(sys.argv[1], MODELS) as models, zip_checked(sys.argv[2], TEXTURES) as textures:
        model(models, textures, "QuadShell", "carapaca", "", 512)
        model(models, textures, "Trilobite", "trilobita", "_Large", 512)


if __name__ == "__main__":
    main()
