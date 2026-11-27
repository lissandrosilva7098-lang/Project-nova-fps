"""Protagonista do NOVA (v3, Fase 3) — rosto humano à mostra, armadura branca-acinzentada
em camadas com desgaste, ombreiras vermelhas, traje preto, capuz/cachecol escuro e capa
longa escura com a barra vermelha rasgada.

Modelo do Projeto NOVA gerado por script no Blender (headless), a partir da referência
principal do dono `docs/referencias/imagens/ref4_protagonista_rosto.jpg` (a ref. 2/3 fica
para as cores e a capa). A v2 (capacete fechado com orelhas, placas em blocos) foi
substituída por pedido do dono ("meio robotizada").

Base humana: malha MakeHuman hm08 + alvos oficiais, CC0 1.0 (só DADOS, ver
`tools/blender/data/makehuman/LEIA-ME.md` e `ASSET_CREDITS.md`); `nova_human.py` lê e molda
a malha (homem jovem musculoso, mandíbula marcada). Aqui ela vira: cabeça (pele PBR, olhos
com íris), macacão e luvas; as placas da armadura são superfícies projetadas no corpo
(raio a partir do eixo do osso até a pele), com chanfros, camadas e bordas gastas.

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
  - pés na origem, altura ~1,85 m com o cabelo, sem escala no nó do Godot;
  - malhas Helmet (= cabeça à mostra: o espaço "capacete" do loadout), Hair, Hood,
    Torso, Pauldron_L, Pauldron_R, Arms, Legs, Belt, Undersuit, Cape, Core (frisos
    vermelhos luminosos), um material por peça;
  - 32 ossos com os nomes da Fase 02.4: hand.R, hand.L, weapon.R (filho de hand.R; no
    Godot +Y = cima da arma, -Z = cano), capa cape.L/C/R.1..4. As posições dos ossos
    vêm das juntas do MakeHuman (a pele deforma onde o corpo dobra).
"""
import math
import struct
import sys
import zlib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import nova_bpy as nb  # noqa: E402
import nova_face as nf  # noqa: E402
import nova_human as nh  # noqa: E402
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Euler, Matrix, Quaternion, Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
GLB = ROOT / "assets/models/characters/nova_protagonist.glb"
MATERIALS = ROOT / "assets/materials"
TEXTURES = ROOT / "assets/textures/protagonist"
TEXTURES_HD = TEXTURES / "hd"
FPS = 30

# --- Paleta (ref. 4) ---------------------------------------------------------------
# Valores como gravados na cor por vértice; no Godot os materiais usam
# vertex_color_is_srgb = true (lidos como sRGB) e multiplicam pela textura de desgaste.
WHITE = (0.93, 0.93, 0.94, 1.0)      # placas branco-acinzentadas (tinta gasta)
WHITE_2 = (0.72, 0.725, 0.75, 1.0)    # cinza-claro (placas secundárias)
DARK = (0.16, 0.16, 0.175, 1.0)       # placas pretas (abdômen, cotovelos, panturrilha)
GREY = (0.33, 0.33, 0.35, 1.0)        # metal escuro: juntas, fivelas
SUIT = (0.13, 0.13, 0.14, 1.0)        # traje preto texturizado
GLOVE = (0.15, 0.15, 0.16, 1.0)
RED = (0.86, 0.09, 0.11, 1.0)         # vermelho NOVA (ombreiras, joelhos, canelas)
RED_DARK = (0.42, 0.05, 0.06, 1.0)
SOLE = (0.07, 0.07, 0.075, 1.0)
LEATHER = (0.30, 0.21, 0.15, 1.0)     # cinto e bolsas (couro marrom-escuro)
BRASS = (0.62, 0.50, 0.30, 1.0)       # fivelas e rebites
CLOTH = (1.0, 1.0, 1.0, 1.0)          # capa/pele/cabelo: a cor vem da textura própria
HOOD = (0.17, 0.165, 0.17, 1.0)       # capuz/cachecol (tecido grosso escuro)
LIGHT_RED = (1.0, 0.30, 0.26, 1.0)    # frisos luminosos (malha Core)

# Mãos na Vórtice Nêmesis (espaço do modelo no Godot: x direita, y cima, -z cano).
# GRIP_LEFT é a GripLeft de weapons/models/nemesis_vortex_model.tscn (palma sob o trilho).
GRIP_RIGHT_G = Vector((0.0, -0.105, 0.066))
GRIP_LEFT_G = Vector((0.0, -0.022, -0.30))

# --- Esqueleto ----------------------------------------------------------------------
# Corpo: topo da cabeça (sem cabelo) a 1,80 m, planta do pé a SOLE_HEIGHT (sola da bota).
HEAD_TOP = 1.80
SOLE_HEIGHT = 0.035
# Capa: (z, y no centro) dos nós da cadeia, de cima para baixo. O y é recalculado pelas
# costas reais do corpo em fit_cape_rows() (a capa fica atrás das placas e do capuz).
CAPE_ROWS = [  # v3.1: até perto do chão (ref. 4)
    (1.45, -0.20), (1.12, -0.255), (0.79, -0.28), (0.46, -0.30), (0.13, -0.315)]
CAPE_HALF_WIDTH = (0.24, 0.41)  # meia largura no topo e na barra
CAPE_WRAP = 0.13                 # as laterais avançam (a capa abraça o corpo)
# Pose de descanso (direções no mundo) para onde os braços/pernas da pose A do
# MakeHuman são levados antes de virar o descanso do esqueleto.
REST_DIRECTIONS = {
    "upper_arm": (0.17, -0.01, -1.0), "forearm": (0.09, 0.16, -1.0), "hand": (0.05, 0.10, -1.0),
    "thigh": (0.045, 0.03, -1.0), "shin": (0.0, -0.04, -1.0), "foot": (0.08, 1.0, -0.45)}
# Dedos (ossos temporários, só para fechar as luvas): flexão (graus) por falange.
FINGER_CURL = {"R": (64, 88, 58), "L": (48, 66, 44)}
THUMB_CURL = {"R": (18, 26, 34), "L": (14, 20, 26)}
HUMAN: dict = {}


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


def human_bone_specs(J):
    """Ossos na pose A do MakeHuman (cabeça/cauda nas juntas) + dedos temporários."""
    neck_base = Vector((0.0, J["neck"].y - 0.012, 1.50))
    bones = [
        ("hips", J["pelvis"], J["spine-3"], None),
        ("spine", J["spine-3"], J["spine-1"], "hips"),
        ("chest", J["spine-1"], neck_base + Vector((0, 0.004, 0)), "spine"),
        ("neck", neck_base, J["head"], "chest"),
        ("head", J["head"], Vector((0.0, J["head"].y, J["head-2"].z)), "neck"),
    ]
    for s, m in (("R", "r"), ("L", "l")):
        bones += [
            (f"shoulder.{s}", J[f"{m}-clavicle"], J[f"{m}-shoulder"], "chest"),
            (f"upper_arm.{s}", J[f"{m}-shoulder"], J[f"{m}-elbow"], f"shoulder.{s}"),
            (f"forearm.{s}", J[f"{m}-elbow"], J[f"{m}-hand"], f"upper_arm.{s}"),
            (f"hand.{s}", J[f"{m}-hand"], J[f"{m}-finger-3-1"], f"forearm.{s}"),
            (f"thigh.{s}", J[f"{m}-upper-leg"], J[f"{m}-knee"], "hips"),
            (f"shin.{s}", J[f"{m}-knee"], J[f"{m}-ankle"], f"thigh.{s}"),
            (f"foot.{s}", J[f"{m}-ankle"], J[f"{m}-foot-1"] + Vector((0, 0.02, 0.01)), f"shin.{s}"),
        ]
        for f in range(1, 6):
            pts = [J[f"{m}-finger-{f}-{i}"] for i in range(1, 5)]
            pts.append(pts[3] + (pts[3] - pts[2]) * 0.8)
            parent = f"hand.{s}"
            for i in range(4):
                bones.append((f"tmp_f{f}{i}.{s}", pts[i], pts[i + 1], parent))
                parent = f"tmp_f{f}{i}.{s}"
    return bones


def _flex(arm, name, degrees, toward):
    """Dobra o osso (pose) girando a ponta em direção a `toward` (mundo, no descanso)."""
    bone = arm.pose.bones[name]
    R = bone.bone.matrix_local.to_3x3()
    axis = R.col[1].normalized().cross(Vector(toward)).normalized()
    bone.rotation_quaternion = Quaternion(R.inverted() @ axis, math.radians(degrees))


def _point_pose(arm, name, direction):
    bone = arm.pose.bones[name]
    m = bone.matrix.copy()
    head = m.translation.copy()
    q = m.to_3x3().col[1].normalized().rotation_difference(Vector(direction).normalized())
    bone.matrix = Matrix.Translation(head) @ (q.to_matrix() @ m.to_3x3()).to_4x4()
    bpy.context.view_layer.update()


def build_armature():
    """Esqueleto do contrato ajustado ao corpo humano: liga a malha na pose A (pesos de
    calor do Blender), leva braços/pernas à pose de descanso, fecha as luvas e assa tudo
    como o novo descanso. Os dedos temporários somem (o peso vai para hand.*)."""
    h = nh.human(HEAD_TOP, SOLE_HEIGHT)
    J = {k: Vector(v) for k, v in h["joints"].items()}
    HUMAN.update(h=h, J=J)
    arm = bpy.data.armatures.new("NovaRig")
    obj = bpy.data.objects.new("Armature", arm)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for name, head, tail, parent in human_bone_specs(J):
        eb = arm.edit_bones.new(name)
        eb.head, eb.tail, eb.roll = head, tail, 0.0
        if parent:
            eb.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    body = nh.body_object(h, "MHBody")
    missing = nh.heat_bind(body, obj)
    if missing:
        print("AVISO: ossos sem peso de calor:", missing)
    for bone in obj.pose.bones:
        bone.rotation_mode = "QUATERNION"
    for s, k in (("R", 1), ("L", -1)):
        for part in ("upper_arm", "forearm", "hand", "thigh", "shin", "foot"):
            x, y, z = REST_DIRECTIONS[part]
            _point_pose(obj, f"{part}.{s}", (x * k, y, z))
    for s in ("R", "L"):
        m = s.lower()
        for f in range(2, 6):
            for i in range(3):
                _flex(obj, f"tmp_f{f}{i}.{s}", FINGER_CURL[s][i], (0, 0, -1))  # palma para -Z na pose A
        centre = (J[f"{m}-finger-3-2"] + J[f"{m}-finger-2-1"]) * 0.5 + Vector((0, 0, -0.03))
        for i in range(3):
            bone = obj.pose.bones[f"tmp_f1{i + 1}.{s}"]
            _flex(obj, bone.name, THUMB_CURL[s][i], (centre - bone.bone.head_local).normalized())
    bpy.context.view_layer.update()
    nh.apply_pose_as_rest(obj, [body])
    temp = [b.name for b in arm.bones if b.name.startswith("tmp_")]
    fists = {}
    for s in ("R", "L"):
        rings = [arm.bones[f"tmp_f{f}{i}.{s}"].head_local.copy() for f in range(2, 6) for i in range(4)]
        rings += [arm.bones[f"tmp_f{f}3.{s}"].tail_local.copy() for f in range(2, 6)]
        fists[s] = sum(rings, Vector()) / len(rings)
        nh.merge_groups(body, [n for n in temp if n.endswith(s)], f"hand.{s}")
    HUMAN["fist"] = fists
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    for name in temp:
        arm.edit_bones.remove(arm.edit_bones[name])
    for eb in arm.edit_bones:  # descanso limpo: sem rolagem herdada nas cadeias do corpo
        eb.use_connect = False
    # weapon.R: no centro do punho fechado. Aponta para +Y do Blender com roll 0, o que no
    # Godot dá +Y do osso = cima da arma e -Z = cano.
    grip = fists["R"]
    eb = arm.edit_bones.new("weapon.R")
    eb.head, eb.tail, eb.roll = grip, grip + Vector((0, 0.1, 0)), 0.0
    eb.parent = arm.edit_bones["hand.R"]
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.bones["weapon.R"].use_deform = False
    HUMAN["body"] = body
    return obj


def add_cape_bones(armature):
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    arm = armature.data
    for col, u in (("L", -1.0), ("C", 0.0), ("R", 1.0)):
        parent = "chest"
        for n in range(1, len(CAPE_ROWS)):
            eb = arm.edit_bones.new(f"cape.{col}.{n}")
            eb.head = cape_point(u, (n - 1) / (len(CAPE_ROWS) - 1))
            eb.tail = cape_point(u, n / (len(CAPE_ROWS) - 1))
            eb.roll = 0.0
            eb.parent = arm.edit_bones[parent]
            parent = eb.name
    bpy.ops.object.mode_set(mode="OBJECT")


def bone_specs():
    """(nome, cabeça, cauda, pai) do esqueleto final (depois de build_armature)."""
    arm = bpy.data.objects["Armature"].data
    return [(b.name, tuple(b.head_local), tuple(b.tail_local), b.parent.name if b.parent else None) for b in arm.bones]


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

# --- Forma do corpo (as placas são projetadas nela) -----------------------------------
FORM: dict = {}


