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
    blender -b --python tools/blender/build_weapon_nemesis.py -- --geometry-only --parts=sight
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
GRIP_LEFT = (0.0, 0.335, -0.022)    # mão esquerda sob o guarda-mão (geometria do trilho)
# Marcador da mão esquerda (Fase 3, A3): 3,5 cm mais perto do corpo, ainda sobre o trilho,
# para o braço do protagonista alcançar a armação (palma a 0 cm na pose `aim`).
GRIP_LEFT_MARKER = (0.0, 0.30, -0.022)
STOCK_SHORTEN = 0.045  # quanto a coronha foi encurtada na 1C-b (m)


# ---------------------------------------------------------------- geometria (bpy)

def _nb():
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import nova_bpy  # noqa: PLC0415 (só existe com o Blender)
    return nova_bpy


def _silhouette_plate(nb, name, outline, x_in, x_out, edge=.0024):
    """Closed hard-surface panel from a real longitudinal Y/Z profile.

    Uses a closed, bevelled prism rather than a box (supports both sides and
    actual cutouts). No firearm mechanism is modelled; these are fantasy shells.
    """
    import bmesh
    mesh = bmesh.new()
    rows = [[mesh.verts.new((x, y, z)) for y, z in outline] for x in (x_in, x_out)]
    mesh.faces.new(rows[0][::-1])
    mesh.faces.new(rows[1])
    count = len(outline)
    for i in range(count):
        j = (i + 1) % count
        mesh.faces.new((rows[0][i], rows[0][j], rows[1][j], rows[1][i]))
    bmesh.ops.recalc_face_normals(mesh, faces=list(mesh.faces))
    obj = nb.mesh_object(name, mesh)
    mesh.free()
    if edge > 0.0:
        nb.add_bevel(obj, edge, segments=2, angle=24.0)
    return obj


def _forged_panel(nb, name, outline, side, mount, rim, face, bias=(0.0, 0.0)):
    """Crowned ceramic with a multi-stage rolled lip, bounded by the former envelope."""
    import bmesh
    bm = bmesh.new()
    span = len(outline)
    cy = sum(p[0] for p in outline) / span
    cz = sum(p[1] for p in outline) / span
    rings = []
    for thickness, taper, drift in ((mount, .86, .0), (rim-.0006, .985, .0), (rim, 1.0, .0),
                                    (face-.0024, .94, .22), (face-.0005, .86, .70), (face, .73, 1.0)):
        row = [bm.verts.new((side*thickness, cy+(y-cy)*taper+bias[0]*drift,
                            cz+(z-cz)*taper+bias[1]*drift)) for y,z in outline]
        rings.append(row)
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    for inner, outer in zip(rings, rings[1:]):
        for i in range(span):
            j = (i+1) % span
            bm.faces.new((inner[i], inner[j], outer[j], outer[i]))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    panel = nb.mesh_object(name, bm)
    bm.free()
    return panel


