#!/usr/bin/env python3
"""Compile commercial-use CC0 material maps for the private NOVA FPS art pass.

Input: original ambientCG 2K-JPG archives. Source URLs and pinned SHA-256
appear in assets/thirdparty/nova_gloves/ATTRIBUTION.md. No network at build
time. Output: 1K tiled albedo, OpenGL normal, and surface maps (R roughness,
G fabric AO). The uncompressed scans aren't shipped.
"""
from __future__ import annotations

import argparse
import hashlib
from io import BytesIO
from pathlib import Path
import zipfile

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets/thirdparty/nova_gloves"
SIZE = (1024, 1024)
ASSETS = {
    "leather": ("Leather038", "839601ca19c499d1b0745cbfe1cd678b6747ec44217cbebffe6cf404980513be"),
    "textile": ("Fabric038", "23b5652b20ef530e139f80fb808650e158330f5c2d94f4021a43a59a7898d2cc"),
}


def channels(archive: zipfile.ZipFile, asset: str, name: str, mode: str = "RGB") -> Image.Image:
    path = f"{asset}_2K-JPG_{name}.jpg"
    with archive.open(path) as f:
        return Image.open(BytesIO(f.read())).convert(mode).resize(SIZE, Image.Resampling.LANCZOS)


def as_unit(img: Image.Image) -> np.ndarray:
    return np.asarray(img, dtype=np.float32) / 255.0


def write(img: np.ndarray, name: str) -> None:
    Image.fromarray(np.rint(np.clip(img, 0, 1) * 255).astype(np.uint8)).save(
        OUTPUT / f"{name}_1024.webp", quality=93, method=6, exact=True
    )


def compile_kit(kind: str, asset: str, digest: str, archives: Path) -> None:
    source = archives / f"{asset}_2K-JPG.zip"
    if hashlib.sha256(source.read_bytes()).hexdigest() != digest:
        raise ValueError(f"Unexpected source archive: {source.name}")
    with zipfile.ZipFile(source) as kit:
        color = channels(kit, asset, "Color", "L")
        luma = as_unit(color)
        median = np.median(luma)
        micro = luma - as_unit(color.filter(ImageFilter.GaussianBlur(2.0)))
        # Keep the physical grain, recolor the source to NOVA graphite/slate
        # without turning panel seams into baked lighting.
        tint = (0.34, 0.35, 0.36) if kind == "leather" else (0.37, 0.40, 0.43)
        albedo = np.array(tint, dtype=np.float32) + ((luma - median) * 0.40 + micro * 0.42)[:, :, None]
        normal = as_unit(channels(kit, asset, "NormalGL")) * 2.0 - 1.0
        normal[:, :, :2] *= 0.79 if kind == "leather" else 0.88
        normal = normal / np.maximum(np.linalg.norm(normal, axis=2, keepdims=True), 1e-4)
        rough = as_unit(channels(kit, asset, "Roughness", "L"))
        rough = (0.55 + 0.36 * rough) if kind == "leather" else (0.77 + 0.20 * rough)
        ao = np.ones_like(rough)
        if kind == "textile":
            ao = 0.72 + 0.28 * as_unit(channels(kit, asset, "AmbientOcclusion", "L"))
        write(albedo, f"{kind}_albedo")
        write((normal + 1.0) * 0.5, f"{kind}_normal")
        write(np.stack((rough, ao, np.ones_like(rough)), axis=2), f"{kind}_surface")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source_archives", type=Path)
    args = parser.parse_args()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for kind, (asset, digest) in ASSETS.items():
        compile_kit(kind, asset, digest, args.source_archives)


if __name__ == "__main__":
    main()