def build_form(body):
    """Cópia suavizada e levemente inflada do corpo em descanso: a "forma" onde as
    placas assentam (segue a anatomia sem copiar cada músculo)."""
    form = body.copy()
    form.data = body.data.copy()
    form.name = "Form"
    bpy.context.scene.collection.objects.link(form)
    for mod in list(form.modifiers):
        form.modifiers.remove(mod)
    sm = form.modifiers.new("Smooth", "SMOOTH")
    sm.factor, sm.iterations = 0.8, 12
    nb.apply_modifiers(form)
    bm = bmesh.new()
    bm.from_mesh(form.data)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * 0.004
    bm.normal_update()
    FORM["bvh"] = BVHTree.FromBMesh(bm)
    bm.free()
    FORM["obj"] = form
    # Tronco: forma bem mais lisa (placas do abdômen em faixas, sem copiar cada gomo).
    sm.iterations = 0
    bm = bmesh.new()
    bm.from_mesh(form.data)
    for _ in range(3):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.9, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    for _ in range(25):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.8, use_axis_x=True, use_axis_y=True, use_axis_z=False)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * 0.006
    FORM["torso"] = BVHTree.FromBMesh(bm)
    bm.free()
    raw = bmesh.new()
    raw.from_mesh(body.data)
    FORM["skin"] = BVHTree.FromBMesh(raw)
    raw.free()


def cast(origin, direction, fallback=0.05, tree="bvh", reach=0.6):
    """Primeiro ponto da forma a partir de `origin` (dentro do corpo) na `direction`.
    `reach` limita o raio (nos membros: não atravessar até a outra perna)."""
    origin, direction = Vector(origin), Vector(direction).normalized()
    loc, normal, _, _ = FORM[tree].ray_cast(origin, direction, reach)
    if loc is None:
        return origin + direction * fallback
    return loc


def limb_frame(a, b, hint=(0.0, 1.0, 0.0)):
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    side = d.cross(Vector(hint))
    if side.length < 1e-6:
        side = d.cross(Vector((1.0, 0.0, 0.0)))
    side.normalize()
    front = side.cross(d).normalized()
    return a, b, side, front


def on_limb(bone, hint=(0.0, 1.0, 0.0)):
    """Superfície do corpo em volta do osso: (theta graus, t fração) → ponto.
    theta 0 = lado de fora (para o lado direito), 90 = frente, 180 = dentro, 270 = trás."""
    a, b, side, front = limb_frame(*BONE_SEGMENTS[bone], hint)

    def fn(theta, t):
        th = math.radians(theta)
        c = a + (b - a) * t
        return cast(c, side * math.cos(th) + front * math.sin(th), 0.05, "bvh", 0.14)
    return fn, nb.axis_inside(a, b)


def on_torso(z0=0.86, z1=1.56):
    """Tronco: (theta, z) → ponto; eixo vertical pelo centro do corpo."""
    yc = FORM.get("torso_y", 0.0)

    def fn(theta, z):
        th = math.radians(theta)
        return cast(Vector((0.0, yc, z)), Vector((math.cos(th), math.sin(th), 0.0)), tree="torso")

    def inside(p):
        return Vector((0.0, yc, Vector(p).z))
    return fn, inside


def plate_fn(surface, th, tt, chamfer=(0.25, 0.25, 0.25, 0.25), taper=(1.0, 1.0), point=(0.0, 0.0), skew=0.0):
    """Mapeia (u, v) ∈ [0,1]² num contorno chanfrado em (theta, t):
    `th`, `tt` = faixas; `chamfer` = cantos (baixo-esq, baixo-dir, cima-esq, cima-dir) em
    fração da largura; `taper` = largura relativa embaixo/em cima; `point` = ponta em V
    embaixo/em cima (fração da altura); `skew` desloca o topo em theta (graus)."""
    t0, t1 = tt
    H = t1 - t0
    mid = 0.5 * (th[0] + th[1])
    half = 0.5 * (th[1] - th[0])

    def fn(u, v):
        uu = 2.0 * u - 1.0
        e = abs(uu)
        cb = chamfer[0] if uu < 0 else chamfer[1]
        ct = chamfer[2] if uu < 0 else chamfer[3]
        bottom = t0 + H * (max(0.0, e - (1.0 - cb)) - point[0] * (1.0 - e))
        top = t1 - H * (max(0.0, e - (1.0 - ct)) - point[1] * (1.0 - e))
        w = taper[0] + (taper[1] - taper[0]) * v
        theta = mid + uu * half * w + skew * v
        return surface(theta, bottom + (top - bottom) * v)
    return fn


def plate(name, where, th, tt, thick=0.012, gap=0.006, nu=6, nv=4, k=1, bev=0.0035, hint=None, closed=None, **shape):
    """Placa sólida assentada no corpo. `where` = nome do osso ou "torso"."""
    if hint is None:
        hint = (0.0, 0.0, 1.0) if where.startswith("foot") else (0.0, 1.0, 0.0)
    surface, inside = on_torso() if where == "torso" else on_limb(where, hint)
    if k < 0:  # lado esquerdo: espelho em x (theta → 180 - theta)
        th = (180.0 - th[1], 180.0 - th[0])
        c = shape.get("chamfer")
        if c:
            shape["chamfer"] = (c[1], c[0], c[3], c[2])
        if "skew" in shape:
            shape["skew"] = -shape["skew"]
    return slab(name, plate_fn(surface, th, tt, **shape), nu, nv, thick, inside, gap, bev,
                closed=gap >= 0.02 if closed is None else closed)


def slab(name, fn, nu, nv, thick, inside, offset, chamfer=0.0035, closed=False):
    """Placa sem fundo (o lado de baixo encosta no corpo e nunca aparece): superfície de
    cima a `offset + thick` da forma, borda chanfrada (anel inclinado de `chamfer`) e
    parede até `offset`. As faces da borda levam o atributo "edge" = 1 (desgaste)."""
    bm = bmesh.new()
    eps = 1e-3
    P, N = {}, {}
    for j in range(nv + 1):
        for i in range(nu + 1):
            u, v = i / nu, j / nv
            p = Vector(fn(u, v))
            du = Vector(fn(min(u + eps, 1.0), v)) - Vector(fn(max(u - eps, 0.0), v))
            dv = Vector(fn(u, min(v + eps, 1.0))) - Vector(fn(u, max(v - eps, 0.0)))
            n = du.cross(dv)
            n = n.normalized() if n.length > 1e-12 else Vector((0.0, 0.0, 1.0))
            c = Vector(inside(p)) if callable(inside) else Vector(inside)
            if n.dot(p - c) < 0.0:
                n = -n
            P[i, j], N[i, j] = p, n
    top = {key: bm.verts.new(P[key] + N[key] * (offset + thick)) for key in P}
    rim = ([(i, 0) for i in range(nu)] + [(nu, j) for j in range(nv)]
           + [(i, nv) for i in range(nu, 0, -1)] + [(0, j) for j in range(nv, 0, -1)])
    centre = sum((P[key] for key in P), Vector()) / len(P)
    mid, low = {}, {}
    for key in rim:
        n = N[key]
        out = P[key] - centre
        out = (out - n * out.dot(n))
        out = out.normalized() if out.length > 1e-9 else Vector()
        c = min(chamfer, thick * 0.6) if chamfer > 0 else 0.0
        mid[key] = bm.verts.new(P[key] + N[key] * (offset + thick - c) + out * c)
        low[key] = bm.verts.new(P[key] + N[key] * offset + out * c)
    layer = bm.faces.layers.int.new("edge")
    for j in range(nv):
        for i in range(nu):
            bm.faces.new((top[i, j], top[i + 1, j], top[i + 1, j + 1], top[i, j + 1]))
    if closed:  # fundo (placas que ficam longe do corpo, como as ombreiras)
        bot = {key: (low[key] if key in low else bm.verts.new(P[key] + N[key] * offset)) for key in P}
        for j in range(nv):
            for i in range(nu):
                bm.faces.new((bot[i, j + 1], bot[i + 1, j + 1], bot[i + 1, j], bot[i, j]))
    for a, b in zip(rim, rim[1:] + rim[:1]):
        f1 = bm.faces.new((top[a], mid[a], mid[b], top[b]))
        f1[layer] = 1
        if chamfer > 0:
            f2 = bm.faces.new((mid[a], low[a], low[b], mid[b]))
            f2[layer] = 2
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return nb.mesh_object(name, bm)


def sphere_fn(center, radius_hint, lateral, k):
    """Ombreira: direções esféricas a partir de `center` (az 0 = para fora, 90 = frente;
    el 0 = horizontal, 90 = para cima) até a forma, afastadas `radius_hint` dela."""
    c = Vector(center)
    out = Vector((k, 0.0, 0.0))

    def fn(az, el):
        a, e = math.radians(az), math.radians(el)
        d = (out * math.cos(a) * math.cos(e) + Vector((0, 1, 0)) * math.sin(a) * math.cos(e)
             + Vector((0, 0, 1)) * math.sin(e)).normalized()
        p = cast(c, d, 0.08)
        return p + d * radius_hint
    return fn


# --- Corpo humano dividido em peças ---------------------------------------------------
def _dominant(obj, names):
    """Índices dos vértices cujo maior peso é de um dos ossos `names`."""
    idx = {obj.vertex_groups[n].index for n in names if n in obj.vertex_groups}
    out = set()
    for v in obj.data.vertices:
        if v.groups:
            g = max(v.groups, key=lambda x: x.weight)
            if g.group in idx:
                out.add(v.index)
    return out


def _split(obj, keep_faces, name):
    """Cópia do objeto só com as faces `keep_faces` (índices)."""
    new = obj.copy()
    new.data = obj.data.copy()
    new.name = name
    new.data.name = name
    bpy.context.scene.collection.objects.link(new)
    for mod in list(new.modifiers):
        new.modifiers.remove(mod)
    new.parent = None
    bm = bmesh.new()
    bm.from_mesh(new.data)
    bm.faces.ensure_lookup_table()
    drop = [f for f in bm.faces if f.index not in keep_faces]
    bmesh.ops.delete(bm, geom=drop, context="FACES")
    bm.to_mesh(new.data)
    bm.free()
    return new


