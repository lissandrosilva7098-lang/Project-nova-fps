"""Pack GLB foliage as depth-tested alpha cutout and set PBR texture budgets.

Usage: python3 optimize_tree_glb.py tree_raw.glb tree_mobile.glb
Requires Pillow. Geometry and UVs are not rewritten. Does not require Blender.
"""
import argparse
import io
import json
from pathlib import Path
import struct

from PIL import Image


def chunk(data, offset):
    length, kind = struct.unpack_from("<I4s", data, offset)
    return data[offset + 8:offset + 8 + length], kind, offset + 8 + length


def pack_chunk(data, kind, pad):
    data += pad * ((-len(data)) % 4)
    return struct.pack("<I4s", len(data), kind) + data


def convert(source, target, leaf_diffuse=None, leaf_alpha=None):
    data = source.read_bytes()
    magic, version, expected_size = struct.unpack_from("<4sII", data, 0)
    assert (magic, version, expected_size) == (b"glTF", 2, len(data))
    metadata, kind, pos = chunk(data, 12)
    assert kind == b"JSON"
    packed, kind, end = chunk(data, pos)
    assert kind == b"BIN\0" and end == len(data)
    gltf = json.loads(metadata)
    assert len(gltf["buffers"]) == 1
    views = gltf["bufferViews"]
    images = gltf["images"]
    image_views = {image["bufferView"]: image for image in images}
    assert len(image_views) == len(images), "Only embedded, distinct images are supported"
    foliage_images = set()
    for material in gltf["materials"]:
        if material.get("alphaMode") in {"BLEND", "MASK"}:
            material.update(alphaMode="MASK", alphaCutoff=0.39, doubleSided=True)
            texture = material["pbrMetallicRoughness"]["baseColorTexture"]["index"]
            foliage_images.add(gltf["textures"][texture]["source"])
    assert bool(leaf_diffuse) == bool(leaf_alpha), "Supply both official leaf maps or neither"
    if leaf_diffuse:
        assert len(foliage_images) == 1
        with Image.open(leaf_diffuse) as color_source, Image.open(leaf_alpha) as alpha_source:
            official_leaf = color_source.convert("RGBA")
            assert official_leaf.size == alpha_source.size
            # I;16 -> L uses clamp, not scaling. The old Blender export packed
            # a fully opaque alpha plane despite the original 16-bit texture.
            mask = (Image.frombytes("L", alpha_source.size, bytes(p >> 8 for p in alpha_source.getdata()))
                    if alpha_source.mode in {"I", "I;16", "I;16B", "I;16L"} else alpha_source.convert("L"))
            official_leaf.putalpha(mask)

    normal_images = {gltf["textures"][m["normalTexture"]["index"]]["source"]
                     for m in gltf["materials"] if "normalTexture" in m}
    base_images = {gltf["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
                   for m in gltf["materials"] if "baseColorTexture" in m.get("pbrMetallicRoughness", {})}
    index_for_view = {image["bufferView"]: index for index, image in enumerate(images)}
    blob = bytearray()
    for index, view in enumerate(views):
        assert view.get("buffer", 0) == 0
        start = view.get("byteOffset", 0)
        raw = packed[start:start + view["byteLength"]]
        if index in image_views:
            image_meta = image_views[index]
            image_index = index_for_view[index]
            with Image.open(io.BytesIO(raw)) as loaded:
                has_alpha = "A" in loaded.getbands() or "transparency" in loaded.info
                tex = loaded.convert("RGBA" if has_alpha else "RGB")
                if image_index in foliage_images and leaf_diffuse:
                    tex = official_leaf.copy()
                    has_alpha = True
                if image_index in foliage_images:
                    assert has_alpha, "Foliage color texture needs its true alpha channel"
                    low, high = tex.getchannel("A").getextrema()
                    assert low < 95 < high, "Foliage image has no real alpha cutout; supply original maps"
                elif has_alpha:
                    # The embedded image may have irrelevant alpha from Blender.
                    tex = tex.convert("RGB")
                    has_alpha = False
                limit = 1024 if image_index in base_images else 512
                tex.thumbnail((limit, limit), Image.Resampling.LANCZOS)
                out = io.BytesIO()
                if has_alpha:
                    tex.save(out, format="PNG", optimize=True)
                    image_meta["mimeType"] = "image/png"
                else:
                    tex.save(out, format="JPEG", quality=90 if image_index in normal_images else 88,
                             optimize=True, subsampling=0)
                    image_meta["mimeType"] = "image/jpeg"
                raw = out.getvalue()
        blob.extend(b"\0" * (-len(blob) % 4))
        view.update(byteOffset=len(blob), byteLength=len(raw))
        blob.extend(raw)
    gltf["buffers"][0]["byteLength"] = len(blob)
    body = (pack_chunk(json.dumps(gltf, separators=(",", ":")).encode(), b"JSON", b" ")
            + pack_chunk(bytes(blob), b"BIN\0", b"\0"))
    target.write_bytes(struct.pack("<4sII", magic, version, 12 + len(body)) + body)
    print(f"{source.name}: {len(data):,} -> {target.name}: {target.stat().st_size:,} bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("target", type=Path)
    parser.add_argument("--leaf-diffuse", type=Path)
    parser.add_argument("--leaf-alpha", type=Path)
    args = parser.parse_args()
    convert(args.source, args.target, args.leaf_diffuse, args.leaf_alpha)

