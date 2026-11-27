"""Protagonista do NOVA (v2, Fase 3) — armadura branca, macacão preto, detalhes vermelhos,
luzes azuis, capacete fechado com orelhas de lobo e capa escura rasgada.

Modelo ORIGINAL do Projeto NOVA, gerado inteiro por script no Blender (headless), a partir
das folhas de referência do dono (docs/referencias/imagens/ref2_protagonista_folha.png,
ref3_protagonista_vistas.png; silhueta da ref1_tela_entrada.png). A v1 (elmo de lobo com
focinho, aço/bronze) foi a base: o esqueleto, os nomes e as animações são os mesmos.

Uso (Blender como módulo Python, pacote bpy 5.2.4):
    /tmp/claude-0/tools/blenv/bin/python -I tools/blender/build_protagonist.py
Saídas:
    assets/models/characters/nova_protagonist.glb (+ .glb.import: materiais externos)
    assets/materials/protagonist_*.tres
    assets/textures/protagonist/*.png (+ .png.import com compressão VRAM; ≤ 1024 px)
    assets/textures/protagonist/hd/*.png (2048 px, pacote HD futuro; pasta com .gdignore,
        fora da importação e do APK; NÃO referenciadas pelos materiais)

Convenções (contrato da Fase 02.4, ver docs/FASE02_4_PLANO.md):
  - Blender: metro, Z para cima, frente +Y (vira -Z no Godot), direita +X;
  - pés na origem, altura ~1,85 m (1,87 m com as orelhas), sem escala no nó do Godot;
  - malhas Helmet, Torso, Pauldron_L, Pauldron_R, Arms, Legs, Cape, Core (+ Visor, Belt,
    Undersuit), um material por peça;
  - 32 ossos: hand.R, hand.L, weapon.R (filho de hand.R; no Godot +Y = cima da arma,
    -Z = cano), capa cape.L/C/R.1..4.
"""
import math
import struct
import sys
import zlib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import nova_bpy as nb  # noqa: E402
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Euler, Matrix, Quaternion, Vector  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
GLB = ROOT / "assets/models/characters/nova_protagonist.glb"
MATERIALS = ROOT / "assets/materials"
TEXTURES = ROOT / "assets/textures/protagonist"
TEXTURES_HD = TEXTURES / "hd"
FPS = 30

# --- Paleta (ref. 2/3) ------------------------------------------------------------
# Valores como gravados na cor por vértice; no Godot os materiais usam
# vertex_color_is_srgb = true (lidos como sRGB) e multiplicam pela textura de desgaste.
WHITE = (0.93, 0.935, 0.94, 1.0)       # placas brancas foscas
WHITE_2 = (0.74, 0.75, 0.77, 1.0)     # cinza-claro (placas secundárias, placa do rosto)
DARK = (0.15, 0.155, 0.17, 1.0)       # placas pretas da armadura
GREY = (0.30, 0.31, 0.33, 1.0)        # metal escuro: juntas, cinto, fivelas
SUIT = (0.12, 0.122, 0.13, 1.0)       # macacão preto (tecido técnico)
GLOVE = (0.17, 0.17, 0.18, 1.0)
RED = (0.84, 0.10, 0.11, 1.0)         # vermelho NOVA
RED_DARK = (0.45, 0.06, 0.07, 1.0)
SOLE = (0.08, 0.08, 0.085, 1.0)
CLOTH = (1.0, 1.0, 1.0, 1.0)          # capa: a cor vem da textura própria
BLUE = (0.55, 0.85, 1.0, 1.0)         # luzes azuis (o material dá a emissão)
LIGHT_RED = (1.0, 0.35, 0.30, 1.0)    # luzes vermelhas (malha Core)

# Mãos na Vórtice Nêmesis (espaço do modelo no Godot: x direita, y cima, -z cano).
# GRIP_LEFT é a GripLeft de weapons/models/nemesis_vortex_model.tscn (palma sob o trilho).
GRIP_RIGHT_G = Vector((0.0, -0.105, 0.066))
GRIP_LEFT_G = Vector((0.0, -0.022, -0.30))

# --- Esqueleto (nome, cabeça, cauda, pai) ---------------------------------------
CAPE_ROWS = [  # (z, y no centro) dos nós da cadeia da capa, de cima para baixo
    (1.465, -0.170), (1.17, -0.245), (0.875, -0.275), (0.58, -0.295), (0.285, -0.312)]
CAPE_HALF_WIDTH = (0.205, 0.40)  # meia largura no topo e na barra
CAPE_WRAP = 0.13                 # as laterais avançam (a capa abraça o corpo)


def _side_bones(s, k):
    """Ossos de um lado (k = +1 direita/.R, -1 esquerda/.L). Braços com proporção
    humana para 1,85 m (braço 0,305 m + antebraço 0,27 m; mão 0,10 m como na v1)."""
    return [
        (f"shoulder.{s}", (0.03 * k, 0.0, 1.45), (0.19 * k, 0.0, 1.46), "chest"),
        (f"upper_arm.{s}", (0.205 * k, 0.0, 1.445), (0.26 * k, -0.005, 1.145), f"shoulder.{s}"),
        (f"forearm.{s}", (0.26 * k, -0.005, 1.145), (0.29 * k, 0.03, 0.88), f"upper_arm.{s}"),
        (f"hand.{s}", (0.29 * k, 0.03, 0.88), (0.295 * k, 0.035, 0.78), f"forearm.{s}"),
        (f"thigh.{s}", (0.10 * k, 0.0, 0.95), (0.115 * k, 0.005, 0.52), "hips"),
        (f"shin.{s}", (0.115 * k, 0.005, 0.52), (0.12 * k, -0.02, 0.10), f"thigh.{s}"),
        (f"foot.{s}", (0.12 * k, -0.02, 0.10), (0.12 * k, 0.13, 0.025), f"shin.{s}"),
    ]


def cape_point(u, s):
    """Ponto da capa: u em [-1, 1] (esquerda→direita), s em [0, 1] (topo→barra)."""
    t = s * (len(CAPE_ROWS) - 1)
    i = min(int(t), len(CAPE_ROWS) - 2)
    f = t - i
    z = CAPE_ROWS[i][0] * (1 - f) + CAPE_ROWS[i + 1][0] * f
    y = CAPE_ROWS[i][1] * (1 - f) + CAPE_ROWS[i + 1][1] * f
    half = CAPE_HALF_WIDTH[0] * (1 - s) + CAPE_HALF_WIDTH[1] * s
    y += CAPE_WRAP * u * u * (0.4 + 0.6 * s)
    return Vector((u * half, y, z))


def bone_specs():
    bones = [
        ("hips", (0, 0, 0.98), (0, 0, 1.10), None),
        ("spine", (0, 0, 1.10), (0, 0, 1.26), "hips"),
        ("chest", (0, 0, 1.26), (0, 0, 1.47), "spine"),
        ("neck", (0, 0, 1.49), (0, 0.01, 1.585), "chest"),
        ("head", (0, 0.01, 1.585), (0, 0.01, 1.78), "neck"),
    ]
    bones += _side_bones("R", 1) + _side_bones("L", -1)
    # weapon.R: no centro do punho fechado (55% da mão). Aponta para +Y do Blender com
    # roll 0, o que no Godot dá +Y do osso = cima da arma e -Z = cano.
    bones.append(("weapon.R", (0.2928, 0.0328, 0.825), (0.2928, 0.1328, 0.825), "hand.R"))
    for col, u in (("L", -1.0), ("C", 0.0), ("R", 1.0)):
        parent = "chest"
        for n in range(1, len(CAPE_ROWS)):
            head = cape_point(u, (n - 1) / (len(CAPE_ROWS) - 1))
            tail = cape_point(u, n / (len(CAPE_ROWS) - 1))
            name = f"cape.{col}.{n}"
            bones.append((name, tuple(head), tuple(tail), parent))
            parent = name
    return bones


def build_armature():
    arm = bpy.data.armatures.new("NovaRig")
    obj = bpy.data.objects.new("Armature", arm)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for name, head, tail, parent in bone_specs():
        eb = arm.edit_bones.new(name)
        eb.head, eb.tail, eb.roll = head, tail, 0.0
        if parent:
            eb.parent = arm.edit_bones[parent]
            eb.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.bones["weapon.R"].use_deform = False
    return obj


# --- Utilidades de modelagem ------------------------------------------------------
PARTS: dict = {}


