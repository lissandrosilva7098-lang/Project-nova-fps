"""Protagonista do NOVA — guerreiro espacial de elite com elmo de lobo e capa.

Modelo ORIGINAL do Projeto NOVA, gerado inteiro por script no Blender (headless):
geometria hard-surface com chanfros reais, esqueleto humanoide, pesos, cadeia de
ossos da capa, 10 animações por keyframes e texturas procedurais próprias.

Uso (Blender como módulo Python, pacote bpy 5.2.4):
    /tmp/claude-0/tools/blenv/bin/python -I tools/blender/build_protagonist.py
Saídas:
    assets/models/characters/nova_protagonist.glb (+ .glb.import: materiais externos e ciclos)
    assets/materials/protagonist_*.tres
    assets/textures/protagonist/*.png (+ .png.import com compressão VRAM)

Convenções (contrato da Fase 02.4, ver docs/FASE02_4_PLANO.md):
  - Blender: metro, Z para cima, frente +Y (vira -Z no Godot), direita +X;
  - pés na origem, altura ~1,85 m, sem escala no nó do Godot;
  - malhas Helmet, Torso, Pauldron_L, Pauldron_R, Arms, Legs, Cape, Core (+ Visor, Belt,
    Undersuit), um material por peça;
  - ossos hand.R, hand.L, weapon.R (filho de hand.R; no Godot +Y = cima da arma,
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
FPS = 30

# --- Paleta -------------------------------------------------------------------------
# Valores como gravados na cor por vértice (bytes sRGB); os materiais do Godot usam
# vertex_color_is_srgb = true e multiplicam pela textura de desgaste.
GUNMETAL = (0.36, 0.375, 0.41, 1.0)     # aço escuro (placas principais)
GRAPHITE = (0.19, 0.20, 0.22, 1.0)      # grafite (placas secundárias)
BRONZE = (0.78, 0.58, 0.30, 1.0)        # dourado envelhecido / bronze
BRONZE_DARK = (0.50, 0.36, 0.20, 1.0)
IVORY = (0.80, 0.77, 0.70, 1.0)         # presas
SUIT = (0.13, 0.135, 0.15, 1.0)         # traje por baixo da armadura
SUIT_PANEL = (0.20, 0.205, 0.22, 1.0)
CAPE = (0.30, 0.09, 0.21, 1.0)          # ameixa escura (magenta do NOVA, apagado)
CAPE_HEM = (0.62, 0.45, 0.22, 1.0)
CYAN = (0.55, 0.97, 1.0, 1.0)

# --- Esqueleto (nome, cabeça, cauda, pai) ---------------------------------------
CAPE_ROWS = [  # (z, y no centro) dos nós da cadeia da capa, de cima para baixo
    (1.47, -0.180), (1.22, -0.255), (0.97, -0.275), (0.72, -0.290), (0.47, -0.305)]
CAPE_HALF_WIDTH = (0.21, 0.34)  # meia largura no topo e na barra
CAPE_WRAP = 0.10                # as laterais avançam (a capa abraça o corpo)


def _side_bones(s, k):
    """Ossos de um lado (k = +1 direita/.R, -1 esquerda/.L)."""
    return [
        (f"shoulder.{s}", (0.03 * k, 0.0, 1.43), (0.18 * k, 0.0, 1.44), "chest"),
        (f"upper_arm.{s}", (0.20 * k, 0.0, 1.42), (0.265 * k, 0.0, 1.14), f"shoulder.{s}"),
        (f"forearm.{s}", (0.265 * k, 0.0, 1.14), (0.30 * k, 0.03, 0.89), f"upper_arm.{s}"),
        (f"hand.{s}", (0.30 * k, 0.03, 0.89), (0.305 * k, 0.035, 0.79), f"forearm.{s}"),
        (f"thigh.{s}", (0.10 * k, 0.0, 0.93), (0.115 * k, 0.005, 0.51), "hips"),
        (f"shin.{s}", (0.115 * k, 0.005, 0.51), (0.12 * k, -0.02, 0.09), f"thigh.{s}"),
        (f"foot.{s}", (0.12 * k, -0.02, 0.09), (0.12 * k, 0.13, 0.025), f"shin.{s}"),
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
        ("hips", (0, 0, 0.96), (0, 0, 1.08), None),
        ("spine", (0, 0, 1.08), (0, 0, 1.24), "hips"),
        ("chest", (0, 0, 1.24), (0, 0, 1.46), "spine"),
        ("neck", (0, 0, 1.48), (0, 0.01, 1.58), "chest"),
        ("head", (0, 0.01, 1.58), (0, 0.01, 1.78), "neck"),
    ]
    bones += _side_bones("R", 1) + _side_bones("L", -1)
    # weapon.R: no centro do punho fechado. Aponta para +Y do Blender com roll 0, o que no
    # Godot dá +Y do osso = cima da arma e -Z = cano (na pose de descanso a arma fica
    # apontada para baixo, ao longo do braço; nas animações a mão a aponta para a frente).
    bones.append(("weapon.R", (0.303, 0.035, 0.835), (0.303, 0.135, 0.835), "hand.R"))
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


def spike(name, radius, height, location, rotation=(0, 0, 0), sides=4, scale=(1, 1, 1), twist=0.0):
    """Cone pontudo (orelhas, presas, lâminas); `twist` gira a base no próprio eixo."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=sides, radius1=radius,
                          radius2=0.0, depth=height)
    bmesh.ops.translate(bm, vec=Vector((0, 0, height * 0.5)), verts=bm.verts)
    if twist:
        bmesh.ops.rotate(bm, cent=Vector(), matrix=Matrix.Rotation(math.radians(twist), 3, "Z"), verts=bm.verts)
    bmesh.ops.scale(bm, vec=Vector(scale), verts=bm.verts)
    obj = nb.mesh_object(name, bm)
    obj.location = location
    obj.rotation_euler = Euler([math.radians(a) for a in rotation])
    return obj


def spherize(obj, radii, factor):
    """Aproxima a caixa de um elipsoide (placas abauladas)."""
    rx, ry, rz = radii

    def fn(v):
        n = Vector((v.x / rx, v.y / ry, v.z / rz))
        if n.length < 1e-6:
            return v
        s = n.normalized()
        target = Vector((s.x * rx, s.y * ry, s.z * rz))
        return v.lerp(target, factor)
    return nb.deform(obj, fn)


