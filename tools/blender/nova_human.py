"""Base humana do protagonista v3: malha MakeHuman hm08 (CC0) moldada por alvos oficiais.

Só DADOS do MakeHuman (CC0 1.0, ver tools/blender/data/makehuman/LEIA-ME.md); nada do
código (AGPL). Este módulo:
  - lê `base.obj.gz` (vértices, UV, faces e grupos) e os alvos `.target.gz`;
  - aplica a mistura de alvos (homem jovem, musculoso, proporções ideais);
  - converte para as convenções do NOVA no Blender (metro, Z para cima, frente +Y,
    direita do personagem +X) e põe os pés na origem com a altura pedida;
  - devolve os centros das juntas (grupos `joint-*`) para ajustar o esqueleto.
"""
import gzip
from pathlib import Path

import numpy as np

DATA = Path(__file__).resolve().parent / "data" / "makehuman"

# Mistura do protagonista (pesos dos alvos; a etnia soma 1 e define o gênero masculino).
TARGETS = {
    "caucasian-male-young": 0.62,
    "african-male-young": 0.16,
    "asian-male-young": 0.22,
    "universal-male-young-maxmuscle-averageweight": 0.62,
    "universal-male-young-maxmuscle-minweight": 0.18,
    "male-young-maxmuscle-averageweight-maxheight": 0.35,
    "male-young-maxmuscle-averageweight-idealproportions": 0.9,
    # Rosto (alvos de detalhe do MakeHuman): mandíbula quadrada e marcada, queixo
    # forte, maçãs altas, sobrancelha baixa e saliente, nariz reto e mais largo.
    "head-square": 0.45,
    "head-rectangular": 0.2,
    "chin-prominent-incr": 0.5,
    "chin-width-incr": 0.35,
    "chin-bones-incr": 0.9,
    "chin-height-incr": 0.15,
    "l-cheek-bones-incr": 0.85,
    "r-cheek-bones-incr": 0.85,
    "l-cheek-inner-decr": 0.5,
    "r-cheek-inner-decr": 0.5,
    "eyebrows-trans-forward": 0.6,
    "eyebrows-trans-down": 0.35,
    "forehead-temple-decr": 0.3,
    "nose-width1-incr": 0.3,
    "nose-hump-incr": 0.0,     # v3.1: nariz reto (ref. 4)
    "nose-scale-depth-incr": 0.2,
    "nose-point-width-incr": 0.25,
    "mouth-scale-horiz-incr": 0.2,
    "mouth-upperlip-volume-decr": 0.25,
    "neck-scale-horiz-incr": 0.35,
    "neck-scale-depth-incr": 0.4,
    # v3.1: os olhos ficaram pequenos/apertados — sem reduzir a abertura (ver open_eyes).
    "l-eye-height2-decr": 0.0,
    "r-eye-height2-decr": 0.0,
    "head-age-decr": 0.0,
}


class Base:
    """Malha base lida do OBJ: V (n×3, dm, Y para cima, frente +Z), UV, faces e grupos."""

    def __init__(self):
        verts, uvs, faces, fuv, fgroup = [], [], [], [], []
        names = []
        group = None
        with gzip.open(DATA / "base.obj.gz", "rt") as f:
            for line in f:
                if line.startswith("v "):
                    verts.append([float(x) for x in line.split()[1:4]])
                elif line.startswith("vt "):
                    uvs.append([float(x) for x in line.split()[1:3]])
                elif line.startswith("g "):
                    group = line.split()[1]
                    if group not in names:
                        names.append(group)
                elif line.startswith("f "):
                    idx = [p.split("/") for p in line.split()[1:]]
                    faces.append([int(p[0]) - 1 for p in idx])
                    fuv.append([int(p[1]) - 1 for p in idx])
                    fgroup.append(names.index(group))
        self.V = np.array(verts, dtype=np.float64)
        self.UV = np.array(uvs, dtype=np.float64)
        self.faces = faces
        self.face_uv = fuv
        self.face_group = np.array(fgroup)
        self.group_names = names

    def group_faces(self, name):
        gi = self.group_names.index(name)
        return [i for i, g in enumerate(self.face_group) if g == gi]

    def group_verts(self, name):
        return sorted({v for f in self.group_faces(name) for v in self.faces[f]})


def read_target(name):
    idx, delta = [], []
    with gzip.open(DATA / f"{name}.target.gz", "rt") as f:
        for line in f:
            if not line.strip() or line.startswith("#"):
                continue
            parts = line.split()
            idx.append(int(parts[0]))
            delta.append([float(x) for x in parts[1:4]])
    return np.array(idx, dtype=np.int64), np.array(delta, dtype=np.float64)


def shaped(base, targets=None):
    """Vértices com a mistura de alvos aplicada (ainda no espaço do MakeHuman)."""
    V = base.V.copy()
    for name, w in (targets or TARGETS).items():
        if w == 0.0:
            continue
        idx, delta = read_target(name)
        V[idx] += delta * w
    return V


# Abertura dos olhos (v3.1): escala das pálpebras em volta do centro de cada olho
# (largura, altura) e raio de influência (dm, espaço do MakeHuman).
EYE_OPEN = (1.10, 1.32)
EYE_OPEN_RADIUS = 0.32