def body(nb):
    """Machined shoulders, a floating ceramic fairing and interrupted spine."""
    parts = []
    rear = [(-.155, .012), (-.133, .044), (-.092, .055), (-.035, .049),
            (-.020, .032), (-.030, .016), (-.047, .007), (-.088, -.016),
            (-.128, -.020), (-.150, -.004)]
    forward = [(-.031, -.023), (.010, .022), (.057, .050), (.112, .049),
               (.145, .038), (.169, .013), (.145, -.004), (.093, -.032),
               (.044, -.0377), (.003, -.032)]
    fairing = [(.242, .039), (.269, .060), (.320, .064), (.355, .053),
                (.393, .041), (.448, .029), (.486,.021), (.515, .011), (.491, -.004),
                (.447, -.009), (.398, .002), (.348, .006), (.315,-.002), (.290, -.008),
                (.266, .006)]
    for side in (-1, 1):
        parts.append(_forged_panel(nb, f"vortex_rear{side}", rear, side, .023, .038, .043, (-.002, .001)))
        plate = _forged_panel(nb, f"vortex_receiver{side}", forward, side, .023, .042, .046, (-.008, .003))
        # Diagonal insets retain negative space rather than painting fake vents.
        cuts = nb.box(f"receiver_insets{side}", (.028, .008, .031),
                      (side*.045, .055, .005), (-27,0,0), bevel=.0016, segments=1)
        nb.array(cuts, 3, (0,.020,.005))
        nb.cut(plate, cuts)
        parts.append(plate)
        cover = _forged_panel(nb, f"vortex_fairing{side}", fairing, side, .028, .042, .045, (-.008, .004))
        cuts = nb.box(f"turbine_insets{side}", (.027, .010, .022),
                       (side*.043, .303, .027), (-27,0,0), bevel=.0014, segments=1)
        nb.array(cuts, 3, (0,.025,-.004))
        nb.cut(cover, cuts)
        parts.append(cover)
        tine = [(.443, .033), (.469, .050), (.507, .044), (.559, .026),
                (.5641, .014), (.542, .012), (.515, .024), (.467, .021)]
        parts.append(_forged_panel(nb, f"vortex_tip{side}", tine, side, .018, .029, .032))
        # Fine contour around the polymer/dielectric division.
        fine = [(-.142,-.009),(-.123,-.020),(-.091,-.019),(-.043,.001),(-.055,-.010),
                (-.093,-.028),(-.128,-.026)]
        parts.append(_silhouette_plate(nb, f"dielectric_seam{side}", fine, side*.025, side*.035, .0011))
    parts.append(nb.wedge("receiver_spine", (.044, .242, .023), (0, -.009, .057), taper=.45, bevel=.0035))
    parts.append(nb.wedge("forward_ramp", (.018, .123, .029), (0, .375, .046), taper=.57, bevel=.003))
    parts.append(nb.box("rear_cap", (.05, .025, .065), (0, -.154, .018), bevel=.006, segments=2))
    obj = nb.join("nemesis_body", parts)
    nb.delete_cutters()
    return nb.finish(obj, smooth_angle=42.0)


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
    # Raised fastener rails, diagonally braced graphite socket and secondary gills.
    for side in (-1, 1):
        brace = [(.073, -.045), (.093, -.026), (.188, -.013), (.245, .007),
                 (.279, .011), (.249, -.013), (.173, -.049), (.109, -.057)]
        parts.append(_silhouette_plate(nb, f"core_brace{side}", brace, side * .017, side * .027, .0017))
        for i, y in enumerate((-.118, -.074, .008, .110, .269, .423)):
            z = .017 if i < 4 else .012
            screw = nb.cylinder(f"fastener{side}_{i}", .0042, .006,
                                (side * (.039 if i < 4 else .045), y, z), (0, 90, 0),
                                sides=8, bevel=.0006, segments=1)
            parts.append(screw)
        for i in range(4):
            parts.append(nb.box(f"recessed_contact{side}_{i}", (.008, .008, .027),
                                (side * .029, .311 + i * .023, .020 - i * .002),
                                (-20, 0, 0), bevel=.001, segments=1))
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
    """Coronha esqueletada: duas vigas, chapa de soleira angulada e apoio de face.

    Fase 02.4 (1C-b): encurtada em 4,5 cm (soleira de y = -0,363 para -0,318) —
    em 1ª pessoa a soleira ficava a ~14 cm da câmera e ocupava o canto da tela.
    """
    back = STOCK_SHORTEN
    parts = [
        nb.box("beam_top", (0.022, 0.16 - back, 0.020), (0, -0.245 + back / 2, 0.040), (-4, 0, 0), bevel=0.004),
        nb.box("beam_low", (0.020, 0.19 - back, 0.018), (0, -0.25 + back / 2, -0.030), (14, 0, 0), bevel=0.004),
        nb.wedge("butt", (0.046, 0.034, 0.135), (0, -0.338 + back, 0.002), (0, 0, 180), taper=0.3, bevel=0.008),
        nb.box("pad", (0.042, 0.010, 0.115), (0, -0.358 + back, 0.0), bevel=0.003),
        nb.wedge("cheek", (0.038, 0.085, 0.020), (0, -0.255 + back / 2, 0.060), (0, 0, 180), taper=0.45, bevel=0.005),
    ]
    # Profiled heel braces and a sculpted cheek pad around the existing dimensions.
    for side in (-1, 1):
        shoulder = [(-.3214, .050), (-.299, .050), (-.232, .035), (-.199, .039),
                    (-.196, .019), (-.258, .005), (-.296, -.036), (-.318, -.041),
                    (-.312, -.022), (-.274, .015)]
        parts.append(_forged_panel(nb, f"heel_brace{side}", shoulder, side, .006, .012, .016, (-.003,.0015)))
        cheek = [(-.286,.053),(-.267,.065),(-.227,.068),(-.204,.057),(-.224,.051),(-.263,.049)]
        parts.append(_forged_panel(nb, f"floating_cheek{side}", cheek, side, .009, .019, .021, (-.003,.002)))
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
    pods = [
        nb.wedge(f"sight_pod{side}", (.009, .057, .027), (side * .019, -.029, .100),
                 taper=.62, bevel=.0025)
        for side in (-1, 1)
    ]
    # The unchanged optical center sits on a real saddle engaged with the
    # receiver. From the new near side angle the display must not float.
    foot = nb.box("sight_rail_foot", (.041, .075, .010), (0, -.040, .052), bevel=.0025, segments=2)
    saddle = nb.wedge("sight_saddle", (.029, .055, .036), (0, -.040, .067),
                       taper=.66, bevel=.0025)
    obj = nb.join("nemesis_sight", [foot, saddle, base, hood, rear, *pods])
    nb.delete_cutters()
    return nb.finish(obj)