def rounded(name, size, location, rotation=(0, 0, 0), cuts=1, bevel=0.0, segments=1, angle=35.0):
    obj = nb.grid_box(name, size, location, rotation, cuts)
    if bevel > 0:
        nb.add_bevel(obj, bevel, segments, angle)
    return obj


def bevel(obj, width, segments=1, angle=35.0):
    nb.add_bevel(obj, width, segments, angle)
    return obj


def mirror_x(fn):
    """Constrói uma peça para os dois lados: fn(k, s) com k = ±1, s = 'R'/'L'."""
    return [fn(1, "R"), fn(-1, "L")]


# --- Peças -----------------------------------------------------------------------
def build_helmet():
    head = {"head": 1.0}
    hc = Vector((0.0, 0.02, 1.685))
    cranium = rounded("cranium", (0.23, 0.26, 0.215), hc + Vector((0, -0.01, 0.01)), cuts=2)
    spherize(cranium, (0.115, 0.13, 0.108), 0.72)
    nb.deform(cranium, lambda v: Vector((v.x * (1.0 - 0.12 * max(0.0, -v.z) / 0.108), v.y, v.z)))
    add("Helmet", bevel(cranium, 0.004), GUNMETAL, head)
    # Testa em V (olhar agressivo) com friso de bronze.
    brow = rounded("brow", (0.20, 0.05, 0.03), (0, 0.11, 1.738), (-18, 0, 0), cuts=2)
    nb.deform(brow, lambda v: Vector((v.x, v.y + 0.012 * (1 - abs(v.x) / 0.1), v.z - 0.022 * (1 - abs(v.x) / 0.1))))
    add("Helmet", bevel(brow, 0.005), GRAPHITE, head)
    trim = rounded("brow_trim", (0.17, 0.016, 0.008), (0, 0.133, 1.724), (-18, 0, 0), cuts=2)
    nb.deform(trim, lambda v: Vector((v.x, v.y + 0.012 * (1 - abs(v.x) / 0.085), v.z - 0.02 * (1 - abs(v.x) / 0.085))))
    add("Helmet", trim, BRONZE, head)
    # Focinho alongado em placas: dorso, laterais, ponta, mandíbula.
    snout = rounded("snout", (0.12, 0.21, 0.085), (0, 0.205, 1.655), cuts=1)

    def snout_shape(v):
        t = (v.y + 0.105) / 0.21
        z = v.z * (1 - 0.35 * t) - 0.022 * t if v.z > 0 else v.z * (1 - 0.15 * t)
        return Vector((v.x * (1 - 0.48 * t), v.y, z))
    add("Helmet", bevel(nb.deform(snout, snout_shape), 0.007), GUNMETAL, head)
    ridge = rounded("nasal_ridge", (0.02, 0.27, 0.014), (0, 0.18, 1.703), (-10, 0, 0), cuts=1)
    nb.deform(ridge, lambda v: Vector((v.x * (1 - 0.4 * (v.y + 0.12) / 0.24), v.y, v.z)))
    add("Helmet", bevel(ridge, 0.003), BRONZE, head)
    for k in (1, -1):
        plate = rounded("snout_side", (0.012, 0.17, 0.05), (0.047 * k, 0.195, 1.668), (0, 0, -13 * k), cuts=1)
        nb.deform(plate, lambda v: Vector((v.x, v.y, v.z * (1 - 0.45 * (v.y + 0.075) / 0.15))))
        add("Helmet", bevel(plate, 0.003), GRAPHITE, head)
    add("Helmet", bevel(nb.box("nose", (0.045, 0.03, 0.028), (0, 0.306, 1.664)), 0.008, 2), GRAPHITE, head)
    jaw = rounded("jaw", (0.10, 0.19, 0.038), (0, 0.185, 1.593), (-8, 0, 0), cuts=1)
    nb.deform(jaw, lambda v: Vector((v.x * (1 - 0.45 * (v.y + 0.095) / 0.19), v.y, v.z)))
    add("Helmet", bevel(jaw, 0.006), GUNMETAL, head)
    for k in (1, -1):  # presas de cima e de baixo
        add("Helmet", spike("fang", 0.009, 0.03, (0.025 * k, 0.268, 1.62), (180, 0, 0)), IVORY, head)
        add("Helmet", spike("fang_low", 0.007, 0.02, (0.021 * k, 0.25, 1.596), (0, 0, 0)), IVORY, head)
    # Bochechas: placas laterais e lâminas que se abrem para trás (silhueta de juba).
    for k in (1, -1):
        cheek = rounded("cheek", (0.035, 0.13, 0.09), (0.098 * k, 0.07, 1.625), (0, 8 * k, 14 * k), cuts=1)
        add("Helmet", bevel(cheek, 0.006), GRAPHITE, head)
        # Juba: placas largas que saem de trás da bochecha, varridas para trás e para baixo.
        for i, (z, ang, drop, length) in enumerate(((1.675, 16, 18, 0.13), (1.635, 12, 26, 0.14), (1.595, 8, 34, 0.12))):
            blade = rounded("blade", (0.012, length, 0.045), (0.112 * k, -0.035, z), (drop, -10 * k, ang * k), cuts=1)
            nb.deform(blade, lambda v, L=length: Vector((v.x, v.y, v.z * (0.15 + 0.85 * (v.y + L / 2) / L))))
            add("Helmet", bevel(blade, 0.002), BRONZE if i == 1 else GUNMETAL, head)
    # Orelhas angulares com placa interna de bronze.
    for k in (1, -1):
        ear = spike("ear", 0.05, 0.115, (0.072 * k, -0.02, 1.765), (16, 14 * k, 0), sides=4, scale=(1.0, 0.55, 1.0), twist=45)
        add("Helmet", bevel(ear, 0.003), GUNMETAL, head)
        inner = spike("ear_inner", 0.03, 0.08, (0.074 * k, -0.004, 1.77), (16, 14 * k, 0), sides=4, scale=(1.0, 0.35, 1.0), twist=45)
        add("Helmet", inner, BRONZE_DARK, head)
    # Crista de bronze no alto e guarda da nuca.
    for i, (y, z, ang) in enumerate(((0.02, 1.80, -10), (-0.05, 1.795, 15), (-0.11, 1.765, 40))):
        fin = nb.wedge("crest", (0.014, 0.075, 0.04), (0, y, z), (ang, 0, 180), taper=0.8)
        add("Helmet", bevel(fin, 0.002), BRONZE, head)
    nape = rounded("nape", (0.21, 0.06, 0.08), (0, -0.115, 1.6), (28, 0, 0), cuts=2)
    nb.deform(nape, lambda v: Vector((v.x, v.y - 0.025 * (v.x / 0.105) ** 2, v.z)))
    add("Helmet", bevel(nape, 0.005), GRAPHITE, head)
    # Olhos (viseira) emissivos ciano: fendas inclinadas sobre a base do focinho.
    for k in (1, -1):
        eye = nb.box("eye", (0.05, 0.02, 0.012), (0.043 * k, 0.137, 1.71), (0, -20 * k, -18 * k))
        add("Visor", bevel(eye, 0.003), CYAN, head)


