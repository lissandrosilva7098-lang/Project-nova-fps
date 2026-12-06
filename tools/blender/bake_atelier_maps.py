"""Neutral and compress CC0 Painted Metal 001 for NOVA's fictional props.

python tools/blender/bake_atelier_maps.py <PaintedMetal001_2K-JPG.zip>
Requires Python, Pillow and NumPy. See assets/materials/atelier_finish/ATTRIBUTION.md.
"""
import argparse
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "assets/materials/atelier_finish"
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("archive", type=Path)
args = parser.parse_args()


def read(z, name, mode):
    data = z.read("PaintedMetal001_2K-JPG_" + name + ".jpg")
    return np.asarray(Image.open(BytesIO(data)).convert(mode), dtype=np.float32) / 255


def image(data):
    return Image.fromarray(np.rint(np.clip(data, 0, 1)*255).astype("uint8"))


with ZipFile(args.archive) as z:
    color = read(z, "Color", "RGB")
    wear = read(z, "Metalness", "L")
    normal = read(z, "NormalGL", "RGB")
    rough = read(z, "Roughness", "L")

# The yellow source pigment is discarded. The source Metalness map identifies
# chipped areas; preserve their shape but limit contrast so paint stays matte.
chipped = np.clip((wear-.43)*1.56, 0, 1)**1.24
grain = np.clip((color[..., 1]-.64)*.42, -.13, .10)
albedo = .98 + grain*.25 - chipped*.18
roughness = .65 + np.clip((rough-.22)*.64,-.12,.12) - chipped*.12
normal = np.clip((normal-np.array([.5,.5,1], np.float32))*.56 + [.5,.5,1],0,1)
# Keep RGB norm up to sampling and write OpenGL tangent convention (positive Y).
ROOT.mkdir(parents=True,exist_ok=True)
for name, data, quality in (("color", albedo, 78), ("normal", normal, 82), ("rough", roughness, 78)):
    high = image(data)
    high.save(ROOT/f"field_coat_2k_{name}.webp", format="WEBP", quality=quality, method=6)
    if name != "color":
        low = high.resize((512,512), Image.Resampling.LANCZOS)
        low.save(ROOT/f"field_coat_512_{name}.webp", format="WEBP", quality=85, method=6)
