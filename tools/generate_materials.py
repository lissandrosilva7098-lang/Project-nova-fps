#!/usr/bin/env python3
"""Gera os materiais (StandardMaterial3D .tres) do NOVA e as importações das texturas.

Texturas de superfície: Godot TPS Demo (CC-BY 3.0), em assets/thirdparty/tps_demo
(ver tools/prepare_thirdparty_assets.py e ASSET_CREDITS.md).

Lição da Fase 02.3: no StandardMaterial3D o modo padrão da emissão SOMA a cor de
emissão à textura de emissão. Com a cor em branco, a superfície inteira emitia
branco (o "cenário branco" no aparelho). Materiais com textura de emissão usam
cor preta; materiais sem textura usam a cor como emissão.

Uso: python3 tools/generate_materials.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAT = ROOT / "assets/materials"
SURF = "res://assets/thirdparty/tps_demo/surfaces"
CHAR = "res://assets/thirdparty/tps_demo/characters"

IMPORT_TEMPLATE = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://{path}"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map={normal}
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
"""


def write_imports() -> None:
    for png in sorted((ROOT / "assets/thirdparty").rglob("*.png")):
        import_path = png.parent / (png.name + ".import")
        if import_path.exists() and "uid=" in import_path.read_text():
            continue  # o Godot já completou este arquivo; manter o uid
        normal = 1 if png.stem.endswith("_normal") else 0
        import_path.write_text(IMPORT_TEMPLATE.format(path=png.relative_to(ROOT).as_posix(), normal=normal))


def pbr(name, base, folder=SURF, scale=0.5, triplanar=True, world=True, tint=(1, 1, 1),
        roughness=1.0, metallic=1.0, emission_tex=None, emission_energy=0.0, normal_scale=1.0, ao=True):
    ext = [("albedo", f"{folder}/{base}_albedo.png"), ("normal", f"{folder}/{base}_normal.png"),
           ("orm", f"{folder}/{base}_orm.png")]
    if emission_tex:
        ext.append(("emit", f"{folder}/{emission_tex}"))
    lines = [f'[gd_resource type="StandardMaterial3D" load_steps={len(ext) + 1} format=3]', ""]
    for i, (key, path) in enumerate(ext, 1):
        lines.append(f'[ext_resource type="Texture2D" path="{path}" id="{i}_{key}"]')
    ids = {key: f"{i}_{key}" for i, (key, _p) in enumerate(ext, 1)}
    lines += ["", "[resource]", f'resource_name = "{name}"',
              f"albedo_color = Color({tint[0]}, {tint[1]}, {tint[2]}, 1)",
              f'albedo_texture = ExtResource("{ids["albedo"]}")',
              f"metallic = {metallic}", f'metallic_texture = ExtResource("{ids["orm"]}")', "metallic_texture_channel = 2",
              f"roughness = {roughness}", f'roughness_texture = ExtResource("{ids["orm"]}")', "roughness_texture_channel = 1",
              "normal_enabled = true", f'normal_texture = ExtResource("{ids["normal"]}")', f"normal_scale = {normal_scale}"]
    if ao:
        lines += ["ao_enabled = true", f'ao_texture = ExtResource("{ids["orm"]}")', "ao_texture_channel = 0"]
    if emission_tex:
        # Preto + textura: com o operador "somar", só a textura emite.
        lines += ["emission_enabled = true", "emission = Color(0, 0, 0, 1)",
                  f"emission_energy_multiplier = {emission_energy}", f'emission_texture = ExtResource("{ids["emit"]}")']
    lines.append("uv1_scale = Vector3(%g, %g, %g)" % (scale, scale, scale))
    if triplanar:
        lines += ["uv1_triplanar = true", "uv1_triplanar_sharpness = 6.0"]
        if world:
            lines.append("uv1_world_triplanar = true")
    lines.append("texture_filter = 5")
    MAT.mkdir(parents=True, exist_ok=True)
    (MAT / f"{name}.tres").write_text("\n".join(lines) + "\n")


def glow(name, color, energy):
    (MAT / f"{name}.tres").write_text(
        '[gd_resource type="StandardMaterial3D" format=3]\n\n[resource]\n'
        f'resource_name = "{name}"\n'
        f"albedo_color = Color({color[0] * 0.2:.3f}, {color[1] * 0.2:.3f}, {color[2] * 0.2:.3f}, 1)\n"
        "roughness = 0.3\nemission_enabled = true\n"
        f"emission = Color({color[0]}, {color[1]}, {color[2]}, 1)\nemission_energy_multiplier = {energy}\n")


def main() -> None:
    write_imports()
    # Superfícies da arena (triplanar no mundo: sem emendas entre peças).
    pbr("arena_floor", "tile_simple_floor", scale=0.33, tint=(1.25, 1.27, 1.34))
    pbr("arena_floor_panel", "tile_scifi_floor_panel", scale=0.5)
    pbr("arena_grate", "floor_grate_wholes", scale=0.5, tint=(0.75, 0.78, 0.85))
    pbr("arena_wall", "tile_tech_panels", scale=0.25, tint=(1.45, 1.48, 1.58))
    pbr("arena_wall_rivet", "tile_rivet_panels", scale=0.33, tint=(1.0, 1.04, 1.12))
    pbr("arena_platform", "tile_rivet_panels", scale=0.33, tint=(1.05, 1.08, 1.16))
    # Peças modeladas no Blender (UV de caixa em metros).
    pbr("arch_dark_metal", "tile_painted_gun_metal", scale=0.5, triplanar=False, tint=(1.3, 1.33, 1.42))
    pbr("arch_steel", "tile_steel", scale=0.5, triplanar=False, tint=(0.7, 0.74, 0.82))
    pbr("arch_rivet", "tile_rivet_panels", scale=0.5, triplanar=False, tint=(0.95, 0.97, 1.02))
    pbr("arch_trim", "trim_misc_1", scale=0.5, triplanar=False)
    # Arma.
    pbr("weapon_metal", "tile_painted_gun_metal", scale=3.0, triplanar=False, tint=(1.05, 1.08, 1.15))
    pbr("weapon_steel", "tile_steel", scale=3.0, triplanar=False, tint=(0.85, 0.88, 0.95))
    # Personagens (UV próprio do modelo).
    pbr("enemy_red_robot", "red_robot", folder=CHAR, scale=1.0, triplanar=False,
        emission_tex="red_robot_emission.png", emission_energy=3.0)
    pbr("player_robot", "player_robot", folder=CHAR, scale=1.0, triplanar=False,
        emission_tex="player_robot_emissive.png", emission_energy=2.0)
    # Emissivos (detalhe, não dominante).
    glow("nova_glow_cyan", (0.208, 0.839, 1.0), 2.2)
    glow("nova_glow_violet", (0.78, 0.32, 1.0), 2.0)
    glow("nova_glow_red", (1.0, 0.25, 0.35), 3.4)
    glow("nova_glow_amber", (1.0, 0.62, 0.2), 1.8)
    print("materiais gerados em", MAT.relative_to(ROOT))


if __name__ == "__main__":
    main()