def chest_front(x, z):
    """Superfície da frente do peitoral (para encaixar peças sobre ela)."""
    zt = (z - 1.22) / 0.27
    half = 0.20 * (0.78 + 0.22 * zt)
    xn = max(-1.0, min(1.0, x / half))
    return 0.12 + 0.035 * (1 - xn * xn) * math.sin(math.pi * (0.3 + 0.6 * zt)) - 0.02 * (1 - zt)


def build_torso():
    chest = {"chest": 1.0}
    plate = rounded("chest_plate", (0.40, 0.15, 0.27), (0, 0.045, 1.355), cuts=2)

    def chest_shape(v):
        z = v.z + 1.355
        zt = (z - 1.22) / 0.27
        x = v.x * (0.78 + 0.22 * zt)
        y = v.y
        front = chest_front(x, z) - 0.045
        y = -0.075 + (v.y + 0.075) / 0.15 * (front + 0.075)
        return Vector((x, y, v.z))
    add("Torso", bevel(nb.deform(plate, chest_shape), 0.008, 2), GUNMETAL, chest)
    back = rounded("back_plate", (0.38, 0.13, 0.26), (0, -0.08, 1.36), cuts=2)
    nb.deform(back, lambda v: Vector((v.x * (0.82 + 0.18 * (v.z + 0.13) / 0.26), v.y - (0.02 * (1 - (v.x / 0.19) ** 2) if v.y < 0 else 0), v.z)))
    add("Torso", bevel(back, 0.008, 1), GRAPHITE, chest)
    # Peitorais: duas placas sobrepostas em V com friso de bronze.
    for k in (1, -1):
        pec = rounded("pec", (0.15, 0.025, 0.10), (0.085 * k, chest_front(0.085, 1.43) - 0.002, 1.43), (8, 0, -10 * k), cuts=1)
        nb.deform(pec, lambda v, k=k: Vector((v.x, v.y, v.z - 0.02 * (v.x * k + 0.075) / 0.15)))
        add("Torso", bevel(pec, 0.006, 1), GUNMETAL, chest)
        strip = nb.box("pec_trim", (0.14, 0.012, 0.012), (0.09 * k, chest_front(0.09, 1.385) + 0.01, 1.378), (8, 0, -10 * k - 0))
        strip.rotation_euler.y = math.radians(-8 * k)
        add("Torso", bevel(strip, 0.003), BRONZE, chest)
    # Gola alta em volta do pescoço e presilhas da capa.
    collar = nb.loft("collar", [(0, -0.01, 1.455), (0, -0.015, 1.53)], [(0.13, 0.11), (0.095, 0.085)], sides=12)
    add("Torso", bevel(collar, 0.004), GRAPHITE, chest)
    for k in (1, -1):
        clasp = nb.cylinder("clasp", 0.028, 0.02, (0.15 * k, -0.135, 1.47), (60, 0, 0), sides=8, bevel=0.004)
        add("Torso", clasp, BRONZE, chest)
    # Alojamento do núcleo (anel hexagonal de bronze) no centro do peito.
    yc = chest_front(0, 1.36)
    housing = nb.cylinder("core_housing", 0.064, 0.03, (0, yc + 0.006, 1.36), (90, 0, 0), sides=6, bevel=0.006)
    housing.rotation_euler.y = math.radians(30)
    add("Torso", housing, BRONZE, chest)
    for k in (1, -1):  # conduítes do núcleo para as laterais
        pipe = nb.loft("conduit", [(0.05 * k, yc + 0.012, 1.33), (0.11 * k, chest_front(0.11, 1.29) + 0.006, 1.29),
                                   (0.16 * k, chest_front(0.16, 1.27) - 0.01, 1.27)], [0.011, 0.011, 0.011], sides=6)
        add("Torso", pipe, BRONZE_DARK, chest)
    # Abdome em faixas (acompanha a coluna).
    for i, (w, z, wts) in enumerate(((0.27, 1.205, {"chest": 0.3, "spine": 0.7}), (0.25, 1.15, {"spine": 1.0}),
                                     (0.23, 1.095, {"spine": 0.6, "hips": 0.4}))):
        band = rounded("abs", (w, 0.21 - i * 0.01, 0.05), (0, 0.012, z), cuts=1)
        nb.deform(band, lambda v, w=w: Vector((v.x, v.y + (0.02 * (1 - (2 * v.x / w) ** 2) if v.y > 0 else 0), v.z)))
        add("Torso", bevel(band, 0.008, 1), GRAPHITE if i == 1 else GUNMETAL, wts)
    # Mochila de energia fina (não encosta na capa) com tubos de refrigeração.
    pack = rounded("backpack", (0.22, 0.05, 0.22), (0, -0.165, 1.33), cuts=1)
    add("Torso", bevel(pack, 0.008, 1), GRAPHITE, chest)
    for k in (1, -1):
        add("Torso", nb.cylinder("pack_tube", 0.018, 0.21, (0.085 * k, -0.18, 1.33), sides=8, bevel=0.003), BRONZE_DARK, chest)
        add("Visor", nb.box("pack_light", (0.012, 0.008, 0.13), (0.035 * k, -0.192, 1.33)), CYAN, chest)
    # Costelas laterais (respiros).
    for k in (1, -1):
        for j in range(3):
            vent = nb.box("vent", (0.02, 0.08, 0.012), (0.185 * k, 0.01, 1.30 + j * 0.03), (0, 0, 0))
            add("Torso", vent, GRAPHITE, chest)


def build_core():
    yc = chest_front(0, 1.36)
    lens = nb.cylinder("core", 0.046, 0.024, (0, yc + 0.02, 1.36), (90, 0, 0), sides=12, bevel=0.008, segments=2)
    add("Core", lens, (1.0, 1.0, 1.0, 1.0), {"chest": 1.0})
    for k in (1, -1):  # pequenas fendas que "alimentam" o peito
        slot = nb.box("core_slot", (0.05, 0.008, 0.008), (0.085 * k, chest_front(0.085, 1.36) + 0.002, 1.36))
        add("Core", slot, (1.0, 1.0, 1.0, 1.0), {"chest": 1.0})


