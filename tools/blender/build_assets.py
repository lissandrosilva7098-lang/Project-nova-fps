"""Gera todos os modelos 3D do NOVA feitos no Blender.

Uso (sem interface gráfica):
    python tools/blender/build_assets.py                # Blender como módulo Python (pip install bpy)
    blender --background --python tools/blender/build_assets.py
Opcional: --characters <pasta tps-demo> também converte os robôs (ver convert_tps_characters.py).
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import build_architecture  # noqa: E402
import build_weapon  # noqa: E402


def main() -> None:
    report = {}
    report.update(build_weapon.build())
    report.update(build_architecture.build())
    if "--characters" in sys.argv:
        import convert_tps_characters
        tps = Path(sys.argv[sys.argv.index("--characters") + 1])
        report.update(convert_tps_characters.build(tps))
    for name, tris in sorted(report.items()):
        print(f"  {name:28s} {tris:6d} triângulos")
    print(f"TOTAL {sum(report.values())} triângulos em {len(report)} malhas")


if __name__ == "__main__":
    main()
