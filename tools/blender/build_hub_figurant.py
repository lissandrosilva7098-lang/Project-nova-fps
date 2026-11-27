"""Figurante do lobby (assets/models/hub/hub_figurant.glb): versão leve do robô antigo do
jogador (assets/models/characters/player_robot.glb, já do projeto) para dar vida ao fundo
do Bastião Órion sem estourar o orçamento mobile.

O que muda em relação ao original: as 7 malhas viram UMA (um objeto, um material: o
Godot tinge cada figurante com material próprio), a malha é simplificada (Decimate,
~30 %), o esqueleto e as animações (`idle`, `run`...) ficam iguais.

Uso (Blender como módulo Python, sem interface):
    /tmp/claude-0/tools/blenv/bin/python tools/blender/build_hub_figurant.py
"""
import sys
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/models/characters/player_robot.glb"
OUT = ROOT / "assets/models/hub/hub_figurant.glb"
RATIO = 0.3


def main() -> int:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(SOURCE))
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    before = sum(len(p.vertices) - 2 for o in meshes for p in o.data.polygons)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active
    body.name = "Figurant"
    # Um material só (o jogo troca por um material próprio de cada figurante).
    body.data.materials.clear()
    mod = body.modifiers.new("Decimate", "DECIMATE")
    mod.ratio = RATIO
    mod.use_collapse_triangulate = True
    while body.modifiers[0].name != "Decimate":
        bpy.ops.object.modifier_move_up(modifier="Decimate")
    bpy.ops.object.modifier_apply(modifier="Decimate")
    after = sum(len(p.vertices) - 2 for p in body.data.polygons)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_animations=True, export_skins=True,
                              export_materials="NONE", export_yup=True)
    print(f"FIGURANTE {before} -> {after} triângulos em {OUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