def build_pauldron(k, s):
    group = f"Pauldron_{s}"
    w = {f"upper_arm.{s}": 0.6, f"shoulder.{s}": 0.4}
    shell = rounded("pauldron_shell", (0.22, 0.27, 0.14), (0.262 * k, 0.0, 1.478), (0, 24 * k, 0), cuts=2)
    spherize(shell, (0.11, 0.135, 0.07), 0.55)
    nb.deform(shell, lambda v: Vector((v.x, v.y, v.z + 0.025 * (1 - (v.y / 0.135) ** 2) * (1 if v.z > 0 else 0.3))))
    add(group, bevel(shell, 0.006, 2), GUNMETAL, w)
    for i, (x, z, ang, size) in enumerate(((0.315, 1.392, 36, (0.17, 0.245, 0.035)), (0.338, 1.338, 48, (0.14, 0.22, 0.03)))):
        lam = rounded("lamella", size, (x * k, 0.0, z), (0, ang * k, 0), cuts=1)
        nb.deform(lam, lambda v, sy=size[1]: Vector((v.x, v.y, v.z + 0.012 * (1 - (2 * v.y / sy) ** 2))))
        add(group, bevel(lam, 0.005), GRAPHITE if i == 0 else GUNMETAL, w)
    trim = rounded("pauldron_trim", (0.022, 0.278, 0.03), (0.358 * k, 0.0, 1.43), (0, 24 * k, 0), cuts=1)
    nb.deform(trim, lambda v: Vector((v.x, v.y, v.z + 0.02 * (1 - (v.y / 0.139) ** 2))))
    add(group, bevel(trim, 0.004), BRONZE, w)
    fin = nb.wedge("pauldron_fin", (0.022, 0.22, 0.05), (0.245 * k, 0.0, 1.565), (0, 24 * k, 0), taper=0.6)
    add(group, bevel(fin, 0.003), BRONZE_DARK, w)
    emblem = nb.cylinder("emblem", 0.035, 0.012, (0.352 * k, 0.0, 1.47), (0, 90 - 24, 0), sides=6, bevel=0.003)
    emblem.rotation_euler = Euler((0, math.radians((90 - 24) * k), 0))
    add(group, emblem, BRONZE, w)


def build_arms():
    for k, s in ((1, "R"), (-1, "L")):
        ua = BONE_SEGMENTS[f"upper_arm.{s}"]
        fa = BONE_SEGMENTS[f"forearm.{s}"]
        hd = BONE_SEGMENTS[f"hand.{s}"]
        bracer = nb.cylinder("bracer", 0.058, 0.13, (0, 0, 0), sides=8, bevel=0.006)
        place_along(bracer, ua[0], ua[1], 0.55)
        add("Arms", bracer, GUNMETAL, {f"upper_arm.{s}": 1.0})
        ring = nb.cylinder("bracer_ring", 0.061, 0.018, (0, 0, 0), sides=8)
        place_along(ring, ua[0], ua[1], 0.78)
        add("Arms", ring, BRONZE, {f"upper_arm.{s}": 1.0})
        elbow = rounded("elbow", (0.075, 0.06, 0.07), fa[0] + Vector((0.012 * k, -0.035, 0.0)), cuts=1)
        spherize(elbow, (0.037, 0.03, 0.035), 0.6)
        add("Arms", bevel(elbow, 0.004), GRAPHITE, {f"forearm.{s}": 0.6, f"upper_arm.{s}": 0.4})
        gaunt = nb.grid_box("gauntlet", (0.10, 0.105, 0.19), (0, 0, 0), cuts=1)
        nb.deform(gaunt, lambda v: Vector((v.x * (0.85 + 0.15 * (0.5 - v.z / 0.19)), v.y * (0.8 + 0.3 * (0.5 - v.z / 0.19)), v.z)))
        place_along(gaunt, fa[1], fa[0], 0.42)
        add("Arms", bevel(gaunt, 0.01, 1), GUNMETAL, {f"forearm.{s}": 1.0})
        cuff = nb.cylinder("cuff", 0.062, 0.022, (0, 0, 0), sides=8, bevel=0.003)
        place_along(cuff, fa[1], fa[0], 0.12)
        add("Arms", cuff, BRONZE, {f"forearm.{s}": 1.0})
        light = nb.box("gauntlet_light", (0.012, 0.012, 0.11), (0, 0, 0))
        place_along(light, fa[1], fa[0], 0.45)
        d = (fa[1] - fa[0]).normalized()
        light.location += Vector((0.054 * k, 0, 0)) - d * 0.0
        add("Visor", light, CYAN, {f"forearm.{s}": 1.0})
        # Punho fechado (agarra a empunhadura) com placa de nós dos dedos.
        grip = hd[0].lerp(hd[1], 0.55)
        fist = rounded("fist", (0.06, 0.09, 0.085), grip, cuts=1)
        add("Arms", bevel(fist, 0.014, 2), SUIT_PANEL, {f"hand.{s}": 1.0})
        knuckles = rounded("knuckles", (0.02, 0.085, 0.05), grip + Vector((0.033 * k, 0.0, -0.01)), cuts=1)
        add("Arms", bevel(knuckles, 0.005), GUNMETAL, {f"hand.{s}": 1.0})
        thumb = rounded("thumb", (0.03, 0.03, 0.05), grip + Vector((-0.012 * k, 0.05, 0.012)), (-25, 0, 0), cuts=0)
        add("Arms", bevel(thumb, 0.008), SUIT_PANEL, {f"hand.{s}": 1.0})


