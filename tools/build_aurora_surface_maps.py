"""Derive tiled, game-ready 2K Aurora surface maps; input ZIPs are ambientCG CC0."""
from pathlib import Path
from zipfile import ZipFile
from io import BytesIO
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "assets/materials/refinamento_aurora"


def build(pack: str, family: str) -> None:
    zip_name = f"{pack}_2K-JPG"
    with ZipFile(f"{zip_name}.zip") as archive:
        for source, name in (("Color", "color"), ("NormalGL", "normal"), ("Roughness", "rough")):
            buffer = archive.read(f"{zip_name}_{source}.jpg")
            with Image.open(BytesIO(buffer)) as src:
                assert src.size == (2048, 2048)
                texture = src.convert("RGB")
                if source == "Color":
                    # Keep NOVA's authored tint; use luminance only as microcontrast.
                    texture = ImageOps.autocontrast(texture.convert("L"), cutoff=1)
                    lo = 190 if family == "alloy" else 205
                    texture = texture.point(lambda x: round(lo + x * (255 - lo) / 255))
                elif source == "Roughness":
                    texture = texture.convert("L")
                    low, width = (65, 92) if family == "alloy" else (111, 85)
                    texture = ImageOps.autocontrast(texture, cutoff=1)
                    texture = texture.point(lambda x: round(low + x * width / 255))
                texture.save(DEST / f"{family}_2k_{name}.webp", "WEBP",
                             quality=96 if name == "normal" else 90, method=6)


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    build("Metal012", "alloy")
    build("PaintedMetal012", "paint")