def add(group, obj, color, weights):
    """Registra uma peça: cor da zona e pesos (dict osso→peso ou 'auto:[ossos]')."""
    nb.apply_modifiers(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.select_set(False)
    nb.set_color(obj, color)
    if isinstance(weights, dict):
        nb.bind(obj, weights)
    else:
        auto_weights(obj, weights)
    PARTS.setdefault(group, []).append(obj)
    return obj


BONE_SEGMENTS = {}


def auto_weights(obj, bones, power=4.0, keep=2):
    """Pesos pela distância aos segmentos dos ossos (traje contínuo nas articulações)."""
    groups = {b: (obj.vertex_groups.get(b) or obj.vertex_groups.new(name=b)) for b in bones}
    for v in obj.data.vertices:
        p = v.co
        scores = []
        for b in bones:
            a, c = BONE_SEGMENTS[b]
            ab = c - a
            t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
            d = (a + ab * t - p).length
            scores.append((1.0 / (d ** power + 1e-7), b))
        scores.sort(reverse=True)
        scores = scores[:keep]
        total = sum(s for s, _ in scores)
        for s, b in scores:
            if s / total > 0.02:
                groups[b].add([v.index], s / total, "REPLACE")


def place_along(obj, head, tail, t=0.5):
    """Coloca o objeto (eixo local Z) ao longo de um segmento."""
    head, tail = Vector(head), Vector(tail)
    obj.location = head.lerp(tail, t)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = Vector((0, 0, 1)).rotation_difference((tail - head).normalized())
    return obj


def rounded(name, size, location, rotation=(0, 0, 0), cuts=1, bevel=0.0, segments=1, angle=35.0):
    obj = nb.grid_box(name, size, location, rotation, cuts)
    if bevel > 0:
        nb.add_bevel(obj, bevel, segments, angle)
    return obj


def bevel(obj, width, segments=1, angle=35.0):
    nb.add_bevel(obj, width, segments, angle)
    return obj


def spherize(obj, radii, factor):
    """Aproxima a caixa de um elipsoide (placas abauladas)."""
    rx, ry, rz = radii

    def fn(v):
        n = Vector((v.x / rx, v.y / ry, v.z / rz))
        if n.length < 1e-6:
            return v
        s = n.normalized()
        return v.lerp(Vector((s.x * rx, s.y * ry, s.z * rz)), factor)
    return nb.deform(obj, fn)


def surface_grid(name, fn, nu, nv, wrap=True, pole_start=None, pole_end=None, caps=False):
    """Malha de uma camada de fn(u, v); com `wrap` fecha em u; polos/tampas opcionais."""
    bm = bmesh.new()
    count = nu if wrap else nu + 1
    rows = [[bm.verts.new(Vector(fn(i / nu, j / nv))) for i in range(count)] for j in range(nv + 1)]
    for j in range(nv):
        for i in range(nu):
            a, b = i, (i + 1) % count
            bm.faces.new((rows[j][a], rows[j][b], rows[j + 1][b], rows[j + 1][a]))
    for row, pole, reverse in ((rows[0], pole_start, True), (rows[-1], pole_end, False)):
        if pole is not None:
            c = bm.verts.new(Vector(pole))
            for i in range(nu):
                a, b = row[i], row[(i + 1) % count]
                bm.faces.new((c, b, a) if reverse else (c, a, b))
        elif caps and wrap:
            bm.faces.new(list(reversed(row)) if reverse else row)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return nb.mesh_object(name, bm)


def mirror_angles(angles, k):
    """Ângulos de `limb_surface` (0 = +X) espelhados para o lado esquerdo (k = -1)."""
    return angles if k > 0 else (180.0 - angles[0], 180.0 - angles[1])


def limb_plate(name, bone, angles, span, radii, k, thickness=0.018, offset=0.0, nu=6, nv=4, extend=None):
    """Placa curva em volta de um osso (antebraço, coxa, canela...)."""
    a, b = BONE_SEGMENTS[bone]
    fn = nb.limb_surface(a, b, radii, mirror_angles(angles, k), span, power=2.3)
    return nb.shell(name, fn, nu, nv, thickness, inside=nb.axis_inside(a, b), offset=offset)


def star(name, size, location, normal, depth=0.004, up=(0, 0, 1)):
    """Emblema-estrela do NOVA em relevo."""
    return nb.extrude_outline(name, nb.star_outline(), size, depth, location, normal, up)


# --- Superfícies do corpo (o macacão e as placas compartilham a mesma forma) -------
TORSO_PROFILE = [  # z, meia largura, meia profundidade, centro em y
    (0.90, 0.150, 0.105, 0.0), (0.98, 0.148, 0.102, 0.0), (1.06, 0.130, 0.092, 0.006),
    (1.14, 0.136, 0.094, 0.008), (1.24, 0.160, 0.108, 0.006), (1.34, 0.176, 0.117, 0.0),
    (1.42, 0.176, 0.112, -0.008), (1.485, 0.118, 0.088, -0.012)]


def torso_section(z):
    pts = TORSO_PROFILE
    if z <= pts[0][0]:
        return pts[0][1:]
    for (z0, *a), (z1, *b) in zip(pts, pts[1:]):
        if z <= z1:
            f = (z - z0) / (z1 - z0)
            f = f * f * (3 - 2 * f)
            return tuple(x * (1 - f) + y * f for x, y in zip(a, b))
    return pts[-1][1:]


def torso_point(theta, z, grow=0.0, power=2.5):
    """Ponto do tronco: theta em graus (0 = +X direita, 90 = frente, 270 = costas)."""
    rx, ry, cy = torso_section(z)
    th = math.radians(theta)
    e = 2.0 / power
    c, s = math.cos(th), math.sin(th)
    return Vector((math.copysign(abs(c) ** e, c) * (rx + grow), cy + math.copysign(abs(s) ** e, s) * (ry + grow), z))


def torso_axis(p):
    return Vector((0.0, torso_section(p.z)[2], p.z))


def torso_plate(name, theta, z, thickness=0.02, offset=0.01, nu=6, nv=4):
    """Placa do tronco: `theta` e `z` = (início, fim) ou funções de (u, v)."""
    def fn(u, v):
        th = theta(u, v) if callable(theta) else theta[0] + (theta[1] - theta[0]) * u
        zz = z(u, v) if callable(z) else z[0] + (z[1] - z[0]) * v
        return torso_point(th, zz)
    return nb.shell(name, fn, nu, nv, thickness, inside=torso_axis, offset=offset)


# Capacete: elipsoide deformado (queixo em V, topo achatado, base reta na nuca).
HC = Vector((0.0, 0.014, 1.672))
HR = (0.114, 0.128, 0.124)


def helmet_point(phi, theta, grow=0.0):
    """phi em graus (0 = +X, 90 = frente, 270 = nuca); theta 0 = topo, 180 = base."""
    p, t = math.radians(phi), math.radians(theta)
    d = Vector((math.sin(t) * math.cos(p), math.sin(t) * math.sin(p), math.cos(t)))
    x, y, z = d.x * (HR[0] + grow), d.y * (HR[1] + grow), d.z * (HR[2] + grow)
    front = max(0.0, d.y)
    low = max(0.0, -d.z)
    x *= 1.0 - 0.30 * front * low ** 1.1          # queixo estreito (placa frontal em V)
    y += 0.02 * front * low                       # o queixo avança um pouco
    y -= 0.012 * front * max(0.0, d.z) ** 2       # testa recua para a viseira inclinar
    if d.z > 0:
        z *= 0.93                                 # topo achatado
    if d.z < -0.5:
        z = -0.5 * (HR[2] + grow) + (z + 0.5 * (HR[2] + grow)) * 0.55
    return HC + Vector((x, y, z))


def helmet_plate(name, phi, theta, thickness=0.014, offset=0.003, nu=6, nv=4):
    def fn(u, v):
        ph = phi(u, v) if callable(phi) else phi[0] + (phi[1] - phi[0]) * u
        th = theta(u, v) if callable(theta) else theta[0] + (theta[1] - theta[0]) * v
        return helmet_point(ph, th)
    return nb.shell(name, fn, nu, nv, thickness, inside=HC, offset=offset)


# --- Peças -----------------------------------------------------------------------
def build_helmet():
    head = {"head": 1.0}
    dome = surface_grid("helmet_dome", lambda u, v: helmet_point(-90 + 360 * u, 6 + 166 * v), 22, 12,
                        pole_start=helmet_point(0, 0), pole_end=helmet_point(0, 180))
    add("Helmet", dome, DARK, head)
    # Viseira: faixa preta inclinada que envolve a frente (a fenda azul vai na malha Visor).
    add("Helmet", bevel(helmet_plate("visor_band", (36, 144), (74, 101), 0.012, 0.004, nu=8, nv=2), 0.003), DARK, head)
    kink = lambda u: 3.2 * (2 * u - 1) ** 2  # noqa: E731 — as pontas da fenda sobem
    slit = helmet_plate("visor_slit", (46, 134), lambda u, v: 85.5 - kink(u) + 4.0 * v, 0.004, 0.0165, nu=12, nv=1)
    add("Visor", slit, BLUE, head)
    # Testa: placa branca que afina para o topo.
    add("Helmet", bevel(helmet_plate("brow", lambda u, v: 90 + (2 * u - 1) * (20 + 18 * v), (30, 70), 0.014, 0.004, nu=6, nv=4), 0.003), WHITE, head)
    for k in (1, -1):
        side = 0 if k > 0 else 180

        def ph(a, k=k, side=side):
            return side + a * k
        # Têmpora/lateral: placa grande que corre para trás e sobe.
        temple = helmet_plate("temple", lambda u, v, ph=ph: ph(-52 + 84 * u),
                              lambda u, v: 38 + 8 * (1 - u) + (56 + 4 * u) * v, 0.014, 0.004, nu=5, nv=3)
        add("Helmet", bevel(temple, 0.003), WHITE, head)
        # Bochecha/mandíbula: placa que desce até o queixo, atrás da placa do rosto.
        cheek = helmet_plate("cheek", lambda u, v, ph=ph: ph(14 + 42 * u),
                             lambda u, v: 106 - 4 * u + (28 - 4 * u) * v, 0.014, 0.004, nu=4, nv=3)
        add("Helmet", bevel(cheek, 0.003), WHITE, head)
        # Recortes vermelhos laterais (como na ref.): filete na têmpora e na mandíbula.
        add("Helmet", helmet_plate("side_red", lambda u, v, ph=ph: ph(-40 + 44 * u), (99, 104.5), 0.006, 0.006, nu=3, nv=1), RED, head)
        add("Helmet", helmet_plate("jaw_red", lambda u, v, ph=ph: ph(50 + 10 * u), (118, 131), 0.006, 0.017, nu=2, nv=2), RED, head)
        # Placas brancas da nuca, dos dois lados de um canal preto.
        back = helmet_plate("back", lambda u, v, ph=ph: ph(-82 + 26 * u),
                            (48, 122), 0.014, 0.004, nu=4, nv=3)
        add("Helmet", bevel(back, 0.003), WHITE, head)
        # Orelhas angulares (identidade de lobo, ref. 1): lâmina triangular inclinada para trás.
        add("Helmet", ear(k, 0.0), WHITE, head)
        add("Helmet", ear(k, 1.0), DARK, head)
    # Placa do rosto: estreita, desce em V até o queixo; respiro escuro no meio.
    face = helmet_plate("faceplate", lambda u, v: 90 + (2 * u - 1) * (34 - 22 * v), (101.5, 147), 0.016, 0.004, nu=6, nv=5)
    add("Helmet", bevel(face, 0.003), WHITE_2, head)
    add("Helmet", helmet_plate("vent", lambda u, v: 90 + (2 * u - 1) * 9, (117, 126), 0.006, 0.019, nu=2, nv=1), DARK, head)
    # Luz vermelha no alto da nuca (ref. 3, capacete de trás) — malha Core (emissiva vermelha).
    add("Core", helmet_plate("rear_light", (258, 282), (50, 57), 0.004, 0.006, nu=4, nv=1), LIGHT_RED, head)


def ear(k, inner):
    """Orelha angular (identidade de lobo, ref. 1): pirâmide de base retangular com a ponta
    para cima e para trás. inner = 1 devolve o miolo escuro da face da frente."""
    root = helmet_point(10 if k > 0 else 170, 40)
    tip = Vector((0.010 * k, -0.032, 0.118))
    bm = bmesh.new()
    if not inner:
        base = [Vector((-0.024 * k, 0.036, -0.016)), Vector((0.026 * k, 0.036, -0.016)),
                Vector((0.022 * k, -0.042, -0.016)), Vector((-0.020 * k, -0.042, -0.016))]
        vb = [bm.verts.new(p) for p in base]
        vt = bm.verts.new(tip)
        bm.faces.new(list(reversed(vb)) if k > 0 else vb)
        for i in range(4):
            bm.faces.new((vb[i], vb[(i + 1) % 4], vt))
    else:
        # Triângulo da face da frente, encolhido para o centro e um pouco à frente.
        a, b, c = Vector((-0.024 * k, 0.036, -0.016)), Vector((0.026 * k, 0.036, -0.016)), tip
        n = (b - a).cross(c - a).normalized()
        if n.y < 0:
            n = -n
        center = (a + b + c) / 3
        pts = [center + (p - center) * 0.62 + n * 0.0015 for p in (a, b, c)]
        lo = [bm.verts.new(p) for p in pts]
        hi = [bm.verts.new(p + n * 0.003) for p in pts]
        bm.faces.new(lo)
        bm.faces.new(list(reversed(hi)))
        for i in range(3):
            j = (i + 1) % 3
            bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = nb.mesh_object("ear", bm)
    obj.location = root
    obj.rotation_euler = Euler((math.radians(6), math.radians(9 * k), 0))
    if not inner:
        bevel(obj, 0.0035)
    return obj


def build_torso():
    chest = {"chest": 1.0}
    for k in (1, -1):
        # Peitorais brancos: borda de baixo sobe para o lado; costura preta no meio.
        def th(u, v, k=k):
            return 90 - k * (4 + 72 * u)

        def zz(u, v):
            lo = 1.262 + 0.075 * u ** 1.4
            hi = 1.452 - 0.03 * u
            return lo + (hi - lo) * v
        add("Torso", bevel(torso_plate("pec", th, zz, 0.024, 0.012, nu=6, nv=4), 0.005), WHITE, chest)
        # Recorte vermelho no alto do peito, junto ao ombro (ref.).
        add("Torso", torso_plate("pec_red", lambda u, v, k=k: 90 - k * (50 + 18 * u), (1.405, 1.44), 0.008, 0.036, nu=3, nv=1), RED, chest)
        # Costelas: placa cinza-clara sob o braço.
        add("Torso", torso_plate("ribs", lambda u, v, k=k: 90 - k * (66 + 28 * u), (1.17, 1.33), 0.018, 0.01, nu=4, nv=3), WHITE_2, chest)
        # Placas das clavículas junto à gola.
        add("Torso", torso_plate("clavicle", lambda u, v, k=k: 90 - k * (18 + 42 * u), (1.452, 1.478), 0.014, 0.012, nu=4, nv=1), WHITE, chest)
    # Esterno preto com a estrela do NOVA em branco.
    add("Torso", bevel(torso_plate("sternum", (85.5, 94.5), (1.262, 1.45), 0.02, 0.01, nu=2, nv=4), 0.003), DARK, chest)
    front = torso_point(90, 1.385, 0.032)
    add("Torso", star("chest_star", 0.014, front + Vector((0, 0.006, 0)), (0, 1, 0)), WHITE, chest)
    # Alojamento da luz vermelha sob o peito (a luz é a malha Core).
    add("Torso", bevel(torso_plate("core_housing", (66, 114), (1.205, 1.258), 0.02, 0.012, nu=5, nv=2), 0.004), DARK, chest)
    # Abdome em placas pretas segmentadas (esquerda/direita, três faixas).
    for i, (z0, z1, wts) in enumerate(((1.160, 1.198, {"chest": 0.4, "spine": 0.6}), (1.118, 1.156, {"spine": 1.0}),
                                       (1.076, 1.114, {"spine": 0.6, "hips": 0.4}))):
        for k in (1, -1):
            plate = torso_plate("abs", lambda u, v, k=k: 90 - k * (1.5 + 30 * u), (z0, z1), 0.016, 0.008, nu=3, nv=1)
            add("Torso", plate, DARK, wts)
    # Costas: placa preta com placas brancas laterais e quilha (fica sob a capa).
    add("Torso", bevel(torso_plate("back", (208, 332), (1.22, 1.45), 0.024, 0.012, nu=8, nv=4), 0.005), DARK, chest)
    for k in (1, -1):
        add("Torso", torso_plate("back_side", lambda u, v, k=k: 270 + k * (64 + 16 * u), (1.24, 1.42), 0.018, 0.02, nu=3, nv=3), WHITE, chest)
    add("Torso", torso_plate("spine_ridge", (263, 277), (1.10, 1.44), 0.014, 0.03, nu=2, nv=5), GREY, chest)
    add("Torso", torso_plate("lower_back", (218, 322), (1.10, 1.21), 0.018, 0.01, nu=6, nv=2), DARK, {"spine": 1.0})
    # Gola alta preta em volta do pescoço.
    collar = nb.loft("collar", [(0, -0.012, 1.45), (0, -0.014, 1.50), (0, -0.016, 1.538)],
                     [(0.124, 0.102), (0.098, 0.086), (0.084, 0.078)], sides=14)
    add("Torso", bevel(collar, 0.003), DARK, chest)
    # LEDs azuis pequenos dos dois lados do peito (ref. 2).
    for k in (1, -1):
        p = torso_point(90 - k * 62, 1.33, 0.036)
        add("Visor", nb.box("chest_led", (0.006, 0.006, 0.028), p), BLUE, chest)


def build_core():
    """Luz vermelha sob o peito (malha Core; a do capacete é acrescentada em build_helmet)."""
    slot = torso_plate("core_slot", (78, 102), (1.221, 1.242), 0.006, 0.032, nu=4, nv=1)
    add("Core", slot, LIGHT_RED, {"chest": 1.0})


def pauldron_point(k, a, b, grow=0.0):
    """Ombreira: calota de elipsoide sobre o ombro; a = 0 no topo → 90 na lateral,
    b = frente (+) / trás (-)."""
    c = Vector((0.228 * k, 0.0, 1.415))
    rx, ry, rz = 0.112 + grow, 0.128 + grow, 0.092 + grow
    ar, br = math.radians(a), math.radians(b)
    return c + Vector((math.sin(ar) * math.cos(br) * rx * k, math.sin(br) * ry, math.cos(ar) * math.cos(br) * rz))


def build_pauldron(k, s):
    group = f"Pauldron_{s}"
    w = {f"upper_arm.{s}": 0.6, f"shoulder.{s}": 0.4}
    center = Vector((0.228 * k, 0.0, 1.415))
    main_color, trim_color = (RED, WHITE) if s == "L" else (WHITE, RED)

    def cap(name, a, b, grow, thick, nu=8, nv=6):
        fn = lambda u, v: pauldron_point(k, a[0] + (a[1] - a[0]) * u, b[0] + (b[1] - b[0]) * v, grow)  # noqa: E731
        return nb.shell(name, fn, nu, nv, thick, inside=center)
    add(group, bevel(cap("shell", (-22, 100), (-60, 60), 0.0, 0.024, 7, 5), 0.006), main_color, w)
    # Lamelas sob a calota (alternam cor) e borda de contraste.
    add(group, bevel(cap("lamella", (96, 124), (-56, 56), 0.012, 0.018, 3, 6), 0.004), trim_color if s == "L" else DARK, w)
    add(group, cap("lamella2", (118, 140), (-50, 50), 0.004, 0.016, 2, 5), DARK, w)
    for b in ((52, 61), (-61, -52)):
        add(group, cap("edge", (-22, 100), b, 0.022, 0.008, 9, 1), trim_color, w)
    # Emblema-estrela do NOVA na face externa (preto sobre o vermelho/branco).
    p = pauldron_point(k, 56, 0, 0.024)
    n = (p - center).normalized()
    add(group, star("emblem", 0.05, p, n, 0.005), DARK, w)


def build_arms():
    for k, s in ((1, "R"), (-1, "L")):
        ua, fa, hd = BONE_SEGMENTS[f"upper_arm.{s}"], BONE_SEGMENTS[f"forearm.{s}"], BONE_SEGMENTS[f"hand.{s}"]
        upper = {f"upper_arm.{s}": 1.0}
        fore = {f"forearm.{s}": 1.0}
        add("Arms", bevel(limb_plate("bicep", f"upper_arm.{s}", (-70, 128), (0.30, 0.88), lambda t: (0.06 - 0.006 * t, 0.058 - 0.006 * t), k, 0.018, 0.0, 5, 3), 0.004), WHITE, upper)
        add("Arms", limb_plate("bicep_band", f"upper_arm.{s}", (-60, 120), (0.88, 0.94), (0.062, 0.06), k, 0.01, 0.0, 6, 1), DARK, upper)
        elbow = nb.ellipsoid("elbow", (0.044, 0.04, 0.046), fa[0] + Vector((0.008 * k, -0.026, 0.0)), u_segments=8, v_segments=6)
        add("Arms", elbow, DARK, {f"forearm.{s}": 0.6, f"upper_arm.{s}": 0.4})
        # Antebraço: manopla branca que alarga para o punho; faixa vermelha e LED azul.
        gaunt = lambda t: (0.047 + 0.012 * t, 0.045 + 0.01 * t)  # noqa: E731
        add("Arms", bevel(limb_plate("gauntlet", f"forearm.{s}", (-100, 150), (0.16, 0.84), gaunt, k, 0.02, 0.004, 6, 3), 0.005), WHITE, fore)
        add("Arms", limb_plate("gauntlet_under", f"forearm.{s}", (160, 250), (0.22, 0.80), gaunt, k, 0.012, 0.0, 3, 3), GREY, fore)
        add("Arms", limb_plate("wrist_red", f"forearm.{s}", (-130, 175), (0.85, 0.94), (0.062, 0.058), k, 0.014, 0.004, 8, 1), RED, fore)
        add("Visor", limb_plate("gauntlet_led", f"forearm.{s}", (-7, 7), (0.36, 0.66), gaunt, k, 0.004, 0.024, 1, 2), BLUE, fore)
        # Punho fechado (agarra a empunhadura): palma, dedos separados, polegar e placa branca.
        grip = hd[0].lerp(hd[1], 0.55)
        hand = {f"hand.{s}": 1.0}
        add("Arms", bevel(rounded("palm", (0.056, 0.085, 0.08), grip + Vector((0.004 * k, 0, 0.006)), cuts=0), 0.012, 1), GLOVE, hand)
        for i in range(4):
            finger = rounded("finger", (0.02, 0.019, 0.034), grip + Vector((-0.024 * k, 0.032 - i * 0.021, -0.024)), cuts=0)
            add("Arms", finger, GLOVE, hand)
        add("Arms", bevel(rounded("knuckles", (0.016, 0.082, 0.046), grip + Vector((0.031 * k, 0.0, -0.008)), cuts=0), 0.004), WHITE, hand)
        thumb = rounded("thumb", (0.026, 0.028, 0.048), grip + Vector((-0.012 * k, 0.048, 0.012)), (-25, 0, 0), cuts=0)
        add("Arms", bevel(thumb, 0.007), GLOVE, hand)


def build_belt():
    hips = {"hips": 1.0}
    band = nb.loft("belt", [(0, 0.0, 0.962), (0, 0.0, 1.028)], [(0.168, 0.124), (0.164, 0.12)], sides=16)
    add("Belt", bevel(band, 0.004), GREY, hips)
    stripe = nb.loft("belt_red", [(0, 0.0, 1.03), (0, 0.0, 1.042)], [(0.162, 0.118), (0.16, 0.116)], sides=16)
    add("Belt", stripe, RED, hips)
    add("Belt", bevel(rounded("buckle", (0.075, 0.026, 0.058), (0, 0.128, 0.995), cuts=0), 0.006, 1), DARK, hips)
    add("Visor", nb.box("buckle_led", (0.03, 0.006, 0.008), (0, 0.143, 0.995)), BLUE, hips)
    # Bolsas e módulos: frente-lados, lados e costas (ref. 2: fileira de bolsas no cinto).
    for k in (1, -1):
        for ang, size, color in ((30, (0.046, 0.034, 0.062), DARK), (60, (0.044, 0.036, 0.066), DARK),
                                 (92, (0.05, 0.04, 0.07), SUIT), (142, (0.052, 0.034, 0.058), DARK)):
            a = math.radians(ang)
            normal = Vector((math.sin(a) / 0.168 * k, math.cos(a) / 0.124, 0)).normalized()
            yaw = math.atan2(-normal.x, normal.y)
            pos = Vector((0.17 * math.sin(a) * k, 0.126 * math.cos(a), 0.99)) + normal * (size[1] * 0.5)
            pouch = rounded("pouch", size, pos, cuts=0)
            pouch.rotation_euler = Euler((0, 0, yaw))
            add("Belt", bevel(pouch, 0.006), color, hips)
            flap = rounded("flap", (size[0] * 1.08, 0.01, size[2] * 0.42), pos + normal * (size[1] * 0.5 + 0.003) + Vector((0, 0, size[2] * 0.3)), cuts=0)
            flap.rotation_euler = Euler((0, 0, yaw))
            add("Belt", flap, GREY, hips)
    cod = nb.wedge("codpiece", (0.10, 0.03, 0.10), (0, 0.112, 0.905), (180, 0, 0), taper=0.3)
    add("Belt", bevel(cod, 0.006), DARK, hips)


def build_legs():
    for k, s in ((1, "R"), (-1, "L")):
        thigh = {f"thigh.{s}": 1.0}
        shin = {f"shin.{s}": 1.0}
        foot = {f"foot.{s}": 1.0}
        tr = lambda t: (0.088 - 0.022 * t, 0.084 - 0.02 * t)  # noqa: E731
        sr = lambda t: (0.064 - 0.016 * t, 0.062 - 0.018 * t)  # noqa: E731
        # Coxa: placa branca frontal grande + placa lateral cinza-clara por cima.
        add("Legs", bevel(limb_plate("thigh_front", f"thigh.{s}", (-12, 150), (0.12, 0.80), tr, k, 0.022, 0.008, 6, 4), 0.005), WHITE, thigh)
        add("Legs", limb_plate("thigh_side", f"thigh.{s}", (-58, 18), (0.08, 0.58), tr, k, 0.016, 0.03, 4, 4), WHITE_2, thigh)
        add("Legs", limb_plate("thigh_back", f"thigh.{s}", (200, 330), (0.16, 0.66), tr, k, 0.014, 0.004, 5, 3), DARK, thigh)
        # Placas do quadril penduradas no cinto (lateral e frente).
        add("Legs", limb_plate("tasset", f"thigh.{s}", (-46, 38), (-0.10, 0.20), (0.116, 0.108), k, 0.016, 0.0, 4, 3), WHITE, {f"thigh.{s}": 0.5, "hips": 0.5})
        add("Legs", limb_plate("tasset_front", f"thigh.{s}", (62, 128), (-0.06, 0.10), (0.1, 0.098), k, 0.014, 0.0, 3, 2), WHITE, {f"thigh.{s}": 0.6, "hips": 0.4})
        # Joelho: joelheira branca, faixa vermelha logo abaixo e recorte vermelho lateral.
        add("Legs", bevel(limb_plate("knee", f"shin.{s}", (28, 152), (-0.10, 0.09), (0.072, 0.07), k, 0.026, 0.006, 5, 3), 0.006), WHITE, {f"shin.{s}": 0.7, f"thigh.{s}": 0.3})
        add("Legs", limb_plate("knee_red", f"shin.{s}", (12, 168), (0.095, 0.135), sr, k, 0.014, 0.008, 7, 1), RED, shin)
        add("Legs", limb_plate("knee_side", f"shin.{s}", (-22, 14), (-0.06, 0.09), (0.07, 0.068), k, 0.012, 0.006, 2, 2), RED, shin)
        # Canela: caneleira branca em duas placas e panturrilha preta.
        add("Legs", bevel(limb_plate("shin_guard", f"shin.{s}", (18, 162), (0.15, 0.50), sr, k, 0.022, 0.006, 5, 3), 0.005), WHITE, shin)
        add("Legs", limb_plate("shin_guard2", f"shin.{s}", (22, 158), (0.52, 0.80), sr, k, 0.02, 0.006, 5, 2), WHITE, shin)
        add("Legs", limb_plate("calf", f"shin.{s}", (196, 330), (0.12, 0.64), sr, k, 0.018, 0.004, 6, 3), DARK, shin)
        add("Legs", limb_plate("shin_side", f"shin.{s}", (-26, 14), (0.2, 0.7), sr, k, 0.012, 0.004, 3, 3), WHITE_2, shin)
        # Bota robusta: cano, corpo, biqueira e tornozeleira brancas, sola marcada.
        cuff = nb.cylinder("ankle", 0.058, 0.07, (0.12 * k, -0.012, 0.13), sides=8)
        add("Legs", cuff, DARK, shin)
        boot = rounded("boot", (0.112, 0.25, 0.09), (0.12 * k, 0.035, 0.058), cuts=1)
        nb.deform(boot, lambda v: Vector((v.x, v.y, v.z * (1 - 0.35 * max(0.0, v.y / 0.125)) - 0.016 * max(0.0, v.y / 0.125) * (1 if v.z > 0 else 0))))
        add("Legs", bevel(boot, 0.012, 1), DARK, {f"foot.{s}": 0.85, f"shin.{s}": 0.15})
        toe = rounded("toe_cap", (0.108, 0.07, 0.042), (0.12 * k, 0.128, 0.05), (-16, 0, 0), cuts=0)
        add("Legs", bevel(toe, 0.009), WHITE, foot)
        ankle = rounded("ankle_plate", (0.07, 0.03, 0.07), (0.12 * k, 0.05, 0.12), (-18, 0, 0), cuts=0)
        add("Legs", bevel(ankle, 0.008), WHITE, {f"shin.{s}": 0.6, f"foot.{s}": 0.4})
        add("Legs", nb.box("heel_red", (0.06, 0.012, 0.02), (0.12 * k, -0.092, 0.07), bevel=0.003, segments=1), RED, foot)
        add("Legs", nb.box("midsole", (0.12, 0.262, 0.016), (0.12 * k, 0.036, 0.022)), GREY, {f"foot.{s}": 0.85, f"shin.{s}": 0.15})
        add("Legs", nb.box("heel", (0.116, 0.085, 0.016), (0.12 * k, -0.05, 0.007)), SOLE, {f"foot.{s}": 0.6, f"shin.{s}": 0.4})
        for i in range(3):  # sola marcada: travas da frente separadas por sulcos
            add("Legs", nb.box("tread", (0.114, 0.034, 0.014), (0.12 * k, 0.05 + i * 0.044, 0.007)), SOLE, foot)


def build_undersuit():
    torso = surface_grid("suit_torso", lambda u, v: torso_point(360 * u, 0.90 + 0.585 * v), 16, 8, caps=True)
    add("Undersuit", torso, SUIT, ["hips", "spine", "chest"])
    neck = nb.loft("suit_neck", [(0, -0.008, 1.45), (0, 0.0, 1.53), (0, 0.012, 1.62)], [0.06, 0.056, 0.055], sides=10)
    add("Undersuit", neck, SUIT, ["chest", "neck", "head"])
    for k, s in ((1, "R"), (-1, "L")):
        sh, fa = BONE_SEGMENTS[f"upper_arm.{s}"], BONE_SEGMENTS[f"forearm.{s}"]
        pts = [Vector((0.15 * k, 0, 1.44)), sh[0], sh[0].lerp(sh[1], 0.5), sh[0].lerp(sh[1], 0.86), sh[1],
               fa[0].lerp(fa[1], 0.14), fa[0].lerp(fa[1], 0.5), fa[1]]
        radii = [0.062, 0.06, 0.053, 0.047, 0.046, 0.045, 0.043, 0.036]
        add("Undersuit", nb.loft("suit_arm", pts, radii, sides=10), SUIT, [f"shoulder.{s}", f"upper_arm.{s}", f"forearm.{s}", f"hand.{s}"])
        th, sn = BONE_SEGMENTS[f"thigh.{s}"], BONE_SEGMENTS[f"shin.{s}"]
        pts = [th[0] + Vector((0, 0, 0.04)), th[0].lerp(th[1], 0.4), th[0].lerp(th[1], 0.86), th[1],
               sn[0].lerp(sn[1], 0.14), sn[0].lerp(sn[1], 0.55), sn[1] + Vector((0, 0, 0.02))]
        radii = [0.094, 0.084, 0.068, 0.064, 0.06, 0.052, 0.048]
        add("Undersuit", nb.loft("suit_leg", pts, radii, sides=10), SUIT, ["hips", f"thigh.{s}", f"shin.{s}", f"foot.{s}"])


CAPE_COLS, CAPE_SUBROWS = 14, 18
CAPE_V = (0.02, 0.92)  # faixa de v da textura usada pelo pano (o resto é a barra rasgada)


def _cape_weights(u, s):
    """Pesos da capa: colunas L/C/R (largura) × elos 1..4 (altura); topo preso no peito."""
    links = len(CAPE_ROWS) - 1
    t = max(0.0, min(1.0, s)) * links
    col_w = {"L": max(0.0, -u), "C": 1.0 - abs(u), "R": max(0.0, u)}
    row_w = {}
    if t < 0.5:
        row_w["chest"] = 1.0 - t / 0.5
        row_w[1] = t / 0.5
    else:
        c = t - 0.5
        a = min(int(c), links - 1)
        f = min(1.0, c - a)
        row_w[a + 1] = 1.0 - f
        if a + 2 <= links:
            row_w[a + 2] = f
        else:
            row_w[a + 1] = 1.0
    weights = {}
    for col, cw in col_w.items():
        for link, rw in row_w.items():
            w = cw * rw
            if w > 1e-4:
                name = "chest" if link == "chest" else f"cape.{col}.{link}"
                weights[name] = weights.get(name, 0.0) + w
    top = sorted(weights.items(), key=lambda kv: -kv[1])[:4]
    total = sum(w for _, w in top)
    return {name: w / total for name, w in top}


def _blender_uv(uv):
    """UV da textura (v = 0 na linha de cima do PNG) → UV do Blender (v = 0 embaixo); o
    exportador glTF inverte de volta."""
    return (uv[0], 1.0 - uv[1])


def build_cape():
    """Pano longo (14 × 18 quadriláteros) com barra irregular, dobras e UV próprio
    (a textura tem a faixa diagonal, o emblema e os rasgos em alfa), mais o capuz
    dobrado em volta da gola."""
    rng = np.random.default_rng(77)
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    grid, params = [], {}
    jag = rng.uniform(-1.0, 1.0, CAPE_COLS + 1)
    for j in range(CAPE_SUBROWS + 1):
        s = j / CAPE_SUBROWS
        line = []
        for i in range(CAPE_COLS + 1):
            u = -1.0 + 2.0 * i / CAPE_COLS
            p = cape_point(u, s)
            # Dobras verticais que aumentam para baixo (pano pesado caindo).
            fold = math.sin(u * math.pi * 3.5 + 0.6) + 0.45 * math.sin(u * math.pi * 7.0 + 1.3)
            p.y -= 0.036 * fold * s ** 0.7
            p.x += 0.012 * math.cos(u * math.pi * 3.5 + 0.6) * s
            ds = 0.0
            if j == CAPE_SUBROWS:  # barra em pontas irregulares (o alfa recorta o resto)
                ds = 0.045 * jag[i] + (0.04 if i % 3 == 1 else 0.0)
            elif j == CAPE_SUBROWS - 1:
                ds = 0.012 * jag[i]
            p.z -= ds * (CAPE_ROWS[0][0] - CAPE_ROWS[-1][0])
            vert = bm.verts.new(p)
            params[vert] = (u, s + ds, (i / CAPE_COLS, CAPE_V[0] + (CAPE_V[1] - CAPE_V[0]) * (s + ds)))
            line.append(vert)
        grid.append(line)
    for j in range(CAPE_SUBROWS):
        for i in range(CAPE_COLS):
            face = bm.faces.new((grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]))
            for loop in face.loops:
                loop[uv_layer].uv = _blender_uv(params[loop.vert][2])
    # Capuz: rolo de tecido atrás do pescoço e sobre os ombros (UV no canto liso da textura).
    hood_pts, hood_radii = [], []
    for n in range(11):
        a = math.radians(-105 + 210 * n / 10)
        hood_pts.append(Vector((math.sin(a) * 0.15, -math.cos(a) * 0.125 - 0.018, 1.468 + 0.03 * math.cos(a) ** 2)))
        bunch = 1.0 + 0.18 * math.sin(n * 2.1)
        hood_radii.append((0.048 * bunch * (0.75 + 0.25 * math.cos(a)), 0.036 * bunch))
    sides = 8
    rings = []
    for n, c in enumerate(hood_pts):
        t = (hood_pts[min(n + 1, 10)] - hood_pts[max(n - 1, 0)]).normalized()
        side = t.cross(Vector((0, 0, 1))).normalized()
        up = side.cross(t).normalized()
        rx, ry = hood_radii[n]
        ring = []
        for q in range(sides):
            a = 2 * math.pi * q / sides
            v = bm.verts.new(c + side * math.cos(a) * rx + up * math.sin(a) * ry)
            params[v] = (None, None, (0.86 + 0.11 * n / 10, 0.004 + 0.014 * q / sides))
            ring.append(v)
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        for q in range(sides):
            face = bm.faces.new((r0[q], r0[(q + 1) % sides], r1[(q + 1) % sides], r1[q]))
            for loop in face.loops:
                loop[uv_layer].uv = _blender_uv(params[loop.vert][2])
    for ring in (rings[0], list(reversed(rings[-1]))):
        face = bm.faces.new(ring)
        for loop in face.loops:
            loop[uv_layer].uv = _blender_uv(params[loop.vert][2])
    order = list(bm.verts)
    bm.verts.index_update()
    obj = nb.mesh_object("cape", bm)
    nb.set_color(obj, CLOTH)
    groups = {}
    for index, vert in enumerate(order):
        u, s, _ = params[vert]
        weights = {"chest": 1.0} if u is None else _cape_weights(u, s)
        for name, w in weights.items():
            if name not in groups:
                groups[name] = obj.vertex_groups.new(name=name)
            groups[name].add([index], w, "REPLACE")
    PARTS.setdefault("Cape", []).append(obj)