def build_belt():
    hips = {"hips": 1.0}
    band = nb.loft("belt", [(0, 0.0, 0.965), (0, 0.0, 1.03)], [(0.175, 0.135), (0.17, 0.13)], sides=14)
    add("Belt", bevel(band, 0.005), GRAPHITE, hips)
    buckle = rounded("buckle", (0.09, 0.025, 0.065), (0, 0.137, 0.998), cuts=1)
    add("Belt", bevel(buckle, 0.006, 2), BRONZE, hips)
    add("Visor", nb.box("buckle_light", (0.04, 0.008, 0.012), (0, 0.152, 0.998)), CYAN, hips)
    for k in (1, -1):
        pouch = rounded("pouch", (0.05, 0.07, 0.07), (0.16 * k, -0.07, 0.975), (0, 0, 25 * k), cuts=1)
        add("Belt", bevel(pouch, 0.008), SUIT_PANEL, hips)
    add("Belt", bevel(rounded("back_pouch", (0.13, 0.045, 0.065), (0, -0.142, 0.985), cuts=1), 0.008), SUIT_PANEL, hips)
    cod = nb.wedge("codpiece", (0.11, 0.03, 0.12), (0, 0.118, 0.905), (180, 0, 0), taper=0.3)
    add("Belt", bevel(cod, 0.006), GUNMETAL, hips)


def build_legs():
    for k, s in ((1, "R"), (-1, "L")):
        thigh = {f"thigh.{s}": 1.0}
        shin = {f"shin.{s}": 1.0}
        tasset = rounded("tasset", (0.035, 0.15, 0.17), (0.195 * k, 0.0, 0.89), (0, -9 * k, 0), cuts=1)
        nb.deform(tasset, lambda v: Vector((v.x + 0.012 * k * (1 - (v.y / 0.075) ** 2), v.y, v.z)))
        add("Legs", bevel(tasset, 0.006), GUNMETAL, {f"thigh.{s}": 0.5, "hips": 0.5})
        front = rounded("tasset_front", (0.10, 0.03, 0.12), (0.095 * k, 0.12, 0.88), (-12, 0, 0), cuts=1)
        add("Legs", bevel(front, 0.006), GRAPHITE, {f"thigh.{s}": 0.6, "hips": 0.4})
        tp = rounded("thigh_plate", (0.13, 0.06, 0.23), (0.113 * k, 0.06, 0.70), (2, 0, 0), cuts=1)
        nb.deform(tp, lambda v: Vector((v.x, v.y + (0.012 * (1 - (v.x / 0.065) ** 2) if v.y > 0 else 0), v.z)))
        add("Legs", bevel(tp, 0.008, 1), GUNMETAL, thigh)
        outer = rounded("thigh_outer", (0.03, 0.12, 0.2), (0.178 * k, 0.0, 0.73), cuts=1)
        add("Legs", bevel(outer, 0.006), GRAPHITE, thigh)
        knee = rounded("knee", (0.10, 0.07, 0.10), (0.118 * k, 0.07, 0.51), cuts=1)
        spherize(knee, (0.05, 0.035, 0.05), 0.55)
        add("Legs", bevel(knee, 0.004), GUNMETAL, {f"shin.{s}": 0.7, f"thigh.{s}": 0.3})
        add("Legs", nb.cylinder("knee_stud", 0.022, 0.012, (0.118 * k, 0.108, 0.51), (90, 0, 0), sides=6, bevel=0.002), BRONZE, shin)
        sg = rounded("shin_guard", (0.11, 0.06, 0.31), (0.12 * k, 0.045, 0.28), (-3, 0, 0), cuts=1)
        nb.deform(sg, lambda v: Vector((v.x * (0.85 + 0.15 * (v.z + 0.155) / 0.31), v.y + (0.015 * (1 - (v.x / 0.055) ** 2) if v.y > 0 else 0), v.z)))
        add("Legs", bevel(sg, 0.008, 1), GUNMETAL, shin)
        calf = rounded("calf", (0.10, 0.05, 0.22), (0.12 * k, -0.06, 0.31), cuts=1)
        add("Legs", bevel(calf, 0.007), GRAPHITE, shin)
        add("Visor", nb.box("shin_light", (0.012, 0.01, 0.13), (0.12 * k, 0.082, 0.31), (-3, 0, 0)), CYAN, shin)
        cuff = nb.cylinder("ankle", 0.062, 0.06, (0.12 * k, -0.01, 0.12), sides=8, bevel=0.004)
        add("Legs", cuff, BRONZE_DARK, shin)
        boot = rounded("boot", (0.11, 0.24, 0.085), (0.12 * k, 0.035, 0.0425), cuts=1)
        nb.deform(boot, lambda v: Vector((v.x, v.y, v.z * (1 - 0.35 * max(0.0, v.y / 0.12)) - 0.015 * max(0.0, v.y / 0.12) * (1 if v.z > 0 else 0))))
        add("Legs", bevel(boot, 0.01, 2), GRAPHITE, {f"foot.{s}": 0.85, f"shin.{s}": 0.15})
        toe = rounded("toe_cap", (0.105, 0.06, 0.04), (0.12 * k, 0.135, 0.032), (-15, 0, 0), cuts=1)
        add("Legs", bevel(toe, 0.008), GUNMETAL, {f"foot.{s}": 1.0})
        sole = nb.box("sole", (0.115, 0.25, 0.02), (0.12 * k, 0.035, 0.01))
        add("Legs", bevel(sole, 0.004), BRONZE_DARK, {f"foot.{s}": 0.85, f"shin.{s}": 0.15})


def build_undersuit():
    torso = nb.loft("suit_torso", [(0, 0, 0.90), (0, 0, 1.0), (0, 0.005, 1.10), (0, 0, 1.22), (0, 0, 1.35), (0, -0.01, 1.47)],
                    [(0.155, 0.11), (0.15, 0.105), (0.135, 0.10), (0.15, 0.11), (0.165, 0.115), (0.12, 0.09)], sides=10)
    add("Undersuit", torso, SUIT, ["hips", "spine", "chest"])
    neck = nb.loft("suit_neck", [(0, -0.005, 1.44), (0, 0.0, 1.52), (0, 0.01, 1.62)], [0.058, 0.056, 0.055], sides=8)
    add("Undersuit", neck, SUIT, ["chest", "neck", "head"])
    for k, s in ((1, "R"), (-1, "L")):
        sh = BONE_SEGMENTS[f"upper_arm.{s}"]
        fa = BONE_SEGMENTS[f"forearm.{s}"]
        pts = [Vector((0.15 * k, 0, 1.43)), sh[0], sh[0].lerp(sh[1], 0.5), sh[0].lerp(sh[1], 0.86), sh[1],
               fa[0].lerp(fa[1], 0.14), fa[0].lerp(fa[1], 0.5), fa[1]]
        radii = [0.06, 0.058, 0.05, 0.045, 0.045, 0.043, 0.04, 0.034]
        arm = nb.loft("suit_arm", pts, radii, sides=8)
        add("Undersuit", arm, SUIT, [f"shoulder.{s}", f"upper_arm.{s}", f"forearm.{s}", f"hand.{s}"])
        th = BONE_SEGMENTS[f"thigh.{s}"]
        sn = BONE_SEGMENTS[f"shin.{s}"]
        pts = [th[0] + Vector((0, 0, 0.04)), th[0].lerp(th[1], 0.4), th[0].lerp(th[1], 0.86), th[1],
               sn[0].lerp(sn[1], 0.14), sn[0].lerp(sn[1], 0.55), sn[1] + Vector((0, 0, 0.02))]
        radii = [0.09, 0.08, 0.065, 0.062, 0.058, 0.052, 0.048]
        leg = nb.loft("suit_leg", pts, radii, sides=8)
        add("Undersuit", leg, SUIT, ["hips", f"thigh.{s}", f"shin.{s}", f"foot.{s}"])


