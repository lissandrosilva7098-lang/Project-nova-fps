"""Vórtice Nêmesis — fuzil de pulso exótico do NOVA, modelado no Blender por script.

Conceito ORIGINAL (ver docs/referencias/arma_nemesis.md): um fuzil de pulso
"cósmico" cujo disparo nasce de um núcleo de energia suspenso numa câmara aberta,
entre uma espinha superior clara e um berço inferior escuro, cercado por um
giroscópio de arcos. À frente, o "acelerador" — três anéis que afunilam até uma
coroa de três dentes na boca. Placas claras (cerâmica perolada) sobre estrutura
grafite, com filetes violeta e janela ciano no cartucho de energia.

Saída (mesmo formato da Pulso Zéfiro: um .obj por peça/material + cena .tscn):
  assets/models/weapons/nemesis_*.obj
  assets/materials/weapon_nemesis_*.tres     (PBR; emissões coloridas, nunca brancas)
  weapons/models/nemesis_vortex_model.tscn   (nós do contrato da Fase 02.4)

Convenções: metro; frente = +Y do Blender (vira -Z no Godot); cima = +Z.
Eixo do cano em x = 0, z = BORE_Z. A arma tem as mesmas proporções e a mesma
origem da Zéfiro (origem no receptor, cano para a frente), então encaixa no
ViewSocket atual sem mudar código.

Uso:
    /tmp/claude-0/tools/blenv/bin/python tools/blender/build_weapon_nemesis.py
    python3 -I tools/blender/build_weapon_nemesis.py --materials-only   (sem Blender)
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/models/weapons"
MAT = ROOT / "assets/materials"
SCENE = ROOT / "weapons/models/nemesis_vortex_model.tscn"
SURF = "res://assets/thirdparty/tps_demo/surfaces"

BORE_Z = 0.02          # altura do eixo do cano (Blender Z)
MUZZLE_Y = 0.572       # boca do cano (Blender Y)
CORE_CENTER = (0.0, 0.205, BORE_Z)
MAG_PIVOT = (0.0, 0.078, -0.078)   # topo do cartucho, dentro do poço
GRIP_RIGHT = (0.0, -0.066, -0.105)  # palma da mão direita na empunhadura
GRIP_LEFT = (0.0, 0.335, -0.022)    # mão esquerda sob o guarda-mão


# ---------------------------------------------------------------- geometria (bpy)

def _nb():
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import nova_bpy  # noqa: PLC0415 (só existe com o Blender)
    return nova_bpy


def body(nb):
    """Placas claras: laterais do receptor, espinha superior e capas do guarda-mão."""
    parts = []
    for side in (-1, 1):
        plate = nb.box(f"side_plate{side}", (0.010, 0.27, 0.074), (side * 0.030, -0.005, 0.012), bevel=0.003, segments=2)
        # Recorte em degrau na traseira e três ventilações oblíquas.
        notch = nb.box(f"plate_notch{side}", (0.03, 0.06, 0.04), (side * 0.030, -0.135, -0.03), (28, 0, 0))
        nb.cut(plate, notch)
        vents = nb.box(f"plate_vents{side}", (0.03, 0.011, 0.034), (side * 0.036, 0.05, 0.018), (0, 0, 0))
        nb.array(vents, 3, (0, 0.022, 0))
        nb.cut(plate, vents)
        parts.append(plate)
    spine = nb.wedge("spine", (0.046, 0.46, 0.026), (0, 0.105, 0.066), taper=0.35, bevel=0.004)
    window = nb.box("spine_window", (0.02, 0.09, 0.04), (0, 0.205, 0.07))
    nb.cut(spine, window)
    parts.append(spine)
    # Capas do guarda-mão, em ângulo (formam um "V" visto de frente).
    for side in (-1, 1):
        cover = nb.wedge(f"guard_cover{side}", (0.012, 0.15, 0.05), (side * 0.034, 0.335, 0.026), (0, side * -14, 0),
                         taper=0.45, bevel=0.003)
        slots = nb.box(f"cover_slots{side}", (0.04, 0.018, 0.012), (side * 0.034, 0.29, 0.03))
        nb.array(slots, 3, (0, 0.035, 0))
        nb.cut(cover, slots)
        parts.append(cover)
    parts.append(nb.box("rear_cap", (0.05, 0.03, 0.07), (0, -0.155, 0.02), bevel=0.006, segments=2))
    # Lâmina dorsal sobre o acelerador (desce para a frente) e dois estabilizadores
    # ventrais abertos em "V": a assinatura da silhueta da Nêmesis.
    blade = nb.wedge("dorsal_blade", (0.008, 0.17, 0.05), (0, 0.415, BORE_Z + 0.033), taper=0.75, bevel=0.002)
    parts.append(blade)
    for side in (-1, 1):
        parts.append(nb.wedge(f"stabilizer{side}", (0.006, 0.10, 0.034), (side * 0.020, 0.43, BORE_Z - 0.026),
                              (0, side * 35, 0), taper=0.7, bevel=0.002))
    obj = nb.join("nemesis_body", parts)
    nb.delete_cutters()
    return nb.finish(obj)


def frame(nb):
    """Estrutura grafite: receptor interno, poço do cartucho, guarda-mato, berço do núcleo e giroscópio."""
    parts = []
    receiver = nb.box("receiver", (0.05, 0.30, 0.07), (0, -0.01, 0.006), bevel=0.004, segments=2)
    groove = nb.box("receiver_groove", (0.06, 0.20, 0.006), (0, -0.01, -0.014))
    nb.cut(receiver, groove)
    parts.append(receiver)
    parts.append(nb.box("magwell", (0.048, 0.064, 0.036), (0, MAG_PIVOT[1], -0.046), bevel=0.004))
    parts.append(nb.box("guard", (0.012, 0.07, 0.010), (0, -0.002, -0.07), bevel=0.003))
    parts.append(nb.box("guard_post", (0.012, 0.010, 0.04), (0, 0.032, -0.052), bevel=0.003))
    parts.append(nb.box("trigger", (0.006, 0.010, 0.022), (0, 0.004, -0.045), (-15, 0, 0), bevel=0.002))
    # Berço inferior do núcleo (une receptor e acelerador por baixo).
    cradle = nb.wedge("cradle", (0.036, 0.20, 0.022), (0, 0.235, -0.028), (180, 0, 0), taper=0.4, bevel=0.003)
    parts.append(cradle)
    # Trilho inferior do guarda-mão (apoio da mão esquerda).
    rail = nb.box("lower_rail", (0.022, 0.15, 0.012), (0, GRIP_LEFT[1], -0.012), bevel=0.002, segments=1)
    teeth = nb.box("rail_teeth", (0.03, 0.006, 0.006), (0, 0.27, -0.019))
    nb.array(teeth, 9, (0, 0.016, 0))
    nb.cut(rail, teeth)
    parts.append(rail)
    obj = nb.join("nemesis_frame", parts)
    nb.delete_cutters()
    return nb.finish(obj)


def barrel(nb):
    """Aço: alma do cano, três anéis aceleradores afunilados, aletas e coroa de três dentes."""
    parts = []
    parts.append(nb.cylinder("bore", 0.012, 0.30, (0, 0.42, BORE_Z), (90, 0, 0), sides=12))
    # Giroscópio: dois arcos abertos em volta do núcleo, girados em sentidos opostos.
    parts.append(nb.ring("gyro_a", 0.046, 0.0058, (CORE_CENTER[0], CORE_CENTER[1] - 0.026, BORE_Z), (90, 0, 0),
                         sides=20, tube_sides=6, arc=240, arc_start=-30))
    parts.append(nb.ring("gyro_b", 0.046, 0.0058, (CORE_CENTER[0], CORE_CENTER[1] + 0.026, BORE_Z), (90, 0, 0),
                         sides=20, tube_sides=6, arc=240, arc_start=150))
    for k, (y, r) in enumerate(((0.300, 0.036), (0.392, 0.032), (0.468, 0.028))):
        accel = nb.cylinder(f"accel{k}", r, 0.026, (0, y, BORE_Z), (90, 0, 0), sides=16, bevel=0.003, segments=2)
        slots = nb.box(f"accel_slots{k}", (r * 2.4, 0.030, 0.008), (0, y, BORE_Z))
        nb.cut(accel, slots)
        parts.append(accel)
    for k in range(5):
        parts.append(nb.cylinder(f"fin{k}", 0.021, 0.004, (0, 0.418 + k * 0.009, BORE_Z), (90, 0, 0), sides=12))
    parts.append(nb.cone("crown_base", 0.024, 0.018, 0.034, (0, 0.522, BORE_Z), (-90, 0, 0), sides=12, bevel=0.002))
    for k in range(3):
        import math
        a = math.radians(90 + k * 120)
        tooth = nb.wedge(f"tooth{k}", (0.010, 0.040, 0.012),
                         (math.cos(a) * 0.021, MUZZLE_Y - 0.022, BORE_Z + math.sin(a) * 0.021),
                         (0, -(k * 120), 0), taper=0.6, bevel=0.002)
        parts.append(tooth)
    obj = nb.join("nemesis_barrel", parts)
    nb.delete_cutters()
    return nb.finish(obj)


def stock(nb):
    """Coronha esqueletada: duas vigas, chapa de soleira angulada e apoio de face."""
    parts = [
        nb.box("beam_top", (0.022, 0.16, 0.020), (0, -0.245, 0.040), (-4, 0, 0), bevel=0.004),
        nb.box("beam_low", (0.020, 0.19, 0.018), (0, -0.25, -0.030), (14, 0, 0), bevel=0.004),
        nb.wedge("butt", (0.046, 0.034, 0.135), (0, -0.338, 0.002), (0, 0, 180), taper=0.3, bevel=0.008),
        nb.box("pad", (0.042, 0.010, 0.115), (0, -0.358, 0.0), bevel=0.003),
        nb.wedge("cheek", (0.038, 0.10, 0.020), (0, -0.255, 0.060), (0, 0, 180), taper=0.45, bevel=0.005),
    ]
    obj = nb.join("nemesis_stock", parts)
    return nb.finish(obj)


def grip(nb):
    g = nb.wedge("grip", (0.036, 0.050, 0.115), (0, GRIP_RIGHT[1] + 0.004, -0.098), (-16, 0, 0), taper=0.22, bevel=0.009)
    grooves = nb.box("grip_grooves", (0.05, 0.006, 0.010), (0, GRIP_RIGHT[1] + 0.03, -0.085))
    nb.array(grooves, 3, (0, -0.006, -0.022))
    nb.cut(g, grooves)
    cap = nb.box("grip_cap", (0.040, 0.056, 0.010), (0, GRIP_RIGHT[1] - 0.012, -0.156), (-16, 0, 0), bevel=0.003)
    obj = nb.join("nemesis_grip", [g, cap])
    nb.delete_cutters()
    return nb.finish(obj)


def magazine(nb):
    """Cartucho de energia (sai na recarga). Pivô no topo, dentro do poço."""
    x, y, z = MAG_PIVOT
    cell = nb.box("cell", (0.040, 0.054, 0.110), (x, y + 0.006, z - 0.050), (8, 0, 0), bevel=0.006, segments=2)
    window = nb.box("cell_window", (0.05, 0.026, 0.060), (x, y + 0.006, z - 0.054), (8, 0, 0))
    nb.cut(cell, window)
    base = nb.box("cell_base", (0.046, 0.062, 0.014), (x, y + 0.014, z - 0.106), (8, 0, 0), bevel=0.004)
    obj = nb.join("nemesis_magazine", [cell, base])
    nb.delete_cutters()
    obj = nb.finish(obj)
    nb.set_pivot(obj, MAG_PIVOT)
    return obj


def magazine_glow(nb):
    x, y, z = MAG_PIVOT
    obj = nb.join("nemesis_magazine_glow", [nb.box("cell_core", (0.032, 0.020, 0.056), (x, y + 0.006, z - 0.054), (8, 0, 0))])
    obj = nb.finish(obj, smooth_angle=10.0)
    nb.set_pivot(obj, MAG_PIVOT)
    return obj


def sight(nb):
    """Mira holográfica baixa, aberta (lente fina)."""
    base = nb.box("sight_base", (0.028, 0.07, 0.010), (0, -0.04, 0.084), bevel=0.002)
    hood = nb.box("sight_hood", (0.034, 0.024, 0.040), (0, -0.012, 0.106), bevel=0.004)
    hole = nb.box("sight_hole", (0.024, 0.04, 0.026), (0, -0.012, 0.109))
    nb.cut(hood, hole)
    rear = nb.box("sight_rear", (0.026, 0.020, 0.020), (0, -0.068, 0.097), bevel=0.003)
    obj = nb.join("nemesis_sight", [base, hood, rear])
    nb.delete_cutters()
    return nb.finish(obj)


def accent(nb):
    """Filetes violeta (sem sombra): linhas das placas, anéis entre aceleradores, lente da mira."""
    parts = []
    for side in (-1, 1):
        parts.append(nb.box(f"strip_side{side}", (0.002, 0.20, 0.004), (side * 0.0356, -0.02, 0.040)))
        parts.append(nb.box(f"strip_guard{side}", (0.002, 0.11, 0.003), (side * 0.0405, 0.335, 0.040), (0, side * -14, 0)))
        parts.append(nb.box(f"strip_stock{side}", (0.002, 0.10, 0.003), (side * 0.0115, -0.25, 0.040), (-4, 0, 0)))
    for k, (y, r) in enumerate(((0.346, 0.026), (0.430, 0.023))):
        parts.append(nb.cylinder(f"accel_glow{k}", r, 0.006, (0, y, BORE_Z), (90, 0, 0), sides=14))
    parts.append(nb.box("sight_reticle", (0.004, 0.0015, 0.004), (0, -0.012, 0.109)))
    obj = nb.join("nemesis_accent", parts)
    return nb.finish(obj, smooth_angle=10.0)


def core(nb):
    """Núcleo de energia (pulsa no disparo). Pivô no centro."""
    shell = nb.ellipsoid("core_orb", (0.026, 0.040, 0.026), CORE_CENTER, u_segments=14, v_segments=9)
    halo = nb.ring("core_halo", 0.031, 0.0025, CORE_CENTER, (0, 0, 0), sides=18, tube_sides=4)
    obj = nb.join("nemesis_core", [shell, halo])
    obj = nb.finish(obj, smooth_angle=60.0)
    nb.set_pivot(obj, CORE_CENTER)
    return obj


BUILDERS = (body, frame, barrel, stock, grip, magazine, magazine_glow, sight, accent, core)


def build() -> dict:
    nb = _nb()
    nb.reset()
    report = {}
    for builder in BUILDERS:
        obj = builder(nb)
        report[obj.name] = nb.export_obj(obj, OUT / f"{obj.name}.obj")
    return report


# ---------------------------------------------------------------- materiais (sem Blender)

def _pbr(name, base, tint, metallic, roughness, scale=3.0, normal_scale=1.0):
    ext = [("albedo", f"{SURF}/{base}_albedo.png"), ("normal", f"{SURF}/{base}_normal.png"),
           ("orm", f"{SURF}/{base}_orm.png")]
    lines = [f'[gd_resource type="StandardMaterial3D" load_steps={len(ext) + 1} format=3]', ""]
    for i, (key, path) in enumerate(ext, 1):
        lines.append(f'[ext_resource type="Texture2D" path="{path}" id="{i}_{key}"]')
    lines += ["", "[resource]", f'resource_name = "{name}"',
              f"albedo_color = Color({tint[0]}, {tint[1]}, {tint[2]}, 1)",
              'albedo_texture = ExtResource("1_albedo")',
              f"metallic = {metallic}", 'metallic_texture = ExtResource("3_orm")', "metallic_texture_channel = 2",
              f"roughness = {roughness}", 'roughness_texture = ExtResource("3_orm")', "roughness_texture_channel = 1",
              "normal_enabled = true", 'normal_texture = ExtResource("2_normal")', f"normal_scale = {normal_scale}",
              "ao_enabled = true", 'ao_texture = ExtResource("3_orm")', "ao_texture_channel = 0",
              "uv1_scale = Vector3(%g, %g, %g)" % (scale, scale, scale), "texture_filter = 5"]
    (MAT / f"{name}.tres").write_text("\n".join(lines) + "\n")


def _glow(name, color, energy, albedo_factor=0.25, rim=False):
    """Emissivo sem textura: a cor (saturada, nunca branca) é a própria emissão."""
    lines = ['[gd_resource type="StandardMaterial3D" format=3]', "", "[resource]", f'resource_name = "{name}"',
             "albedo_color = Color(%.3f, %.3f, %.3f, 1)" % tuple(c * albedo_factor for c in color),
             "roughness = 0.25", "emission_enabled = true",
             f"emission = Color({color[0]}, {color[1]}, {color[2]}, 1)", f"emission_energy_multiplier = {energy}"]
    if rim:
        lines += ["rim_enabled = true", "rim = 0.6", "rim_tint = 0.8"]
    (MAT / f"{name}.tres").write_text("\n".join(lines) + "\n")


def write_materials() -> None:
    MAT.mkdir(parents=True, exist_ok=True)
    # Cerâmica perolada (placas): textura de aço clareada, pouco metálica.
    _pbr("weapon_nemesis_shell", "tile_steel", (2.3, 2.34, 2.5), metallic=0.08, roughness=0.6, normal_scale=0.5)
    # Estrutura grafite (receptor, berço, giroscópio).
    _pbr("weapon_nemesis_frame", "tile_painted_gun_metal", (0.62, 0.62, 0.70), metallic=1.0, roughness=0.9)
    # Aço escovado (cano, anéis, coroa).
    _pbr("weapon_nemesis_steel", "tile_steel", (0.78, 0.80, 0.88), metallic=1.0, roughness=0.75)
    # Emissivos: violeta (filetes), núcleo magenta-violeta, ciano (cartucho).
    _glow("weapon_nemesis_glow", (0.70, 0.30, 1.0), 2.4)
    _glow("weapon_nemesis_core", (0.52, 0.26, 1.0), 3.4, albedo_factor=0.4, rim=True)
    _glow("weapon_nemesis_cell", (0.20, 0.85, 1.0), 2.2)


# ---------------------------------------------------------------- cena (sem Blender)

def _gpos(p):
    x, y, z = p
    return (round(x, 4), round(z, 4), round(-y, 4))


def _xform(p):
    x, y, z = _gpos(p)
    return f"Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {x:g}, {y:g}, {z:g})"


def write_scene() -> None:
    meshes = ["body", "frame", "barrel", "stock", "grip", "magazine", "magazine_glow", "sight", "accent", "core"]
    mats = ["shell", "frame", "steel", "glow", "core", "cell"]
    lines = [f"[gd_scene load_steps={len(meshes) + len(mats) + 3} format=3]", ""]
    for i, m in enumerate(meshes, 1):
        lines.append(f'[ext_resource type="ArrayMesh" path="res://assets/models/weapons/nemesis_{m}.obj" id="{i}_{m}"]')
    for i, m in enumerate(mats, len(meshes) + 1):
        lines.append(f'[ext_resource type="Material" path="res://assets/materials/weapon_nemesis_{m}.tres" id="{i}_m{m}"]')
    mid = {m: f"{i}_m{m}" for i, m in enumerate(mats, len(meshes) + 1)}
    gid = {m: f"{i}_{m}" for i, m in enumerate(meshes, 1)}
    lines += ["", '[sub_resource type="StandardMaterial3D" id="mat_flash"]', "shading_mode = 0",
              "albedo_color = Color(0.82, 0.62, 1, 1)", "emission_enabled = true",
              "emission = Color(0.66, 0.3, 1, 1)", "emission_energy_multiplier = 2.5", "",
              '[sub_resource type="SphereMesh" id="mesh_flash"]', 'material = SubResource("mat_flash")',
              "radius = 0.065", "height = 0.13", "radial_segments = 8", "rings = 4", "",
              '[node name="NemesisVortexModel" type="Node3D"]', ""]

    def mesh_node(name, mesh, mat, parent=".", transform=None):
        out = [f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]']
        if transform:
            out.append(f"transform = {transform}")
        out += [f'mesh = ExtResource("{gid[mesh]}")', f'material_override = ExtResource("{mid[mat]}")',
                "cast_shadow = 0", ""]
        return out

    lines += mesh_node("Body", "body", "shell")
    lines += mesh_node("Frame", "frame", "frame")
    lines += mesh_node("Barrel", "barrel", "steel")
    lines += mesh_node("Stock", "stock", "frame")
    lines += mesh_node("Grip", "grip", "frame")
    lines += mesh_node("Sight", "sight", "frame")
    lines += mesh_node("Accent", "accent", "glow")
    lines += mesh_node("Core", "core", "core", transform=_xform(CORE_CENTER))
    lines += mesh_node("Magazine", "magazine", "frame", transform=_xform(MAG_PIVOT))
    lines += mesh_node("MagazineGlow", "magazine_glow", "cell", parent="Magazine")
    for name, p in (("GripRight", GRIP_RIGHT), ("GripLeft", GRIP_LEFT)):
        lines += [f'[node name="{name}" type="Marker3D" parent="."]', f"transform = {_xform(p)}", ""]
    lines += ['[node name="Muzzle" type="Marker3D" parent="."]', f"transform = {_xform((0.0, MUZZLE_Y, BORE_Z))}", "",
              '[node name="MuzzleFlash" type="MeshInstance3D" parent="Muzzle"]', "visible = false",
              'mesh = SubResource("mesh_flash")', "cast_shadow = 0"]
    SCENE.write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    write_materials()
    write_scene()
    if "--materials-only" not in sys.argv:
        report = build()
        for name, tris in report.items():
            print(f"  {name:24s} {tris:6d} triângulos")
        print(f"TOTAL {sum(report.values())} triângulos em {len(report)} malhas")