# --- Montagem ---------------------------------------------------------------------
MESH_MATERIALS = {
    "Helmet": "protagonist_helmet", "Visor": "protagonist_visor", "Torso": "protagonist_torso",
    "Core": "protagonist_core", "Pauldron_L": "protagonist_pauldron", "Pauldron_R": "protagonist_pauldron",
    "Arms": "protagonist_arms", "Legs": "protagonist_legs", "Belt": "protagonist_belt",
    "Undersuit": "protagonist_undersuit", "Cape": "protagonist_cape",
}
KEEP_UV = {"Cape"}


def blender_material(name):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    return mat


def assemble(armature, parts=None, materials=None):
    report = {}
    for group, objs in (parts or PARTS).items():
        obj = nb.join(group, objs)
        if group in KEEP_UV:
            nb.finish_keep_uv(obj, smooth_angle=70.0)
        else:
            nb.finish(obj, smooth_angle=60.0 if group in ("Undersuit",) else 38.0)
        obj.data.materials.clear()
        obj.data.materials.append(blender_material((materials or MESH_MATERIALS)[group]))
        obj.parent = armature
        mod = obj.modifiers.new("Armature", "ARMATURE")
        mod.object = armature
        report[group] = nb.triangles(obj)
    return report


# --- Pose e animação --------------------------------------------------------------
def pb(arm, name):
    return arm.pose.bones[name]


