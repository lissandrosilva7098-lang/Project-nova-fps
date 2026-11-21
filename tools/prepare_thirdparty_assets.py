#!/usr/bin/env python3
"""Copia e otimiza os recursos de terceiros usados pelo NOVA.

Fonte: Godot "Third Person Shooter Demo" (https://github.com/godotengine/tps-demo),
assets (c) 2018 Juan Linietsky, Fernando Miguel Calabró — CC-BY 3.0
(https://creativecommons.org/licenses/by/3.0/). Ver ASSET_CREDITS.md.

O que faz: reduz as texturas para o orçamento do celular (1024 px), grava em
assets/thirdparty/tps_demo/ e copia o texto da licença. Os modelos dos robôs
são convertidos por tools/blender/convert_tps_characters.py (Blender).

Uso:
  git clone --depth 1 https://github.com/godotengine/tps-demo /caminho/tps-demo
  python3 tools/prepare_thirdparty_assets.py /caminho/tps-demo
"""
import shutil
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/thirdparty/tps_demo"
SIZE = 1024

# conjunto -> pasta de origem relativa ao tps-demo
SURFACES = {
    "tile_simple_floor": "level/textures/structure",
    "tile_scifi_floor_panel": "level/textures/structure",
    "floor_grate_wholes": "level/textures/structure",
    "tile_tech_panels": "level/textures/structure",
    "tile_rivet_panels": "level/textures/structure",
    "tile_painted_gun_metal": "level/textures/structure",
    "tile_steel": "level/textures/structure",
    "tile_metal_pillars": "level/textures/structure",
    "trim_misc_1": "level/textures/structure",
    "trim_misc_2": "level/textures/structure",
}
CHARACTERS = {
    "red_robot": ("enemies/red_robot/textures", ["albedo", "normal", "orm", "emission"]),
    "player_robot": ("player/textures", ["albedo", "normal", "orm", "emissive"]),
}


def resize(src: Path, dst: Path, size: int) -> None:
    image = Image.open(src)
    mode = "RGBA" if image.mode in ("RGBA", "LA") else "RGB"
    image = image.convert(mode)
    if max(image.size) > size:
        image = image.resize((size, size), Image.LANCZOS)
    dst.parent.mkdir(parents=True, exist_ok=True)
    image.save(dst, optimize=True)


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    tps = Path(sys.argv[1])
    for name, folder in SURFACES.items():
        for kind in ("albedo", "normal", "orm"):
            src = tps / folder / f"{name}_{kind}.png"
            if not src.exists():
                print("faltando:", src)
                return 1
            resize(src, OUT / "surfaces" / f"{name}_{kind}.png", SIZE)
    for name, (folder, kinds) in CHARACTERS.items():
        for kind in kinds:
            resize(tps / folder / f"{name}_{kind}.png", OUT / "characters" / f"{name}_{kind}.png", SIZE)
    shutil.copy(tps / "LICENSE.md", OUT / "LICENSE_tps-demo.md")
    print("ok:", sum(1 for _ in OUT.rglob("*.png")), "texturas em", OUT.relative_to(ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