def accent(nb):
    """Filetes violeta (sem sombra): linhas das placas, anéis entre aceleradores, lente da mira."""
    parts = []
    for side in (-1, 1):
        parts.append(nb.box(f"strip_side{side}", (0.002, 0.20, 0.004), (side * 0.0356, -0.02, 0.040)))
        parts.append(nb.box(f"strip_guard{side}", (0.002, 0.11, 0.003), (side * 0.0405, 0.335, 0.040), (0, side * -14, 0)))
        parts.append(nb.box(f"strip_stock{side}", (0.002, 0.10 - STOCK_SHORTEN, 0.003),
                            (side * 0.0115, -0.25 + STOCK_SHORTEN / 2, 0.040), (-4, 0, 0)))
    for k, (y, r) in enumerate(((0.346, 0.026), (0.430, 0.023))):
        parts.append(nb.cylinder(f"accel_glow{k}", r, 0.006, (0, y, BORE_Z), (90, 0, 0), sides=14))
    parts.append(nb.box("sight_reticle", (0.004, 0.0015, 0.004), (0, -0.012, 0.109)))
    obj = nb.join("nemesis_accent", parts)
    return nb.finish(obj, smooth_angle=10.0)


def field_tabs(nb):
    """Small non-mechanical ceramic warning inlays recessed against the NOVA casing."""
    parts = []
    for side in (-1, 1):
        for idx, y in enumerate((0.290, 0.312, 0.334)):
            outline = [(y - .007, .047), (y + .008, .045), (y + .012, .034), (y - .003, .036)]
            parts.append(_silhouette_plate(nb, f"tab{side}_{idx}", outline, side*.0435, side*.0454, edge=.0007))
        # A tiny ceramic tick near the sight hood, close enough to read at rest.
        parts.append(_silhouette_plate(nb, f"sight_tab{side}",
                     [(-.073, .108), (-.061, .108), (-.061, .104), (-.073, .104)],
                     side*.009, side*.0108, edge=.0005))
    return nb.finish(nb.join("nemesis_field_tabs", parts))