def update():
    bpy.context.view_layer.update()


def rot(arm, name, x=0.0, y=0.0, z=0.0):
    """Rotação em eixos do mundo (graus), relativa ao pai: X+ leva a perna/braço para a
    frente e inclina o tronco para trás; Z+ gira para a esquerda; Y+ leva para -X."""
    bone = pb(arm, name)
    B = bone.bone.matrix_local.to_3x3()
    R = Euler((math.radians(x), math.radians(y), math.radians(z)), "XYZ").to_matrix()
    bone.rotation_quaternion = (B.inverted() @ R @ B).to_quaternion()


def move(arm, name, delta):
    bone = pb(arm, name)
    B = bone.bone.matrix_local.to_3x3()
    bone.location = B.inverted() @ Vector(delta)


def point_bone(arm, name, target):
    bone = pb(arm, name)
    m = bone.matrix.copy()
    head = m.translation.copy()
    y = m.to_3x3().col[1].normalized()
    q = y.rotation_difference((Vector(target) - head).normalized())
    bone.matrix = Matrix.Translation(head) @ (q.to_matrix() @ m.to_3x3()).to_4x4()
    update()


def set_world_rotation(arm, name, rotation3):
    bone = pb(arm, name)
    head = bone.matrix.translation.copy()
    bone.matrix = Matrix.Translation(head) @ rotation3.to_4x4()
    update()


