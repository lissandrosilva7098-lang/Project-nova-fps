#!/usr/bin/env python3
"""Rebuild verified native-resolution mission assets from the official ZIPs.

Only glTF/GLB geometry, binary buffers, original images and rights notices are
read. No source scripts/add-ons/scenes are executed or installed. Shared APOLLO
textures are deduplicated by exact bytes; vertex and texture data are untouched.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import posixpath
import struct
from collections import Counter
from pathlib import Path, PurePosixPath
from urllib.parse import unquote
from zipfile import ZipFile

APOLLO_SHA = "8171665faf1a45c4fa68f49c4bb52444591816093430b23c72ad32b377011a77"
MEGA_SHA = "4ca9acbc7a13e7baa48e24c4853b779889b7ab21587004c36668826e705c8a10"
POLYY_SHA = "e3afb9c495cb16c17732ec2bb49d7783beda0be3dc12551b017f1e4b7ee44988"
APOLLO_ROOT = "Godot_Edition/"
MEGA_ROOT = "Modular SciFi MegaKit[Standard]/"


def h(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def check_archive(filename: Path, digest: str) -> None:
    with filename.open("rb") as handle:
        actual = hashlib.file_digest(handle, "sha256").hexdigest()
    if actual != digest:
        raise ValueError(f"{filename.name}: SHA-256 oficial esperado {digest}, recebido {actual}")


def write(target: Path, data: bytes) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(data)


def write_json(path: Path, data: object) -> None:
    write(path, (json.dumps(data, ensure_ascii=False, sort_keys=True, separators=(",", ":")) + "\n").encode())


def remap_views(node: object, remap: dict[int, int]) -> None:
    if isinstance(node, dict):
        for k, v in node.items():
            if k == "bufferView":
                if v not in remap:
                    raise ValueError(f"bufferView compartilhado com imagem: {v}")
                node[k] = remap[v]
            elif isinstance(v, (list, dict)):
                remap_views(v, remap)
    elif isinstance(node, list):
        for item in node:
            remap_views(item, remap)


def read_glb(glb: bytes) -> tuple[dict, bytes]:
    if len(glb) < 28 or struct.unpack_from("<4sII", glb) != (b"glTF", 2, len(glb)):
        raise ValueError("GLB v2 inválido")
    blocks = {}
    offset = 12
    while offset + 8 <= len(glb):
        length, kind = struct.unpack_from("<I4s", glb, offset)
        offset += 8
        if offset + length > len(glb) or kind in blocks:
            raise ValueError("chunk GLB inválido ou duplicado")
        blocks[kind] = glb[offset:offset + length]
        offset += length
    return json.loads(blocks[b"JSON"]), blocks[b"BIN\0"]


def apollo(source: Path, target: Path) -> None:
    check_archive(source, APOLLO_SHA)
    manifest = []
    with ZipFile(source) as z:
        glbs = sorted(n for n in z.namelist() if n.startswith(APOLLO_ROOT + "assets/")
                      and "/GLB/" in n and n.lower().endswith(".glb"))
        if len(glbs) != 66:
            raise ValueError(f"APOLLO: {len(glbs)} modelos em vez de 66")
        for name in glbs:
            raw = z.read(name)
            doc, data = read_glb(raw)
            if len(doc.get("buffers", [])) != 1:
                raise ValueError(f"{name}: número de buffers inesperado")
            source_views = doc["bufferViews"]
            used_by_images: set[int] = set()
            texture_names = []
            for image in doc.get("images", []):
                index = image.pop("bufferView", None)
                kind = image.get("mimeType")
                if index is None or kind not in {"image/png", "image/jpeg", "image/webp"}:
                    raise ValueError(f"{name}: mídia esperada no buffer")
                view = source_views[index]
                start = view.get("byteOffset", 0)
                pixels = data[start:start + view["byteLength"]]
                if len(pixels) != view["byteLength"]:
                    raise ValueError(f"{name}: imagem truncada")
                suffix = kind.split("/")[-1].replace("jpeg", "jpg")
                physical = h(pixels) + "." + suffix
                output = target / "Textures" / physical
                if not output.exists():
                    write(output, pixels)
                image["uri"] = "../Textures/" + physical
                used_by_images.add(index)
                texture_names.append(physical)
            out = bytearray()
            kept = []
            remap = {}
            for index, view in enumerate(source_views):
                if index in used_by_images:
                    continue
                start = view.get("byteOffset", 0)
                part = data[start:start + view["byteLength"]]
                if len(part) != view["byteLength"]:
                    raise ValueError(f"{name}: geometria truncada")
                while len(out) % 4:
                    out.append(0)
                remap[index] = len(kept)
                kept.append(dict(view, byteOffset=len(out)))
                out.extend(part)
            rel = PurePosixPath(name).relative_to(PurePosixPath(APOLLO_ROOT + "assets"))
            stem = rel.stem
            folder = target / rel.parts[0]
            doc["bufferViews"] = kept
            remap_views(doc, remap)
            doc["buffers"] = [{"byteLength": len(out), "uri": stem + ".bin"}]
            write(folder / (stem + ".bin"), out)
            write_json(folder / (stem + ".gltf"), doc)
            manifest.append({"source": name, "sha256": h(raw),
                             "model": str((folder / (stem + ".gltf")).relative_to(target)),
                             "textures": texture_names})
        for license_name in ("LICENSE.md", "LICENSE_CC_BY_4.0.txt"):
            write(target / license_name, z.read(APOLLO_ROOT + license_name))
    write_json(target / "MANIFEST_NATIVE.json", manifest)
    print(f"APOLLO: {len(manifest)} modelos nativos, {len(list((target/'Textures').iterdir()))} imagens sem duplicatas")


def megakit(source: Path, target: Path) -> None:
    check_archive(source, MEGA_SHA)
    manifest = []
    with ZipFile(source) as z:
        assets = sorted(n for n in z.namelist() if n.startswith(MEGA_ROOT + "glTF/") and n.endswith(".gltf"))
        if len(assets) != 191:
            raise ValueError(f"MegaKit: {len(assets)} em vez de 191 modelos glTF")
        for name in assets:
            rel = PurePosixPath(name).relative_to(PurePosixPath(MEGA_ROOT + "glTF"))
            if len(rel.parts) != 2 or ".." in rel.parts:
                raise ValueError(name)
            path = target / str(rel)
            data = z.read(name)
            if not path.exists():
                doc = json.loads(data)
                for entry in doc.get("images", []):
                    image = PurePosixPath(unquote(entry["uri"])).name
                    if not image.endswith(".png"):
                        raise ValueError(image)
                    z.getinfo(MEGA_ROOT + "Textures/" + image)
                    entry["uri"] = "../Textures/" + image
                for buf in doc.get("buffers", []):
                    bufname = PurePosixPath(unquote(buf["uri"])).name
                    if not bufname.endswith(".bin"):
                        raise ValueError(bufname)
                    address = posixpath.dirname(name) + "/" + bufname
                    # The verified Standard export has one known stale name.
                    if rel.name == "Decal_Line_90.gltf" and bufname == "Decal_Line_90_001.bin":
                        address = name.removesuffix(".gltf") + ".bin"
                        bufname = "Decal_Line_90.bin"
                    payload = z.read(address)
                    if len(payload) != buf["byteLength"]:
                        raise ValueError(f"{address}: tamanho inesperado")
                    buf["uri"] = bufname
                    write(path.parent / bufname, payload)
                write_json(path, doc)
            manifest.append({"source": name, "sha256": h(data), "model": str(rel)})
        for name in z.namelist():
            if name.startswith(MEGA_ROOT + "Textures/") and name.endswith(".png"):
                filename = PurePosixPath(name).name
                write(target / "Textures" / filename, z.read(name))
        write(target / "License_Standard.txt", z.read(MEGA_ROOT + "License_Standard.txt"))
    write_json(target / "MANIFEST_NATIVE.json", manifest)
    print("MegaKit:", dict(Counter(PurePosixPath(row["model"]).parts[0] for row in manifest)),
          len(list((target / "Textures").glob("*.png"))), "imagens originais")


def polyy(source: Path, target: Path) -> None:
    check_archive(source, POLYY_SHA)
    manifest = []
    with ZipFile(source) as z:
        names = sorted(x for x in z.namelist()
                       if x.startswith("3D Aliens Pack/rigged/") and x.endswith(".glb"))
        if len(names) != 16:
            raise ValueError(f"Polyy: esperava 16 GLBs, recebeu {len(names)}")
        for name in names:
            raw = z.read(name)
            model, _ = read_glb(raw)
            if len(model.get("animations", [])) != 20 or not model.get("skins"):
                raise ValueError(f"{name}: rig/clipes ausentes")
            filename = PurePosixPath(name).name
            write(target / filename, raw)
            manifest.append({"file": filename, "sha256": h(raw),
                             "animations": [a.get("name", "") for a in model["animations"]]})
        for notice in ("LICENSE.txt", "README.txt"):
            write(target / notice, z.read("3D Aliens Pack/" + notice))
    write_json(target / "MANIFEST_NATIVE.json", manifest)
    print("Polyy: 16 GLBs exatos; 20 clipes nativos por modelo")


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--apollo", type=Path)
    ap.add_argument("--megakit", type=Path)
    ap.add_argument("--polyy", type=Path)
    ap.add_argument("--project", type=Path, default=Path(__file__).resolve().parents[2])
    args = ap.parse_args()
    root = args.project.resolve() / "assets" / "thirdparty"
    if args.apollo:
        apollo(args.apollo, root / "apollo_native")
    if args.megakit:
        megakit(args.megakit, root / "quaternius_megakit")
    if args.polyy:
        polyy(args.polyy, root / "polyy_native")