def _decimate(obj, ratio, keep_uv=True):
    mod = obj.modifiers.new("Decimate", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = ratio
    mod.use_collapse_triangulate = False
    if keep_uv:
        mod.delimit = {"UV", "SEAM"}
    nb.apply_modifiers(obj)
    return obj


def split_body():
    """Corpo → cabeça (Helmet), luvas (Arms) e macacão (Undersuit); os pés somem (botas)."""
    body = HUMAN["body"]
    mesh = body.data
    head = _dominant(body, ["head", "neck"])
    hands = _dominant(body, ["hand.R", "hand.L"])
    feet = _dominant(body, ["foot.R", "foot.L"])
    z_neck = 1.47
    head_f, hand_f, foot_f, rest_f = set(), set(), set(), set()
    for p in mesh.polygons:
        vs = list(p.vertices)
        zc = sum(mesh.vertices[i].co.z for i in vs) / len(vs)
        if all(i in head for i in vs) and zc > z_neck:
            head_f.add(p.index)
        elif sum(i in hands for i in vs) >= len(vs) - 1:
            hand_f.add(p.index)
        elif sum(i in feet for i in vs) >= 2 or zc < 0.075:
            foot_f.add(p.index)
        else:
            rest_f.add(p.index)
    HUMAN["head_obj"] = _split(body, head_f, "head_skin")
    HUMAN["hands_obj"] = _split(body, hand_f, "gloves")
    HUMAN["suit_obj"] = _split(body, rest_f, "suit")
    return HUMAN


def _keep_weights(obj):
    """As cópias do corpo já têm os grupos de vértice com os pesos de calor."""
    return obj


def add_skinned(group, obj, color):
    """Peça que já tem pesos (cópias do corpo): só cor e registro."""
    nb.set_color(obj, color)
    PARTS.setdefault(group, []).append(obj)
    return obj


def weights_from_body(obj, power=3.0, keep=3):
    """Pesos da peça copiados do macacão mais próximo (a placa acompanha a pele),
    "endurecidos" por `power` para a placa dobrar menos que o tecido."""
    body = HUMAN["body"]
    size = len(body.data.vertices)
    kd = HUMAN.get("kd")
    if kd is None:
        from mathutils.kdtree import KDTree
        kd = KDTree(size)
        for v in body.data.vertices:
            kd.insert(v.co, v.index)
        kd.balance()
        HUMAN["kd"] = kd
        names = {g.index: g.name for g in body.vertex_groups}
        table = []
        for v in body.data.vertices:
            table.append({names[g.group]: g.weight for g in v.groups if g.weight > 0.001})
        HUMAN["weights"] = table
    table = HUMAN["weights"]
    groups = {}
    for v in obj.data.vertices:
        acc = {}
        for _, index, dist in kd.find_n(v.co, 4):
            wd = 1.0 / (dist + 0.005)
            for name, w in table[index].items():
                acc[name] = acc.get(name, 0.0) + w * wd
        items = sorted(((w ** power, n) for n, w in acc.items()), reverse=True)[:keep]
        total = sum(w for w, _ in items) or 1.0
        for w, n in items:
            if w / total < 0.02:
                continue
            g = groups.get(n) or obj.vertex_groups.get(n) or obj.vertex_groups.new(name=n)
            groups[n] = g
            g.add([v.index], w / total, "REPLACE")
    return obj


def armor(group, obj, color, weights=None, power=3.0):
    """Registra uma placa: cor + pesos (dict fixo, ou copiados do corpo e endurecidos)."""
    nb.apply_modifiers(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.select_set(False)
    nb.set_color(obj, color)
    wear_edges(obj, color)
    if isinstance(weights, dict):
        nb.bind(obj, weights)
    else:
        weights_from_body(obj, power=power)
    PARTS.setdefault(group, []).append(obj)
    return obj


def wear_edges(obj, color):
    """Desgaste nas bordas: o chanfro (edge = 1) mostra a tinta gasta/metal e a parede
    (edge = 2) fica mais escura (sujeira acumulada no vão entre as placas)."""
    mesh = obj.data
    attr = mesh.attributes.get("edge")
    col = mesh.color_attributes.get("Color")
    if attr is None or col is None:
        return
    r, g, b, _ = color
    lum = 0.3 * r + 0.59 * g + 0.11 * b
    if lum > 0.5:      # tinta clara: borda lascada cinza-metal
        worn = (r * 0.72 + 0.05, g * 0.72 + 0.05, b * 0.72 + 0.06, 1.0)
    elif r > 0.3 and g < 0.2:  # vermelho: borda mais escura e dessaturada
        worn = (r * 0.62 + 0.08, g + 0.07, b + 0.07, 1.0)
    else:              # escuro: borda um pouco mais clara (metal polido pelo uso)
        worn = (r * 1.5 + 0.05, g * 1.5 + 0.05, b * 1.5 + 0.05, 1.0)
    grime = (r * 0.45, g * 0.45, b * 0.45, 1.0)
    values = [0] * len(mesh.polygons)
    attr.data.foreach_get("value", values)
    for poly, flag in zip(mesh.polygons, values):
        if flag:
            for li in poly.loop_indices:
                col.data[li].color = worn if flag == 1 else grime


# --- Peças da armadura (ref. 4) -------------------------------------------------------
def emblem_outline():
    """Emblema ORIGINAL do NOVA para o peito: estrela de quatro pontas alongada (a de
    baixo mais longa, como uma lâmina) com braços curtos — não copia emblema de terceiros."""
    pts = []
    arms = [(90, 1.0), (180, 0.62), (270, 1.45), (0, 0.62)]
    for ang, r in arms:
        a = math.radians(ang)
        pts.append((math.cos(a) * r, math.sin(a) * r))
        b = a + math.radians(45)
        pts.append((math.cos(b) * 0.2, math.sin(b) * 0.2))
    return pts


def on_surface(where, theta, t, k=1):
    """Ponto e normal (aprox.) da forma no lugar pedido (para peças avulsas)."""
    if k < 0:
        theta = 180.0 - theta
    surface, inside = on_torso() if where == "torso" else on_limb(where)
    p = surface(theta, t)
    q1 = surface(theta + 2.0, t)
    q2 = surface(theta, t + (0.01 if where == "torso" else 0.02))
    n = (q1 - p).cross(q2 - p)
    c = Vector(inside(p))
    if n.length < 1e-9:
        n = p - c
    n.normalize()
    if n.dot(p - c) < 0:
        n = -n
    return p, n


def build_torso():
    for k in (1, -1):
        armor("Torso", plate("pec", "torso", (24, 87), (1.285, 1.47), 0.024, 0.016, 6, 4, k,
                             chamfer=(0.42, 0.12, 0.3, 0.0), point=(0.04, 0.0)), WHITE)
        armor("Torso", plate("collar", "torso", (34, 80), (1.47, 1.515), 0.012, 0.026, 5, 1, k,
                             chamfer=(0.0, 0.0, 0.25, 0.1)), WHITE_2)
        armor("Torso", plate("ribs", "torso", (-14, 30), (1.12, 1.33), 0.016, 0.01, 3, 3, k,
                             chamfer=(0.35, 0.2, 0.15, 0.35)), WHITE)
        armor("Torso", plate("oblique", "torso", (-22, 52), (1.035, 1.125), 0.012, 0.008, 5, 2, k,
                             chamfer=(0.2, 0.0, 0.2, 0.0)), DARK)
        armor("Torso", plate("back_wing", "torso", (282, 338), (1.30, 1.48), 0.016, 0.012, 4, 3, k,
                             chamfer=(0.3, 0.0, 0.2, 0.0)), WHITE)
        armor("Torso", plate("pec_red", "torso", (30, 50), (1.405, 1.44), 0.006, 0.031, 2, 1, k,
                             chamfer=(0.3, 0.3, 0.3, 0.3)), RED)
        p, n = on_surface("torso", 38, 1.37, k)
        armor("Core", nb.box("pec_light", (0.020, 0.004, 0.007), p + n * 0.031,
                             (0, 0, math.degrees(math.atan2(n.y, n.x)) - 90)), LIGHT_RED)
    armor("Torso", plate("sternum", "torso", (80, 100), (1.25, 1.47), 0.022, 0.024, 2, 4, 1,
                         chamfer=(0.5, 0.5, 0.2, 0.2), point=(0.06, 0.0)), WHITE_2)
    p, n = on_surface("torso", 90, 1.40)
    armor("Torso", nb.extrude_outline("emblem", emblem_outline(), 0.042, 0.006, p + n * 0.045, n, (0, 0, 1)), DARK)
    armor("Torso", plate("solar", "torso", (62, 118), (1.20, 1.275), 0.016, 0.014, 4, 2, 1,
                         chamfer=(0.3, 0.3, 0.12, 0.12)), DARK)
    p, n = on_surface("torso", 90, 1.237)
    armor("Core", plate("solar_light", "torso", (78, 102), (1.231, 1.245), 0.004, 0.030, 3, 1, 1,
                        chamfer=(0.1, 0.1, 0.1, 0.1), bev=0.0), LIGHT_RED)
    for i, (z0, z1, g) in enumerate(((1.035, 1.10, 0.010), (1.095, 1.155, 0.012), (1.15, 1.21, 0.013))):
        for k in (1, -1):
            armor("Torso", plate(f"abs{i}", "torso", (60, 88.5), (z0, z1), 0.012, g, 3, 2, k,
                                 chamfer=(0.25, 0.08, 0.25, 0.08)), DARK)
    armor("Torso", plate("back", "torso", (222, 318), (1.24, 1.47), 0.016, 0.01, 5, 3, 1,
                         chamfer=(0.25, 0.25, 0.1, 0.1)), WHITE_2)
    armor("Torso", plate("lower_back", "torso", (215, 325), (1.04, 1.235), 0.014, 0.008, 4, 2, 1,
                         chamfer=(0.2, 0.2, 0.0, 0.0)), DARK)
    armor("Torso", plate("spine_ridge", "torso", (263, 277), (1.06, 1.46), 0.012, 0.02, 1, 4, 1,
                         chamfer=(0.4, 0.4, 0.4, 0.4)), GREY)
    # Alças cruzadas no peito (couro escuro) com fivelas de latão (ref. 4).
    for k in (1, -1):
        def strap_theta(theta, z, k=k):
            return theta
        armor("Torso", plate("strap", "torso", (40, 52), (1.10, 1.29), 0.006, 0.010, 1, 4, k,
                             chamfer=(0.0, 0.0, 0.0, 0.0), skew=-16.0), LEATHER)
        p, n = on_surface("torso", 52, 1.17, k)
        armor("Torso", nb.box("strap_buckle", (0.022, 0.006, 0.018), p + n * 0.02,
                              (0, 0, math.degrees(math.atan2(n.y, n.x)) - 90)), BRASS)


def build_pauldron(k, s):
    """Ombreira grande vermelha em camadas (casco, faixa branca, lâmina de baixo e
    nervura em cima), afastada do deltoide como na ref. 4."""
    group = f"Pauldron_{s}"
    center = Vector(BONE_SEGMENTS[f"upper_arm.{s}"][0]) + Vector((-0.02 * k, 0.0, -0.005))

    def cap(name, az, el, lift, thick, nu, nv, edge=0.005, **shape):
        fn = sphere_fn(center, lift, None, k)
        return slab(name, plate_fn(fn, az, el, **shape), nu, nv, thick, center, 0.0, edge, closed=True)
    w = {f"shoulder.{s}": 0.5, f"upper_arm.{s}": 0.5}
    # v3.1: maiores e com mais lâminas sobrepostas (casco + 3 lâminas descendo pelo braço).
    armor(group, cap("shell", (-88, 98), (-26, 86), 0.064, 0.026, 9, 5, chamfer=(0.18, 0.22, 0.0, 0.0)), RED, w)
    armor(group, cap("band", (-78, 90), (-50, -22), 0.06, 0.018, 8, 1, chamfer=(0.2, 0.2, 0.0, 0.0)), RED, w)
    armor(group, cap("band2", (-70, 82), (-68, -46), 0.052, 0.016, 7, 1, chamfer=(0.22, 0.22, 0.0, 0.0)), RED, w)
    armor(group, cap("low", (-60, 72), (-80, -64), 0.044, 0.014, 6, 1, chamfer=(0.3, 0.3, 0.0, 0.0)), WHITE, w)
    armor(group, cap("ridge", (-40, 60), (24, 76), 0.094, 0.012, 4, 3, chamfer=(0.3, 0.3, 0.25, 0.25)), RED_DARK, w)
    armor(group, cap("panel", (-22, 32), (-10, 18), 0.09, 0.006, 3, 2, chamfer=(0.3, 0.3, 0.3, 0.3)), WHITE_2, w)
    # parafusos da lâmina (metal escuro)
    fn = sphere_fn(center, 0.06 + 0.02, None, k)
    for az in (-40, 10, 60):
        p = fn(az, -36)
        n = (p - center).normalized()
        armor(group, nb.box("bolt", (0.011, 0.011, 0.006), p, tuple(math.degrees(a) for a in n.to_track_quat("Z", "Y").to_euler())), GREY, w)


def build_arms():
    for s, k in (("R", 1), ("L", -1)):
        up, fore, hand = f"upper_arm.{s}", f"forearm.{s}", f"hand.{s}"
        armor("Arms", plate("bicep", up, (-40, 150), (0.30, 0.80), 0.014, 0.008, 5, 2, k,
                            chamfer=(0.3, 0.3, 0.25, 0.25)), WHITE)
        armor("Arms", plate("tricep", up, (190, 300), (0.36, 0.78), 0.012, 0.006, 4, 3, k,
                            chamfer=(0.3, 0.3, 0.3, 0.3)), WHITE_2)
        armor("Arms", plate("elbow", up, (170, 350), (0.86, 1.08), 0.016, 0.006, 6, 3, k,
                            chamfer=(0.3, 0.3, 0.3, 0.3)), DARK)
        armor("Arms", plate("gauntlet", fore, (-70, 190), (0.10, 0.80), 0.02, 0.01, 7, 3, k,
                            chamfer=(0.15, 0.15, 0.25, 0.25), taper=(0.9, 1.0)), WHITE)
        armor("Arms", plate("gauntlet_ridge", fore, (-30, 40), (0.18, 0.70), 0.008, 0.03, 3, 3, k,
                            chamfer=(0.4, 0.4, 0.4, 0.4)), WHITE_2)
        armor("Arms", plate("gauntlet_under", fore, (195, 280), (0.16, 0.78), 0.012, 0.006, 3, 3, k), GREY)
        armor("Arms", plate("wrist_red", fore, (-120, 220), (0.80, 0.95), 0.014, 0.012, 8, 1, k,
                            chamfer=(0.0, 0.0, 0.0, 0.0)), RED)
        armor("Core", plate("gauntlet_light", fore, (2, 12), (0.30, 0.62), 0.004, 0.032, 1, 3, k, bev=0.0), LIGHT_RED)
        armor("Arms", plate("gauntlet_red", fore, (-46, 62), (0.04, 0.17), 0.012, 0.03, 4, 1, k,
                            chamfer=(0.0, 0.0, 0.3, 0.3)), RED)  # v3.1: placa vermelha no antebraço
        armor("Arms", plate("hand_back", hand, (-50, 50), (0.10, 0.62), 0.008, 0.004, 4, 2, k,
                            chamfer=(0.3, 0.3, 0.2, 0.2)), GREY)    # luva preta articulada: placas escuras
        armor("Arms", plate("knuckles", hand, (-55, 55), (0.68, 0.98), 0.007, 0.004, 4, 1, k,
                            chamfer=(0.2, 0.2, 0.2, 0.2)), DARK)
    gloves = HUMAN["hands_obj"]
    _decimate(gloves, 0.10, keep_uv=False)
    add_skinned("Arms", gloves, GLOVE)


def build_belt():
    hips = None
    armor("Belt", plate("band", "torso", (-90, 270), (0.95, 1.058), 0.016, 0.014, 22, 1, 1,
                        chamfer=(0.0, 0.0, 0.0, 0.0), bev=0.003), LEATHER, hips)
    p, n = on_surface("torso", 90, 1.0)
    side = Vector((0, 0, 1)).cross(n).normalized()
    rot = Matrix((side, n, Vector((0, 0, 1)))).transposed().to_euler()
    buckle = nb.box("buckle", (0.085, 0.024, 0.06), p + n * 0.034, tuple(math.degrees(a) for a in rot), bevel=0.006, segments=1)
    armor("Belt", buckle, GREY, hips)
    armor("Belt", nb.box("buckle_inner", (0.05, 0.01, 0.03), p + n * 0.048, tuple(math.degrees(a) for a in rot)), BRASS, hips)
    for k in (1, -1):
        for theta, wid, hei in ((56, 0.07, 0.085), (28, 0.064, 0.08), (0, 0.058, 0.075), (-30, 0.05, 0.07)):
            p, n = on_surface("torso", theta, 0.995, k)
            side = Vector((0, 0, 1)).cross(n).normalized()
            m = Matrix((side, n, Vector((0, 0, 1)))).transposed().to_euler()
            r = tuple(math.degrees(a) for a in m)
            depth = 0.042
            pouch = nb.box("pouch", (wid, depth, hei), p + n * (depth * 0.5 + 0.018) + Vector((0, 0, -0.012)), r, bevel=0.008, segments=1)
            armor("Belt", pouch, LEATHER, hips)
            flap = nb.box("flap", (wid + 0.004, depth + 0.006, 0.022), p + n * (depth * 0.5 + 0.02) + Vector((0, 0, 0.026)), r)
            armor("Belt", flap, (0.30, 0.22, 0.17, 1.0), hips)
            snap = nb.box("snap", (0.012, 0.004, 0.010), p + n * (depth + 0.024) + Vector((0, 0, 0.018)), r)
            armor("Belt", snap, BRASS, hips)
        # frisos vermelhos luminosos na cintura, dos dois lados da fivela (ref. 4)
        p, n = on_surface("torso", 72, 1.004, k)
        armor("Core", nb.box("waist_light", (0.03, 0.004, 0.006), p + n * 0.032,
                             (0, 0, math.degrees(math.atan2(n.y, n.x)) - 90)), LIGHT_RED, hips)
    armor("Belt", plate("cod", "torso", (70, 110), (0.86, 0.962), 0.016, 0.014, 4, 3, 1,
                        chamfer=(0.0, 0.0, 0.0, 0.0), point=(0.25, 0.0), taper=(0.55, 1.0)), WHITE)


def build_legs():
    for s, k in (("R", 1), ("L", -1)):
        thigh, shin, foot = f"thigh.{s}", f"shin.{s}", f"foot.{s}"
        armor("Legs", plate("thigh_front", thigh, (44, 142), (0.39, 0.76), 0.02, 0.012, 5, 3, k,
                            chamfer=(0.3, 0.2, 0.25, 0.3), point=(0.07, 0.0)), WHITE)
        armor("Legs", plate("thigh_upper", thigh, (54, 136), (0.10, 0.31), 0.018, 0.01, 4, 2, k,
                            chamfer=(0.3, 0.3, 0.1, 0.1)), WHITE_2)
        armor("Legs", plate("thigh_side", thigh, (-44, 18), (0.08, 0.58), 0.016, 0.008, 3, 3, k,
                            chamfer=(0.3, 0.3, 0.0, 0.3)), WHITE_2)
        armor("Legs", plate("thigh_back", thigh, (205, 330), (0.22, 0.70), 0.012, 0.004, 3, 2, k,
                            chamfer=(0.3, 0.3, 0.3, 0.3)), DARK)
        armor("Legs", plate("thigh_red", thigh, (-12, 2), (0.50, 0.62), 0.006, 0.025, 1, 2, k, bev=0.0), RED)
        armor("Core", plate("thigh_light", thigh, (-9, -1), (0.52, 0.60), 0.003, 0.032, 1, 2, k, bev=0.0), LIGHT_RED)
        armor("Legs", plate("tasset", thigh, (-55, 45), (-0.12, 0.14), 0.016, 0.03, 5, 3, k,
                            chamfer=(0.25, 0.25, 0.0, 0.0), point=(0.08, 0.0)), WHITE)
        armor("Legs", plate("knee", shin, (36, 144), (-0.10, 0.10), 0.026, 0.012, 4, 3, k,
                            chamfer=(0.35, 0.35, 0.35, 0.35), point=(0.15, 0.1)), WHITE)
        armor("Legs", plate("knee_red", shin, (34, 146), (0.105, 0.165), 0.014, 0.012, 4, 1, k,
                            chamfer=(0.2, 0.2, 0.0, 0.0)), RED)
        armor("Core", plate("knee_light", shin, (78, 102), (-0.035, -0.01), 0.003, 0.04, 2, 1, k, bev=0.0), LIGHT_RED)
        armor("Legs", plate("shin_red", shin, (30, 150), (0.17, 0.42), 0.02, 0.01, 4, 2, k,
                            chamfer=(0.0, 0.0, 0.0, 0.0), point=(0.32, 0.0), taper=(0.5, 1.0)), RED)
        armor("Legs", plate("shin_guard", shin, (18, 162), (0.30, 0.86), 0.022, 0.007, 5, 3, k,
                            chamfer=(0.2, 0.2, 0.0, 0.0), point=(0.0, -0.18)), WHITE)
        armor("Legs", plate("calf", shin, (205, 335), (0.10, 0.60), 0.016, 0.006, 4, 3, k,
                            chamfer=(0.3, 0.3, 0.3, 0.3)), WHITE_2)
        armor("Legs", plate("shin_side", shin, (-34, 16), (0.18, 0.80), 0.012, 0.004, 2, 2, k,
                            chamfer=(0.3, 0.3, 0.3, 0.3)), DARK)
        build_boot(s, k)


def build_boot(s, k):
    """Bota pesada sobre o pé do corpo: casco escuro, biqueira e peito do pé brancos,
    cano/tornozeleira, friso vermelho e sola grossa."""
    shin, foot = f"shin.{s}", f"foot.{s}"
    fa, fb = (Vector(x) for x in BONE_SEGMENTS[foot])
    fwd = Vector((fb.x - fa.x, fb.y - fa.y, 0.0)).normalized()
    fw = {foot: 0.85, shin: 0.15}
    armor("Legs", plate("boot", foot, (-85, 265), (-0.42, 1.08), 0.012, 0.010, 8, 3, k, bev=0.004), DARK, fw)
    armor("Legs", plate("toe_cap", foot, (-40, 220), (0.62, 1.10), 0.012, 0.024, 6, 2, k,
                        chamfer=(0.0, 0.0, 0.2, 0.2)), WHITE, {foot: 1.0})
    armor("Legs", plate("instep", foot, (35, 145), (0.12, 0.60), 0.012, 0.024, 4, 2, k,
                        chamfer=(0.2, 0.2, 0.2, 0.2)), WHITE_2, {foot: 1.0})
    armor("Legs", plate("heel", foot, (-60, 240), (-0.45, -0.15), 0.012, 0.024, 6, 1, k), WHITE_2, fw)
    armor("Legs", plate("ankle", shin, (-150, 210), (0.84, 1.03), 0.016, 0.014, 7, 1, k,
                        chamfer=(0.0, 0.0, 0.0, 0.0)), WHITE, {shin: 0.7, foot: 0.3})
    armor("Legs", plate("ankle_red", shin, (-22, 14), (0.87, 0.99), 0.006, 0.031, 2, 1, k, bev=0.0), RED, {shin: 0.7, foot: 0.3})
    heel = fa - fwd * 0.06
    toe = fb + fwd * 0.045
    centre = heel.lerp(toe, 0.5)
    length = (toe - heel).length
    sole = nb.box("sole", (0.104, length, SOLE_HEIGHT + 0.012), (centre.x, centre.y, (SOLE_HEIGHT + 0.012) * 0.5),
                  (0, 0, math.degrees(math.atan2(fwd.y, fwd.x)) - 90), bevel=0.008, segments=1)
    armor("Legs", sole, SOLE, {foot: 1.0})


def build_undersuit():
    suit = HUMAN["suit_obj"]
    _decimate(suit, 0.11, keep_uv=False)
    add_skinned("Undersuit", suit, SUIT)


# --- Cabeça, olhos, capuz ---------------------------------------------------------------
SKIN_TINT = (1.0, 1.0, 1.0, 1.0)  # a cor da pele vem da textura (pintada por posição)
EYE_RADIUS = 0.0122


def eye_centers():
    base, V = HUMAN["h"]["base"], HUMAN["h"]["V"]
    out = {}
    for s, g in (("R", "helper-r-eye"), ("L", "helper-l-eye")):
        P = V[base.group_verts(g)]
        out[s] = Vector(P.mean(axis=0))
    return out


EYE_UV = (0.875, 0.875, 1.0, 1.0)   # quadrado da íris no atlas da pele (u0, v0, u1, v1)
HEAD_U_MAX = 0.865                    # as ilhas do rosto ficam em u ∈ [0, HEAD_U_MAX]
TEXTURE_JOBS: list = []               # (nome, função tamanho → {arquivo: imagem}) — gravadas em build_textures


def _loop_triangles(obj):
    """(uv, posição, normal) de cada triângulo da malha (arrays n×3×...)."""
    mesh = obj.data
    mesh.calc_loop_triangles()
    uv_layer = mesh.uv_layers.active.data
    uvs, pos, nrm = [], [], []
    for tri in mesh.loop_triangles:
        uvs.append([tuple(uv_layer[li].uv) for li in tri.loops])
        pos.append([tuple(mesh.vertices[vi].co) for vi in tri.vertices])
        nrm.append([tuple(mesh.vertices[vi].normal) for vi in tri.vertices])
    return np.array(uvs), np.array(pos), np.array(nrm)


def _smart_uv(obj, margin=0.004):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(62.0), island_margin=margin, area_weight=0.0, scale_to_bounds=True)
    bpy.ops.object.mode_set(mode="OBJECT")


def build_head():
    """Cabeça humana (MakeHuman CC0 moldada): malha reduzida com UV próprio, pele pintada
    pela posição 3D (nova_face) e olhos com íris num canto do mesmo atlas."""
    head = HUMAN["head_obj"]
    hi = head.copy()
    hi.data = head.data.copy()
    hi.name = "head_hi"
    bpy.context.scene.collection.objects.link(hi)
    HUMAN["head_hi"] = hi
    _decimate(head, 0.215, keep_uv=False)
    _smart_uv(head)
    for item in head.data.uv_layers.active.data:
        item.uv = (item.uv[0] * HEAD_U_MAX, item.uv[1])
    nb.set_color(head, SKIN_TINT)
    PARTS.setdefault("Helmet", []).append(head)
    TEXTURE_JOBS.append(("skin", _skin_job(_loop_triangles(head))))
    for s, c in eye_centers().items():
        eye = nb.ellipsoid(f"eye.{s}", (EYE_RADIUS, EYE_RADIUS, EYE_RADIUS), c + Vector((0, -0.0015, 0)), u_segments=10, v_segments=6)
        nb.apply_modifiers(eye)
        bpy.context.view_layer.objects.active = eye
        eye.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        eye.select_set(False)
        centre = c + Vector((0, -0.0015, 0))
        layer = eye.data.uv_layers.get("UVMap") or eye.data.uv_layers.new(name="UVMap")
        u0, v0, u1, v1 = EYE_UV
        for poly in eye.data.polygons:
            for li in poly.loop_indices:
                p = eye.data.vertices[eye.data.loops[li].vertex_index].co - centre
                du = max(-1.0, min(1.0, p.x / EYE_RADIUS))
                dv = max(-1.0, min(1.0, p.z / EYE_RADIUS))
                if p.y < 0:  # metade de trás: esclera (borda do quadrado)
                    du = math.copysign(0.98, du if du else 1.0)
                layer.data[li].uv = (u0 + (u1 - u0) * (0.5 + 0.5 * du), v0 + (v1 - v0) * (0.5 + 0.5 * dv))
        nb.set_color(eye, SKIN_TINT)
        nb.bind(eye, {"head": 1.0})
        PARTS["Helmet"].append(eye)


def _skin_job(tris):
    def job(size):
        uvs, pos, nrm = tris
        P, N, tag = nf.rasterize(uvs, pos, nrm, np.zeros(len(uvs), dtype=np.int32), size)
        alb, height, rough, _ = nf.skin_textures(P, N, tag, size)
        covered = tag >= 0
        alb = nf.dilate(alb, covered, 16)
        height = nf.dilate(height, covered, 16)
        rough = nf.dilate(rough, covered, 16)
        # Íris no canto (EYE_UV): imagem com a linha 0 em cima (v alto).
        u0, v0, u1, v1 = EYE_UV
        x0, x1 = int(u0 * size), int(u1 * size)
        y0, y1 = int((1 - v1) * size), int((1 - v0) * size)
        iris, irough = nf.iris_texture(x1 - x0)
        alb[y0:y1, x0:x1] = iris[::-1][: y1 - y0, : x1 - x0]
        height[y0:y1, x0:x1] = 0.0
        rough[y0:y1, x0:x1] = irough[: y1 - y0, : x1 - x0]
        normal = _normal_from_height(height, 2.2)
        orm = np.stack([np.full_like(rough, 255.0), rough * 255.0, np.zeros_like(rough)], axis=-1)
        return {"skin_albedo": alb, "skin_normal": normal, "skin_orm": orm}
    return job


HAIR_ROOTS = 215


def _fade_alpha(obj, edge_alpha=0.0, ring_alpha=0.75):
    """Alfa por vértice (cor do vértice; o material multiplica) que some na BORDA da
    casca (vértices do contorno e o anel seguinte): sem borda dura na linha do cabelo
    nem no contorno da barba."""
    mesh = obj.data
    col = mesh.color_attributes.get("Color")
    bm = bmesh.new()
    bm.from_mesh(mesh)
    edge = {v.index for e in bm.edges if e.is_boundary for v in e.verts}
    ring = {o.index for e in bm.edges if e.is_boundary for v in e.verts for le in v.link_edges
            for o in le.verts if o.index not in edge}
    bm.free()
    for poly in mesh.polygons:
        for li in poly.loop_indices:
            vi = mesh.loops[li].vertex_index
            a = edge_alpha if vi in edge else (ring_alpha if vi in ring else 1.0)
            c = col.data[li].color
            col.data[li].color = (c[0], c[1], c[2], a)


def _shell_from_head(name, keep, offset_fn, uv_fn, ratio):
    """Casca a partir das faces da cabeça densa onde `keep` (por vértice) > 0,5."""
    hi = HUMAN["head_hi"]
    mesh = hi.data
    faces = {p.index for p in mesh.polygons if np.mean([keep[i] for i in p.vertices]) > 0.5}
    obj = _split(hi, faces, name)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * offset_fn(v.co)
    bm.to_mesh(obj.data)
    bm.free()
    _decimate(obj, ratio, keep_uv=False)
    layer = obj.data.uv_layers.active or obj.data.uv_layers.new(name="UVMap")
    for poly in obj.data.polygons:
        for li in poly.loop_indices:
            layer.data[li].uv = uv_fn(obj.data.vertices[obj.data.loops[li].vertex_index].co)
    for g in list(obj.vertex_groups):
        obj.vertex_groups.remove(g)
    nb.bind(obj, {"head": 1.0})
    nb.set_color(obj, CLOTH)
    PARTS.setdefault("Hair", []).append(obj)
    return obj


def build_hair():
    """Cabelo escuro curto/ondulado com volume (calota + mechas em cartões) e barba curta
    (casca rente ao rosto). Malha Hair, material com alfa (atlas do nova_face)."""
    hi = HUMAN["head_hi"]
    mesh = hi.data
    P = np.array([v.co for v in mesh.vertices])
    N = np.array([v.normal for v in mesh.vertices])
    m = nf.masks(P, N)
    scalp, beard = m["scalp"], m["beard"]
    bm_src = bmesh.new()
    bm_src.from_mesh(mesh)
    tree = BVHTree.FromBMesh(bm_src)
    bm_src.free()
    rng = np.random.default_rng(31)
    centre = Vector(nf.HEAD_CENTER)

    def cap_offset(co):
        # v3.1: o volume cresce A PARTIR da linha do cabelo (sem degrau de "capacete" na
        # testa): rampa de 4 cm acima da linha na frente.
        top = max(0.0, min(1.0, (co.z - 1.70) / 0.10))
        front = max(0.0, min(1.0, (co.y - 0.02) / 0.10))
        ramp = max(0.0, min(1.0, (co.z - nf.HAIRLINE_Z + 0.004) / 0.045))
        ramp = 1.0 - front * (1.0 - ramp * ramp * (3 - 2 * ramp))
        return 0.004 + (0.026 * top + 0.012 * top * front) * ramp

    def cap_uv(co):
        d = co - centre
        az = (math.atan2(d.x, -d.y) / (2 * math.pi)) % 1.0  # emenda atrás da cabeça
        pol = math.acos(max(-1.0, min(1.0, d.z / max(d.length, 1e-6)))) / math.pi
        return (0.01 + 0.48 * az, 0.02 + 0.44 * (1.0 - min(1.0, pol * 1.6)))  # longe da borda da região (mipmap)
    cap = _shell_from_head("hair_cap", scalp, cap_offset, cap_uv, 0.3)
    _fade_alpha(cap, 0.25, 1.0)

    def beard_uv(co):
        return (0.52 + 0.46 * ((co.x + 0.11) / 0.22), 0.02 + 0.46 * ((co.z - 1.54) / 0.2))
    beard_obj = _shell_from_head("beard", beard, lambda co: 0.0022, beard_uv, 0.2)
    _fade_alpha(beard_obj, 0.2, 1.0)

    # Mechas: raízes na calota (mais na frente e no alto), direção para fora da coroa,
    # sobem um pouco (volume), ondulam e caem rente à cabeça.
    crown = Vector((0.0, -0.005, 1.805))
    idx = np.where(scalp > 0.85)[0]
    weights = 0.5 + np.clip((P[idx, 2] - 1.66) / 0.14, 0, 1) + 1.2 * np.clip(P[idx, 1] / 0.12, 0, 1) ** 2
    weights /= weights.sum()
    roots = rng.choice(idx, size=min(HAIR_ROOTS, len(idx)), replace=False, p=weights)
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    for r in roots:
        p = Vector(P[r])
        n = Vector(N[r]).normalized()
        top = max(0.0, min(1.0, (p.z - 1.70) / 0.07))
        front = max(0.0, min(1.0, p.y / 0.12))
        inner = rng.random() < 0.35   # camada de baixo: rente, mais larga (enche o volume)
        # Penteado para trás e para cima na frente (volume), para trás e para baixo nos
        # lados e na nuca; um pouco para fora (abre o volume).
        d = Vector((0.0, -0.55, -0.85)).lerp(Vector((0.0, -1.0, 0.35)), top) + Vector((p.x * 2.5 * top, 0.0, 0.0))
        d = d - n * d.dot(n)
        if d.length < 1e-4:
            d = Vector((0, -1, 0))
        d.normalize()
        d = Quaternion(n, rng.uniform(-0.35, 0.35)) @ d
        # v3.1: laterais e nuca curtas; topo longo, levantado e ondulado (ref. 4).
        length = rng.uniform(0.026, 0.038) * (1.0 - top) + rng.uniform(0.06, 0.09) * top * (0.75 + 0.35 * front)
        width = rng.uniform(0.020, 0.032) * (1.25 if inner else 1.0)
        segs = 4 if top > 0.3 else 3
        lift = (0.0015 + 0.014 * top * top + 0.014 * top * front) * (0.45 if inner else 1.0)
        wave = rng.uniform(0.35, 0.8) * rng.choice([-1, 1])
        u0 = int(rng.integers(0, nf.LOCK_COLUMNS)) / nf.LOCK_COLUMNS
        tilt = rng.uniform(-0.15, 0.15)
        rows = []
        cur, dirv = p.copy(), d.copy()
        for i in range(segs + 1):
            t = i / segs
            loc, nn, _, _ = tree.find_nearest(cur)
            if loc is None:
                loc, nn = cur, n
            nn = Vector(nn).normalized()
            hgt = cap_offset(Vector(loc)) * 0.8 + lift * math.sin(math.pi * min(1.0, t * 1.2)) + 0.002
            point = Vector(loc) + nn * hgt
            side = nn.cross(dirv).normalized()
            side = (Quaternion(dirv, tilt) @ side).normalized() * width * (1.0 - 0.55 * t)
            rows.append((bm.verts.new(point - side * 0.5), bm.verts.new(point + side * 0.5), t))
            dirv = Quaternion(nn, wave * 0.45 * math.cos(t * math.pi * 2.0)) @ dirv
            dirv = (dirv - nn * dirv.dot(nn) * 0.7).normalized()
            cur = point + dirv * (length / segs)
        for i in range(segs):
            a, b = rows[i], rows[i + 1]
            f = bm.faces.new((a[0], a[1], b[1], b[0]))
            for loop, (across, t) in zip(f.loops, ((0.0, a[2]), (1.0, a[2]), (1.0, b[2]), (0.0, b[2]))):
                loop[uvl].uv = (u0 + (0.004 + 0.992 * across) / nf.LOCK_COLUMNS, 1.0 - 0.49 * t)
    cards = nb.mesh_object("hair_cards", bm)
    nb.bind(cards, {"head": 1.0})
    nb.set_color(cards, CLOTH)
    PARTS["Hair"].append(cards)
    TEXTURE_JOBS.append(("hair", _hair_job))


def _hair_job(size):
    img, height, rough = nf.hair_atlas(size)
    alpha = img[..., 3] > 8
    rgb = nf.dilate(img[..., :3], alpha, 6)
    img = np.concatenate([rgb, img[..., 3:4]], axis=-1)
    normal = _normal_from_height(height, 1.2)
    orm = np.stack([np.full_like(rough, 255.0), rough * 255.0, np.zeros_like(rough)], axis=-1)
    return {"hair_albedo": img, "hair_normal": normal, "hair_orm": orm}


def build_hood():
    """Capuz baixado / cachecol grosso em volta do pescoço (tecido escuro com dobras)."""
    rng = np.random.default_rng(5)
    neck_a, neck_b = (Vector(x) for x in BONE_SEGMENTS["neck"])
    cy = neck_a.y - 0.004
    # perfil: (escala do raio, z na frente, z atrás) — sobe por fora, dobra na borda e desce por dentro
    # v3.1: rolo grosso em volta do pescoço (até a mandíbula), sem descer sobre o peito
    # (rolo: nasce sob as placas, estufa para fora no meio e dobra para dentro no alto)
    profile = [(0.58, 1.452, 1.44), (0.73, 1.474, 1.468), (0.80, 1.503, 1.508), (0.79, 1.533, 1.548),
               (0.71, 1.558, 1.598), (0.64, 1.577, 1.633), (0.56, 1.585, 1.645), (0.50, 1.570, 1.62),
               (0.46, 1.535, 1.57)]
    base_rx, base_ry = 0.24, 0.195   # v3.1: cachecol mais grosso (volume)
    n = 18
    bm = bmesh.new()
    phase = rng.uniform(0, 6.28, 3)
    rings = []
    for j, (r, zf, zb) in enumerate(profile):
        ring = []
        for i in range(n):
            th = 2 * math.pi * i / n
            c, sn = math.cos(th), math.sin(th)
            fold = 1.0 + 0.12 * math.sin(5 * th + phase[0] + j * 0.7) + 0.07 * math.sin(9 * th + phase[1] + j * 0.3)
            back = max(0.0, -sn)
            rr = r * fold
            x = c * base_rx * rr
            y = cy + sn * base_ry * rr * (1.0 + 0.25 * back * (j / len(profile)))
            z = zf + (zb - zf) * (0.5 - 0.5 * sn) + 0.006 * math.sin(7 * th + phase[2])
            ring.append(bm.verts.new((x, y, z)))
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(n):
            bm.faces.new((r0[i], r0[(i + 1) % n], r1[(i + 1) % n], r1[i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    cowl = nb.mesh_object("cowl", bm)
    armor("Hood", cowl, HOOD)
    # O capuz embolado atrás do pescoço (massa de pano com dobras).
    bunch = nb.ellipsoid("hood_bunch", (0.17, 0.10, 0.10), (0, cy - 0.135, 1.53), u_segments=12, v_segments=7)

    def lumpy(v):
        th = math.atan2(v.y, v.x)
        f = 1.0 + 0.09 * math.sin(6 * th + v.z * 40) + 0.05 * math.sin(11 * th)
        out = Vector((v.x * f, v.y * f, v.z * f))
        if out.y > 0.02:  # achata o lado que encosta nas costas/pescoço
            out.y = 0.02 + (out.y - 0.02) * 0.3
        return out
    nb.deform(bunch, lumpy)
    armor("Hood", bunch, HOOD)


def fit_cape_rows():
    """A cadeia da capa passa atrás das costas reais (placas + capuz) e se abre para
    trás ao descer (o pano pesado cai por fora do quadril e das panturrilhas)."""
    for i, (z, _) in enumerate(CAPE_ROWS):
        back = cast(Vector((0.0, 0.0, max(z, 0.95))), Vector((0, -1, 0)))
        margin = (0.085 if i == 0 else 0.07) + 0.03 * i
        y = min(back.y - margin, CAPE_ROWS[i - 1][1] - 0.01) if i else back.y - margin
        CAPE_ROWS[i] = (z, y)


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
    "Helmet": "protagonist_skin", "Hair": "protagonist_hair", "Hood": "protagonist_hood",
    "Torso": "protagonist_torso", "Core": "protagonist_core",
    "Pauldron_L": "protagonist_pauldron", "Pauldron_R": "protagonist_pauldron",
    "Arms": "protagonist_arms", "Legs": "protagonist_legs", "Belt": "protagonist_belt",
    "Undersuit": "protagonist_undersuit", "Cape": "protagonist_cape",
}
KEEP_UV = {"Cape", "Helmet", "Hair"}
SMOOTH_ANGLE = {"Undersuit": 70.0, "Hood": 80.0, "Helmet": 80.0, "Hair": 80.0, "Cape": 70.0}


def blender_material(name):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    return mat


def assemble(armature, parts=None, materials=None):
    report = {}
    for group, objs in (parts or PARTS).items():
        obj = nb.join(group, objs)
        for attr in [a.name for a in obj.data.attributes if a.name == "mh_index"]:
            obj.data.attributes.remove(obj.data.attributes[attr])
        if group in KEEP_UV:
            nb.finish_keep_uv(obj, smooth_angle=SMOOTH_ANGLE.get(group, 70.0))
        else:
            nb.finish(obj, smooth_angle=SMOOTH_ANGLE.get(group, 38.0))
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
    grip = Vector(grip)
    if left:
        # v3 (braços do corpo humano, mais curtos que os da v2): se a palma esquerda não
        # alcança a GripLeft, a arma toda vem para perto do ombro esquerdo (sem esticar).
        update()
        ua, fa, hl = pb(arm, "upper_arm.L"), pb(arm, "forearm.L"), pb(arm, "hand.L")
        reach = (ua.bone.length + fa.bone.length) * 0.97 + hl.bone.length * 0.55
        shoulder = ua.matrix.translation
        for _ in range(3):
            palm = grip + gun_offset(gun, GRIP_LEFT_G - GRIP_RIGHT_G) - gun.col[1] * 0.03
            gap = (palm - shoulder).length - reach
            if gap <= 0:
                break
            grip = grip + (shoulder - palm).normalized() * gap
    wrist = grip - hand_rot @ rel.translation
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
# v3: movimento "menos robótico" — pés plantados por IK (o quadril pode balançar e
# transferir o peso sem os pés escorregarem), respiração que sobe ombros e peito,
# contrarrotação tronco × quadril, cabeça que estabiliza o olhar, atrasos (sobreposição)
# entre quadril → tronco → braços → arma, e curvas suaves (senos/smoothstep, sem quinas).
REST: dict = {}


def ik_two(arm, upper, lower, target, pole):
    """IK de dois ossos (braço ou perna): `target` = ponta do segundo osso."""
    update()
    ua, la = pb(arm, upper), pb(arm, lower)
    root = ua.matrix.translation.copy()
    l1, l2 = ua.bone.length, la.bone.length
    to = Vector(target) - root
    d = min(to.length, (l1 + l2) * 0.999)
    direction = to.normalized()
    cos_a = max(-1.0, min(1.0, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)))
    a = math.acos(cos_a)
    side = Vector(pole) - root
    side = (side - direction * side.dot(direction)).normalized()
    joint = root + (direction * math.cos(a) + side * math.sin(a)) * l1
    point_bone(arm, upper, joint)
    point_bone(arm, lower, root + direction * d)


def remember_rest(arm):
    for s in ("R", "L"):
        shin = arm.data.bones[f"shin.{s}"]
        foot = arm.data.bones[f"foot.{s}"]
        REST[f"ankle.{s}"] = shin.tail_local.copy()
        REST[f"foot.{s}"] = foot.matrix_local.to_3x3().copy()


def plant_feet(arm, offsets=None, pitch=None, knee_out=0.0):
    """Pés no chão (IK): tornozelo no lugar de descanso + `offsets[s]`; o pé fica com a
    orientação de descanso girada `pitch[s]` graus (x+ = ponta para cima)."""
    for s, k in (("R", 1), ("L", -1)):
        ankle = REST[f"ankle.{s}"] + Vector((offsets or {}).get(s, (0, 0, 0)))
        knee_pole = ankle + Vector((0.08 * k + knee_out * k, 0.6, 0.45))
        ik_two(arm, f"thigh.{s}", f"shin.{s}", ankle, knee_pole)
        rest = REST[f"foot.{s}"]
        a = math.radians((pitch or {}).get(s, 0.0))
        set_world_rotation(arm, f"foot.{s}", Matrix.Rotation(a, 3, "X") @ rest)


def legs_stand(arm, bend=0.0, spread=0.0):
    for s, k in (("R", 1), ("L", -1)):
        rot(arm, f"thigh.{s}", bend, -spread * k, 0)
        rot(arm, f"shin.{s}", -bend * 2.0, 0, 0)
        rot(arm, f"foot.{s}", bend, 0, 0)
    move(arm, "hips", (0, 0, -0.42 * (1 - math.cos(math.radians(bend)))))


def ready_torso(arm, twist=20.0, lean=-4.0, breathe=0.0, hip_share=0.4, sway=0.0):
    """Postura de combate: corpo de lado (ombro esquerdo à frente), cabeça olhando à frente.
    hip_share = 0 nas animações só de parte superior (o quadril não tem chave nelas).
    `breathe` (−1..1) abre o peito e sobe os ombros; `sway` inclina o tronco de lado."""
    rest = (1.0 - hip_share) * 0.5
    if hip_share:
        rot(arm, "hips", 0, 0, -twist * hip_share)
    rot(arm, "spine", lean * 0.5 + breathe * 0.4, -sway * 0.5, -twist * rest)
    rot(arm, "chest", lean * 0.5 + breathe * 1.1, -sway * 0.5, -twist * rest)
    rot(arm, "neck", -breathe * 0.4, sway * 0.4, twist * 0.5)
    rot(arm, "head", -lean * 0.6 - breathe * 0.5, sway * 0.5, twist * 0.5)
    breathe_shoulders(arm, breathe)


def breathe_shoulders(arm, b, amount=1.6):
    rot(arm, "shoulder.R", 0, -amount * b, 0)
    rot(arm, "shoulder.L", 0, amount * b, 0)


def weight_shift(arm, side, bob=0.0, forward=0.0, twist=0.0):
    """Quadril para o lado da perna de apoio (side −1..1, + = direita) com o lado livre
    caindo um pouco; tronco compensa para a cabeça ficar sobre os pés."""
    move(arm, "hips", (0.022 * side, forward, -0.010 + bob - 0.004 * abs(side)))
    rot(arm, "hips", 0, 2.6 * side, twist)


def pose_idle(arm, t, f):
    """Parado relaxado com a arma baixa: respira (4 s), transfere o peso devagar de uma
    perna para a outra, a cabeça olha em volta e os braços acompanham com atraso."""
    p = 2 * math.pi * t
    breath = math.sin(p * 2)                  # 2 respirações por ciclo (4 s)
    side = 0.55 * math.sin(p) + 0.12 * math.sin(2 * p + 0.8)
    weight_shift(arm, side, 0.0025 * breath, 0.004 * math.sin(p + 1.3), 1.6 * math.sin(p + 0.4))
    update()
    plant_feet(arm, knee_out=0.02)
    rot(arm, "spine", 0.8 * breath, -1.4 * side, -0.8 * math.sin(p + 0.4))
    rot(arm, "chest", 1.3 * breath, -1.0 * side, -0.6 * math.sin(p + 0.9))
    breathe_shoulders(arm, breath, 1.4)
    rot(arm, "neck", -0.5 * breath, 0.8 * side, 3.0 * math.sin(p + 2.2))
    rot(arm, "head", -0.6 * breath + 1.5 * math.sin(2 * p + 1.0), 1.2 * side, 4.0 * math.sin(p + 2.6))
    lag = math.sin(p - 0.7)
    rot(arm, "upper_arm.R", 4 + 1.2 * lag + 0.6 * breath, 6 + 1.0 * side, 0)
    rot(arm, "forearm.R", 22 + 1.5 * math.sin(p - 1.1), 0, 0)
    rot(arm, "hand.R", 40 + 1.5 * math.sin(p - 1.5), 0, 0)  # arma baixada, cano para frente e para baixo
    rot(arm, "upper_arm.L", 5 - 1.4 * lag + 0.6 * breath, -7 + 1.0 * side, 0)
    rot(arm, "forearm.L", 16 + 2.0 * math.sin(p - 1.2), 0, 0)
    rot(arm, "hand.L", 6 + 2.0 * math.sin(p - 1.6), 0, 0)
    cape_pose(arm, 2.0 + 0.8 * breath, 1.4, p)


def pose_idle_lobby(arm, t, f):
    """Lobby (Bastião Órion): parado relaxado de verdade — peso numa perna (contrapposto),
    arma pendurada ao lado da perna direita, mão esquerda apoiada no cinto, respiração lenta,
    olhar passeando. Ciclo de 6 s."""
    p = 2 * math.pi * t
    breath = math.sin(p * 2)                  # 2 respirações em 6 s (lento, calmo)
    side = 0.85 + 0.12 * math.sin(p) + 0.05 * math.sin(3 * p)  # apoio na perna direita
    weight_shift(arm, side, 0.002 * breath, 0.006, 3.0 + 1.0 * math.sin(p + 0.5))
    update()
    plant_feet(arm, {"L": (-0.03, 0.06, 0.0)}, {"L": 4.0}, knee_out=0.03)
    rot(arm, "spine", 1.0 * breath - 1.0, -3.0 * side, -2.0)
    rot(arm, "chest", 1.4 * breath - 0.5, -2.2 * side, -1.5 + 0.8 * math.sin(p + 1.0))
    breathe_shoulders(arm, breath, 1.2)
    look = math.sin(p + 2.0) * 0.8 + 0.2 * math.sin(3 * p)
    rot(arm, "neck", -0.4 * breath, 1.5 * side, 6.0 * look)
    rot(arm, "head", -2.0 - 0.5 * breath + 2.0 * math.sin(2 * p + 1.4), 2.0 * side, 8.0 * look)
    lag = math.sin(p - 0.8)
    update()
    # v3.1: arma PENDURADA ao lado da perna direita (braço quase esticado, cano para o
    # chão e um pouco à frente), bem visível no lobby; balança de leve com a respiração.
    grip = Vector((0.262 + 0.003 * lag, 0.075, 0.905 + 0.004 * breath))
    hold_gun(arm, grip, pitch=-76 + 1.5 * math.sin(p - 1.2), yaw=8, roll=-6, left=False)
    belt = Vector((-0.165, 0.075, 1.015))  # mão esquerda apoiada no cinto, no quadril
    hand_at(arm, "L", belt + Vector((0, 0, 0.004 * breath)), belt + Vector((-0.4, -0.5, 0.2)),
            Vector((0.35, 0.25, -0.9)), Vector((-0.9, 0.2, 0.0)))
    cape_pose(arm, 1.5 + 0.6 * breath, 1.6, p)


def pose_idle_combat(arm, t, f):
    p = 2 * math.pi * t
    breath = math.sin(p)
    side = 0.3 * math.sin(p + 0.9)
    move(arm, "hips", (0.012 * side, 0.0, -0.035 + 0.003 * breath))
    rot(arm, "hips", 0, 1.2 * side, 0)
    ready_torso(arm, 32, -6, breath, sway=1.2 * side)
    update()
    plant_feet(arm, {"R": (0.03, -0.06, 0), "L": (-0.02, 0.10, 0)}, knee_out=0.03)
    hold_gun(arm, (0.11, 0.235, 1.16 + 0.004 * breath), pitch=-24 + 1.0 * breath, yaw=4 + 0.8 * side)
    cape_pose(arm, 3.0, 1.5, p)


def pose_aim(arm, t, f):
    p = 2 * math.pi * t
    breath = math.sin(p)
    sway = math.sin(p + 1.2)
    move(arm, "hips", (0.006 * sway, 0.0, -0.032 + 0.002 * breath))
    ready_torso(arm, 36, -3, 0.6 * breath, sway=0.5 * sway)
    rot(arm, "head", 6, 0, 26)
    update()
    plant_feet(arm, {"R": (0.03, -0.07, 0), "L": (-0.02, 0.11, 0)}, knee_out=0.03)
    hold_gun(arm, (0.12, 0.28, 1.30 + 0.002 * breath), pitch=0.4 * breath, yaw=0.25 * sway)
    cape_pose(arm, 3.0, 1.0, p)


def pose_shoot(arm, t, f):
    # Coice rápido com retorno de mola (passa um pouco do ponto e assenta).
    if t < 0.15:
        k = _smooth(0.0, 0.15, t)
    else:
        x = (t - 0.15) / 0.85
        k = math.exp(-4.5 * x) * math.cos(x * math.pi * 1.6)
    ready_torso(arm, 36, -3 + 3.0 * k, hip_share=0.0)
    rot(arm, "head", 6 - 2 * k, 0, 26)
    update()
    hold_gun(arm, (0.12, 0.28 - 0.035 * k, 1.30 + 0.012 * k), pitch=7.0 * k, yaw=0.6 * k)


def _smooth(a, b, x):
    x = max(0.0, min(1.0, (x - a) / (b - a)))
    return x * x * (3 - 2 * x)


def pose_reload(arm, t, f):
    """Mesma linha do tempo do carregador animado pela arma (weapon_model_animator.gd,
    fração da duração): 0–0,1 a mão esquerda chega ao carregador; 0,1–0,3 puxa para baixo;
    0,3–0,48 pega outro na cintura; 0,48–0,68 sobe e encaixa (som/sinal em 68%);
    0,68–0,76 tranco; depois volta ao guarda-mão. O tronco acompanha (inclina para olhar
    o carregador e gira para a cintura quando a mão vai buscar o novo)."""
    look = math.sin(math.pi * _smooth(0.0, 0.9, t))
    reach = math.sin(math.pi * _smooth(0.28, 0.5, t))
    ready_torso(arm, 24 - 6 * reach, -6 - 5 * look, hip_share=0.0, sway=-2.0 * reach)
    rot(arm, "head", 8 * look, 0, 0)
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


def walk_legs(arm, p, amp=24.0, knee=36.0, bob=0.018, roll=1.0):
    """Pernas em contrafase com rolamento do pé (calcanhar → ponta): o joelho absorve o
    contato, dobra mais no balanço; quadril sobe no apoio médio e balança de lado."""
    for s, sign in (("R", 1), ("L", -1)):
        ph = p + (0.0 if s == "R" else math.pi)
        th = amp * math.sin(ph)
        swing = max(0.0, math.cos(ph))      # perna indo para a frente (no ar)
        contact = max(0.0, math.sin(ph)) * max(0.0, -math.cos(ph) + 0.3)
        kn = -(6 + knee * swing ** 1.4 + 8 * contact)
        rot(arm, f"thigh.{s}", th + 4, 0, 0)
        rot(arm, f"shin.{s}", kn, 0, 0)
        toe = (10 * max(0.0, math.sin(ph + 0.35)) - 16 * max(0.0, -math.sin(ph - 0.5)) * (1 - swing)) * roll
        rot(arm, f"foot.{s}", -(th + kn) * 0.55 + toe, 0, 0)
    move(arm, "hips", (-0.012 * math.cos(p) * roll, 0, -0.012 - bob * (0.5 - 0.5 * math.cos(2 * p))))
    rot(arm, "hips", 0, 2.5 * math.sin(p), -5 * math.sin(p))


def pose_walk(arm, t, f):
    p = 2 * math.pi * t
    walk_legs(arm, p)
    ready_torso(arm, 30, -6, 0.3 * math.sin(2 * p))
    rot(arm, "spine", -3, -1.5 * math.cos(p), -10 + 5 * math.sin(p - 0.3))   # contrarrotação
    rot(arm, "head", 0, 1.0 * math.cos(p), -3 * math.sin(p - 0.3))          # estabiliza o olhar
    update()
    hold_gun(arm, (0.11, 0.235, 1.16 + 0.009 * math.cos(2 * p - 0.5)), pitch=-22 + 1.2 * math.sin(2 * p - 0.6),
             yaw=4 + 1.5 * math.sin(p - 0.5))
    cape_pose(arm, 9.0, 4.0, 2 * p, spread=3.0)


def pose_run(arm, t, f):
    p = 2 * math.pi * t
    walk_legs(arm, p, amp=38.0, knee=86.0, bob=0.04, roll=1.3)
    rot(arm, "spine", -10, -2.0 * math.cos(p), 7 * math.sin(p - 0.3))
    rot(arm, "chest", -6 + 1.5 * math.sin(2 * p), 0, -26 + 5 * math.sin(p - 0.4))
    rot(arm, "head", 13 - 1.5 * math.sin(2 * p), 1.5 * math.cos(p), 22 - 7 * math.sin(p - 0.3))
    breathe_shoulders(arm, math.sin(2 * p - 0.6), 1.5)
    update()
    hold_gun(arm, (0.10, 0.25, 1.21 + 0.022 * math.cos(2 * p - 0.6)), pitch=-16 + 2.5 * math.sin(2 * p - 0.7),
             yaw=8 + 2.5 * math.sin(p - 0.5), roll=-10)
    cape_pose(arm, 28.0, 8.0, 2 * p, spread=6.0)


def pose_jump(arm, t, f):
    # Antecipação (agacha) → impulso (estende) com o tronco e a arma atrasados.
    crouch = math.sin(math.pi * min(1.0, t / 0.45)) if t < 0.45 else 0.0
    extend = max(0.0, math.sin(math.pi * (t - 0.35) / 0.65)) if t > 0.35 else 0.0
    for s, k in (("R", 1), ("L", -1)):
        rot(arm, f"thigh.{s}", 38 * crouch + (12 * extend if s == "R" else -6 * extend), -3 * k, 0)
        rot(arm, f"shin.{s}", -72 * crouch - (30 * extend if s == "R" else 8 * extend), 0, 0)
        rot(arm, f"foot.{s}", 34 * crouch - 20 * extend, 0, 0)
    move(arm, "hips", (0, -0.02 * crouch, -0.16 * crouch + 0.03 * extend))
    late = max(0.0, math.sin(math.pi * min(1.0, max(0.0, t - 0.08) / 0.5)))
    ready_torso(arm, 30, -12 * late - 4 + 4 * extend, 0.6 * extend)
    update()
    hold_gun(arm, (0.11, 0.235, 1.17 - 0.10 * late + 0.03 * extend), pitch=-20 - 6 * late + 4 * extend, yaw=4)
    cape_pose(arm, 6 + 18 * extend, 4 * extend, 6 * t)


def pose_air(arm, t, f):
    p = 2 * math.pi * t
    rot(arm, "thigh.R", 34 + 4 * math.sin(p), -4, 0)
    rot(arm, "shin.R", -50 - 4 * math.sin(p - 0.6), 0, 0)
    rot(arm, "foot.R", 10 + 3 * math.sin(p - 1.0), 0, 0)
    rot(arm, "thigh.L", 10 - 4 * math.sin(p), 5, 0)
    rot(arm, "shin.L", -32 + 3 * math.sin(p - 0.6), 0, 0)
    rot(arm, "foot.L", 12, 0, 0)
    ready_torso(arm, 30, -6 + 1.5 * math.sin(p - 0.4), 0.5 * math.sin(p))
    update()
    hold_gun(arm, (0.11, 0.25, 1.19 + 0.008 * math.sin(p - 0.5)), pitch=-18 + math.sin(p - 0.8), yaw=4)
    cape_pose(arm, 30.0, 7.0, p, spread=8.0)


def pose_fall(arm, t, f):
    p = 2 * math.pi * t
    rot(arm, "thigh.R", 16 + 6 * math.sin(p), -6, 0)
    rot(arm, "shin.R", -22 - 5 * math.sin(p - 0.6), 0, 0)
    rot(arm, "thigh.L", -4 - 6 * math.sin(p), 6, 0)
    rot(arm, "shin.L", -16 + 4 * math.sin(p - 0.6), 0, 0)
    rot(arm, "foot.R", -8, 0, 0)
    rot(arm, "foot.L", -8, 0, 0)
    ready_torso(arm, 28, 2 + 2 * math.sin(p - 0.4), 0.0, sway=1.5 * math.sin(p))
    rot(arm, "head", -8, 0, 14)
    update()
    hold_gun(arm, (0.12, 0.26, 1.25 + 0.01 * math.sin(p - 0.5)), pitch=-10, yaw=4 + 2 * math.sin(p - 0.7))
    cape_pose(arm, 34.0, 8.0, 2 * p, spread=10.0)


ANIMATIONS = [  # nome, quadros (30 fps), pose, ossos com chave
    ("idle", 120, pose_idle, UPPER + LOWER + CAPE_BONES),
    ("idle_combat", 60, pose_idle_combat, UPPER + LOWER + CAPE_BONES),
    ("walk", 32, pose_walk, UPPER + LOWER + CAPE_BONES),
    ("run", 20, pose_run, UPPER + LOWER + CAPE_BONES),
    ("jump", 14, pose_jump, UPPER + LOWER + CAPE_BONES),
    ("air", 24, pose_air, UPPER + LOWER + CAPE_BONES),
    ("fall", 20, pose_fall, UPPER + LOWER + CAPE_BONES),
    ("aim", 40, pose_aim, UPPER + LOWER + CAPE_BONES),
    ("shoot", 8, pose_shoot, UPPER),     # parte superior: mistura com a locomoção
    ("reload", 45, pose_reload, UPPER),  # parte superior
    ("idle_lobby", 180, pose_idle_lobby, UPPER + LOWER + CAPE_BONES),  # v3: lobby (relaxado, sem mirar)
]
LOOPS = ["idle", "idle_combat", "walk", "run", "air", "fall", "aim", "idle_lobby"]


def build_animations(arm):
    remember_rest(arm)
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
TEXTURE_SIZES = {"armor": 1024, "fabric": 512, "cloth": 512, "cape": 1024, "skin": 1024, "hair": 1024}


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


def _panel_layout(rng, size, cells=3):
    """Recortes da armadura (v3.1, ref. 4): cada placa vira várias placas menores — vãos
    (sulcos) em retângulos irregulares que se repetem sem emenda, rebites perto dos
    cantos e "degraus" (um painel um pouco mais alto que o vizinho). Devolve sulco (0..1),
    rebites (0..1), altura dos painéis e a borda interna dos painéis (desgaste)."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float64)
    groove = np.zeros((size, size))
    panel_h = np.zeros((size, size))
    inner_edge = np.zeros((size, size))
    rivets = np.zeros((size, size))
    step = size / cells
    w = max(2.0, size / 170.0)            # sulco ~1/170 do ladrilho (~2 mm com uv_scale 3)
    cols = [0.0]
    while cols[-1] < size - step * 0.6:
        cols.append(cols[-1] + step * rng.uniform(0.7, 1.3))
    cols[-1] = size
    for c0, c1 in zip(cols, cols[1:]):
        band = (xx >= c0) & (xx < c1)
        rows = [0.0]
        while rows[-1] < size - step * 0.5:
            rows.append(rows[-1] + step * rng.uniform(0.5, 1.6))
        rows[-1] = size
        off = rng.uniform(0, size)
        for r0, r1 in zip(rows, rows[1:]):
            yy_s = (yy - off) % size
            cell = band & (yy_s >= r0) & (yy_s < r1)
            dx = np.minimum(xx - c0, c1 - xx)
            dy = np.minimum(yy_s - r0, r1 - yy_s)
            # canto chanfrado do painel (recorte em 45°)
            ch = step * rng.uniform(0.04, 0.09)
            d = np.minimum(np.minimum(dx, dy), np.maximum((dx + dy - ch) / 1.4142, -w))
            g = np.clip(1.0 - np.abs(d) / w, 0.0, 1.0)
            groove = np.where(cell, np.maximum(groove, g), groove)
            lvl = rng.uniform(-1.0, 1.0)
            bevel = np.clip(d / (w * 2.5), 0.0, 1.0)
            panel_h = np.where(cell, lvl * bevel, panel_h)
            inner_edge = np.where(cell, np.clip(1.0 - np.abs(d - w * 1.6) / (w * 1.2), 0.0, 1.0), inner_edge)
            # rebites em dois cantos opostos (alguns painéis sem)
            if rng.random() < 0.7:
                for (cx, cy) in ((c0 + 3.2 * w + ch * 0.4, r0 + 3.2 * w + ch * 0.4), (c1 - 3.2 * w - ch * 0.4, r1 - 3.2 * w - ch * 0.4)):
                    rr = np.sqrt((xx - cx) ** 2 + ((yy_s - cy)) ** 2)
                    rivets = np.where(cell, np.maximum(rivets, np.clip(1.0 - rr / (w * 1.4), 0.0, 1.0)), rivets)
    return groove, rivets, panel_h, inner_edge


def _armor_textures(rng):
    """Tinta fosca da ref. 4 com desgaste pesado: lascas (tinta saltada mostrando primer
    escuro e ferrugem nas bordas), riscos, sujeira em manchas. Multiplica a cor por vértice
    (branco, vermelho, preto), então as lascas aparecem em todas as placas.
    v3.1: recortes (sulcos de painéis), rebites e lascas maiores, visíveis à distância."""
    size = HD_SIZE
    low, mid, fine = _noise(rng, size, 1.6), _noise(rng, size, 1.15), _noise(rng, size, 0.6)
    micro = _noise(rng, size, 0.25)
    scratch = _scratches(rng, size, 240, (12, 110), 3)
    groove, rivets, panel_h, inner = _panel_layout(np.random.default_rng(404), size)
    # Lascas: mais nas bordas dos painéis (onde a tinta sofre impacto) e em manchas.
    chip_field = fine * 0.5 + mid * 0.5 + 0.25 * micro + 1.1 * inner * np.clip(mid + 0.6, 0, 2)
    chips = np.clip((chip_field - 1.6) * 3.5, 0.0, 1.0) * (1.0 - groove)
    halo = np.clip((chip_field - 1.3) * 3.0, 0.0, 1.0) - chips
    height = (0.05 * low + 0.03 * fine + 0.02 * micro - 0.45 * scratch - 0.7 * chips - 0.15 * halo
              - 1.6 * groove + 0.35 * panel_h + 0.9 * rivets ** 0.5)
    _save("armor_normal", _normal_from_height(height, 1.1), "armor")
    rough = np.clip(0.66 + 0.08 * low + 0.04 * fine + 0.12 * chips - 0.2 * scratch + 0.1 * groove - 0.25 * rivets, 0.3, 1.0)
    metal = np.zeros_like(rough)
    ao = np.clip(1.0 - 0.15 * scratch - 0.2 * chips - 0.03 * np.clip(-low, 0, 3) - 0.55 * groove, 0.35, 1.0)
    _save("armor_orm", np.stack([ao, rough, metal], axis=-1) * 255.0, "armor")
    grime = np.clip(0.94 + 0.05 * low + 0.02 * fine - 0.08 * inner * np.clip(-low + 0.5, 0, 1), 0.78, 1.0)
    albedo = np.stack([grime] * 3, axis=-1)
    primer = np.array([0.20, 0.17, 0.15])
    rust = np.array([0.48, 0.32, 0.22])
    albedo = albedo * (1 - halo[..., None] * 0.55) + rust * halo[..., None] * 0.55
    albedo = albedo * (1 - chips[..., None]) + primer * chips[..., None]
    albedo = albedo * (1 - 0.3 * scratch[..., None]) + np.array([0.55, 0.55, 0.56]) * 0.3 * scratch[..., None]
    # Sulco escuro (sujeira no vão) e rebite de metal escovado.
    albedo = albedo * (1 - 0.85 * groove[..., None]) + np.array([0.07, 0.065, 0.07]) * 0.85 * groove[..., None]
    ring = np.clip(rivets * (1.0 - rivets) * 4.0, 0.0, 1.0)  # contorno escuro do rebite
    albedo = albedo * (1 - 0.6 * ring[..., None]) + np.array([0.12, 0.11, 0.10]) * 0.6 * ring[..., None]
    albedo = albedo * (1 - 0.8 * (rivets > 0.5)[..., None]) + np.array([0.46, 0.43, 0.40]) * 0.8 * (rivets > 0.5)[..., None]
    _save("armor_albedo", np.clip(albedo, 0, 1) * 255.0, "armor")
    return fine


def _voronoi(rng, size, cells):
    """Distâncias F1 e F2 (células periódicas) — padrão de couro/escamas do traje."""
    pts = rng.uniform(0, 1, (cells, cells, 2))
    yy, xx = np.mgrid[0:size, 0:size]
    gx = (xx + 0.5) / size * cells
    gy = (yy + 0.5) / size * cells
    ix, iy = np.floor(gx).astype(int), np.floor(gy).astype(int)
    f1 = np.full((size, size), 9.0)
    f2 = np.full((size, size), 9.0)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            cx, cy = (ix + dx) % cells, (iy + dy) % cells
            px = ix + dx + pts[cy, cx, 0]
            py = iy + dy + pts[cy, cx, 1]
            d = np.sqrt((gx - px) ** 2 + (gy - py) ** 2)
            f2 = np.where(d < f1, f1, np.minimum(f2, d))
            f1 = np.minimum(f1, d)
    return f1, f2


def _fabric_textures(rng, fine):
    """Traje preto da ref. 4: couro sintético em placas pequenas (células irregulares com
    vincos), trama fina por baixo e brilho leve nas células."""
    size = HD_SIZE
    low = _noise(rng, size, 1.5)
    f1, f2 = _voronoi(rng, size, 22)
    crack = np.clip(1.0 - (f2 - f1) / 0.08, 0.0, 1.0)
    cell = np.clip(f1 / 0.7, 0, 1)
    yy, xx = np.mgrid[0:size, 0:size]
    weave = 0.5 * np.abs(np.sin(2 * np.pi * xx / 14.0)) + 0.5 * np.abs(np.sin(2 * np.pi * yy / 14.0))
    height = 0.6 * (1 - cell) ** 0.5 - 0.9 * crack + 0.08 * weave + 0.1 * fine
    _save("fabric_normal", _normal_from_height(height, 0.55), "fabric")
    rough = np.clip(0.62 + 0.25 * crack + 0.1 * cell + 0.04 * fine, 0.4, 1.0)
    ao = np.clip(1.0 - 0.35 * crack, 0.6, 1.0)
    _save("fabric_orm", np.stack([ao, rough, np.zeros_like(ao)], axis=-1) * 255.0, "fabric")
    albedo = np.clip(0.95 - 0.35 * crack + 0.05 * low + 0.04 * (1 - cell), 0.4, 1.0)
    _save("fabric_albedo", np.stack([albedo] * 3, axis=-1) * 255.0, "fabric")
    _cloth_textures(rng)


def _cloth_textures(rng):
    """Capuz/cachecol: lã grossa (trama larga, fiapos, manchas)."""
    size = HD_SIZE
    low, fine = _noise(rng, size, 1.5), _noise(rng, size, 0.5)
    yy, xx = np.mgrid[0:size, 0:size]
    rib = np.abs(np.sin(2 * np.pi * xx / 24.0 + 0.6 * np.sin(2 * np.pi * yy / 48.0)))
    knit = np.abs(np.sin(2 * np.pi * yy / 18.0 + 2.0 * (xx // 24 % 2)))
    height = 0.6 * rib * knit + 0.15 * fine + 0.2 * low
    _save("cloth_normal", _normal_from_height(height, 0.5), "cloth")
    rough = np.clip(0.95 + 0.04 * fine, 0.8, 1.0)
    ao = np.clip(0.8 + 0.2 * rib * knit, 0.6, 1.0)
    _save("cloth_orm", np.stack([ao, rough, np.zeros_like(ao)], axis=-1) * 255.0, "cloth")
    albedo = np.clip(0.82 + 0.12 * rib * knit + 0.08 * low + 0.04 * fine, 0.5, 1.0)
    rgb = np.stack([albedo * 1.0, albedo * 0.95, albedo * 0.95], axis=-1)
    _save("cloth_albedo", rgb * 255.0, "cloth")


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
    """Capa da ref. 4 (UV próprio, não repete): tecido grosso quase preto com tom
    vinho, manchas e desgaste; barra VERMELHA gasta subindo pelas bordas laterais;
    barra rasgada em farrapos (alfa): entalhes fundos, dentes finos, furos e fios soltos."""
    size = HD_SIZE
    low, mid, fine = _noise(rng, size, 1.7), _noise(rng, size, 1.2), _noise(rng, size, 0.7)
    grain = _noise(rng, size, 0.35)
    yy, xx = np.mgrid[0:size, 0:size]
    u, v = (xx + 0.5) / size, (yy + 0.5) / size
    base = np.array([0.105, 0.088, 0.092])
    streak = _noise(rng, size, 1.0)
    streak = np.roll(streak, 0, axis=0)
    color = base[None, None, :] * (1.0 + 0.22 * low + 0.10 * mid + 0.06 * grain)[..., None]
    color *= (1.0 + 0.05 * np.sin(2 * np.pi * xx / 10.0) * np.sin(2 * np.pi * yy / 160.0 + 3 * low))[..., None]
    # Barra vermelha: sobe das pontas e pelas laterais, com manchas irregulares.
    edge_dist = np.minimum(np.minimum(u, 1.0 - u) * 1.6, 1.0 - v)
    red_amt = np.clip((0.22 + 0.08 * low + 0.06 * mid - edge_dist) / 0.08, 0.0, 1.0)
    red_amt *= np.clip((v - 0.22) / 0.25, 0.0, 1.0)  # só da metade para baixo
    red_amt = np.clip(red_amt * (0.75 + 0.5 * np.clip(fine, -1, 1)), 0, 1)
    red = np.array([0.42, 0.045, 0.05]) * (0.8 + 0.35 * low[..., None])
    color = color * (1 - red_amt[..., None]) + red * red_amt[..., None]
    # Desgaste claro (tecido puído) e sujeira.
    worn = np.clip((mid * 0.6 + fine * 0.4 - 1.6) * 1.5, 0, 1) * 0.35
    color = color * (1 - worn[..., None]) + np.array([0.20, 0.17, 0.17]) * worn[..., None]
    # Barra rasgada: borda baixa com entalhes fundos e dentes finos; laterais puídas.
    edge = 0.90 + 0.025 * _curve(rng, 30, 25, size)[None, :] + 0.012 * _curve(rng, 160, 3, size)[None, :]
    for _ in range(34):
        ui, w, depth = rng.uniform(0, 1), rng.uniform(0.004, 0.03), rng.uniform(0.74, 0.88)
        edge = np.minimum(edge, depth + np.abs(u - ui) / w * (0.92 - depth))
    side = (0.01 + 0.012 * _curve(rng, 50, 6, size)[:, None]) + 0.05 * np.clip((v - 0.5) / 0.45, 0, 1) * (0.5 + 0.5 * _curve(rng, 60, 4, size)[:, None])
    alpha = (v < edge) & (u > side) & (u < 1.0 - side)
    for _ in range(16):
        hx, hy = rng.uniform(0.04, 0.96), rng.uniform(0.62, 0.88)
        rx, ry = rng.uniform(0.004, 0.016), rng.uniform(0.005, 0.02)
        alpha &= ((u - hx) / rx) ** 2 + ((v - hy) / ry) ** 2 > 1.0
    gap = np.minimum(edge - v, np.minimum(u - side, 1.0 - side - u))
    fray = np.clip(1.0 - gap / 0.04, 0.0, 1.0)
    # Fios soltos na barra: alfa parcial em linhas verticais finas logo abaixo da borda.
    threads = (np.sin(2 * np.pi * xx / 7.0 + 4 * fine) > 0.85) & (v < edge + 0.025 * (0.5 + 0.5 * np.clip(mid, -1, 1))) & (v >= edge)
    a = alpha.astype(float) * (1.0 - 0.35 * fray * (0.5 + 0.5 * np.clip(grain, -1, 1)))
    a = np.maximum(a, threads.astype(float) * 0.85)
    color = color * (1 - 0.4 * fray[..., None]) + np.array([0.30, 0.05, 0.05]) * 0.4 * fray[..., None]
    rgba = np.concatenate([np.clip(color, 0, 1), np.clip(a, 0, 1)[..., None]], axis=-1) * 255.0
    _save("cape_albedo", rgba, "cape")
    weave = 0.5 * np.abs(np.sin(2 * np.pi * xx / 10.0)) + 0.5 * np.abs(np.sin(2 * np.pi * yy / 10.0)) + 0.25 * fine
    height = 0.22 * weave + 0.25 * low + 0.12 * grain
    _save("cape_normal", _normal_from_height(height, 0.4), "cape")
    rough = np.clip(0.94 + 0.04 * fine - 0.05 * red_amt, 0.6, 1.0)
    ao = np.clip(1.0 - 0.15 * fray - 0.06 * np.clip(-low, 0, 2), 0.7, 1.0)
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
    run_texture_jobs()


def run_texture_jobs(size=HD_SIZE):
    """Texturas que dependem da malha (pele pintada pela posição, atlas do cabelo)."""
    for kind, job in TEXTURE_JOBS:
        for name, img in job(size).items():
            _save(name, img, kind)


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
    # Pele v3.1: difusa com "wrap" (a luz contorna o rosto: preenchimento suave no lado
    # da sombra, como a pele real espalha a luz), borda (rim) e translucidez leve
    # (backlight: orelhas/nariz contra a luz). SEM emissão.
    "protagonist_skin": ("skin", 0.0, 1.0, 1.0, {"normal_scale": 0.7, "rim": 0.18, "rim_tint": 0.85, "specular": 0.42,
                                                  "diffuse": 1, "backlight": (0.28, 0.15, 0.11)}),
    "protagonist_hair": ("hair", 0.0, 1.0, 1.0, {"cull_mode": "2", "scissor": 0.42, "normal_scale": 0.5, "specular": 0.25}),
    "protagonist_hood": ("cloth", 0.0, 1.0, 4.0, {"backlight": (0.25, 0.22, 0.22)}),
    "protagonist_torso": ("armor", 0.0, 1.0, 3.0, {}),
    "protagonist_pauldron": ("armor", 0.0, 0.92, 3.0, {}),
    "protagonist_arms": ("armor", 0.0, 1.0, 3.0, {}),
    "protagonist_legs": ("armor", 0.0, 1.0, 3.0, {}),
    "protagonist_belt": ("armor", 0.1, 1.0, 3.0, {}),
    "protagonist_undersuit": ("fabric", 0.0, 1.0, 6.0, {}),
    "protagonist_cape": ("cape", 0.0, 1.0, 1.0, {"cull_mode": "2", "alpha": True, "backlight": (0.45, 0.32, 0.30)}),
    # Frisos vermelhos luminosos com emissão BAIXA (ref. 4); teto de test_visuals: 4.
    "protagonist_core": (None, 0.0, 0.3, 1.0, {"emission": (1.0, 0.13, 0.10), "energy": 2.2}),
}
TEXTURE_SETS = {"armor": ("armor_albedo", "armor_normal", "armor_orm"),
                "fabric": ("fabric_albedo", "fabric_normal", "fabric_orm"),
                "cloth": ("cloth_albedo", "cloth_normal", "cloth_orm"),
                "cape": ("cape_albedo", "cape_normal", "cape_orm"),
                "skin": ("skin_albedo", "skin_normal", "skin_orm"),
                "hair": ("hair_albedo", "hair_normal", "hair_orm")}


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
            if "scissor" in extra:
                # Cartões de cabelo: MISTURA com profundidade (como a capa). O recorte
                # (alpha scissor/hash) sai todo preto no renderizador Mobile do llvmpipe
                # com malha com pele; mistura + depth_draw "always" renderiza certo aqui.
                body += ["transparency = 1", "depth_draw_mode = 1"]
            if "alpha" in extra:
                # Barra rasgada por alfa com MISTURA (não recorte): no renderizador Mobile
                # (llvmpipe) o recorte/hash deixava o pano com pele todo preto. Escreve
                # profundidade para as dobras da própria capa se ordenarem.
                body += ["transparency = 1", "depth_draw_mode = 1"]
            body += ["albedo_color = Color(1, 1, 1, 1)", f'albedo_texture = ExtResource("1_{albedo}")',
                     "vertex_color_use_as_albedo = true", "vertex_color_is_srgb = true",
                     f"metallic = {metal}",
                     f"roughness = {rough}", f'roughness_texture = ExtResource("3_{orm}")', "roughness_texture_channel = 1",
                     "normal_enabled = true", f'normal_texture = ExtResource("2_{normal}")', f"normal_scale = {extra.get('normal_scale', 0.7)}",
                     "ao_enabled = true", f'ao_texture = ExtResource("3_{orm}")', "ao_texture_channel = 0",
                     f"uv1_scale = Vector3({uv}, {uv}, {uv})", "texture_filter = 5"]
            if "cull_mode" in extra:
                body.append(f"cull_mode = {extra['cull_mode']}")
            if "specular" in extra:
                body.append(f"metallic_specular = {extra['specular']}")
            if "rim" in extra:  # pele: leve brilho de borda (luz rasante no rosto)
                body += ["rim_enabled = true", f"rim = {extra['rim']}", f"rim_tint = {extra.get('rim_tint', 0.6)}"]
            if "diffuse" in extra:  # 1 = Lambert Wrap
                body.append(f"diffuse_mode = {extra['diffuse']}")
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
def build_model():
    """Esqueleto + todas as peças em descanso (sem animação nem exportação)."""
    nb.reset()
    bpy.context.scene.render.fps = FPS
    armature = build_armature()
    build_form(HUMAN["body"])
    fit_cape_rows()
    add_cape_bones(armature)
    for name, head, tail, _ in bone_specs():
        BONE_SEGMENTS[name] = (Vector(head), Vector(tail))
    split_body()
    build_head()
    build_hair()
    build_hood()
    build_torso()
    for k, s in ((1, "R"), (-1, "L")):
        build_pauldron(k, s)
    build_arms()
    build_belt()
    build_legs()
    build_undersuit()
    build_cape()
    nb.delete_cutters()
    for name in ("MHBody", "Form", "head_hi"):
        obj = bpy.data.objects.get(name)
        if obj:
            bpy.data.objects.remove(obj, do_unlink=True)
    report = assemble(armature)
    return armature, report


def build(textures=True):
    armature, report = build_model()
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
    if "--preview" in sys.argv:  # só o modelo em descanso num .blend (para iterar)
        build_model()
        if "--tex" in sys.argv:
            TEXTURES_HD.mkdir(parents=True, exist_ok=True)
            run_texture_jobs()
        bpy.ops.wm.save_as_mainfile(filepath=sys.argv[sys.argv.index("--preview") + 1])
    else:
        build(textures="--no-textures" not in sys.argv)