# Arma apontada para a frente: colunas = eixos do osso weapon.R no Blender
# (X = direita, Y = cima da arma, Z = trás), equivalente a +Y cima / -Z cano no Godot.
GUN_FORWARD = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def gun_basis(pitch=0.0, yaw=0.0, roll=0.0):
    return (Matrix.Rotation(math.radians(yaw), 3, "Z") @ Matrix.Rotation(math.radians(pitch), 3, "X")
            @ Matrix.Rotation(math.radians(roll), 3, "Y")) @ GUN_FORWARD


def ik_arm(arm, s, wrist, pole):
    update()
    ua, fa = pb(arm, f"upper_arm.{s}"), pb(arm, f"forearm.{s}")
    shoulder = ua.matrix.translation.copy()
    l1, l2 = ua.bone.length, fa.bone.length
    to = Vector(wrist) - shoulder
    d = min(to.length, (l1 + l2) * 0.999)
    direction = to.normalized()
    cos_a = max(-1.0, min(1.0, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)))
    a = math.acos(cos_a)
    side = (Vector(pole) - shoulder)
    side = (side - direction * side.dot(direction)).normalized()
    elbow = shoulder + (direction * math.cos(a) + side * math.sin(a)) * l1
    point_bone(arm, f"upper_arm.{s}", elbow)
    point_bone(arm, f"forearm.{s}", shoulder + direction * d)


PALM_ERRORS: dict = {}  # animação -> maior distância palma esquerda → GripLeft (diagnóstico)
CURRENT_ACTION = [""]


def gun_offset(gun, offset_g):
    """Vetor no espaço do modelo da arma (Godot: x direita, y cima, z trás) → mundo do Blender."""
    return gun.col[0] * offset_g.x + gun.col[1] * offset_g.y + gun.col[2] * offset_g.z


def left_palm_rotation(gun):
    up, back, right = gun.col[1], gun.col[2], gun.col[0]
    fingers = (-back * 0.35 + right * 0.75 + up * 0.2).normalized()
    return _basis_from_y(fingers, -back)  # polegar para a frente, palma para cima


def place_left_palm(arm, palm, rotation, up):
    """Põe a palma esquerda (55% da mão ao longo do osso + 3 cm "para cima" da arma, a mesma
    convenção do teste da 3ª pessoa) exatamente em `palm`."""
    l_hand = pb(arm, "hand.L")
    wrist = palm - rotation @ Vector((0, l_hand.bone.length * 0.55, 0)) - up * 0.03
    ik_arm(arm, "L", wrist, palm + Vector((-0.5, -0.2, -0.4)))
    set_world_rotation(arm, "hand.L", rotation)
    head = pb(arm, "hand.L").matrix.translation
    reached = head + rotation @ Vector((0, l_hand.bone.length * 0.55, 0)) + up * 0.03
    return (reached - palm).length


def hold_gun(arm, grip, pitch=0.0, yaw=0.0, roll=0.0, left=True):
    """Mão direita na empunhadura (weapon.R em `grip` = GripRight, cano para a frente) e a
    palma esquerda na GripLeft da Vórtice Nêmesis (sob o trilho do guarda-mão)."""
    gun = gun_basis(pitch, yaw, roll)
    hand = pb(arm, "hand.R")
    rel = hand.bone.matrix_local.inverted() @ pb(arm, "weapon.R").bone.matrix_local
    hand_rot = gun @ rel.to_3x3().inverted()
    wrist = Vector(grip) - hand_rot @ rel.translation
    ik_arm(arm, "R", wrist, Vector(grip) + Vector((0.45, -0.25, -0.35)))
    set_world_rotation(arm, "hand.R", hand_rot)
    if not left:
        return
    palm = Vector(grip) + gun_offset(gun, GRIP_LEFT_G - GRIP_RIGHT_G)
    error = place_left_palm(arm, palm, left_palm_rotation(gun), gun.col[1])
    name = CURRENT_ACTION[0]
    PALM_ERRORS[name] = max(PALM_ERRORS.get(name, 0.0), error)


def hand_at(arm, s, wrist, pole, fingers, palm):
    ik_arm(arm, s, wrist, pole)
    set_world_rotation(arm, f"hand.{s}", _basis_from_y(Vector(fingers).normalized(), Vector(palm)))


def _basis_from_y(y, z_hint):
    y = y.normalized()
    x = y.cross(z_hint).normalized()
    if x.length < 1e-4:
        x = Vector((1, 0, 0))
    z = x.cross(y).normalized()
    return Matrix((x, y, z)).transposed()


UPPER = ["spine", "chest", "neck", "head", "shoulder.R", "upper_arm.R", "forearm.R", "hand.R",
         "shoulder.L", "upper_arm.L", "forearm.L", "hand.L"]
LOWER = ["hips", "thigh.R", "shin.R", "foot.R", "thigh.L", "shin.L", "foot.L"]
CAPE_BONES = [f"cape.{c}.{n}" for c in "LCR" for n in range(1, len(CAPE_ROWS))]


def reset_pose(arm):
    for bone in arm.pose.bones:
        bone.rotation_mode = "QUATERNION"
        bone.rotation_quaternion = Quaternion()
        bone.location = Vector()
    update()


def cape_pose(arm, lift, wave=0.0, phase=0.0, spread=0.0):
    """Capa: `lift` graus para trás no primeiro elo, ondulação nos elos de baixo."""
    for c, side in (("L", -1), ("C", 0), ("R", 1)):
        for n in range(1, len(CAPE_ROWS)):
            ang = -(lift if n == 1 else lift * 0.25) - wave * math.sin(phase - n * 0.9 + side * 0.4)
            rot(arm, f"cape.{c}.{n}", ang, -spread * side if n == 1 else 0.0, 0.0)


def make_action(arm, name, frames, pose_fn, bones):
    arm.animation_data_create()
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    arm.animation_data.action = action
    previous = {}
    for f in range(frames + 1):
        reset_pose(arm)
        pose_fn(arm, f / frames, f)
        update()
        for bname in bones:
            bone = pb(arm, bname)
            q = bone.rotation_quaternion.copy()
            if bname in previous:
                q.make_compatible(previous[bname])
            previous[bname] = q
            bone.rotation_quaternion = q
            bone.keyframe_insert("rotation_quaternion", frame=f, group=bname)
            if bname == "hips":
                bone.keyframe_insert("location", frame=f, group=bname)
    return action


