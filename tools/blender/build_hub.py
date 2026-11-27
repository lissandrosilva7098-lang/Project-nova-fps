"""Peças do lobby "Bastião Órion" (world/hub/), modeladas no Blender por script.

Uso (sem interface gráfica, Blender como módulo Python):
    /tmp/claude-0/tools/blenv/bin/python tools/blender/build_hub.py

Saída: assets/models/hub/*.obj (um material por arquivo, como o kit da arena). As
partes luminosas saem em `*_glow.obj` (material emissivo próprio). O layout da cena
fica em tools/generate_hub.py, que posiciona estas peças.

Convenções de nova_bpy: metro; frente = +Y do Blender (vira -Z no Godot); cima = +Z.
Todas as peças têm a origem no centro da base (z = 0 = chão), para o gerador só
posicionar e girar. Orçamento: peças de perto com chanfros; peças de fundo (prédios,
torre, anel, naves) sem chanfro, com poucos lados, já que ficam a dezenas de metros.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import nova_bpy as nb  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets/models/hub"


def _save(name, parts, glow_parts=None, smooth=35.0, extra=None):
    """Junta, finaliza e exporta. `extra` = {sufixo: [partes]} para materiais adicionais."""
    report = {}
    obj = nb.join(name, parts)
    nb.delete_cutters()
    nb.finish(obj, smooth)
    report[name] = nb.export_obj(obj, OUT / f"{name}.obj")
    groups = dict(extra or {})
    if glow_parts:
        groups["glow"] = glow_parts
    for suffix, group in groups.items():
        sub = nb.join(f"{name}_{suffix}", group)
        nb.finish(sub, 10.0 if suffix == "glow" else smooth)
        report[f"{name}_{suffix}"] = nb.export_obj(sub, OUT / f"{name}_{suffix}.obj")
    return report


def _polar(radius, degrees):
    a = math.radians(degrees)
    return (math.cos(a) * radius, math.sin(a) * radius)


# --- Praça e terraço ------------------------------------------------------------

def plaza_floor(radius=20.0):
    """Piso circular da praça (topo em z = 0), meio-fio e inserções luminosas em anéis."""
    parts = [nb.cylinder("disk", radius, 0.4, (0, 0, -0.2), sides=64)]
    # Meio-fio baixo em gomos (quebra a silhueta e marca a borda).
    for k in range(32):
        x, y = _polar(radius + 0.35, k * 360 / 32)
        parts.append(nb.box(f"curb{k}", (0.7, radius * 2 * math.pi / 32 - 0.12, 0.28), (x, y, 0.06),
                            (0, 0, k * 360 / 32), bevel=0.05))
    # Placas de piso rebaixadas em volta do centro (anel de lajotas).
    for k in range(16):
        x, y = _polar(9.5, k * 22.5 + 11.25)
        parts.append(nb.box(f"slab{k}", (3.4, 1.6, 0.06), (x, y, 0.0), (0, 0, k * 22.5 + 11.25 + 90), bevel=0.02))
    glow = [
        nb.ring("inlay_a", 5.0, 0.07, (0, 0, 0.0), sides=48, tube_sides=4),
        nb.ring("inlay_b", 13.0, 0.06, (0, 0, 0.0), sides=64, tube_sides=4),
        nb.ring("inlay_c", radius - 0.5, 0.05, (0, 0, 0.0), sides=72, tube_sides=4),
    ]
    for g in glow:
        g.scale = (1, 1, 0.25)
    for k in range(8):
        x, y = _polar(9.0, k * 45)
        glow.append(nb.box(f"spoke{k}", (7.4, 0.08, 0.02), (x, y, 0.005), (0, 0, k * 45)))
    return _save("hub_plaza_floor", parts, glow)


def stairs(width=14.0, steps=12, rise=0.2, run=0.4):
    """Escadaria larga até o terraço: degraus chanfrados, espelhos com friso luminoso e
    muretas laterais. Frente (+Y) = topo; a base começa em y = 0."""
    parts = []
    glow = []
    for i in range(steps):
        z_top = (i + 1) * rise
        y0 = i * run
        parts.append(nb.box(f"step{i}", (width, run * (steps - i) + 0.02, rise), (0, y0 + run * (steps - i) / 2, z_top - rise / 2),
                            bevel=0.025, segments=1))
        glow.append(nb.box(f"nose{i}", (width - 1.6, 0.03, 0.025), (0, y0 + 0.02, z_top - 0.05)))
    length = steps * run
    height = steps * rise
    for side in (-1, 1):
        cheek = nb.wedge(f"cheek{side}", (0.8, length + 0.8, height + 0.6), (side * (width / 2 + 0.4), length / 2, (height + 0.6) / 2),
                         taper=0.0, bevel=0.06)
        # Mureta inclinada: corta a parte de cima seguindo a rampa.
        cutter = nb.box(f"cheek_cut{side}", (1.2, length * 1.6, height + 2), (side * (width / 2 + 0.4), -0.25, height + 0.85),
                        (math.degrees(math.atan2(height, length)), 0, 0))
        nb.cut(cheek, cutter)
        parts.append(cheek)
        glow.append(nb.box(f"cheek_glow{side}", (0.06, math.hypot(length, height) - 0.6, 0.05),
                           (side * (width / 2 + 0.02), length / 2 - 0.2, height / 2 + 0.55),
                           (math.degrees(math.atan2(height, length)), 0, 0)))
    return _save("hub_stairs", parts, glow)


def terrace_wall(length=11.0, height=2.4):
    """Muro de arrimo do terraço (frente = +Y para a praça): base, painéis rebaixados,
    pingadeira no topo e friso luminoso."""
    body = nb.box("body", (length, 1.0, height), (0, -0.5, height / 2), bevel=0.05)
    for k in range(int(length // 2.2)):
        x = -length / 2 + 1.3 + k * 2.2
        nb.cut(body, nb.box(f"recess{k}", (1.8, 0.2, height - 0.9), (x, 0.0, height / 2 - 0.05)))
    parts = [body,
             nb.box("plinth", (length + 0.1, 0.25, 0.3), (0, 0.06, 0.15), bevel=0.04),
             nb.box("coping", (length + 0.2, 1.3, 0.18), (0, -0.45, height + 0.09), bevel=0.04)]
    glow = [nb.box("strip", (length - 0.4, 0.03, 0.05), (0, 0.13, height - 0.12))]
    return _save("hub_terrace_wall", parts, glow)


def planter(w=3.0, d=1.4, h=0.7):
    """Floreira de pedra/metal com borda; as folhagens saem à parte (material de folha)."""
    body = nb.box("body", (w, d, h), (0, 0, h / 2), bevel=0.06)
    nb.cut(body, nb.box("soil_cut", (w - 0.3, d - 0.3, 0.3), (0, 0, h - 0.05)))
    parts = [body, nb.box("soil", (w - 0.3, d - 0.3, 0.1), (0, 0, h - 0.18))]
    leaves = []
    for k, (x, y, s) in enumerate(((-0.9, 0.1, 0.55), (-0.2, -0.15, 0.7), (0.55, 0.12, 0.6), (1.05, -0.1, 0.45), (0.15, 0.25, 0.5))):
        blob = nb.ellipsoid(f"bush{k}", (s, s * 0.8, s * 0.75), (x, y, h + s * 0.45), u_segments=9, v_segments=6)
        nb.deform(blob, lambda v, k=k: (v.x * (1 + 0.12 * math.sin(v.z * 5 + k)), v.y, v.z * (1 + 0.1 * math.cos(v.x * 6))))
        leaves.append(blob)
    return _save("hub_planter", parts, extra={"foliage": leaves})


# --- Peças centrais ---------------------------------------------------------------

def holo_pedestal(radius=4.2):
    """Base da esfera holográfica: degraus circulares, quatro garras que sobem e
    seguram a esfera (a esfera e os anéis são do Godot, com shader)."""
    parts = [
        nb.cylinder("base0", radius + 1.2, 0.3, (0, 0, 0.15), sides=40, bevel=0.05),
        nb.cylinder("base1", radius + 0.4, 0.35, (0, 0, 0.47), sides=40, bevel=0.05),
        nb.cylinder("base2", radius - 0.6, 0.5, (0, 0, 0.88), sides=32, bevel=0.06),
        nb.cone("emitter", radius - 1.6, 1.0, 0.8, (0, 0, 1.5), sides=24, bevel=0.04),
    ]
    glow = [nb.ring("ring0", radius + 0.42, 0.05, (0, 0, 0.62), sides=48, tube_sides=4),
            nb.ring("ring1", radius - 0.58, 0.05, (0, 0, 1.12), sides=40, tube_sides=4),
            nb.cylinder("lens", 0.95, 0.06, (0, 0, 1.92), sides=24)]
    for k in range(4):
        ang = 45 + k * 90
        pts = []
        radii = []
        for t in range(9):
            f = t / 8
            r = radius - 0.4 + math.sin(f * math.pi) * 1.4 - f * 1.2
            x, y = _polar(r, ang)
            pts.append((x, y, 1.0 + f * 7.6))
            radii.append((0.32 - 0.18 * f, 0.5 - 0.3 * f))
        claw = nb.loft(f"claw{k}", pts, radii, sides=6)
        parts.append(claw)
        gx, gy = _polar(radius + 0.55, ang)
        glow.append(nb.box(f"claw_glow{k}", (0.06, 0.06, 2.6), (gx, gy, 3.0), (0, 0, ang)))
    return _save("hub_holo_pedestal", parts, glow, smooth=50.0)


def tower(height=62.0):
    """Farol de Órion (torre central, fundo): base octogonal escalonada com portais,
    corpo afunilado em três tramos com anéis-sacada, quatro aletas que sobem em curva
    e abraçam o corpo, nervuras verticais, coroa com lanterna e agulha. Sem chanfros
    (fica a ~90 m); a leitura vem da silhueta e das linhas de luz."""
    body_h = height * 0.55
    parts = [
        nb.cylinder("plinth", 11.0, 3.0, (0, 0, 1.5), sides=8),
        nb.cylinder("plinth2", 9.0, 3.0, (0, 0, 4.5), sides=8),
    ]
    glow = []
    # Portais na base (quatro, entre as aletas).
    for k in range(4):
        ang = k * 90
        x, y = _polar(9.05, ang)
        parts.append(nb.box(f"portal{k}", (0.6, 3.2, 4.2), (x, y, 2.1), (0, 0, ang)))
        gx, gy = _polar(9.4, ang)
        glow.append(nb.box(f"portal_glow{k}", (0.08, 2.4, 3.2), (gx, gy, 1.8), (0, 0, ang)))
    # Corpo em três tramos, cada um mais estreito, com anel-sacada e faixa de luz.
    z = 6.0
    radius = 6.5
    for k, (h, top) in enumerate(((body_h * 0.42, 5.2), (body_h * 0.33, 4.0), (body_h * 0.25, 3.1))):
        parts.append(nb.cone(f"tier{k}", radius, top, h, (0, 0, z + h / 2), sides=8))
        parts.append(nb.cylinder(f"balcony{k}", top + 0.9, 0.5, (0, 0, z + h - 0.25), sides=8))
        glow.append(nb.cylinder(f"balcony_glow{k}", top + 0.95, 0.12, (0, 0, z + h - 0.55), sides=8))
        # Janelas em fita: quatro faixas verticais por tramo.
        for j in range(4):
            ang = 22.5 + j * 90
            mid_r = (radius + top) / 2 + 0.05
            x, y = _polar(mid_r, ang)
            glow.append(nb.box(f"slit{k}{j}", (0.25, 0.12, h * 0.7), (x, y, z + h * 0.48), (0, 0, ang + 90)))
        z += h
        radius = top
    crown_z = z
    parts.append(nb.cone("crown", 3.0, 4.8, 3.0, (0, 0, crown_z + 1.5), sides=8))
    parts.append(nb.cone("crown_top", 4.8, 1.6, 4.0, (0, 0, crown_z + 5.0), sides=8))
    for k in range(8):
        x, y = _polar(4.4, k * 45 + 22.5)
        parts.append(nb.box(f"crown_rib{k}", (0.35, 0.35, 3.6), (x, y, crown_z + 2.4), (0, 0, k * 45 + 22.5)))
    glow.append(nb.cylinder("lantern", 4.3, 1.6, (0, 0, crown_z + 2.2), sides=8))
    needle_h = height * 0.32
    parts.append(nb.cone("needle", 1.4, 0.08, needle_h, (0, 0, crown_z + 7 + needle_h / 2), sides=8))
    glow.append(nb.cone("needle_glow", 0.5, 0.04, needle_h * 0.8, (0, 0, crown_z + 7.2 + needle_h * 0.4), sides=6))
    # Aletas curvas que abraçam o corpo, com filete de luz por fora.
    for k in range(4):
        ang = 45 + k * 90
        pts, radii, gpts = [], [], []
        for t in range(12):
            f = t / 11
            r = 9.8 - f * 6.6 + math.sin(f * math.pi) * 2.6
            x, y = _polar(r, ang)
            pts.append((x, y, 2.0 + f * (crown_z + 2.0)))
            radii.append((0.55 - 0.32 * f, 1.8 - 1.2 * f))
            gx, gy = _polar(r + 0.6 - 0.34 * f, ang)
            gpts.append((gx, gy, 2.0 + f * (crown_z + 2.0)))
        parts.append(nb.loft(f"fin{k}", pts, radii, sides=4))
        glow.append(nb.loft(f"fin_glow{k}", gpts, [0.1] * 12, sides=4))
    return _save("hub_tower", parts, glow, smooth=20.0)


def arch_ring(radius=70.0, arc=210.0):
    """Anel elevado (via suspensa) atrás da torre, como uma ponte curva no céu, com
    pilares. Frente da cena = abertura do arco para +Y (para a praça)."""
    start = 90 + (360 - arc) / 2 + 0.0
    # O arco abre para -Y do Blender (a praça fica em +Y em relação à torre).
    start = -90 + (360 - arc) / 2 - 180 + 180
    parts = []
    glow = []
    segs = 28
    for k in range(segs):
        a0 = start + arc * k / segs
        a1 = start + arc * (k + 1) / segs
        mid = (a0 + a1) / 2
        x, y = _polar(radius, mid)
        seg_len = 2 * radius * math.sin(math.radians(arc / segs / 2)) + 0.3
        parts.append(nb.box(f"deck{k}", (3.0, seg_len, 1.4), (x, y, 34.0), (0, 0, mid)))
        parts.append(nb.box(f"lip{k}", (0.4, seg_len, 0.8), (*_polar(radius + 1.5, mid), 35.0), (0, 0, mid)))
        glow.append(nb.box(f"under{k}", (0.3, seg_len, 0.08), (*_polar(radius - 1.0, mid), 33.28), (0, 0, mid)))
        glow.append(nb.box(f"rail{k}", (0.1, seg_len, 0.1), (*_polar(radius + 1.5, mid), 35.45), (0, 0, mid)))
        if k % 4 == 0:
            parts.append(nb.cone(f"pier{k}", 1.6, 0.9, 33.3, (x, y, 16.65), sides=6))
    return _save("hub_arch_ring", parts, glow, smooth=20.0)


# --- Estruturas laterais ------------------------------------------------------------

def facade(width=12.0, height=22.0, depth=6.0):
    """Módulo de prédio que emoldura a praça (frente = +Y): térreo recuado com colunas,
    andares com sacadas, janelas em faixas (glow) e coroamento."""
    parts = [nb.box("core", (width, depth, height), (0, -depth / 2, height / 2))]
    glow = []
    nb.cut(parts[0], nb.box("ground_recess", (width - 1.2, 2.0, 4.2), (0, 0, 2.1)))
    for k in range(3):
        x = -width / 2 + 1.5 + k * (width - 3) / 2
        parts.append(nb.box(f"col{k}", (0.8, 0.8, 4.4), (x, -0.4, 2.2), bevel=0.05))
    for f in range(4):
        z = 6.0 + f * 4.0
        parts.append(nb.box(f"balcony{f}", (width * (0.55 if f % 2 else 0.8), 1.4, 0.3), (0.8 if f % 2 else 0, 0.6, z), bevel=0.04))
        parts.append(nb.box(f"parapet{f}", (width * (0.55 if f % 2 else 0.8), 0.12, 0.9), (0.8 if f % 2 else 0, 1.25, z + 0.55)))
        # Friso fino de luz sob a sacada (as janelas vêm do shader da fachada).
        glow.append(nb.box(f"window{f}", (width - 2.0, 0.05, 0.1), (0, 0.01, z - 0.32)))
        glow.append(nb.box(f"balc_glow{f}", (width * (0.55 if f % 2 else 0.8) - 0.3, 0.05, 0.05), (0.8 if f % 2 else 0, 1.32, z - 0.1)))
    parts.append(nb.box("cornice", (width + 0.6, depth + 0.6, 0.8), (0, -depth / 2, height + 0.4)))
    parts.append(nb.box("roof_unit", (width * 0.4, depth * 0.5, 2.0), (-1.5, -depth / 2, height + 1.8)))
    glow.append(nb.box("ground_glow", (width - 1.6, 0.05, 0.12), (0, -1.9, 4.0)))
    glow.append(nb.box("crown_glow", (width + 0.4, 0.05, 0.12), (0, 0.32, height + 0.1)))
    return _save("hub_facade", parts, glow)


def kiosk():
    """Posto do Intendente (frente = +Y): balcão, prateleiras ao fundo, colunas, toldo
    inclinado, caixas e telas. Luz quente (glow âmbar)."""
    parts = [
        nb.box("floor", (9.0, 4.6, 0.25), (0, 0, 0.125), bevel=0.04),
        nb.box("counter", (6.8, 0.9, 1.05), (0, 1.0, 0.25 + 0.525), bevel=0.05),
        nb.box("counter_top", (7.0, 1.1, 0.08), (0, 1.0, 1.34), bevel=0.02),
        nb.box("back_wall", (8.6, 0.3, 3.4), (0, -2.05, 0.25 + 1.7), bevel=0.04),
        nb.box("roof", (9.6, 5.4, 0.18), (0, 0.1, 3.95), (-8, 0, 0), bevel=0.04),
        nb.box("roof_trim", (9.7, 0.25, 0.4), (0, 2.75, 3.7), bevel=0.03),
    ]
    for side in (-1, 1):
        parts.append(nb.box(f"post{side}", (0.3, 0.3, 3.6), (side * 4.3, 2.4, 0.25 + 1.8), bevel=0.03))
        parts.append(nb.box(f"side_panel{side}", (0.2, 4.0, 2.6), (side * 4.35, -0.1, 0.25 + 1.3), bevel=0.03))
    for k in range(3):
        parts.append(nb.box(f"shelf{k}", (7.6, 0.6, 0.06), (0, -1.65, 0.9 + k * 0.85)))
        for j in range(5):
            parts.append(nb.box(f"case{k}{j}", (0.9, 0.45, 0.4), (-3.0 + j * 1.5, -1.65, 1.13 + k * 0.85), bevel=0.03))
    for k, (x, y, s) in enumerate(((-3.6, 3.2, 0.9), (-2.5, 3.4, 0.7), (3.4, 3.3, 0.8), (3.6, 2.4, 0.6))):
        parts.append(nb.box(f"crate{k}", (s, s, s), (x, y, s / 2), (0, 0, k * 17), bevel=0.04))
    glow = [
        nb.box("counter_strip", (6.6, 0.04, 0.05), (0, 1.47, 1.18)),
        nb.box("under_roof", (8.2, 0.12, 0.05), (0, 2.6, 3.5)),
        nb.box("screen_a", (1.4, 0.04, 0.8), (-2.2, 1.0, 1.85), (-20, 0, 0)),
        nb.box("screen_b", (1.4, 0.04, 0.8), (2.2, 1.0, 1.85), (-20, 0, 0)),
        nb.box("back_sign", (3.6, 0.04, 0.5), (0, -1.88, 3.4)),
    ]
    for k in range(3):
        glow.append(nb.box(f"shelf_glow{k}", (7.4, 0.03, 0.03), (0, -1.36, 0.88 + k * 0.85)))
    return _save("hub_kiosk", parts, glow)


def terminal():
    """Terminal de consulta: pedestal com tela inclinada e teclado de luz."""
    parts = [
        nb.box("foot", (0.9, 0.7, 0.15), (0, 0, 0.075), bevel=0.03),
        nb.box("stem", (0.35, 0.3, 1.0), (0, -0.05, 0.6), bevel=0.04),
        nb.box("head", (1.1, 0.16, 0.75), (0, 0.05, 1.35), (-25, 0, 0), bevel=0.04),
        nb.box("desk", (0.9, 0.45, 0.06), (0, 0.3, 1.0), (12, 0, 0), bevel=0.02),
    ]
    glow = [nb.box("screen", (0.95, 0.02, 0.6), (0, 0.14, 1.37), (-25, 0, 0)),
            nb.box("keys", (0.7, 0.3, 0.015), (0, 0.32, 1.04), (12, 0, 0))]
    return _save("hub_terminal", parts, glow)


def landing_pad(radius=7.0):
    """Plataforma de pouso da nave: disco baixo com marcações e luzes de borda."""
    parts = [nb.cylinder("pad", radius, 0.3, (0, 0, 0.15), sides=40, bevel=0.06)]
    glow = [nb.ring("edge", radius - 0.35, 0.05, (0, 0, 0.31), sides=48, tube_sides=4)]
    glow[0].scale = (1, 1, 0.3)
    for k in range(8):
        x, y = _polar(radius - 0.9, k * 45)
        glow.append(nb.box(f"mark{k}", (0.9, 0.16, 0.02), (x, y, 0.31), (0, 0, k * 45)))
    glow.append(nb.box("bar_a", (5.0, 0.12, 0.02), (0, 0, 0.31)))
    glow.append(nb.box("bar_b", (0.12, 5.0, 0.02), (0, 0, 0.31)))
    return _save("hub_landing_pad", parts, glow)


def ship(length=14.0):
    """Nave (estacionada ou em voo): fuselagem em loft, cabine, asas em delta,
    nacelas e motores (glow). Frente = +Y."""
    pts, radii = [], []
    for t in range(9):
        f = t / 8
        y = (f - 0.5) * length
        r = 0.4 + math.sin(min(1.0, f * 1.4) * math.pi * 0.5) * 1.2 * (1 - 0.55 * f)
        pts.append((0, -y, 1.6))
        radii.append((r * 1.25, r * 0.7))
    parts = [nb.loft("hull", pts, radii, sides=8)]
    parts.append(nb.ellipsoid("canopy", (0.7, 1.8, 0.45), (0, length * 0.18, 2.25), u_segments=10, v_segments=6))
    for side in (-1, 1):
        wing = nb.wedge(f"wing{side}", (4.5, 4.2, 0.2), (side * 2.6, -length * 0.12, 1.5), (0, side * -6, side * 8), taper=0.0, bevel=0.03)
        nb.deform(wing, lambda v: (v.x, v.y - abs(v.x) * 0.7, v.z))
        parts.append(wing)
        parts.append(nb.cylinder(f"nacelle{side}", 0.55, 3.6, (side * 1.7, -length * 0.36, 1.45), (90, 0, 0), sides=10, bevel=0.04))
        parts.append(nb.box(f"fin{side}", (0.15, 1.8, 1.4), (side * 0.9, -length * 0.4, 2.4), (0, side * 18, 0), bevel=0.03))
        parts.append(nb.box(f"strut{side}", (0.2, 0.3, 1.0), (side * 1.4, 0.0, 0.5)))
    glow = []
    for side in (-1, 1):
        glow.append(nb.cylinder(f"engine{side}", 0.42, 0.12, (side * 1.7, -length * 0.36 - 1.82, 1.45), (90, 0, 0), sides=10))
        glow.append(nb.box(f"wing_strip{side}", (3.6, 0.06, 0.05), (side * 2.6, -length * 0.12 + 1.6, 1.62), (0, side * -6, side * 8)))
    glow.append(nb.box("nose_strip", (0.08, length * 0.45, 0.05), (0, length * 0.05, 2.32)))
    return _save("hub_ship", parts, glow, smooth=40.0)


def lamp(height=5.2):
    """Poste de luz da praça: base, haste fina com anéis e luminária em lâmina."""
    parts = [nb.cylinder("base", 0.35, 0.4, (0, 0, 0.2), sides=10, bevel=0.04),
             nb.cylinder("pole", 0.09, height - 0.4, (0, 0, height / 2), sides=8),
             nb.box("arm", (0.12, 1.1, 0.12), (0, 0.45, height - 0.1), bevel=0.02),
             nb.box("head", (0.5, 0.9, 0.16), (0, 0.85, height - 0.2), bevel=0.04)]
    for k in range(3):
        parts.append(nb.cylinder(f"ring{k}", 0.13, 0.08, (0, 0, 1.2 + k * 0.9), sides=8))
    glow = [nb.box("lamp", (0.36, 0.72, 0.04), (0, 0.85, height - 0.29)),
            nb.cylinder("base_glow", 0.36, 0.04, (0, 0, 0.36), sides=10)]
    return _save("hub_lamp", parts, glow)


def banner_pole(height=9.0):
    """Mastro do estandarte: base, haste e travessa no topo (o tecido é do Godot)."""
    parts = [nb.box("base", (0.8, 0.8, 0.5), (0, 0, 0.25), bevel=0.05),
             nb.cylinder("pole", 0.1, height, (0, 0, height / 2), sides=8),
             nb.box("bar", (2.4, 0.14, 0.14), (0, 0.18, height - 0.3), bevel=0.02),
             nb.cone("finial", 0.16, 0.0, 0.5, (0, 0, height + 0.25), sides=8)]
    for side in (-1, 1):
        parts.append(nb.cylinder(f"cap{side}", 0.11, 0.2, (side * 1.25, 0.18, height - 0.3), (0, 90, 0), sides=8))
    glow = [nb.cylinder("glow_ring", 0.13, 0.06, (0, 0, height - 0.6), sides=8)]
    return _save("hub_banner_pole", parts, glow)


def railing(length=4.0):
    """Guarda-corpo do mirante: montantes, corrimão e faixa luminosa."""
    parts = [nb.box("top", (length, 0.12, 0.1), (0, 0, 1.05), bevel=0.02),
             nb.box("bottom", (length, 0.1, 0.1), (0, 0, 0.12))]
    for k in range(3):
        parts.append(nb.box(f"post{k}", (0.1, 0.1, 1.0), (-length / 2 + 0.05 + k * (length - 0.1) / 2, 0, 0.55)))
    glass = [nb.box("glass", (length - 0.2, 0.03, 0.8), (0, 0, 0.58))]
    glow = [nb.box("strip", (length, 0.04, 0.03), (0, 0.07, 1.0))]
    return _save("hub_railing", parts, glow, extra={"glass": glass})


def tree(height=6.5):
    """Árvore ornamental (copa vermelho-âmbar, como nos conceitos): tronco em loft com
    galhos e copa em tufos. Tronco e copa saem em malhas separadas (materiais)."""
    trunk_pts = [(0, 0, 0), (0.1, 0.05, 1.2), (0.05, -0.1, 2.4), (-0.15, 0.0, 3.4), (-0.1, 0.1, 4.2)]
    parts = [nb.loft("trunk", trunk_pts, [0.38, 0.28, 0.24, 0.2, 0.14], sides=8)]
    canopy = []
    branches = [((-0.15, 0.0, 3.0), (-1.9, 0.6, 4.3)), ((0.05, -0.1, 2.6), (1.8, -0.5, 4.0)),
                ((-0.1, 0.1, 3.8), (0.4, 1.6, 5.0)), ((0.0, 0.0, 3.4), (-0.6, -1.7, 4.8))]
    for k, (a, b) in enumerate(branches):
        mid = tuple((a[i] + b[i]) / 2 + (0.0 if i < 2 else 0.25) for i in range(3))
        parts.append(nb.loft(f"branch{k}", [a, mid, b], [0.13, 0.09, 0.05], sides=6))
    # Copa em muitos tufos pequenos (silhueta recortada, como nos conceitos), em volta
    # dos galhos e por cima.
    tufts = [(0, 0, 5.3, 1.5), (-1.9, 0.6, 4.6, 1.15), (1.8, -0.5, 4.3, 1.2), (0.4, 1.6, 5.1, 1.1),
             (-0.6, -1.7, 5.0, 1.1), (1.0, 0.9, 5.9, 1.0), (-1.1, -0.6, 5.9, 1.0), (0.2, -0.4, 6.4, 0.9)]
    for k in range(12):
        ang = k * 30 + (k % 3) * 9
        rr = 2.2 + 0.5 * math.sin(k * 1.7)
        x, y = _polar(rr, ang)
        tufts.append((x, y, 4.4 + 0.9 * math.sin(k * 2.3) + 0.4, 0.75 + 0.2 * math.cos(k * 1.3)))
    for k, (x, y, z, r) in enumerate(tufts):
        blob = nb.ellipsoid(f"tuft{k}", (r, r * 0.95, r * 0.72), (x, y, z), u_segments=9, v_segments=6)
        nb.deform(blob, lambda v, k=k: (v.x * (1 + 0.14 * math.sin(v.z * 3.1 + k * 1.7)),
                                        v.y * (1 + 0.12 * math.cos(v.x * 2.7 + k)),
                                        v.z * (1 + 0.1 * math.sin(v.y * 3.3 + k * 0.6))))
        canopy.append(blob)
    return _save("hub_tree", parts, extra={"foliage": canopy}, smooth=60.0)


def conifer(height=4.5):
    """Pinheiro estilizado do terraço (camadas cônicas), mais um vaso baixo."""
    parts = [nb.cylinder("pot", 0.8, 0.6, (0, 0, 0.3), sides=12, bevel=0.04),
             nb.cylinder("trunk", 0.12, 1.2, (0, 0, 1.0), sides=6)]
    leaves = []
    for k in range(4):
        r = 1.3 - k * 0.27
        z = 1.2 + k * 0.85
        cone = nb.cone(f"layer{k}", r, 0.05, 1.5, (0, 0, z + 0.75), sides=10)
        nb.deform(cone, lambda v, k=k: (v.x * (1 + 0.08 * math.sin(math.atan2(v.y, v.x) * 5 + k)),
                                        v.y * (1 + 0.08 * math.sin(math.atan2(v.y, v.x) * 5 + k)), v.z))
        leaves.append(cone)
    return _save("hub_conifer", parts, extra={"foliage": leaves}, smooth=60.0)


def skyline(name, width, depth, height, setbacks=3):
    """Arranha-céu de fundo (sem chanfro): blocos escalonados, coroa e antena. As
    janelas vêm do shader (coordenadas de mundo), não da malha."""
    parts = []
    w, d, z = width, depth, 0.0
    for k in range(setbacks):
        h = height * (0.55 if k == 0 else 0.25 / max(1, setbacks - 2))
        parts.append(nb.box(f"tier{k}", (w, d, h), (0, 0, z + h / 2)))
        z += h
        w *= 0.78
        d *= 0.78
    parts.append(nb.box("crown", (w * 0.7, d * 0.7, 3.0), (0, 0, z + 1.5)))
    parts.append(nb.cylinder("antenna", 0.25, height * 0.12, (0, 0, z + 3 + height * 0.06), sides=6))
    glow = [nb.box("crown_glow", (w * 0.72, d * 0.72, 0.3), (0, 0, z + 2.2)),
            nb.cylinder("beacon", 0.4, 0.6, (0, 0, z + 3 + height * 0.12), sides=6)]
    return _save(name, parts, glow, smooth=10.0)


def build() -> dict:
    nb.reset()
    report = {}
    for fn in (plaza_floor, stairs, terrace_wall, planter, holo_pedestal, tower, arch_ring, facade, kiosk,
               terminal, landing_pad, ship, lamp, banner_pole, railing, tree, conifer):
        report.update(fn())
        nb.reset()
    report.update(skyline("hub_skyline_a", 18, 18, 120, 3))
    nb.reset()
    report.update(skyline("hub_skyline_b", 26, 14, 80, 2))
    nb.reset()
    report.update(skyline("hub_skyline_c", 12, 12, 160, 4))
    return report


if __name__ == "__main__":
    result = build()
    for piece, tris in sorted(result.items()):
        print(f"  {piece:28s} {tris:6d} triângulos")
    print(f"TOTAL {sum(result.values())} triângulos em {len(result)} malhas")