def build_cape():
    cols, rows = 8, 12
    bm = bmesh.new()
    grid = []
    for j in range(rows + 1):
        s = j / rows
        line = []
        for i in range(cols + 1):
            u = -1.0 + 2.0 * i / cols
            p = cape_point(u, s)
            if j == rows:  # barra em ponta: o centro desce mais
                p.z -= 0.07 * (1 - abs(u))
            line.append(bm.verts.new(p))
        grid.append(line)
    for j in range(rows):
        for i in range(cols):
            bm.faces.new((grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]))
    obj = nb.mesh_object("cape", bm)
    # Cores: barra de bronze, borda lateral e corpo ameixa.
    mesh = obj.data
    attr = mesh.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    mesh.color_attributes.active_color = attr
    for poly in mesh.polygons:
        j, i = divmod(poly.index, cols)
        hem = j == rows - 1 or i in (0, cols - 1)
        for li in poly.loop_indices:
            attr.data[li].color = CAPE_HEM if hem else CAPE
    # Pesos: colunas L/C/R (largura) × elos 1..4 (altura); topo preso no peito.
    names = {"L": -1.0, "C": 0.0, "R": 1.0}
    links = len(CAPE_ROWS) - 1
    groups = {}
    for v in mesh.vertices:
        j, i = divmod(v.index, cols + 1)
        u = -1.0 + 2.0 * i / cols
        t = j / rows * links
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
                if w <= 1e-4:
                    continue
                name = "chest" if link == "chest" else f"cape.{col}.{link}"
                weights[name] = weights.get(name, 0.0) + w
        top = sorted(weights.items(), key=lambda kv: -kv[1])[:4]
        total = sum(w for _, w in top)
        for name, w in top:
            if name not in groups:
                groups[name] = obj.vertex_groups.new(name=name)
            groups[name].add([v.index], w / total, "REPLACE")
    del names
    PARTS.setdefault("Cape", []).append(obj)


# --- Montagem ---------------------------------------------------------------------
MESH_MATERIALS = {
    "Helmet": "protagonist_helmet", "Visor": "protagonist_visor", "Torso": "protagonist_torso",
    "Core": "protagonist_core", "Pauldron_L": "protagonist_pauldron", "Pauldron_R": "protagonist_pauldron",
    "Arms": "protagonist_arms", "Legs": "protagonist_legs", "Belt": "protagonist_belt",
    "Undersuit": "protagonist_undersuit", "Cape": "protagonist_cape",
}


def blender_material(name):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    return mat


def assemble(armature):
    report = {}
    for group, objs in PARTS.items():
        obj = nb.join(group, objs)
        nb.finish(obj, smooth_angle=60.0 if group in ("Undersuit", "Cape") else 38.0)
        obj.data.materials.clear()
        obj.data.materials.append(blender_material(MESH_MATERIALS[group]))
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


def hold_gun(arm, grip, pitch=0.0, yaw=0.0, roll=0.0, support=0.27, support_drop=0.02, left=True):
    """Mão direita na empunhadura (weapon.R em `grip`, cano para a frente) e a esquerda no guarda-mão."""
    gun = gun_basis(pitch, yaw, roll)
    hand = pb(arm, "hand.R")
    rel = hand.bone.matrix_local.inverted() @ pb(arm, "weapon.R").bone.matrix_local
    hand_rot = gun @ rel.to_3x3().inverted()
    wrist = Vector(grip) - hand_rot @ rel.translation
    ik_arm(arm, "R", wrist, Vector(grip) + Vector((0.45, -0.25, -0.35)))
    set_world_rotation(arm, "hand.R", hand_rot)
    if not left:
        return
    up, back = gun.col[1], gun.col[2]
    target = Vector(grip) - back * support - up * support_drop
    right = gun.col[0]
    fingers = (-back * 0.35 + right * 0.75 + up * 0.2).normalized()
    lrot = _basis_from_y(fingers, -back)  # polegar para a frente, palma para cima
    l_hand = pb(arm, "hand.L")
    wrist_l = target - lrot @ Vector((0, l_hand.bone.length * 0.55, 0)) - up * 0.03
    ik_arm(arm, "L", wrist_l, target + Vector((-0.5, -0.2, -0.4)))
    set_world_rotation(arm, "hand.L", lrot)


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
    ready_torso(arm, 22, -6, 1.0 * b)
    update()
    hold_gun(arm, (0.13, 0.30, 1.13 + 0.004 * b), pitch=-28 + 1.0 * b, yaw=4)
    cape_pose(arm, 3.0, 1.5, p)


def pose_aim(arm, t, f):
    p = 2 * math.pi * t
    b = math.sin(p)
    legs_stand(arm, 8.0, 6.0)
    ready_torso(arm, 30, -3, 0.6 * b)
    rot(arm, "head", 6, 0, 22)
    update()
    hold_gun(arm, (0.13, 0.30, 1.30 + 0.002 * b), pitch=0.4 * b, yaw=0, support=0.25, support_drop=0.0)
    cape_pose(arm, 3.0, 1.0, p)


def pose_shoot(arm, t, f):
    k = t / 0.2 if t < 0.2 else (1.0 - (t - 0.2) / 0.8) ** 2  # coice rápido, volta suave
    ready_torso(arm, 30, -3 + 3.0 * k, hip_share=0.0)
    rot(arm, "head", 6 - 2 * k, 0, 22)
    update()
    hold_gun(arm, (0.13, 0.30 - 0.035 * k, 1.30 + 0.012 * k), pitch=7.0 * k, yaw=0, support=0.25, support_drop=0.0)