# Poses-base -------------------------------------------------------------------------
def legs_stand(arm, bend=0.0, spread=0.0):
    for s, k in (("R", 1), ("L", -1)):
        rot(arm, f"thigh.{s}", bend, -spread * k, 0)
        rot(arm, f"shin.{s}", -bend * 2.0, 0, 0)
        rot(arm, f"foot.{s}", bend, 0, 0)
    move(arm, "hips", (0, 0, -0.42 * (1 - math.cos(math.radians(bend)))))


def ready_torso(arm, twist=20.0, lean=-4.0, breathe=0.0, hip_share=0.4):
    """Postura de combate: corpo de lado (ombro esquerdo à frente), cabeça olhando à frente.
    hip_share = 0 nas animações só de parte superior (o quadril não tem chave nelas)."""
    rest = (1.0 - hip_share) * 0.5
    if hip_share:
        rot(arm, "hips", 0, 0, -twist * hip_share)
    rot(arm, "spine", lean * 0.5 + breathe * 0.5, 0, -twist * rest)
    rot(arm, "chest", lean * 0.5 + breathe, 0, -twist * rest)
    rot(arm, "neck", 0, 0, twist * 0.5)
    rot(arm, "head", -lean * 0.6, 0, twist * 0.5)


def pose_idle(arm, t, f):
    p = 2 * math.pi * t
    b = math.sin(p)
    legs_stand(arm, 2.0, 3.0)
    rot(arm, "spine", 0.6 * b, 0, 0)
    rot(arm, "chest", 1.2 * b, 0, 0)
    rot(arm, "head", -0.8 * b, 0, 2.0 * math.sin(p + 1.0))
    rot(arm, "shoulder.R", 0, 0, 0)
    rot(arm, "upper_arm.R", 4 + 1.0 * b, 6, 0)
    rot(arm, "forearm.R", 22, 0, 0)
    rot(arm, "hand.R", 40, 0, 0)  # arma baixada, cano para frente e para baixo
    rot(arm, "upper_arm.L", 6 - 1.0 * b, -6, 0)
    rot(arm, "forearm.L", 14, 0, 0)
    move(arm, "hips", (0, 0, -0.004 + 0.003 * b))
    cape_pose(arm, 2.0, 1.2, p)


def pose_idle_combat(arm, t, f):
    p = 2 * math.pi * t
    b = math.sin(p)
    legs_stand(arm, 9.0, 5.0)
    ready_torso(arm, 32, -6, 1.0 * b)
    update()
    hold_gun(arm, (0.11, 0.235, 1.16 + 0.004 * b), pitch=-24 + 1.0 * b, yaw=4)
    cape_pose(arm, 3.0, 1.5, p)


def pose_aim(arm, t, f):
    p = 2 * math.pi * t
    b = math.sin(p)
    legs_stand(arm, 8.0, 6.0)
    ready_torso(arm, 36, -3, 0.6 * b)
    rot(arm, "head", 6, 0, 26)
    update()
    hold_gun(arm, (0.12, 0.28, 1.30 + 0.002 * b), pitch=0.4 * b, yaw=0)
    cape_pose(arm, 3.0, 1.0, p)


def pose_shoot(arm, t, f):
    k = t / 0.2 if t < 0.2 else (1.0 - (t - 0.2) / 0.8) ** 2  # coice rápido, volta suave
    ready_torso(arm, 36, -3 + 3.0 * k, hip_share=0.0)
    rot(arm, "head", 6 - 2 * k, 0, 26)
    update()
    hold_gun(arm, (0.12, 0.28 - 0.035 * k, 1.30 + 0.012 * k), pitch=7.0 * k, yaw=0)


def _smooth(a, b, x):
    x = max(0.0, min(1.0, (x - a) / (b - a)))
    return x * x * (3 - 2 * x)


def pose_reload(arm, t, f):
    """Mesma linha do tempo do carregador animado pela arma (weapon_model_animator.gd,
    fração da duração): 0–0,1 a mão esquerda chega ao carregador; 0,1–0,3 puxa para baixo;
    0,3–0,48 pega outro na cintura; 0,48–0,68 sobe e encaixa (som/sinal em 68%);
    0,68–0,76 tranco; depois volta ao guarda-mão."""
    ready_torso(arm, 24, -6, hip_share=0.0)
    tilt = math.sin(math.pi * t) * 24
    pitch = -12 * math.sin(math.pi * t)
    update()
    grip = Vector((0.12, 0.27, 1.17))
    hold_gun(arm, grip, pitch=pitch, yaw=6, roll=tilt, left=False)
    gun = gun_basis(pitch, 6, tilt)
    up = gun.col[1]
    foregrip = grip + gun_offset(gun, GRIP_LEFT_G - GRIP_RIGHT_G)
    magwell = grip + gun_offset(gun, Vector((0.0, -0.09, -0.17)))  # sob o carregador
    pulled = magwell - up * 0.2
    belt = Vector((-0.17, 0.07, 1.0))
    if t < 0.1:
        target = foregrip.lerp(magwell, _smooth(0.0, 0.1, t))
    elif t < 0.3:
        target = magwell.lerp(pulled, _smooth(0.1, 0.3, t))
    elif t < 0.48:
        target = pulled.lerp(belt, _smooth(0.3, 0.4, t)).lerp(pulled, _smooth(0.4, 0.48, t))
    elif t < 0.68:
        target = pulled.lerp(magwell, _smooth(0.48, 0.68, t))
    elif t < 0.76:
        target = magwell + up * (0.012 * math.sin(math.pi * (t - 0.68) / 0.08))
    else:
        target = magwell.lerp(foregrip, _smooth(0.76, 0.95, t))
    rotation = left_palm_rotation(gun) if (t < 0.03 or t > 0.9) else _basis_from_y(Vector((0.4, 0.5, -0.2)).normalized(), up)
    place_left_palm(arm, target, rotation, up)


def walk_legs(arm, p, amp=24.0, knee=36.0, bob=0.018):
    for s, sign in (("R", 1), ("L", -1)):
        ph = p + (0.0 if s == "R" else math.pi)
        th = amp * math.sin(ph)
        kn = -(8 + knee * max(0.0, math.cos(ph)) ** 1.5)
        rot(arm, f"thigh.{s}", th + 4, 0, 0)
        rot(arm, f"shin.{s}", kn, 0, 0)
        rot(arm, f"foot.{s}", -(th + kn) * 0.55 - 6 * math.sin(ph), 0, 0)
    move(arm, "hips", (0, 0, -0.012 - bob * (0.5 - 0.5 * math.cos(2 * p))))
    rot(arm, "hips", 0, 2.5 * math.sin(p), -5 * math.sin(p))


def pose_walk(arm, t, f):
    p = 2 * math.pi * t
    walk_legs(arm, p)
    ready_torso(arm, 30, -6)
    rot(arm, "spine", -3, 0, -10 + 4 * math.sin(p))
    update()
    hold_gun(arm, (0.11, 0.235, 1.16 + 0.01 * math.cos(2 * p)), pitch=-22, yaw=4)
    cape_pose(arm, 9.0, 4.0, 2 * p, spread=3.0)


def pose_run(arm, t, f):
    p = 2 * math.pi * t
    walk_legs(arm, p, amp=36.0, knee=80.0, bob=0.04)
    rot(arm, "spine", -9, 0, 6 * math.sin(p))
    rot(arm, "chest", -5, 0, -26 + 4 * math.sin(p))
    rot(arm, "head", 12, 0, 22 - 6 * math.sin(p))
    update()
    hold_gun(arm, (0.10, 0.25, 1.21 + 0.02 * math.cos(2 * p)), pitch=-16, yaw=8, roll=-10)
    cape_pose(arm, 28.0, 8.0, 2 * p, spread=6.0)


def pose_jump(arm, t, f):
    crouch = math.sin(math.pi * min(1.0, t / 0.45)) if t < 0.45 else 0.0
    extend = max(0.0, math.sin(math.pi * (t - 0.35) / 0.65)) if t > 0.35 else 0.0
    for s, k in (("R", 1), ("L", -1)):
        rot(arm, f"thigh.{s}", 38 * crouch + (12 * extend if s == "R" else -6 * extend), -3 * k, 0)
        rot(arm, f"shin.{s}", -72 * crouch - (30 * extend if s == "R" else 8 * extend), 0, 0)
        rot(arm, f"foot.{s}", 34 * crouch - 20 * extend, 0, 0)
    move(arm, "hips", (0, -0.02 * crouch, -0.16 * crouch + 0.03 * extend))
    ready_torso(arm, 30, -10 * crouch - 4)
    update()
    hold_gun(arm, (0.11, 0.235, 1.17 - 0.10 * crouch + 0.03 * extend), pitch=-20, yaw=4)
    cape_pose(arm, 6 + 18 * extend, 4 * extend, 6 * t)


def pose_air(arm, t, f):
    p = 2 * math.pi * t
    rot(arm, "thigh.R", 34 + 4 * math.sin(p), -4, 0)
    rot(arm, "shin.R", -50 - 4 * math.sin(p), 0, 0)
    rot(arm, "foot.R", 10, 0, 0)
    rot(arm, "thigh.L", 10 - 4 * math.sin(p), 5, 0)
    rot(arm, "shin.L", -32, 0, 0)
    rot(arm, "foot.L", 12, 0, 0)
    ready_torso(arm, 30, -6)
    update()
    hold_gun(arm, (0.11, 0.25, 1.19 + 0.008 * math.sin(p)), pitch=-18, yaw=4)
    cape_pose(arm, 30.0, 7.0, p, spread=8.0)


def pose_fall(arm, t, f):
    p = 2 * math.pi * t
    rot(arm, "thigh.R", 16 + 6 * math.sin(p), -6, 0)
    rot(arm, "shin.R", -22 - 5 * math.sin(p), 0, 0)
    rot(arm, "thigh.L", -4 - 6 * math.sin(p), 6, 0)
    rot(arm, "shin.L", -16, 0, 0)
    rot(arm, "foot.R", -8, 0, 0)
    rot(arm, "foot.L", -8, 0, 0)
    ready_torso(arm, 28, 2)
    rot(arm, "head", -8, 0, 14)
    update()
    hold_gun(arm, (0.12, 0.26, 1.25 + 0.01 * math.sin(p)), pitch=-10, yaw=4)
    cape_pose(arm, 34.0, 8.0, 2 * p, spread=10.0)


ANIMATIONS = [  # nome, quadros (30 fps), pose, ossos com chave
    ("idle", 60, pose_idle, UPPER + LOWER + CAPE_BONES),
    ("idle_combat", 60, pose_idle_combat, UPPER + LOWER + CAPE_BONES),
    ("walk", 32, pose_walk, UPPER + LOWER + CAPE_BONES),
    ("run", 20, pose_run, UPPER + LOWER + CAPE_BONES),
    ("jump", 14, pose_jump, UPPER + LOWER + CAPE_BONES),
    ("air", 24, pose_air, UPPER + LOWER + CAPE_BONES),
    ("fall", 20, pose_fall, UPPER + LOWER + CAPE_BONES),
    ("aim", 40, pose_aim, UPPER + LOWER + CAPE_BONES),
    ("shoot", 8, pose_shoot, UPPER),     # parte superior: mistura com a locomoção
    ("reload", 45, pose_reload, UPPER),  # parte superior
]
LOOPS = ["idle", "idle_combat", "walk", "run", "air", "fall", "aim"]


