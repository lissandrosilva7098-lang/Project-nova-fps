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

import nova_bpy as nb  # noqa: E402  (importa o bpy antes do bmesh/mathutils)
import bmesh  # noqa: E402
from mathutils import Euler, Vector  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets/models/hub"


def _save(name, parts, glow_parts=None, smooth=35.0, extra=None, cards=None):
    """Junta, finaliza e exporta. `extra` = {sufixo: [partes]} para materiais adicionais.
    `cards` = {sufixo: (partes, centro)}: cartões com alfa (folhagem) que guardam o UV
    próprio (0..1 por cartão) e recebem normais "esféricas" a partir do centro da copa
    (truque clássico de folhagem: a copa é iluminada como um volume, não como planos)."""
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
    for suffix, (group, centers) in (cards or {}).items():
        sub = nb.join(f"{name}_{suffix}", group)
        nb.finish_keep_uv(sub, 180.0)
        _spherical_normals(sub, centers)
        report[f"{name}_{suffix}"] = nb.export_obj(sub, OUT / f"{name}_{suffix}.obj")
    return report


def _spherical_normals(obj, centers):
    """Normal de cada vértice = direção a partir do centro de copa mais próximo."""
    mesh = obj.data
    pts = [Vector(c) for c in centers]
    normals = []
    for loop in mesh.loops:
        co = mesh.vertices[loop.vertex_index].co
        c = min(pts, key=lambda p: (co - p).length_squared)
        n = co - c
        n.z += 0.35 * max(n.length, 0.1)  # um pouco para cima (luz do céu)
        normals.append(n.normalized() if n.length > 1e-5 else Vector((0, 0, 1)))
    mesh.normals_split_custom_set(normals)