def pose_reload(arm, t, f):
    # 0–0,2 inclina a arma; 0,2–0,45 mão esquerda à cintura (carga nova); 0,45–0,7 encaixa;
    # 0,7–1 volta ao guarda-mão.
    ready_torso(arm, 24, -6, hip_share=0.0)
    tilt = math.sin(math.pi * min(1.0, t / 1.0)) * 28
    pitch = -12 * math.sin(math.pi * t)
    update()
    grip = Vector((0.12, 0.28, 1.17))
    hold_gun(arm, grip, pitch=pitch, yaw=6, roll=tilt, left=False)
    gun = gun_basis(pitch, 6, tilt)
    up, back = gun.col[1], gun.col[2]
    foregrip = grip - back * 0.25 - up * 0.02
    magwell = grip - back * 0.09 - up * 0.10
    belt = Vector((-0.17, 0.06, 1.0))

    def smooth(a, b, x):
        x = max(0.0, min(1.0, (x - a) / (b - a)))
        return x * x * (3 - 2 * x)
    if t < 0.45:
        target = foregrip.lerp(magwell, smooth(0.0, 0.15, t)).lerp(belt, smooth(0.15, 0.4, t))
    elif t < 0.75:
        target = belt.lerp(magwell, smooth(0.45, 0.65, t))
    else:
        target = magwell.lerp(foregrip, smooth(0.75, 0.95, t))
    hand_at(arm, "L", target - Vector((0, 0.03, -0.05)), target + Vector((-0.5, -0.2, -0.4)),
            fingers=(0.4, 0.5, -0.2) if 0.15 < t < 0.75 else (0.7, 0.4, 0.0), palm=up)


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
    ready_torso(arm, 18, -6)
    rot(arm, "spine", -3, 0, 4 * math.sin(p))
    update()
    hold_gun(arm, (0.13, 0.30, 1.13 + 0.01 * math.cos(2 * p)), pitch=-26, yaw=4)
    cape_pose(arm, 9.0, 4.0, 2 * p, spread=3.0)


def pose_run(arm, t, f):
    p = 2 * math.pi * t
    walk_legs(arm, p, amp=36.0, knee=80.0, bob=0.04)
    rot(arm, "spine", -9, 0, 6 * math.sin(p))
    rot(arm, "chest", -5, 0, 4 * math.sin(p))
    rot(arm, "head", 12, 0, -6 * math.sin(p))
    update()
    hold_gun(arm, (0.11, 0.30, 1.20 + 0.02 * math.cos(2 * p)), pitch=-18, yaw=8, roll=-10)
    cape_pose(arm, 28.0, 8.0, 2 * p, spread=6.0)


def pose_jump(arm, t, f):
    crouch = math.sin(math.pi * min(1.0, t / 0.45)) if t < 0.45 else 0.0
    extend = max(0.0, math.sin(math.pi * (t - 0.35) / 0.65)) if t > 0.35 else 0.0
    for s, k in (("R", 1), ("L", -1)):
        rot(arm, f"thigh.{s}", 38 * crouch + (12 * extend if s == "R" else -6 * extend), -3 * k, 0)
        rot(arm, f"shin.{s}", -72 * crouch - (30 * extend if s == "R" else 8 * extend), 0, 0)
        rot(arm, f"foot.{s}", 34 * crouch - 20 * extend, 0, 0)
    move(arm, "hips", (0, -0.02 * crouch, -0.16 * crouch + 0.03 * extend))
    ready_torso(arm, 18, -10 * crouch - 4)
    update()
    hold_gun(arm, (0.13, 0.30, 1.15 - 0.10 * crouch + 0.03 * extend), pitch=-24, yaw=4)
    cape_pose(arm, 6 + 18 * extend, 4 * extend, 6 * t)


def pose_air(arm, t, f):
    p = 2 * math.pi * t
    rot(arm, "thigh.R", 34 + 4 * math.sin(p), -4, 0)
    rot(arm, "shin.R", -50 - 4 * math.sin(p), 0, 0)
    rot(arm, "foot.R", 10, 0, 0)
    rot(arm, "thigh.L", 10 - 4 * math.sin(p), 5, 0)
    rot(arm, "shin.L", -32, 0, 0)
    rot(arm, "foot.L", 12, 0, 0)
    ready_torso(arm, 18, -6)
    update()
    hold_gun(arm, (0.13, 0.30, 1.17 + 0.008 * math.sin(p)), pitch=-20, yaw=4)
    cape_pose(arm, 30.0, 7.0, p, spread=8.0)


def pose_fall(arm, t, f):
    p = 2 * math.pi * t
    rot(arm, "thigh.R", 16 + 6 * math.sin(p), -6, 0)
    rot(arm, "shin.R", -22 - 5 * math.sin(p), 0, 0)
    rot(arm, "thigh.L", -4 - 6 * math.sin(p), 6, 0)
    rot(arm, "shin.L", -16, 0, 0)
    rot(arm, "foot.R", -8, 0, 0)
    rot(arm, "foot.L", -8, 0, 0)
    ready_torso(arm, 14, 2)
    rot(arm, "head", -8, 0, 6)
    update()
    hold_gun(arm, (0.15, 0.30, 1.24 + 0.01 * math.sin(p)), pitch=-10, yaw=4)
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