def build_animations(arm):
    for name, frames, fn, bones in ANIMATIONS:
        CURRENT_ACTION[0] = name
        make_action(arm, name, frames, fn, bones)
        for fc in _fcurves(arm.animation_data.action):
            for kp in fc.keyframe_points:
                kp.interpolation = "LINEAR"
    arm.animation_data.action = None
    for track in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(track)
    for name, *_ in ANIMATIONS:
        action = bpy.data.actions[name]
        track = arm.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, 0, action)
        if hasattr(strip, "action_slot") and action.slots:
            strip.action_slot = action.slots[0]
        track.mute = False
    reset_pose(arm)


def _fcurves(action):
    if hasattr(action, "fcurves") and len(getattr(action, "fcurves", [])):
        return list(action.fcurves)
    curves = []
    for layer in getattr(action, "layers", []):
        for strip in layer.strips:
            for bag in strip.channelbags:
                curves.extend(bag.fcurves)
    return curves


def upper_only(path, keep):
    """Tira do GLB os canais dos ossos que a animação não anima (o exportador do Blender
    grava a pose de descanso de todos): shoot/reload ficam só com tronco e braços e
    podem ser misturadas por cima da locomoção."""
    import json
    data = path.read_bytes()
    json_len = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + json_len])
    rest = data[20 + json_len:]
    names = [n.get("name", "") for n in doc["nodes"]]
    for anim in doc.get("animations", []):
        if anim["name"] not in keep:
            continue
        allowed = set(keep[anim["name"]])
        channels = [c for c in anim["channels"] if names[c["target"]["node"]] in allowed]
        used = sorted({c["sampler"] for c in channels})
        remap = {old: new for new, old in enumerate(used)}
        anim["samplers"] = [anim["samplers"][i] for i in used]
        for c in channels:
            c["sampler"] = remap[c["sampler"]]
        anim["channels"] = channels
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * ((4 - len(text) % 4) % 4)
    body = struct.pack("<II", len(text), 0x4E4F534A) + text + rest
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 12 + len(body)) + body)



# --- Texturas procedurais (originais do NOVA) ----------------------------------------
# Geradas em 2048 px (pacote HD, assets/textures/protagonist/hd/) e reduzidas por média
# para a versão do jogo (≤ 1024 px): as duas são a MESMA textura em resoluções diferentes.
HD_SIZE = 2048
TEXTURE_SIZES = {"armor": 512, "fabric": 512, "cape": 1024}


def _png(path, img):
    h, w, c = img.shape
    data = np.clip(img, 0, 255).astype(np.uint8)
    raw = b"".join(b"\x00" + data[y].tobytes() for y in range(h))

    def chunk(tag, payload):
        return struct.pack(">I", len(payload)) + tag + payload + struct.pack(">I", zlib.crc32(tag + payload) & 0xFFFFFFFF)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2 if c == 3 else 6, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def _noise(rng, size, falloff):
    """Ruído periódico (filtro no espectro): repete sem emenda."""
    white = rng.standard_normal((size, size))
    fy = np.fft.fftfreq(size)[:, None]
    fx = np.fft.fftfreq(size)[None, :]
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    spec = np.fft.fft2(white) / (f ** falloff)
    spec[0, 0] = 0
    n = np.real(np.fft.ifft2(spec))
    return (n - n.mean()) / (n.std() + 1e-9)