def core(nb):
    """Núcleo de energia (pulsa no disparo). Pivô no centro."""
    shell = nb.ellipsoid("core_orb", (0.026, 0.040, 0.026), CORE_CENTER, u_segments=14, v_segments=9)
    halo = nb.ring("core_halo", 0.031, 0.0025, CORE_CENTER, (0, 0, 0), sides=18, tube_sides=4)
    obj = nb.join("nemesis_core", [shell, halo])
    obj = nb.finish(obj, smooth_angle=60.0)
    nb.set_pivot(obj, CORE_CENTER)
    return obj


BUILDERS = (body, frame, barrel, stock, grip, magazine, magazine_glow, sight, accent, core, field_tabs)


def build(parts: set[str] | None = None) -> dict:
    nb = _nb()
    nb.reset()
    report = {}
    available = {builder.__name__ for builder in BUILDERS}
    if parts is not None and not parts.issubset(available):
        raise ValueError(f"Peças desconhecidas: {sorted(parts - available)}")
    for builder in BUILDERS:
        if parts is not None and builder.__name__ not in parts:
            continue
        obj = builder(nb)
        report[obj.name] = nb.export_obj(obj, OUT / f"{obj.name}.obj")
    return report


# ---------------------------------------------------------------- materiais (sem Blender)