# --- Texturas procedurais (originais do NOVA, 512 px, repetíveis) -----------------
def _png(path, rgb):
    h, w, _ = rgb.shape
    raw = b"".join(b"\x00" + rgb[y].astype(np.uint8).tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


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


def build_textures(size=512):
    TEXTURES.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(2402)
    low = _noise(rng, size, 1.6)
    fine = _noise(rng, size, 0.6)
    scratches = np.zeros((size, size))
    for _ in range(260):  # riscos curtos (desgaste), com volta pelas bordas
        x, y = rng.integers(0, size, 2)
        ang = rng.uniform(0, math.pi)
        length = rng.integers(8, 48)
        for s in range(length):
            xi = int(x + math.cos(ang) * s) % size
            yi = int(y + math.sin(ang) * s) % size
            scratches[yi, xi] = 1.0
    # Metal liso com riscos finos (o relevo grande vem da geometria, não do mapa normal).
    height = 0.04 * low + 0.05 * fine - 0.6 * scratches
    _png(TEXTURES / "armor_normal.png", _normal_from_height(height, 1.0))
    rough = np.clip(0.82 + 0.12 * low + 0.05 * fine - 0.35 * scratches, 0.45, 1.0)
    ao = np.clip(1.0 - 0.25 * scratches - 0.04 * np.clip(-low, 0, 3), 0.6, 1.0)
    _png(TEXTURES / "armor_orm.png", np.stack([ao, rough, np.ones_like(ao)], axis=-1) * 255.0)
    grime = np.clip(0.93 + 0.05 * low + 0.025 * fine + 0.12 * scratches, 0.75, 1.0)
    _png(TEXTURES / "armor_albedo.png", np.stack([grime] * 3, axis=-1) * 255.0)
    # Tecido: trama (período de 8 px, divide 512) + fibras.
    yy, xx = np.mgrid[0:size, 0:size]
    warp = np.sin(2 * np.pi * xx / 8.0) * (np.sin(2 * np.pi * yy / 16.0) > 0)
    weft = np.sin(2 * np.pi * yy / 8.0) * (np.sin(2 * np.pi * yy / 16.0) <= 0)
    weave = 0.5 * np.abs(warp) + 0.5 * np.abs(weft) + 0.15 * fine
    _png(TEXTURES / "fabric_normal.png", _normal_from_height(weave, 0.9))
    frough = np.clip(0.9 + 0.06 * fine - 0.05 * weave, 0.75, 1.0)
    fao = np.clip(0.92 + 0.08 * weave, 0.8, 1.0)
    _png(TEXTURES / "fabric_orm.png", np.stack([fao, frough, np.zeros_like(fao)], axis=-1) * 255.0)
    for name in ("armor_normal", "armor_orm", "armor_albedo", "fabric_normal", "fabric_orm"):
        _texture_import(TEXTURES / f"{name}.png", normal=name.endswith("normal"))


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
MATERIAL_SPECS = {
    # nome: (conjunto de textura, metálico, rugosidade, escala UV, extras)
    "protagonist_helmet": ("armor", 1.0, 0.40, 3.0, {}),
    "protagonist_torso": ("armor", 1.0, 0.48, 3.0, {}),
    "protagonist_pauldron": ("armor", 1.0, 0.36, 3.0, {}),
    "protagonist_arms": ("armor", 1.0, 0.52, 3.0, {}),
    "protagonist_legs": ("armor", 1.0, 0.55, 3.0, {}),
    "protagonist_belt": ("armor", 0.75, 0.62, 3.0, {}),
    "protagonist_undersuit": ("fabric", 0.0, 0.85, 6.0, {}),
    "protagonist_cape": ("fabric", 0.0, 0.92, 4.0, {"cull_mode": "2"}),
    "protagonist_visor": (None, 0.0, 0.3, 1.0, {"emission": (0.25, 0.95, 1.0), "energy": 3.5}),
    "protagonist_core": (None, 0.0, 0.2, 1.0, {"emission": (0.45, 0.98, 1.0), "energy": 4.0}),  # teto de test_visuals
}


def write_materials():
    MATERIALS.mkdir(parents=True, exist_ok=True)
    for name, (tex, metal, rough, uv, extra) in MATERIAL_SPECS.items():
        lines = []
        ext = []
        if tex:
            files = {"armor": ("armor_albedo", "armor_normal", "armor_orm"),
                     "fabric": (None, "fabric_normal", "fabric_orm")}[tex]
            for i, f in enumerate(files):
                if f:
                    ext.append(f'[ext_resource type="Texture2D" path="res://assets/textures/protagonist/{f}.png" id="{i + 1}_{f}"]')
        head = f'[gd_resource type="StandardMaterial3D" load_steps={len(ext) + 1} format=3]\n\n'
        body = ["[resource]", f'resource_name = "{name}"']
        if "emission" in extra:
            r, g, b = extra["emission"]
            body += [f"albedo_color = Color({r}, {g}, {b}, 1)", "vertex_color_use_as_albedo = true", "vertex_color_is_srgb = true",
                     f"roughness = {rough}", "emission_enabled = true", f"emission = Color({r}, {g}, {b}, 1)",
                     f"emission_energy_multiplier = {extra['energy']}"]
        else:
            body += ["albedo_color = Color(1, 1, 1, 1)", "vertex_color_use_as_albedo = true", "vertex_color_is_srgb = true",
                     f"metallic = {metal}", f"roughness = {rough}"]
            albedo, normal, orm = files
            if albedo:
                body.append(f'albedo_texture = ExtResource("1_{albedo}")')
            body += [f'metallic_texture = ExtResource("3_{orm}")', "metallic_texture_channel = 2",
                     f'roughness_texture = ExtResource("3_{orm}")', "roughness_texture_channel = 1",
                     "normal_enabled = true", f'normal_texture = ExtResource("2_{normal}")', "normal_scale = 0.6",
                     "ao_enabled = true", f'ao_texture = ExtResource("3_{orm}")', "ao_texture_channel = 0",
                     f"uv1_scale = Vector3({uv}, {uv}, {uv})", "texture_filter = 5"]
            if "cull_mode" in extra:
                body.append(f"cull_mode = {extra['cull_mode']}")
        lines = head + "\n".join(ext) + ("\n\n" if ext else "") + "\n".join(body) + "\n"
        (MATERIALS / f"{name}.tres").write_text(lines)


GLB_IMPORT = """[remap]

importer="scene"
importer_version=1
type="PackedScene"

[deps]

source_file="res://assets/models/characters/nova_protagonist.glb"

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


def write_glb_import():
    """Materiais do GLB ligados aos .tres externos. Os ciclos (LOOPS) são marcados pelo
    CharacterVisual: pôr as animações aqui faz o Godot expandir o .import para ~700 KB."""
    mats = ",\n".join(
        f'"{m}": {{\n"use_external/enabled": true,\n"use_external/path": "res://assets/materials/{m}.tres"\n}}'
        for m in sorted(set(MESH_MATERIALS.values())))
    sub = "{\n\"materials\": {\n" + mats + "\n}\n}"
    GLB.with_name(GLB.name + ".import").write_text(GLB_IMPORT.replace("@SUB@", sub))


# --- Principal ----------------------------------------------------------------------
def build():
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
    build_textures()
    write_materials()
    write_glb_import()
    total = sum(report.values())
    for name, tris in sorted(report.items()):
        print(f"  {name:12s} {tris:6d} triângulos")
    print(f"PROTAGONISTA {total} triângulos, {len(report)} malhas, {len(armature.data.bones)} ossos, "
          f"{len(ANIMATIONS)} animações -> {GLB.relative_to(ROOT)}")
    return report


if __name__ == "__main__":
    build()
