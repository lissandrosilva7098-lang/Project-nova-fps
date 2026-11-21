"""Converte os personagens da Godot TPS Demo (CC-BY 3.0) para o NOVA, no Blender.

  - mantém só as animações que o jogo usa (renomeadas para nomes estáveis);
  - reduz a malha (Decimate) para o orçamento do celular, preservando pesos de osso;
  - exporta GLB sem texturas embutidas (o jogo aplica os materiais de
    assets/materials, com as texturas reduzidas em assets/thirdparty/tps_demo).

Uso: python tools/blender/build_assets.py --characters /caminho/tps-demo
"""
from pathlib import Path

import bpy

OUT = Path(__file__).resolve().parents[2] / "assets/models/characters"

CHARACTERS = {
    "red_robot": {
        "source": "enemies/red_robot/model/red_robot.glb",
        "ratio": 0.5,
        "actions": {"Idle-cycle": "idle", "Walk-cycle": "walk", "Cannon_Fire_Recoil": "attack",
                    "Damage_take1": "hurt", "Damage_heavy": "hurt_heavy"},
    },
    "player_robot": {
        "source": "player/model/player.glb",
        "ratio": 0.55,
        "actions": {"Idle-cycle": "idle", "running_gun-cycle": "run", "jump_2_upwards-cycle": "jump",
                    "jump_3_midair-cycle": "air", "jump_4_falling-cycle": "fall", "Idlecombat-cycle": "idle_combat"},
    },
}


def _tris() -> int:
    return sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH")


def convert(name: str, spec: dict, tps: Path) -> dict:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(tps / spec["source"]))
    before = _tris()
    wanted = spec["actions"]
    for action in list(bpy.data.actions):
        base = action.name.split("|")[-1]
        matches = [key for key in wanted if base == key or action.name.endswith(key)]
        if matches:
            action.name = wanted[matches[0]]
            action.use_fake_user = True
        else:
            bpy.data.actions.remove(action)
    for obj in [o for o in bpy.data.objects if o.type == "MESH"]:
        if obj.data.shape_keys:
            continue
        bpy.context.view_layer.objects.active = obj
        mod = obj.modifiers.new("Decimate", "DECIMATE")
        mod.ratio = spec["ratio"]
        mod.use_collapse_triangulate = True
        while obj.modifiers.find("Decimate") > 0:
            bpy.ops.object.modifier_move_up(modifier="Decimate")
        bpy.ops.object.modifier_apply(modifier="Decimate")
    after = _tris()
    # Uma faixa NLA por ação, para o exportador gerar um clipe por animação.
    for arm in [o for o in bpy.data.objects if o.type == "ARMATURE"]:
        arm.animation_data_create()
        arm.animation_data.action = None
        for track in list(arm.animation_data.nla_tracks):
            arm.animation_data.nla_tracks.remove(track)
        for action in bpy.data.actions:
            track = arm.animation_data.nla_tracks.new()
            track.name = action.name
            track.strips.new(action.name, int(action.frame_range[0]), action)
    OUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / f"{name}.glb"), export_format="GLB", export_animations=True,
        export_animation_mode="NLA_TRACKS", export_materials="PLACEHOLDER", export_image_format="NONE",
        export_yup=True, export_apply=False, export_skins=True)
    print(f"{name}: {before} -> {after} triângulos, animações: {sorted(a.name for a in bpy.data.actions)}")
    return {name: after}


def build(tps: Path) -> dict:
    report = {}
    for name, spec in CHARACTERS.items():
        report.update(convert(name, spec, tps))
    return report