def _pbr(name, base, tint, metallic, roughness, scale=3.0, normal_scale=1.0, albedo=None):
    """Material PBR. `tint` multiplica a textura de albedo e fica sempre em [0, 1]
    (valor físico: nada reflete mais luz do que recebe). `metallic` e `roughness`
    multiplicam os canais B e G do ORM: o valor efetivo é o produto."""
    assert all(0.0 <= c <= 1.0 for c in tint), f"{name}: albedo acima de 1 não é físico ({tint})"
    assert 0.0 <= metallic <= 1.0 and 0.0 <= roughness <= 1.0, name
    ext = [("albedo", albedo or f"{SURF}/{base}_albedo.png"), ("normal", f"{SURF}/{base}_normal.png"),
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


PEARL_TEXTURE = MAT / "weapon_nemesis_shell_albedo.png"
PEARL_SIZE = 512


def _png_rgb(path, rgb) -> None:
    """PNG RGB 8 bit só com a biblioteca padrão (o venv do Blender não tem PIL)."""
    import struct
    import zlib
    h, w, _ = rgb.shape
    raw = b"".join(b"\x00" + rgb[y].tobytes() for y in range(h))

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def write_pearl_texture() -> None:
    """Albedo perolado ORIGINAL (procedural, semente fixa, ladrilhável).

    O `tile_steel` da TPS Demo tem albedo médio 0,54 (sRGB): para parecer cerâmica
    clara a versão antiga multiplicava por 2,3 (não físico, estourava em branco
    chapado). Aqui o próprio albedo já é claro (~0,80 sRGB, ~0,60 linear), com
    deriva lenta quente/fria de ±2,5 % (o "perolado") e grão fino de ±0,8 %.
    """
    import numpy as np
    n = PEARL_SIZE
    u = np.linspace(0.0, 2.0 * np.pi, n, endpoint=False)
    uu, vv = np.meshgrid(u, u)
    rng = np.random.default_rng(2402)
    # Campos de baixa frequência com frequências inteiras: ladrilham sem emenda.
    drift = np.zeros((n, n))
    for _ in range(6):
        fx, fy = rng.integers(1, 4, size=2)
        drift += np.sin(fx * uu + fy * vv + rng.uniform(0, 2 * np.pi))
    drift /= np.abs(drift).max()
    shade = np.zeros((n, n))
    for _ in range(5):
        fx, fy = rng.integers(2, 7, size=2)
        shade += np.sin(fx * uu - fy * vv + rng.uniform(0, 2 * np.pi))
    shade /= np.abs(shade).max()
    grain = rng.normal(0.0, 1.0, (n, n))
    grain = (grain + np.roll(grain, 1, 0) + np.roll(grain, 1, 1) + np.roll(grain, (1, 1), (0, 1))) / 4.0
    base = np.array([0.80, 0.805, 0.83])
    warm = np.array([0.025, 0.006, -0.012])   # puxa para rosado
    cool = np.array([-0.015, 0.008, 0.025])   # puxa para ciano-lavanda
    rgb = (base + np.where(drift[..., None] > 0, warm, -cool) * np.abs(drift[..., None])
           + 0.012 * shade[..., None] + 0.008 * grain[..., None])
    _png_rgb(PEARL_TEXTURE, np.clip(np.round(rgb * 255.0), 0, 255).astype(np.uint8))


def write_materials() -> None:
    MAT.mkdir(parents=True, exist_ok=True)
    write_pearl_texture()
    # Cerâmica perolada (placas): albedo perolado próprio (~0,80 sRGB) × tom
    # levemente frio (0,90/0,91/0,96); dielétrica (metal 0); acetinada — o G do ORM da tinta da
    # TPS Demo (~0,52) × 0,7 dá rugosidade efetiva ~0,36.
    _pbr("weapon_nemesis_shell", "tile_painted_gun_metal", (0.50, 0.59, 0.68), metallic=0.0, roughness=0.76,
         normal_scale=0.31, albedo=f"res://{PEARL_TEXTURE.relative_to(ROOT).as_posix()}")
    # O esmalte de marcação usa a mesma base validada, sem brilho emissivo.
    _pbr("weapon_nemesis_field_tabs", "tile_painted_gun_metal", (0.93, 0.36, 0.12), metallic=0.10, roughness=0.66,
         normal_scale=0.14, albedo=f"res://{PEARL_TEXTURE.relative_to(ROOT).as_posix()}")
    # Estrutura grafite (receptor, berço, coronha, empunhadura, mira, cartucho):
    # tinta escura dielétrica e fria (albedo efetivo ~0,16 sRGB), rugosidade ~0,47.
    # Antes era metal 1,0 com albedo ~0,02 linear: mais escuro que qualquer metal
    # real, lia como preto chapado.
    _pbr("weapon_nemesis_frame", "tile_painted_gun_metal", (0.32, 0.39, 0.49), metallic=0.36, roughness=0.73, normal_scale=0.52)
    # Aço (cano, anéis, coroa): metal 1,0, albedo ~0,52 sRGB, rugosidade
    # efetiva ~0,19 (G do ORM do tile_steel ~0,21 × 0,9).
    _pbr("weapon_nemesis_steel", "tile_steel", (0.94, 0.95, 1.0), metallic=1.0, roughness=0.9)
    # Emissivos: violeta (filetes), núcleo magenta-violeta, ciano (cartucho).
    _glow("weapon_nemesis_glow", (0.70, 0.30, 1.0), 1.13)
    _glow("weapon_nemesis_core", (0.48, 0.24, 0.91), 1.08, albedo_factor=0.4, rim=True)
    _glow("weapon_nemesis_cell", (0.20, 0.85, 1.0), 2.2)
    _pbr("weapon_nemesis_readout", "tile_painted_gun_metal", (0.18, 0.23, 0.28), metallic=0.36, roughness=0.58, normal_scale=0.27)


# ---------------------------------------------------------------- cena (sem Blender)

def _gpos(p):
    x, y, z = p
    return (round(x, 4), round(z, 4), round(-y, 4))


def _xform(p):
    x, y, z = _gpos(p)
    return f"Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {x:g}, {y:g}, {z:g})"


def write_scene() -> None:
    meshes = ["body", "frame", "barrel", "stock", "grip", "magazine", "magazine_glow", "sight", "accent", "core", "field_tabs"]
    mats = ["shell", "frame", "steel", "glow", "core", "cell"]
    lines = [f"[gd_scene load_steps={len(meshes) + len(mats) + 10} format=3]", ""]
    for i, m in enumerate(meshes, 1):
        lines.append(f'[ext_resource type="ArrayMesh" path="res://assets/models/weapons/nemesis_{m}.obj" id="{i}_{m}"]')
    for i, m in enumerate(mats, len(meshes) + 1):
        lines.append(f'[ext_resource type="Material" path="res://assets/materials/weapon_nemesis_{m}.tres" id="{i}_m{m}"]')
    lines += ['[ext_resource type="Material" path="res://assets/materials/weapon_nemesis_field_tabs.tres" id="field_ember"]',
              '[ext_resource type="ArrayMesh" path="res://assets/models/weapons/atelier_marks/nemesis_mark.obj" id="atelier_mesh"]',
              '[ext_resource type="Material" path="res://assets/models/weapons/atelier_marks/maker_ink.tres" id="atelier_ink"]',
              '[ext_resource type="Script" path="res://weapons/models/weapon_field_readout.gd" id="charge_display"]',
              '[ext_resource type="FontFile" path="res://assets/ui/title/fonts/Montserrat-Latin.ttf" id="charge_font"]',
              '[ext_resource type="Material" path="res://assets/materials/weapon_nemesis_readout.tres" id="readout_housing"]']
    mid = {m: f"{i}_m{m}" for i, m in enumerate(mats, len(meshes) + 1)}
    mid["ember"] = "field_ember"
    gid = {m: f"{i}_{m}" for i, m in enumerate(meshes, 1)}
    lines += ["", '[sub_resource type="BoxMesh" id="readout_bezel"]', 'material = ExtResource("readout_housing")',
              "size = Vector3(0.039, 0.021, 0.012)", "",
              '[sub_resource type="StandardMaterial3D" id="mat_flash"]', "shading_mode = 0",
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
    lines += mesh_node("FieldTabs", "field_tabs", "ember")
    lines += mesh_node("Core", "core", "core", transform=_xform(CORE_CENTER))
    lines += mesh_node("Magazine", "magazine", "frame", transform=_xform(MAG_PIVOT))
    lines += mesh_node("MagazineGlow", "magazine_glow", "cell", parent="Magazine")
    for name, p in (("GripRight", GRIP_RIGHT), ("GripLeft", GRIP_LEFT_MARKER)):
        lines += [f'[node name="{name}" type="Marker3D" parent="."]', f"transform = {_xform(p)}", ""]
    lines += ['[node name="Muzzle" type="Marker3D" parent="."]', f"transform = {_xform((0.0, MUZZLE_Y, BORE_Z))}", "",
              '[node name="MuzzleFlash" type="MeshInstance3D" parent="Muzzle"]', "visible = false",
              'mesh = SubResource("mesh_flash")', "cast_shadow = 0"]
    lines += ["", '[node name="SightAnchor" type="Marker3D" parent="."]',
              "position = Vector3(0, 0.105, -0.07)", "",
              '[node name="MarcaAtelie" type="MeshInstance3D" parent="."]',
              'mesh = ExtResource("atelier_mesh")', 'material_override = ExtResource("atelier_ink")',
              "cast_shadow = 0"]
    lines += ["", '[node name="ChargeReadout" type="Node3D" parent="."]',
              "position = Vector3(-0.018, 0.079, 0.123)", "rotation_degrees = Vector3(-12, -9, 0)",
              'script = ExtResource("charge_display")', "",
              '[node name="Bezel" type="MeshInstance3D" parent="ChargeReadout"]',
              'mesh = SubResource("readout_bezel")', "cast_shadow = 0", "",
              '[node name="ChargeText" type="Label3D" parent="ChargeReadout"]',
              "position = Vector3(0, 0, 0.0075)", "pixel_size = 0.00049", 'font = ExtResource("charge_font")',
              "font_size = 28", "outline_size = 0", "modulate = Color(0.63, 0.86, 0.86, 1)", 'text = "--"']
    SCENE.write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    if "--geometry-only" not in sys.argv:
        write_materials()
        write_scene()
    if "--materials-only" not in sys.argv:
        parts_arg = next((v for v in sys.argv if v.startswith("--parts=")), "")
        parts = set(parts_arg.split("=", 1)[1].split(",")) if parts_arg else None
        report = build(parts)
        for name, tris in report.items():
            print(f"  {name:24s} {tris:6d} triângulos")
        print(f"TOTAL {sum(report.values())} triângulos em {len(report)} malhas")