def open_eyes(base, V):
    """Olhos maiores e mais abertos: afasta do centro do olho (no plano do rosto) as
    pálpebras e o contorno, com queda suave. Só geometria (mesmos vértices/UV)."""
    body = np.array(base.group_verts("body"))
    for g in ("helper-r-eye", "helper-l-eye"):
        c = V[base.group_verts(g)].mean(axis=0)
        P = V[body]
        d = P - c
        dist = np.sqrt(d[:, 0] ** 2 + d[:, 1] ** 2 + (0.5 * d[:, 2]) ** 2)
        w = np.clip(1.0 - dist / EYE_OPEN_RADIUS, 0.0, 1.0) ** 2
        w = w * w * (3 - 2 * w)
        sx, sy = EYE_OPEN
        P[:, 0] = c[0] + d[:, 0] * (1 + (sx - 1) * w)
        P[:, 1] = c[1] + d[:, 1] * (1 + (sy - 1) * w)
        V[body] = P
    return V


def to_blender(P):
    """MakeHuman (x = esquerda do personagem, y cima, z frente; dm) → NOVA no Blender
    (x = direita, y frente, z cima; ainda em dm). Rotação própria (determinante +1)."""
    P = np.asarray(P)
    return np.stack([-P[..., 0], P[..., 2], P[..., 1]], axis=-1)


def human(height=1.80, sole=0.0):
    """Corpo pronto: dict com V (m, Blender), faces, UV, grupos e juntas.
    `height` = topo da cabeça; `sole` = altura da planta do pé acima do chão."""
    base = Base()
    V = to_blender(open_eyes(base, shaped(base)))
    body = base.group_verts("body")
    lo, hi = V[body][:, 2].min(), V[body][:, 2].max()
    scale = (height - sole) / (hi - lo)
    V = (V - np.array([0.0, 0.0, lo])) * scale + np.array([0.0, 0.0, sole])
    V[:, 0] -= V[body][:, 0].mean()  # simetria exata em x = 0
    joints = {}
    for gi, name in enumerate(base.group_names):
        if name.startswith("joint-"):
            vs = sorted({v for f in base.group_faces(name) for v in base.faces[f]})
            joints[name[6:]] = V[vs].mean(axis=0)
    return {"base": base, "V": V, "joints": joints, "scale": scale}


# --- Blender (bpy) ------------------------------------------------------------------
def body_object(h, name="MHBody", groups=("body",)):
    """Objeto do Blender com as faces dos grupos pedidos, UV do MakeHuman (camada
    "UVMap") e o índice original de cada vértice no atributo inteiro "mh_index"."""
    import bpy
    base, V = h["base"], h["V"]
    faces = [f for g in groups for f in base.group_faces(g)]
    used = sorted({v for f in faces for v in base.faces[f]})
    remap = {v: i for i, v in enumerate(used)}
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(V[v]) for v in used], [], [[remap[v] for v in base.faces[f]] for f in faces])
    uv = mesh.uv_layers.new(name="UVMap")
    loop = 0
    for f in faces:
        for t in base.face_uv[f]:
            uv.data[loop].uv = tuple(base.UV[t])
            loop += 1
    attr = mesh.attributes.new("mh_index", "INT", "POINT")
    attr.data.foreach_set("value", used)
    for poly in mesh.polygons:
        poly.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def heat_bind(mesh_obj, arm_obj):
    """Pesos automáticos (calor) do Blender, com o modificador Armature."""
    import bpy
    bpy.ops.object.mode_set(mode="OBJECT") if bpy.context.object and bpy.context.object.mode != "OBJECT" else None
    bpy.ops.object.select_all(action="DESELECT")
    mesh_obj.select_set(True)
    arm_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    missing = [b.name for b in arm_obj.data.bones if b.use_deform and b.name not in mesh_obj.vertex_groups]
    return missing


def apply_pose_as_rest(arm_obj, meshes):
    """Assa a pose atual nas malhas (modificador aplicado) e vira o novo descanso."""
    import bpy
    for obj in meshes:
        bpy.context.view_layer.objects.active = obj
        for mod in list(obj.modifiers):
            if mod.type == "ARMATURE":
                bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="DESELECT")
    arm_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.select_all(action="SELECT")
    bpy.ops.pose.armature_apply(selected=False)
    bpy.ops.object.mode_set(mode="OBJECT")


def merge_groups(obj, sources, target):
    """Soma os pesos dos grupos `sources` no grupo `target` e apaga os de origem."""
    tg = obj.vertex_groups.get(target) or obj.vertex_groups.new(name=target)
    idx = {obj.vertex_groups[s].index: s for s in sources if s in obj.vertex_groups}
    for v in obj.data.vertices:
        extra = sum(g.weight for g in v.groups if g.group in idx)
        if extra > 0:
            cur = 0.0
            for g in v.groups:
                if g.group == tg.index:
                    cur = g.weight
            tg.add([v.index], min(1.0, cur + extra), "REPLACE")
    for s in idx.values():
        obj.vertex_groups.remove(obj.vertex_groups[s])