def _normal_from_height(h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.stack([-dx, dy, np.ones_like(h)], axis=-1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return (n * 0.5 + 0.5) * 255.0


def _down(img, factor):
    if factor == 1:
        return img
    h, w = img.shape[:2]
    return img.reshape(h // factor, factor, w // factor, factor, *img.shape[2:]).mean(axis=(1, 3))


def _save(name, hd, kind):
    size = TEXTURE_SIZES[kind]
    _png(TEXTURES_HD / f"{name}.png", hd)
    low = _down(hd, HD_SIZE // size)
    if name.endswith("normal"):
        n = low / 127.5 - 1.0
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        low = (n * 0.5 + 0.5) * 255.0
    _png(TEXTURES / f"{name}.png", low)
    _texture_import(TEXTURES / f"{name}.png", normal=name.endswith("normal"))


def _scratches(rng, size, count, length, width):
    mask = np.zeros((size, size))
    for _ in range(count):
        x, y = rng.uniform(0, size, 2)
        ang = rng.uniform(0, math.pi)
        dx, dy = math.cos(ang), math.sin(ang)
        for s in range(int(rng.integers(*length))):
            for w in range(-(width // 2), width // 2 + 1):
                xi = int(x + dx * s - dy * w) % size
                yi = int(y + dy * s + dx * w) % size
                mask[yi, xi] = 1.0
    return mask


def _armor_textures(rng):
    """Pintura fosca com desgaste leve: riscos finos e lascas onde aparece o metal."""
    size = HD_SIZE
    low, mid, fine = _noise(rng, size, 1.6), _noise(rng, size, 1.15), _noise(rng, size, 0.6)
    scratch = _scratches(rng, size, 220, (30, 150), 3)
    chips = np.clip((fine * 0.5 + mid * 0.5 - 2.3) * 3.0, 0.0, 1.0) * (mid > 1.2)
    bare = np.maximum(scratch, chips)
    height = 0.05 * low + 0.03 * fine - 0.5 * scratch - 0.6 * chips
    _save("armor_normal", _normal_from_height(height, 1.1), "armor")
    rough = np.clip(0.68 + 0.07 * low + 0.03 * fine - 0.3 * bare, 0.3, 1.0)
    metal = np.clip(0.03 + 0.97 * bare, 0.0, 1.0)  # tinta não metálica; metal só nas lascas
    ao = np.clip(1.0 - 0.12 * scratch - 0.1 * chips - 0.015 * np.clip(-low, 0, 3), 0.7, 1.0)
    _save("armor_orm", np.stack([ao, rough, metal], axis=-1) * 255.0, "armor")
    albedo = np.clip(0.975 + 0.018 * low + 0.008 * fine - 0.12 * scratch - 0.25 * chips, 0.5, 1.0)
    _save("armor_albedo", np.stack([albedo] * 3, axis=-1) * 255.0, "armor")
    return fine


def _fabric_textures(rng, fine):
    """Tecido técnico (ripstop): trama fina + grade de fios grossos a cada 2 cm."""
    size = HD_SIZE
    low = _noise(rng, size, 1.5)
    yy, xx = np.mgrid[0:size, 0:size]
    warp = np.sin(2 * np.pi * xx / 32.0) * (np.sin(2 * np.pi * yy / 64.0) > 0)
    weft = np.sin(2 * np.pi * yy / 32.0) * (np.sin(2 * np.pi * yy / 64.0) <= 0)
    weave = 0.5 * np.abs(warp) + 0.5 * np.abs(weft) + 0.15 * fine
    rip = (((xx % 256) < 7) | ((yy % 256) < 7)).astype(float)
    _save("fabric_normal", _normal_from_height(weave + 0.9 * rip, 0.25), "fabric")
    rough = np.clip(0.9 + 0.05 * fine - 0.05 * weave - 0.1 * rip, 0.6, 1.0)
    ao = np.clip(0.9 + 0.08 * weave + 0.02 * rip, 0.8, 1.0)
    _save("fabric_orm", np.stack([ao, rough, np.zeros_like(ao)], axis=-1) * 255.0, "fabric")
    albedo = np.clip(0.9 + 0.05 * weave + 0.08 * rip + 0.03 * low, 0.7, 1.0)
    _save("fabric_albedo", np.stack([albedo] * 3, axis=-1) * 255.0, "fabric")


def _inside_polygon(px, py, poly):
    inside = np.zeros(px.shape, dtype=bool)
    n = len(poly)
    for i in range(n):
        x0, y0 = poly[i]
        x1, y1 = poly[(i + 1) % n]
        cond = (y0 > py) != (y1 > py)
        xs = (x1 - x0) * (py - y0) / ((y1 - y0) if y1 != y0 else 1e-9) + x0
        inside ^= cond & (px < xs)
    return inside


def _curve(rng, count, smooth, size):
    """Ruído 1D suave em [−1, 1] amostrado em `size` pontos."""
    pts = rng.uniform(-1, 1, count)
    x = np.linspace(0, count - 1, size)
    c = np.interp(x, np.arange(count), pts)
    k = np.ones(smooth) / smooth
    return np.convolve(np.pad(c, smooth, mode="edge"), k, mode="same")[smooth:-smooth]


def _cape_textures(rng):
    """Capa (UV próprio, não repete): tecido escuro gasto, faixa diagonal branca e vermelha,
    emblema-estrela nas costas, barra rasgada (alfa recortado), furos e sujeira avermelhada."""
    size = HD_SIZE
    low, mid, fine = _noise(rng, size, 1.7), _noise(rng, size, 1.2), _noise(rng, size, 0.7)
    yy, xx = np.mgrid[0:size, 0:size]
    u, v = (xx + 0.5) / size, (yy + 0.5) / size
    base = np.array([0.15, 0.15, 0.165])
    color = base[None, None, :] * (1.0 + 0.16 * low + 0.05 * fine)[..., None]
    # Faixa diagonal (de cima à esquerda para baixo à direita, vista de costas).
    p0, p1 = np.array([0.02, -0.05]), np.array([1.0, 0.98])
    d = (p1 - p0) / np.linalg.norm(p1 - p0)
    n = np.array([-d[1], d[0]])
    dist = (u - p0[0]) * n[0] + (v - p0[1]) * n[1]
    worn = np.clip(1.0 - np.clip(mid - 1.0, 0, 1) * 0.7 - np.clip(fine - 2.0, 0, 1), 0.0, 1.0)
    white = (np.abs(dist) < 0.10) | ((dist < -0.18) & (dist > -0.196))
    red = (dist < -0.115) & (dist > -0.165)
    paint = np.zeros((size, size, 3))
    paint[white] = (0.78, 0.78, 0.76)
    paint[red] = (0.55, 0.06, 0.07)
    painted = (white | red).astype(float) * worn
    # Emblema-estrela escuro sobre a faixa branca (escala que compensa o UV esticado).
    cx, cy, sx, sy = 0.40, 0.33, 0.15, 0.062
    star_poly = [(cx + x * sx, cy - y * sy) for x, y in nb.star_outline()]
    star_mask = _inside_polygon(u, v, star_poly)
    ring = np.abs(np.sqrt(((u - cx) / sx) ** 2 + ((v - cy) / sy) ** 2) - 1.05) < 0.06
    emblem = (star_mask | ring).astype(float) * worn
    paint[star_mask | ring] = (0.07, 0.07, 0.08)
    painted = np.maximum(painted, emblem)
    color = color * (1 - painted[..., None]) + paint * painted[..., None]
    # Barra rasgada: borda irregular + entalhes em V + rasgos laterais na metade de baixo.
    edge = 0.915 + 0.03 * _curve(rng, 40, 25, size)[None, :]
    for _ in range(16):
        ui, w, depth = rng.uniform(0, 1), rng.uniform(0.008, 0.03), rng.uniform(0.80, 0.88)
        edge = np.minimum(edge, depth + np.abs(u - ui) / w * (0.92 - depth))
    side = 0.012 + 0.01 * _curve(rng, 30, 20, size)[:, None] + 0.03 * np.clip((v - 0.55) / 0.4, 0, 1)
    alpha = (v < edge) & (u > side) & (u < 1.0 - side)
    for _ in range(9):
        hx, hy = rng.uniform(0.05, 0.95), rng.uniform(0.70, 0.88)
        rx, ry = rng.uniform(0.006, 0.018), rng.uniform(0.006, 0.016)
        alpha &= ((u - hx) / rx) ** 2 + ((v - hy) / ry) ** 2 > 1.0
    gap = np.minimum(edge - v, np.minimum(u - side, 1.0 - side - u))
    fray = np.clip(1.0 - gap / 0.05, 0.0, 1.0) * (0.6 + 0.4 * np.clip(fine, -1, 1))
    grime = np.clip((v - 0.6) / 0.35, 0, 1) * (0.5 + 0.5 * np.clip(mid, -1, 1))
    dirt = np.array([0.34, 0.12, 0.08])
    mix = np.clip(0.55 * fray + 0.35 * grime, 0, 0.8)[..., None]
    color = color * (1 - mix) + dirt * mix * (0.7 + 0.3 * low[..., None])
    rgba = np.concatenate([np.clip(color, 0, 1), alpha[..., None].astype(float)], axis=-1) * 255.0
    _save("cape_albedo", rgba, "cape")
    weave = 0.5 * np.abs(np.sin(2 * np.pi * xx / 12.0)) + 0.5 * np.abs(np.sin(2 * np.pi * yy / 12.0)) + 0.2 * fine
    height = 0.25 * weave + 3.0 * low * 0.05 + 0.4 * painted
    _save("cape_normal", _normal_from_height(height, 0.35), "cape")
    rough = np.clip(0.93 + 0.04 * fine - 0.12 * painted, 0.6, 1.0)
    ao = np.clip(1.0 - 0.12 * fray - 0.05 * np.clip(-low, 0, 2), 0.7, 1.0)
    _save("cape_orm", np.stack([ao, rough, np.zeros_like(ao)], axis=-1) * 255.0, "cape")


def build_textures():
    TEXTURES.mkdir(parents=True, exist_ok=True)
    TEXTURES_HD.mkdir(parents=True, exist_ok=True)
    # As versões HD ficam fora da importação (e do APK) até o pacote HD existir.
    (TEXTURES_HD / ".gdignore").write_text("")
    rng = np.random.default_rng(2402)
    fine = _armor_textures(rng)
    _fabric_textures(rng, fine)
    _cape_textures(rng)


def _texture_import(path, normal):
    target = path.with_name(path.name + ".import")
    params = TEXTURE_IMPORT.replace("@SRC@", "res://" + str(path.relative_to(ROOT)))
    params = params.replace("@NORMAL@", "1" if normal else "0")
    if target.exists():
        old = target.read_text()
        if "compress/mode=2" in old and f"compress/normal_map={'1' if normal else '0'}" in old:
            return
    target.write_text(params)


TEXTURE_IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"
metadata={
"imported_formats": ["s3tc_bptc", "etc2_astc"],
"vram_texture": true
}

[deps]

source_file="@SRC@"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=@NORMAL@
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


# --- Materiais do Godot (.tres) ---------------------------------------------------
# Armadura v2 = tinta fosca: metálico constante baixo e SEM mapa de metal (a máscara
# esparsa das lascas, comprimida em VRAM, virava blocos metálicos manchando o branco).
# O desgaste fica no albedo, na rugosidade e no normal.
MATERIAL_SPECS = {
    # nome: (conjunto de textura, metálico, rugosidade, escala UV, extras)
    "protagonist_helmet": ("armor", 0.0, 0.85, 3.0, {}),
    "protagonist_torso": ("armor", 0.0, 1.0, 3.0, {}),
    "protagonist_pauldron": ("armor", 0.0, 0.92, 3.0, {}),
    "protagonist_arms": ("armor", 0.0, 1.0, 3.0, {}),
    "protagonist_legs": ("armor", 0.0, 1.0, 3.0, {}),
    "protagonist_belt": ("armor", 0.15, 1.0, 3.0, {}),
    "protagonist_undersuit": ("fabric", 0.0, 1.0, 6.0, {}),
    "protagonist_cape": ("cape", 0.0, 1.0, 1.0, {"cull_mode": "2", "alpha": True, "backlight": (0.55, 0.5, 0.48)}),
    "protagonist_visor": (None, 0.0, 0.3, 1.0, {"emission": (0.30, 0.74, 1.0), "energy": 3.2}),
    "protagonist_core": (None, 0.0, 0.3, 1.0, {"emission": (1.0, 0.16, 0.12), "energy": 3.0}),  # teto de test_visuals: 4
}
TEXTURE_SETS = {"armor": ("armor_albedo", "armor_normal", "armor_orm"),
                "fabric": ("fabric_albedo", "fabric_normal", "fabric_orm"),
                "cape": ("cape_albedo", "cape_normal", "cape_orm")}


def write_materials():
    MATERIALS.mkdir(parents=True, exist_ok=True)
    for name, (tex, metal, rough, uv, extra) in MATERIAL_SPECS.items():
        ext = []
        files = TEXTURE_SETS.get(tex)
        if files:
            for i, f in enumerate(files):
                ext.append(f'[ext_resource type="Texture2D" path="res://assets/textures/protagonist/{f}.png" id="{i + 1}_{f}"]')
        head = f'[gd_resource type="StandardMaterial3D" load_steps={len(ext) + 1} format=3]\n\n'
        body = ["[resource]", f'resource_name = "{name}"']
        if "emission" in extra:
            r, g, b = extra["emission"]
            body += [f"albedo_color = Color({r}, {g}, {b}, 1)", "vertex_color_use_as_albedo = true", "vertex_color_is_srgb = true",
                     f"roughness = {rough}", "emission_enabled = true", f"emission = Color({r}, {g}, {b}, 1)",
                     f"emission_energy_multiplier = {extra['energy']}"]
        else:
            albedo, normal, orm = files
            if "alpha" in extra:
                # Barra rasgada por alfa com MISTURA (não recorte): no renderizador Mobile
                # (llvmpipe) o recorte/hash deixava o pano com pele todo preto. Escreve
                # profundidade para as dobras da própria capa se ordenarem.
                body += ["transparency = 1", "depth_draw_mode = 1"]
            body += ["albedo_color = Color(1, 1, 1, 1)", f'albedo_texture = ExtResource("1_{albedo}")',
                     "vertex_color_use_as_albedo = true", "vertex_color_is_srgb = true",
                     f"metallic = {metal}",
                     f"roughness = {rough}", f'roughness_texture = ExtResource("3_{orm}")', "roughness_texture_channel = 1",
                     "normal_enabled = true", f'normal_texture = ExtResource("2_{normal}")', "normal_scale = 0.7",
                     "ao_enabled = true", f'ao_texture = ExtResource("3_{orm}")', "ao_texture_channel = 0",
                     f"uv1_scale = Vector3({uv}, {uv}, {uv})", "texture_filter = 5"]
            if "cull_mode" in extra:
                body.append(f"cull_mode = {extra['cull_mode']}")
            if "backlight" in extra:  # tecido fino: a luz do outro lado atravessa (capa vista de costas)
                r, g, b = extra["backlight"]
                body += ["backlight_enabled = true", f"backlight = Color({r}, {g}, {b}, 1)"]
        text = head + "\n".join(ext) + ("\n\n" if ext else "") + "\n".join(body) + "\n"
        (MATERIALS / f"{name}.tres").write_text(text)


GLB_IMPORT = """[remap]

importer="scene"
importer_version=1
type="PackedScene"

[deps]

source_file="@SOURCE@"

[params]

nodes/root_type=""
nodes/root_name=""
nodes/root_script=null
mesh_library/use_node_names_as_mesh_names=false
array_mesh/deduplicate_surfaces=true
nodes/apply_root_scale=true
nodes/root_scale=1.0
nodes/import_as_skeleton_bones=false
nodes/use_name_suffixes=true
nodes/use_node_type_suffixes=true
meshes/ensure_tangents=true
meshes/generate_lods=true
meshes/create_shadow_meshes=true
meshes/light_baking=1
meshes/lightmap_texel_size=0.2
meshes/force_disable_compression=false
skins/use_named_skins=true
animation/import=true
animation/fps=30
animation/trimming=false
animation/remove_immutable_tracks=true
animation/import_rest_as_RESET=false
import_script/path=""
materials/extract=0
materials/extract_format=0
materials/extract_path=""
_subresources=@SUB@
gltf/naming_version=2
gltf/embedded_image_handling=1
gltf/texture_map_mode=1
"""


def write_glb_import(glb=GLB, materials=None):
    """Materiais do GLB ligados aos .tres externos. Os ciclos são marcados pelo
    CharacterVisual: pôr as animações aqui faz o Godot expandir o .import para ~700 KB."""
    mats = ",\n".join(
        f'"{m}": {{\n"use_external/enabled": true,\n"use_external/path": "res://assets/materials/{m}.tres"\n}}'
        for m in sorted(set((materials or MESH_MATERIALS).values())))
    sub = "{\n\"materials\": {\n" + mats + "\n}\n}"
    text = GLB_IMPORT.replace("@SUB@", sub).replace("@SOURCE@", "res://" + str(glb.relative_to(ROOT)))
    target = glb.with_name(glb.name + ".import")
    if target.exists():  # preserva o uid já atribuído (cenas referenciam o modelo por uid)
        for line in target.read_text().splitlines():
            if line.startswith("uid="):
                text = text.replace('type="PackedScene"\n', 'type="PackedScene"\n' + line + "\n", 1)
                break
    target.write_text(text)


# --- Principal ----------------------------------------------------------------------
def build(textures=True):
    nb.reset()
    bpy.context.scene.render.fps = FPS
    armature = build_armature()
    for name, head, tail, _ in bone_specs():
        BONE_SEGMENTS[name] = (Vector(head), Vector(tail))
    build_helmet()
    build_torso()
    build_core()
    for k, s in ((1, "R"), (-1, "L")):
        build_pauldron(k, s)
    build_arms()
    build_belt()
    build_legs()
    build_undersuit()
    build_cape()
    nb.delete_cutters()
    report = assemble(armature)
    build_animations(armature)
    bpy.context.scene.frame_set(0)
    # O exportador grava todos os ossos; upper_only() tira depois os que shoot/reload não animam.
    nb.export_glb(GLB, export_force_sampling=False)
    upper_only(GLB, {name: bones for name, _, _, bones in ANIMATIONS if bones == UPPER})
    if textures:
        build_textures()
    write_materials()
    write_glb_import()
    total = sum(report.values())
    for name, tris in sorted(report.items()):
        print(f"  {name:12s} {tris:6d} triângulos")
    for name, err in sorted(PALM_ERRORS.items()):
        print(f"  palma esquerda → GripLeft em '{name}': até {err * 100:.1f} cm")
    print(f"PROTAGONISTA {total} triângulos, {len(report)} malhas, {len(armature.data.bones)} ossos, "
          f"{len(ANIMATIONS)} animações -> {GLB.relative_to(ROOT)}")
    return report


if __name__ == "__main__":
    build(textures="--no-textures" not in sys.argv)
