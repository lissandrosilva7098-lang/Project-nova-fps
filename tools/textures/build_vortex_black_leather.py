"""Grade ambientCG Leather032 (CC0) into the Vortex FPS black coating.

Run with Pillow + NumPy and the official Leather032_1K-JPG.zip as input.
No blend/project files, displacement maps, or assets other than the three
texture channels are copied. Output NormalGL, and R=roughness/G=local AO.
"""
from hashlib import sha256
from io import BytesIO
from pathlib import Path
import sys
from zipfile import ZipFile

import numpy as np
from PIL import Image

ARCHIVE_HASH = "ead949244cdd20e4634b9ab5ca5bcb54c496ee316c673d5cdc37ca896e27aad3"
OUT = Path(__file__).resolve().parents[2] / "assets/thirdparty/nova_gloves"


def read(archive, kind, mode):
    with Image.open(BytesIO(archive.read(f"Leather032_1K-JPG_{kind}.jpg"))) as img:
        return np.array(img.convert(mode), dtype=np.float32) / 255.0


def save(kind, data):
    art = Image.fromarray(np.uint8(np.clip(data, 0.0, 1.0) * 255.0 + 0.5))
    art.save(OUT / f"leather_ambient032_{kind}_combat_1024.webp",
             quality=91, method=6, lossless=(kind != "albedo"))


if __name__ == "__main__":
    source = Path(sys.argv[1])
    if sha256(source.read_bytes()).hexdigest() != ARCHIVE_HASH:
        raise SystemExit("Expected the pinned official Leather032_1K-JPG archive.")
    with ZipFile(source) as z:
        grain = read(z, "Color", "L")
        tangent = read(z, "NormalGL", "RGB") * 2.0 - 1.0
        rough = read(z, "Roughness", "L")
    # All diffuse shades stay neutral black. Scratches change surface
    # roughness, not a painted-on grey layer or an emissive highlight.
    black = np.clip(0.079 + grain * 0.56, 0.098, 0.22)
    tangent[:,:,2] = np.maximum(tangent[:,:,2], 0.05)
    tangent /= np.linalg.norm(tangent, axis=2, keepdims=True)
    shade = np.clip(0.90 + 0.10 * tangent[:,:,2], 0.88, 1.0)
    save("albedo", np.repeat(black[:,:,None], 3, axis=2))
    save("normal", tangent * 0.5 + 0.5)
    save("surface", np.stack([0.19 + rough * 0.77, shade, np.zeros_like(rough)], axis=2))
