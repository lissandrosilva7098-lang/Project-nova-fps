#!/usr/bin/env python3
"""Restaura os mapas da estação no ZIP de fontes usando o ZIP Godot de AssetSmithy."""
from hashlib import sha256
from pathlib import Path
from sys import argv
from zipfile import ZipFile
from PIL import Image

if len(argv) != 2:
    raise SystemExit("Uso: python tools/restore_station_maps.py /caminho/5_free_sci-fi_spaceship_station_textures_godot.zip")
archive = Path(argv[1])
if sha256(archive.read_bytes()).hexdigest() != "ae7bbd8168dca47c286f776f24f190fdaea68f22a66453fc879bcbb4a0e64772":
    raise SystemExit("O ZIP não corresponde à edição auditada.")
out = Path(__file__).resolve().parents[1] / "assets/thirdparty/orion"
with ZipFile(archive) as z:
    for prefix, short in [("01_painted_hull_panels","hull"),("11_corridor_wall_panels","wall"),("21_metal_floor_plates","deck")]:
        def read(suffix):
            with z.open(f"sci_fi_spaceship_station_textures/textures/{prefix}/{prefix}_{suffix}.png") as f:
                return Image.open(f).convert("RGB")
        metal = Image.new("L",(2048,2048),0) if short=="hull" else read("metallic").convert("L")
        orm = Image.merge("RGB",(read("ao").convert("L"),read("roughness").convert("L"),metal))
        for suffix,im in [("color",read("basecolor")),("normal",read("normal_gl")),("orm",orm)]:
            for size in (1024,2048):
                dest=out/"station"/str(size)
                dest.mkdir(parents=True,exist_ok=True)
                im.resize((size,size),Image.Resampling.LANCZOS).save(dest/f"{short}_{suffix}.jpg",quality=91,subsampling=0,optimize=True)