def _card(name, center, size, yaw=0.0, pitch=0.0):
    """Quadrado (cartão) de `size` m com UV 0..1, girado em Z (yaw) e inclinado (pitch)."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    h = size / 2
    verts = [bm.verts.new((x, 0.0, z)) for x, z in ((-h, -h), (h, -h), (h, h), (-h, h))]
    face = bm.faces.new(verts)
    for loop, (u, v) in zip(face.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
        loop[uv].uv = (u, v)
    obj = nb.mesh_object(name, bm)
    obj.location = center
    obj.rotation_euler = Euler((math.radians(pitch), 0.0, math.radians(yaw)))
    return obj


def _foliage_cluster(prefix, center, size, seed):
    """Tufo de folhas: três cartões cruzados (60 graus) e um quase deitado."""
    cards = []
    for k in range(3):
        cards.append(_card(f"{prefix}_{k}", center, size * (0.9 + 0.2 * ((seed + k) % 3) / 2), yaw=seed * 37 + k * 60,
                           pitch=(seed * 13 + k * 17) % 24 - 12))
    cards.append(_card(f"{prefix}_top", (center[0], center[1], center[2] + size * 0.12), size * 0.9,
                       yaw=seed * 53, pitch=78))
    return cards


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
    """Floreira de pedra/metal com borda; a folhagem sai em cartões com alfa."""
    body = nb.box("body", (w, d, h), (0, 0, h / 2), bevel=0.06)
    nb.cut(body, nb.box("soil_cut", (w - 0.3, d - 0.3, 0.3), (0, 0, h - 0.05)))
    parts = [body, nb.box("soil", (w - 0.3, d - 0.3, 0.1), (0, 0, h - 0.18))]
    leaves, centers = [], []
    for k, (x, y, s) in enumerate(((-0.95, 0.1, 0.95), (-0.25, -0.15, 1.15), (0.5, 0.12, 1.0), (1.05, -0.1, 0.8),
                                   (0.15, 0.25, 0.85))):
        c = (x, y, h + s * 0.32)
        centers.append((x, y, h - 0.1))
        leaves += _foliage_cluster(f"bush{k}", c, s, k)
    return _save("hub_planter", parts, cards={"foliage": (leaves, centers)})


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


def tower(height=104.0):
    """Farol de Órion (torre central, fundo ~90 m): monumento com base escalonada e
    portais, núcleo octogonal afunilado com sacadas, SEIS lâminas curvas que nascem
    largas no chão e convergem no alto (silhueta de catedral), nervuras de luz nas
    lâminas, coroa com lanterna, agulha longa e o emissor do feixe. Sem chanfros (a
    leitura vem da silhueta e das linhas de luz). Os anéis que orbitam a torre são uma
    peça à parte (hub_tower_halo), girados pelo Godot."""
    parts = [nb.cylinder("plinth", 18.0, 3.0, (0, 0, 1.5), sides=8),
             nb.cylinder("plinth2", 15.0, 2.4, (0, 0, 4.2), sides=8),
             nb.cylinder("plinth3", 12.5, 1.6, (0, 0, 6.2), sides=8)]
    glow = [nb.cylinder("plinth_glow", 15.05, 0.18, (0, 0, 5.2), sides=8),
            nb.cylinder("plinth_glow2", 12.55, 0.14, (0, 0, 6.9), sides=8)]
    # Portais entre as lâminas (luz quente lá dentro).
    for k in range(6):
        ang = 30 + k * 60
        x, y = _polar(14.6, ang)
        parts.append(nb.box(f"portal{k}", (0.8, 4.0, 5.0), (x, y, 2.5), (0, 0, ang)))
        gx, gy = _polar(15.05, ang)
        glow.append(nb.box(f"portal_glow{k}", (0.1, 3.0, 3.8), (gx, gy, 1.9), (0, 0, ang)))
    # Núcleo em tramos afunilados com sacadas e janelas em fita.
    z, radius = 7.0, 6.8
    core_top = height * 0.7
    tiers = ((0.34, 5.4), (0.26, 4.4), (0.22, 3.5), (0.18, 2.7))
    for k, (frac, top) in enumerate(tiers):
        h = (core_top - 7.0) * frac
        parts.append(nb.cone(f"tier{k}", radius, top, h, (0, 0, z + h / 2), sides=8))
        parts.append(nb.cylinder(f"balcony{k}", top + 1.1, 0.6, (0, 0, z + h - 0.3), sides=16))
        parts.append(nb.cone(f"balcony_under{k}", top + 0.2, top + 1.1, 1.2, (0, 0, z + h - 1.2), sides=16))
        glow.append(nb.cylinder(f"balcony_glow{k}", top + 1.15, 0.14, (0, 0, z + h - 0.75), sides=16))
        for j in range(8):
            ang = 22.5 + j * 45
            mid_r = (radius + top) / 2 + 0.06
            x, y = _polar(mid_r * 0.93, ang)
            glow.append(nb.box(f"slit{k}{j}", (0.22, 0.1, h * 0.62), (x, y, z + h * 0.45), (0, 0, ang + 90)))
        z += h
        radius = top
    crown_z = z
    parts.append(nb.cone("crown", 2.8, 5.2, 3.2, (0, 0, crown_z + 1.6), sides=8))
    parts.append(nb.cone("crown_top", 5.2, 1.4, 5.0, (0, 0, crown_z + 5.7), sides=8))
    for k in range(8):
        x, y = _polar(4.8, k * 45 + 22.5)
        parts.append(nb.box(f"crown_rib{k}", (0.4, 0.4, 4.2), (x, y, crown_z + 2.6), (0, 0, k * 45 + 22.5)))
    glow.append(nb.cylinder("lantern", 4.7, 1.9, (0, 0, crown_z + 2.5), sides=8))
    needle_h = height - crown_z - 8.2
    parts.append(nb.cone("needle", 1.3, 0.06, needle_h, (0, 0, crown_z + 8.2 + needle_h / 2), sides=8))
    glow.append(nb.cone("needle_glow", 0.45, 0.03, needle_h * 0.85, (0, 0, crown_z + 8.4 + needle_h * 0.42), sides=6))
    glow.append(nb.cylinder("emitter", 1.5, 0.5, (0, 0, crown_z + 8.3), sides=12))
    # Seis lâminas curvas (largas no chão, finas no alto), com filete de luz por fora.
    blade_top = crown_z - 1.0
    for k in range(6):
        ang = k * 60
        radial = (math.cos(math.radians(ang)), math.sin(math.radians(ang)), 0.0)
        pts, radii, gpts = [], [], []
        steps = 14
        for t in range(steps):
            f = t / (steps - 1)
            # Bem afastadas do núcleo (silhueta de catedral): largas no chão, um bojo
            # no meio e convergindo só perto da coroa.
            r = 4.2 + 15.5 * (1 - f) ** 1.25 + math.sin(f * math.pi) * 3.6
            x, y = _polar(r, ang)
            zz = 2.0 + f * (blade_top + 6.0)
            pts.append((x, y, zz))
            width = 3.4 * (1 - f) ** 0.7 + 0.45
            radii.append((0.85 - 0.55 * f, width))
            gx, gy = _polar(r + width + 0.2, ang)
            gpts.append((gx, gy, zz))
        parts.append(nb.loft(f"blade{k}", pts, radii, sides=4, up=radial))
        glow.append(nb.loft(f"blade_glow{k}", gpts[1:-1], [0.12] * (steps - 2), sides=4, up=radial))
    return _save("hub_tower", parts, glow, smooth=20.0)


def tower_halo(radius=24.0):
    """Anéis que orbitam o Farol (giram pelo Godot): um anel largo segmentado com
    nós (módulos) e um anel fino de luz por dentro."""
    parts, glow = [], []
    segs = 24
    for k in range(segs):
        a = k * 360 / segs
        x, y = _polar(radius, a + 7.5)
        seg_len = 2 * math.pi * radius / segs * 0.72
        parts.append(nb.box(f"seg{k}", (1.6, seg_len, 0.9), (x, y, 0), (0, 0, a + 7.5)))
        if k % 3 == 0:
            nx, ny = _polar(radius, a)
            parts.append(nb.box(f"node{k}", (2.6, 1.6, 1.8), (nx, ny, 0), (0, 0, a)))
            gx, gy = _polar(radius - 1.32, a)
            glow.append(nb.box(f"node_glow{k}", (0.1, 1.0, 0.9), (gx, gy, 0), (0, 0, a)))
    glow.append(nb.ring("inner", radius - 0.95, 0.12, (0, 0, 0), sides=64, tube_sides=4))
    glow.append(nb.ring("outer", radius + 0.95, 0.08, (0, 0, 0.3), sides=64, tube_sides=4))
    return _save("hub_tower_halo", parts, glow, smooth=20.0)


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

def facade(name="hub_facade", width=12.0, depth=6.0, floors=4, floor_h=4.0, ground_h=4.6, arches=3,
           balcony_floors=(1, 3), fins=5, bay=False, crown="flat", chamfer=0.7):
    """Módulo de prédio que emoldura a praça (frente = +Y).

    Térreo: arcada (arcos recortados) recuada sob o balanço do corpo, com vitrines
    quentes ao fundo (lojas acesas, material `_shop`). Corpo: cantos chanfrados, lajes
    salientes por andar (faixas horizontais), aletas verticais, vidro por andar (material
    `_glass`, janelas pelo shader com UV em metros), sacadas com guarda-corpo de vidro
    (`_rail`), janela em balanço (`bay`). Topo: cornija, recuo chanfrado e "greebles"
    (dutos, tanque, antena) ou coroa em agulha."""
    parts, glow, glass, rails, shop = [], [], [], [], []
    body_h = floors * floor_h
    top = ground_h + body_h
    # Térreo em arcada, 0,9 m atrás da linha da fachada.
    arcade = nb.box("arcade", (width, 0.9, ground_h), (0, -1.25, ground_h / 2))
    span = width / arches
    for k in range(arches):
        x = -width / 2 + span * (k + 0.5)
        ow = span * 0.6
        spring = ground_h * 0.5
        nb.cut(arcade, nb.box(f"arch_box{k}", (ow, 2.0, spring + 0.02), (x, -1.25, spring / 2 - 0.01)))
        nb.cut(arcade, nb.cylinder(f"arch_round{k}", ow / 2, 2.0, (x, -1.25, spring), (90, 0, 0), sides=14))
        shop.append(nb.box(f"shop{k}", (ow + 0.3, 0.06, spring + ow / 2 - 0.3), (x, -3.05, (spring + ow / 2 - 0.3) / 2)))
        glow.append(nb.ring(f"arch_trim{k}", ow / 2 + 0.12, 0.05, (x, -0.78, spring), (90, 0, 0), sides=14, tube_sides=4,
                            arc=180.0, arc_start=0.0))
    parts.append(arcade)
    parts.append(nb.box("shop_back", (width - 0.6, 0.3, ground_h), (0, -3.25, ground_h / 2)))
    for side in (-1, 1):
        parts.append(nb.box(f"arcade_side{side}", (0.5, 2.6, ground_h), (side * (width / 2 - 0.25), -2.0, ground_h / 2)))
    # Corpo com cantos chanfrados (balanço de 0,8 m sobre a arcada).
    parts.append(nb.box("body", (width, depth, body_h + 0.4), (0, -depth / 2, ground_h + body_h / 2 - 0.2), bevel=chamfer,
                        segments=1))
    flat = width - 2 * chamfer - 0.3
    for f in range(floors + 1):
        z = ground_h + f * floor_h
        parts.append(nb.box(f"slab{f}", (width - 0.2, 0.7, 0.32), (0, 0.05, z), bevel=0.05, segments=1))
        if f < floors:
            glass.append(nb.box(f"glass{f}", (flat, 0.04, floor_h - 0.95), (0, 0.02, z + floor_h / 2 + 0.1)))
            for side in (-1, 1):
                glass.append(nb.box(f"side_glass{f}{side}", (0.04, depth - 2 * chamfer - 0.6, floor_h - 0.95),
                                    (side * (width / 2 + 0.02), -depth / 2, z + floor_h / 2 + 0.1)))
    for k in range(fins):
        x = -flat / 2 + flat * k / max(1, fins - 1)
        parts.append(nb.box(f"fin{k}", (0.24, 0.55, body_h), (x, 0.2, ground_h + body_h / 2)))
    for f in balcony_floors:
        z = ground_h + f * floor_h
        bw = width * 0.46
        bx = -width / 2 + bw / 2 + 0.6 if f % 2 else width / 2 - bw / 2 - 0.6
        parts.append(nb.box(f"balcony{f}", (bw, 1.5, 0.26), (bx, 0.95, z + 0.05), bevel=0.05, segments=1))
        rails.append(nb.box(f"rail_glass{f}", (bw - 0.1, 0.04, 0.85), (bx, 1.66, z + 0.62)))
        parts.append(nb.box(f"rail_top{f}", (bw, 0.1, 0.08), (bx, 1.66, z + 1.07)))
        glow.append(nb.box(f"balc_glow{f}", (bw - 0.4, 0.05, 0.04), (bx, 1.68, z - 0.1)))
    if bay:
        bz = ground_h + floor_h
        bh = floor_h * min(3, floors - 1)
        parts.append(nb.box("bay", (3.6, 1.3, bh), (width * 0.18, 0.65, bz + bh / 2), bevel=0.25, segments=1))
        glass.append(nb.box("bay_glass", (3.0, 0.04, bh - 0.8), (width * 0.18, 1.32, bz + bh / 2)))
    # Topo: cornija, recuo chanfrado e equipamentos.
    parts.append(nb.box("cornice", (width + 0.5, depth + 0.5, 0.6), (0, -depth / 2, top + 0.3), bevel=0.12, segments=1))
    glow.append(nb.box("crown_glow", (width + 0.3, 0.05, 0.1), (0, 0.27, top + 0.05)))
    if crown == "spire":
        parts.append(nb.cylinder("crown_base", depth * 0.4, 2.4, (0, -depth / 2, top + 1.8), sides=8))
        parts.append(nb.cone("crown_spire", depth * 0.36, 0.1, 9.0, (0, -depth / 2, top + 7.5), sides=8))
        glow.append(nb.cylinder("crown_ring", depth * 0.41, 0.15, (0, -depth / 2, top + 2.6), sides=8))
    else:
        parts.append(nb.box("penthouse", (width * 0.62, depth * 0.62, 3.2), (-width * 0.08, -depth / 2, top + 2.2), bevel=0.6,
                            segments=1))
        glass.append(nb.box("penthouse_glass", (width * 0.62 - 1.4, 0.04, 1.8), (-width * 0.08, -depth / 2 + depth * 0.31 + 0.02,
                                                                               top + 2.2)))
        for k, (x, y, s) in enumerate(((width * 0.32, -1.2, (1.4, 1.0, 0.7)), (width * 0.33, -3.8, (1.0, 1.6, 0.9)))):
            parts.append(nb.box(f"vent{k}", s, (x, y, top + 0.6 + s[2] / 2), bevel=0.06, segments=1))
        parts.append(nb.cylinder("tank", 0.6, 1.4, (width * 0.36, -depth * 0.82, top + 1.3), sides=10))
        parts.append(nb.cylinder("antenna", 0.07, 6.0, (-width * 0.3, -depth * 0.4, top + 6.8), sides=6))
        glow.append(nb.cylinder("beacon", 0.16, 0.3, (-width * 0.3, -depth * 0.4, top + 9.9), sides=6))
    # Faixa de letreiro quente sobre a arcada.
    glow.append(nb.box("sign_band", (width - 2.0, 0.05, 0.16), (0, -0.78, ground_h - 0.35)))
    return _save(name, parts, glow, extra={"glass": glass, "rail": rails, "shop": shop})


def facade_b():
    """Variante mais alta: cinco andares, duas arcadas, janela em balanço e coroa em agulha."""
    return facade("hub_facade_b", width=12.0, depth=6.5, floors=5, arches=2, balcony_floors=(2,), fins=3, bay=True,
                  crown="spire", chamfer=1.0)


def skybridge(span=54.0, bow=9.0):
    """Passarela curva elevada entre os prédios do fundo (frente = +Y, para a praça):
    tabuleiro em arco no plano, guarda-corpo, filete de luz por baixo e duas pernas."""
    parts, glow, rails = [], [], []
    segs = 18
    for k in range(segs):
        f0, f1 = k / segs, (k + 1) / segs
        x0, x1 = (f0 - 0.5) * span, (f1 - 0.5) * span
        y0 = -bow * (1 - (2 * f0 - 1) ** 2)
        y1 = -bow * (1 - (2 * f1 - 1) ** 2)
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        length = math.hypot(x1 - x0, y1 - y0) + 0.08
        ang = math.degrees(math.atan2(y1 - y0, x1 - x0))
        parts.append(nb.box(f"deck{k}", (length, 3.2, 0.7), (mx, my, 0), (0, 0, ang)))
        parts.append(nb.box(f"keel{k}", (length, 1.2, 0.8), (mx, my, -0.7), (0, 0, ang)))
        for side in (-1, 1):
            ox = -math.sin(math.radians(ang)) * 1.55 * side
            oy = math.cos(math.radians(ang)) * 1.55 * side
            rails.append(nb.box(f"rail{k}{side}", (length, 0.04, 0.9), (mx + ox, my + oy, 0.8), (0, 0, ang)))
            glow.append(nb.box(f"edge{k}{side}", (length, 0.06, 0.06), (mx + ox * 1.03, my + oy * 1.03, -0.3), (0, 0, ang)))
    return _save("hub_skybridge", parts, glow, extra={"rail": rails})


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
    ]
    for k in range(3):
        glow.append(nb.box(f"shelf_glow{k}", (7.4, 0.03, 0.03), (0, -1.36, 0.88 + k * 0.85)))
    # Telas em malha própria (material de interface, não a lâmpada dourada).
    for k, x in enumerate((-2.2, 2.2)):
        parts.append(nb.box(f"screen_frame{k}", (1.5, 0.06, 0.9), (x, 0.97, 1.85), (-20, 0, 0), bevel=0.02))
    screens = [nb.box("screen_a", (1.36, 0.02, 0.76), (-2.2, 1.0, 1.85), (-20, 0, 0)),
               nb.box("screen_b", (1.36, 0.02, 0.76), (2.2, 1.0, 1.85), (-20, 0, 0)),
               nb.box("back_sign", (3.6, 0.04, 0.5), (0, -1.88, 3.4))]
    return _save("hub_kiosk", parts, glow, extra={"screen": screens})


def terminal():
    """Terminal de consulta: pedestal com tela inclinada e teclado de luz."""
    parts = [
        nb.box("foot", (0.9, 0.7, 0.15), (0, 0, 0.075), bevel=0.03),
        nb.box("stem", (0.35, 0.3, 1.0), (0, -0.05, 0.6), bevel=0.04),
        nb.box("head", (1.1, 0.16, 0.75), (0, 0.05, 1.35), (-25, 0, 0), bevel=0.04),
        nb.box("desk", (0.9, 0.45, 0.06), (0, 0.3, 1.0), (12, 0, 0), bevel=0.02),
    ]
    glow = [nb.box("keys", (0.7, 0.3, 0.015), (0, 0.32, 1.04), (12, 0, 0))]
    screen = [nb.box("screen", (0.95, 0.02, 0.6), (0, 0.14, 1.37), (-25, 0, 0))]
    return _save("hub_terminal", parts, glow, extra={"screen": screen})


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
    """Árvore ornamental (como nos conceitos): tronco em loft com seis galhos e copa
    em tufos de cartões com alfa (folhas recortadas; o shader tinge de vermelho ou de
    verde). Bem mais barata e mais "árvore" que as bolhas de antes."""
    trunk_pts = [(0, 0, 0), (0.12, 0.05, 1.1), (0.05, -0.1, 2.2), (-0.15, 0.0, 3.2), (-0.1, 0.1, 4.0)]
    parts = [nb.loft("trunk", trunk_pts, [0.36, 0.26, 0.22, 0.18, 0.12], sides=8)]
    parts.append(nb.cone("flare", 0.62, 0.3, 0.5, (0, 0, 0.25), sides=8))
    branches = [((-0.15, 0.0, 2.9), (-2.2, 0.7, 4.3)), ((0.05, -0.1, 2.5), (2.1, -0.6, 4.0)),
                ((-0.1, 0.1, 3.7), (0.5, 1.9, 4.9)), ((0.0, 0.0, 3.3), (-0.7, -2.0, 4.7)),
                ((0.05, 0.0, 2.2), (1.4, 1.3, 3.3)), ((-0.1, 0.05, 3.9), (-0.2, 0.2, 5.6))]
    for k, (a, b) in enumerate(branches):
        mid = tuple((a[i] + b[i]) / 2 + (0.0 if i < 2 else 0.3) for i in range(3))
        parts.append(nb.loft(f"branch{k}", [a, mid, b], [0.12, 0.08, 0.04], sides=5))
    clusters = [(-2.2, 0.7, 4.5, 2.2), (2.1, -0.6, 4.2, 2.2), (0.5, 1.9, 5.0, 2.0), (-0.7, -2.0, 4.9, 2.0),
                (1.4, 1.3, 3.6, 1.7), (-0.2, 0.2, 5.8, 2.4), (-1.2, -0.6, 5.5, 1.9), (1.2, -1.2, 5.3, 1.8),
                (0.9, 0.5, 6.1, 1.7), (-1.5, 1.4, 5.1, 1.8), (0.1, -0.9, 4.0, 1.6), (-0.6, 1.0, 4.1, 1.6)]
    leaves = []
    for k, (x, y, z, s) in enumerate(clusters):
        leaves += _foliage_cluster(f"tuft{k}", (x, y, z), s, k)
    return _save("hub_tree", parts, smooth=60.0, cards={"foliage": (leaves, [(0, 0, 4.6)])})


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


def skyline(name, kind, height):
    """Arranha-céu de fundo (sem chanfro fino; fica a 85-135 m na névoa). Quatro
    silhuetas: `octo` (tramos octogonais afunilados com sacadas e agulha), `slab`
    (lâmina de cantos chanfrados com recuo e equipamentos), `needle` (torre fina com
    plataforma em disco) e `twin` (torres gêmeas com passarela). Janelas pelo shader."""
    parts, glow = [], []
    if kind == "octo":
        z, r = 0.0, 10.0
        for k, frac in enumerate((0.42, 0.24, 0.16)):
            h = height * frac
            top = r * 0.8
            parts.append(nb.cone(f"tier{k}", r, top, h, (0, 0, z + h / 2), sides=8))
            parts.append(nb.cylinder(f"ledge{k}", top + 1.0, 0.8, (0, 0, z + h), sides=8))
            glow.append(nb.cylinder(f"ledge_glow{k}", top + 1.05, 0.2, (0, 0, z + h - 0.5), sides=8))
            z += h
            r = top
        parts.append(nb.cone("spire", r * 0.7, 0.2, height * 0.18, (0, 0, z + height * 0.09), sides=8))
        glow.append(nb.cylinder("beacon", 0.5, 0.8, (0, 0, z + height * 0.18), sides=6))
    elif kind == "slab":
        parts.append(nb.box("slab", (26, 14, height * 0.7), (0, 0, height * 0.35), bevel=2.5, segments=1))
        parts.append(nb.box("setback", (18, 10, height * 0.22), (-2, 0, height * 0.81), bevel=1.6, segments=1))
        for k in range(3):
            parts.append(nb.box(f"unit{k}", (3.0, 3.0, 2.2), (-7 + k * 5, 2.0, height * 0.92 + 1.1)))
        parts.append(nb.cylinder("mast", 0.3, height * 0.16, (5, -1, height * 0.92 + height * 0.08), sides=6))
        glow.append(nb.box("crown_glow", (18.4, 10.4, 0.3), (-2, 0, height * 0.92 - 0.4)))
        glow.append(nb.cylinder("beacon", 0.5, 0.6, (5, -1, height * 1.08), sides=6))
    elif kind == "needle":
        parts.append(nb.cone("shaft", 6.5, 3.2, height * 0.78, (0, 0, height * 0.39), sides=6))
        parts.append(nb.cylinder("disc", 11.0, 1.6, (0, 0, height * 0.7), sides=16))
        parts.append(nb.cone("disc_under", 4.0, 11.0, 4.0, (0, 0, height * 0.7 - 2.8), sides=16))
        parts.append(nb.cone("spike", 2.4, 0.1, height * 0.3, (0, 0, height * 0.78 + height * 0.15), sides=6))
        glow.append(nb.cylinder("disc_glow", 11.05, 0.3, (0, 0, height * 0.7 - 0.5), sides=16))
        glow.append(nb.cylinder("beacon", 0.45, 0.8, (0, 0, height * 1.08), sides=6))
    else:  # twin
        for side, h in ((-1, height), (1, height * 0.82)):
            parts.append(nb.box(f"tower{side}", (9, 9, h), (side * 7.5, 0, h / 2), bevel=1.2, segments=1))
            parts.append(nb.cone(f"cap{side}", 4.5, 0.6, 8, (side * 7.5, 0, h + 4), sides=4))
            glow.append(nb.box(f"cap_glow{side}", (9.3, 9.3, 0.3), (side * 7.5, 0, h - 0.6)))
        parts.append(nb.box("bridge", (8, 4, 3), (0, 0, height * 0.6)))
        glow.append(nb.box("bridge_glow", (8, 4.1, 0.25), (0, 0, height * 0.6 - 1.6)))
    return _save(name, parts, glow, smooth=10.0)


def build() -> dict:
    nb.reset()
    report = {}
    for fn in (plaza_floor, stairs, terrace_wall, planter, holo_pedestal, tower, tower_halo, arch_ring, facade, facade_b,
               skybridge, kiosk, terminal, landing_pad, ship, lamp, banner_pole, railing, tree, conifer):
        report.update(fn())
        nb.reset()
    for name, kind, height in (("hub_skyline_a", "octo", 120), ("hub_skyline_b", "slab", 80), ("hub_skyline_c", "needle", 150),
                               ("hub_skyline_d", "twin", 110)):
        report.update(skyline(name, kind, height))
        nb.reset()
    return report


if __name__ == "__main__":
    result = build()
    for piece, tris in sorted(result.items()):
        print(f"  {piece:28s} {tris:6d} triângulos")
    print(f"TOTAL {sum(result.values())} triângulos em {len(result)} malhas")
