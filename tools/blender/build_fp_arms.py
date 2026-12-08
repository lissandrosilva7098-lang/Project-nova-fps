"""Braços em 1ª pessoa do protagonista (antebraços + luvas com dedos articulados).

Modelo do Projeto NOVA gerado por script no Blender (headless), com as mesmas
peças/paleta/materiais do protagonista (build_protagonist.py): manopla branca, faixa
vermelha no punho, frisos vermelhos, luva preta. v3.1: a luva é a MÃO HUMANA da mesma base
do corpo (MakeHuman hm08, CC0 — ver ASSET_CREDITS.md), não mais dedos em caixas; os
ossos dos dedos nascem nas juntas da própria mão; placas escuras nos nós dos dedos.

Uso (Blender como módulo Python, pacote bpy 5.2.4):
    /tmp/claude-0/tools/blenv/bin/python -I tools/blender/build_fp_arms.py
Saídas:
    assets/models/characters/nova_fp_arms.glb (+ .glb.import com os materiais protagonist_*)

Contrato (Godot):
  - a RAIZ do modelo é o olho da câmera (fp_root na origem; -Z = frente, +Y = cima);
  - ossos fp_root, upperarm.L/R, forearm.L/R, hand.L/R, dedos thumb/index/middle/ring/
    pinky .01/.02 .L/.R e fp_weapon (filho de hand.R): +Y do osso = cima da arma,
    -Z = cano (como o weapon.R do corpo). A arma vai num BoneAttachment3D no fp_weapon
    com a GripRight na origem do osso (posição = -GripRight), igual à 3ª pessoa;
  - animações fp_idle (ciclo), fp_fire, fp_reload (1,8 s; a mão esquerda tira o
    carregador e o encaixa em 68%, na mesma curva do weapon_model_animator.gd),
    fp_equip, fp_sprint (ciclo), fp_melee;
  - malhas Armor (protagonist_arms), Suit (protagonist_undersuit) e Lights (protagonist_core).
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import build_protagonist as bp  # noqa: E402
import nova_bpy as nb  # noqa: E402
import nova_human as nh  # noqa: E402
import bmesh  # noqa: E402
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Quaternion, Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

ROOT = bp.ROOT
GLB = ROOT / "assets/models/characters/nova_fp_arms.glb"
FPS = 30
MESH_MATERIALS = {
    "Armor": "protagonist_arms", "Suit": "protagonist_fp_sleeve",
    "Gloves": "protagonist_fp_gloves", "GloveTextile": "protagonist_fp_glove_textile", "Lights": "protagonist_core",
    "PilotSleeveCuff": "protagonist_fp_vortex_draped_sleeve", "PilotWristSkin": "protagonist_fp_vortex_wrist_skin",
    "PilotKnitCuff": "protagonist_fp_vortex_knit_cuff",
    "PilotAnatomicalGlove": "protagonist_fp_vortex_anatomical_leather",
    "PilotLeatherPanels": "protagonist_fp_vortex_anatomical_panels",
}
# Original NOVA equipment: matte graphite, warmer grippy fingers and a woven
# slate dorsal insert. No meshes or textures taken from screenshot references.
GLOVE_COAL = (0.85, 0.87, 0.89, 1.0)
GLOVE_SLATE = (0.88, 0.93, 0.96, 1.0)
GLOVE_GRIP = (0.89, 0.83, 0.76, 1.0)
GLOVE_STITCH = (0.92, 0.86, 0.76, 1.0)
FP_PLATE = (0.33, 0.37, 0.41, 1.0)

# --- Posição da arma em repouso (coordenadas da câmera no Blender: x direita, y frente,
# z cima). Origem do osso fp_weapon = GripRight da Vórtice Nêmesis.
GRIP_IDLE = Vector((0.205, 0.44, -0.255))
SHOULDER = {"R": Vector((0.25, -0.03, -0.36)), "L": Vector((-0.06, 0.31, -0.38))}
UPPER_LEN, FORE_LEN, HAND_LEN = 0.33, 0.32, 0.111
# Mão direita na empunhadura: eixos da mão no espaço da arma (direita, cima, trás).
# y = punho → nós dos dedos (para a frente e para baixo, ao longo da empunhadura);
# z = costas da mão (para a direita da arma); a palma fica 3 cm para o lado da arma.
_Y = Vector((0.0, -0.035, -0.9994)).normalized()
_Z = Vector((1.0, 0.0, 0.0))
HAND_IN_GUN_R = Matrix((_Y.cross(_Z), _Y, _Z)).transposed()
PALM_R = Vector((0.0, 0.05, -0.03))     # palma no espaço da mão (GripRight)
PALM_L = Vector((0.0, 0.05, -0.026))    # palma esquerda (lado -z = palma)


# --- Mão humana (v3.1) ----------------------------------------------------------------
# A luva é a MÃO da mesma base humana do corpo (MakeHuman hm08, CC0 — ver ASSET_CREDITS.md),
# levada ao espaço da câmera: punho na cabeça do osso hand.*, dedos para +Y, costas da mão
# Para +Z. Cada dedo longo tem três falanges; o polegar tem duas.
# Ossos nas juntas do MakeHuman, não partes de borracha sem articulação.
MH_FINGERS = {"thumb": 1, "index": 2, "middle": 3, "ring": 4, "pinky": 5}
HAND: dict = {}


def _wrist(s):
    return SHOULDER[s] + Vector((0, UPPER_LEN + FORE_LEN, 0))


def human_hand(s):
    """(vértices, faces, juntas) da mão `s` do MakeHuman no espaço da câmera (cache)."""
    if s in HAND:
        return HAND[s]
    if "h" not in HAND:
        HAND["h"] = nh.human(bp.HEAD_TOP, bp.SOLE_HEIGHT)
    h = HAND["h"]
    V, J, base = h["V"], {k: np.array(v) for k, v in h["joints"].items()}, h["base"]
    m, k = s.lower(), (1 if s == "R" else -1)
    O = J[f"{m}-hand"]
    y = J[f"{m}-finger-3-1"] - O
    length = np.linalg.norm(y)
    y /= length
    x = k * (J[f"{m}-finger-5-1"] - J[f"{m}-finger-2-1"])
    x -= y * x.dot(y)
    x /= np.linalg.norm(x)
    z = np.cross(x, y)
    R = np.stack([x, y, z])                       # linhas: eixos da mão
    scale = HAND_LEN / length
    wrist = np.array(_wrist(s))

    pad = np.array([GLOVE_PAD * 1.03, 1.0, GLOVE_PAD * .97])  # luva acolchoada: mais larga/grossa que a mão nua

    def to_fp(P):
        return wrist + ((np.asarray(P) - O) @ R.T) * scale * pad
    arm = (O - J[f"{m}-elbow"]) / np.linalg.norm(O - J[f"{m}-elbow"])
    faces = base.group_faces("body")
    keep = {v for f in faces for v in base.faces[f] if (V[v] - O).dot(arm) > -0.012 and np.linalg.norm(V[v] - O) < 0.26}
    faces = [base.faces[f] for f in faces if all(v in keep for v in base.faces[f])]
    used = sorted({v for f in faces for v in f})
    remap = {v: i for i, v in enumerate(used)}
    verts = to_fp(V[used])
    # Add the mass of a padded glove to the palm only. Leave the finger
    # bones and their mating lengths unchanged so the magazine stays seated.
    local = verts - wrist
    lengthwise = np.clip((local[:, 1] - .013) / .037, 0., 1.)
    taper = 1.0 - np.clip((local[:, 1] - .078) / .031, 0., 1.)
    mass = (lengthwise * lengthwise * (3 - 2 * lengthwise)
            * taper * taper * (3 - 2 * taper) * np.exp(-(local[:, 0] / .047) ** 2))
    # Most bulk is inside the padded palm. The back stays softly sculpted.
    local[:, 2] *= 1.0 + mass * np.where(local[:, 2] < 0, .40, .29)
    local[:, 0] *= 1.0 + mass * .155
    verts = wrist + local
    joints = {name: to_fp(J[name]) for name in J if name.startswith(f"{m}-finger") or name == f"{m}-hand"}
    HAND[s] = (verts, [[remap[v] for v in f] for f in faces], joints)
    return HAND[s]


def finger_bones(s):
    _, _, J = human_hand(s)
    m = s.lower()
    out = []
    for name, f in MH_FINGERS.items():
        pts = [Vector(J[f"{m}-finger-{f}-{i}"]) for i in range(1, 5)]
        tip = pts[3] + (pts[3] - pts[2]) * 0.8
        chain = (pts[1], pts[2], tip) if name == "thumb" else (pts[0], pts[1], pts[2], tip)
        parent = f"hand.{s}"
        for i, (a, b) in enumerate(zip(chain, chain[1:]), start=1):
            bone = f"{name}.0{i}.{s}"
            out.append((bone, a, b, parent))
            parent = bone
    return out


def bone_layout():
    """(nome, cabeça, cauda, pai, roll) em repouso: braços para a frente, palmas para baixo."""
    bones = [("fp_root", (0, 0, 0), (0, 0.1, 0), None)]
    for s, k in (("R", 1), ("L", -1)):
        sh = SHOULDER[s]
        elbow = sh + Vector((0, UPPER_LEN, 0))
        wrist = elbow + Vector((0, FORE_LEN, 0))
        knuckle = wrist + Vector((0, HAND_LEN, 0))
        bones += [(f"upperarm.{s}", sh, elbow, "fp_root"), (f"forearm.{s}", elbow, wrist, f"upperarm.{s}"),
                  (f"hand.{s}", wrist, knuckle, f"forearm.{s}")]
        bones += finger_bones(s)
    return bones


def build_armature():
    arm = bpy.data.armatures.new("FpRig")
    obj = bpy.data.objects.new("Armature", arm)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for name, head, tail, parent in bone_layout():
        eb = arm.edit_bones.new(name)
        eb.head, eb.tail, eb.roll = Vector(head), Vector(tail), 0.0
        if parent:
            eb.parent = arm.edit_bones[parent]
    # fp_weapon: preso à mão direita com a pega da empunhadura (repouso = mão em repouso
    # segurando a arma); +Y do osso = cima da arma, +Z = trás (cano = -Z).
    hand = arm.edit_bones["hand.R"]
    hand_rot = hand.matrix.to_3x3()
    gun_rot = hand_rot @ HAND_IN_GUN_R.transposed()
    eb = arm.edit_bones.new("fp_weapon")
    eb.length = 0.1
    eb.matrix = Matrix.Translation(hand.head + hand_rot @ PALM_R) @ gun_rot.to_4x4()
    eb.parent = hand
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.bones["fp_weapon"].use_deform = False
    return obj


DEFORM_BONES = ([f"{p}.{s}" for s in ("R", "L") for p in ("upperarm", "forearm", "hand")]
                + [f"{n}.0{i}.{s}" for s in ("R", "L") for n in MH_FINGERS
                   for i in ((1, 2) if n == "thumb" else (1, 2, 3))])


# --- Malhas ----------------------------------------------------------------------
def plate(name, bone, angles, span, radii, k, thick, offset=0.0, nu=6, nv=4):
    a, b = bp.BONE_SEGMENTS[bone]
    fn = nb.limb_surface(a, b, radii, bp.mirror_angles(angles, k), span, hint=(0.0, 0.0, 1.0), power=2.3)
    return nb.shell(name, fn, nu, nv, thick, inside=nb.axis_inside(a, b), offset=offset)


def skin_glove(obj, side):
    """Do not blend a middle finger into its neighbor when the glove folds."""
    near_names = [f"forearm.{side}", f"hand.{side}"] + [
        f"{n}.0{i}.{side}" for n in MH_FINGERS for i in ((1, 2) if n == "thumb" else (1, 2, 3))]
    groups = {name: obj.vertex_groups.new(name=name) for name in near_names}
    for v in obj.data.vertices:
        scores = []
        for bone in near_names:
            a, b = bp.BONE_SEGMENTS[bone]
            v_line = b - a
            t = max(0.0, min(1.0, (v.co - a).dot(v_line) / v_line.length_squared))
            distance = (v.co - (a + v_line * t)).length
            scores.append((distance, bone))
        scores.sort()
        family = next((name.split(".")[0] for _, name in scores if name not in near_names[:2]), "")
        options = [(d, name) for d, name in scores if name in near_names[:2] or name.startswith(family + ".")]
        weights = [(1.0 / (d + 0.0045) ** 3.0, name) for d, name in options[:2]]
        total = sum(val for val, _ in weights)
        weight_values = {name: val / total for val, name in weights}
        # Keep hand thickness stable at the center of the palm. The softer
        # fabric still follows the separate digits at their actual joints.
        x, y, _ = v.co - _wrist(side)
        palm = (bp._smooth(.017, .035, y) * (1.0 - bp._smooth(.066, .095, y))
                * (1.0 - bp._smooth(.022, .042, abs(x)))) * .87
        for name in weight_values:
            weight_values[name] *= 1.0 - palm
        hand = f"hand.{side}"
        weight_values[hand] = weight_values.get(hand, 0.0) + palm
        for name, value in weight_values.items():
            if value > 1e-5:
                groups[name].add([v.index], value, "REPLACE")


def skin_wrist_cuff(obj, forearm, hand, wrist_center):
    """Gradient across five rings keeps the wrist sewn together as it bends."""
    g_fore = obj.vertex_groups.new(name=forearm)
    g_hand = obj.vertex_groups.new(name=hand)
    for v in obj.data.vertices:
        y = v.co.y - wrist_center.y
        follow_hand = bp._smooth(-.041, .019, y)
        if follow_hand < 1:
            g_fore.add([v.index], 1.0 - follow_hand, "REPLACE")
        if follow_hand > 0:
            g_hand.add([v.index], follow_hand, "REPLACE")


def color_leather_panels(obj, side):
    """Cuts follow the thumb seam and the heel, including the palm visible in reload."""
    origin = _wrist(side)
    thumb_base = bp.BONE_SEGMENTS[f"thumb.01.{side}"][0]
    inner = 1 if thumb_base.x > origin.x else -1
    attr = obj.data.color_attributes.active_color
    for loop in obj.data.loops:
        x, y, z = obj.data.vertices[loop.vertex_index].co - origin
        # Charcoal palm, cooler textured back and warmer thumb reinforcement.
        dorsal = bp._smooth(-.012, .016, z)
        leather = Vector((.46, .49, .54)).lerp(Vector((.69, .75, .84)), dorsal)
        window = bp._smooth(.022, .037, y) * (1.0 - bp._smooth(.079, .100, y))
        seam = inner * x - (.021 + 5.8 * (y - .061) ** 2)
        panel = bp._smooth(-.007, .008, seam) * window
        leather = leather.lerp(Vector((.52, .52, .53)), panel * .73)
        trench = (1.0 - bp._smooth(.0015, .006, abs(seam))) * window
        wrist_band = 1.0 - bp._smooth(.009, .027, y)
        # Dark grip leather wraps over the tips instead of separate bright
        # pads that read like bare nails from the FPS camera.
        tip_finish = bp._smooth(.101, .157, y)
        leather = leather.lerp(Vector((.39, .42, .45)), tip_finish * .68)
        leather *= 1.0 - .33 * trench - .19 * wrist_band
        attr.data[loop.index].color = (*leather, 1.0)


def stitch_thumb_web(obj, side):
    # The contact patch is already modeled. Project a small row of stitches
    # onto its actual outline, rather than floating them above the glove.
    origin = _wrist(side)
    thumb_base = bp.BONE_SEGMENTS[f"thumb.01.{side}"][0]
    inner = 1 if thumb_base.x > origin.x else -1
    mesh = obj.data
    tree = BVHTree.FromPolygons([v.co for v in mesh.vertices], [list(p.vertices) for p in mesh.polygons])
    for i in range(6):
        y = .033 + .0092 * i
        x = inner * (.021 + 5.8 * (y - .061) ** 2)
        p, normal, _, _ = tree.ray_cast(origin + Vector((x, y, .070)), Vector((0, 0, -1)), .125)
        if p is None or normal.z < .16:
            continue
        thread = nb.ellipsoid("thumb_binding_thread", (.00053, .0020, .00050), p + normal * .0003,
                              rotation=(0, 0, -12 * inner), u_segments=5, v_segments=3)
        bp.add("GloveTextile", thread, (.78, .76, .70, 1.0), {})
        skin_glove(thread, side)

    # Low, real padding on the heel of the hand. Follow the actual skinned
    # palm rather than adding an unweighted plane over the lifeline.
    patch_verts = []
    patch_faces = []
    patch_points = {}
    for row in range(5):
        v = row / 4
        y = .020 + .049 * v
        half_width = .020 * (.75 + .25 * math.sin(math.pi * v))
        for col in range(5):
            u = col / 4 * 2 - 1
            x = -.006 * inner + u * half_width
            point, normal, _, _ = tree.ray_cast(origin + Vector((x, y, -.067)), Vector((0, 0, 1)), .110)
            if point is None or normal.z > -.18:
                continue
            # Thin rounded edge. Each side rises less than the seam yarn.
            edge = max(0, 1.0 - abs(u)) * math.sin(math.pi * v)
            patch_points[(row, col)] = len(patch_verts)
            patch_verts.append(point + normal * (.00040 + .00185 * edge))
    for row in range(4):
        for col in range(4):
            key = [(row,col), (row+1,col), (row+1,col+1), (row,col+1)]
            if all(p in patch_points for p in key):
                patch_faces.append(tuple(patch_points[p] for p in key))
    if patch_faces:
        patch = _mesh_from(f"knit_palm_pad.{side}", patch_verts, patch_faces)
        bp.add("GloveTextile", patch, (.70,.73,.75,1.0), {})
        skin_glove(patch, side)

    # Stitch the visible side of the thumb gusset, not only the center of
    # the palm. The ray lands on the actual contoured edge of the glove.
    for i in range(4):
        y = .036 + .0142 * i
        edge = -.009 + .003 * math.sin(i * .75)
        p, normal, _, _ = tree.ray_cast(
            origin + Vector((inner * .075, y, edge)), Vector((-inner, 0, 0)), .13)
        if p is None or normal.x * inner < .18:
            continue
        radius = (.00042, .00165, .00056)
        thread = nb.ellipsoid("gusset_binding_thread", radius, p + normal * .00030,
                              rotation=(13, 0, 0), u_segments=5, v_segments=3)
        bp.add("GloveTextile", thread, (.85, .80, .71, 1.0), {})
        skin_glove(thread, side)



PILOT_GLOVE_DENSITY = 0.43


def pilot_scan_sculpt(side, source):
    """Keep the exact grip side; sculpt softened folds only on the free dorsal surface."""
    origin = _wrist(side)
    source = np.asarray(source, dtype=np.float64)
    local = source - np.asarray(origin)
    x, y, z = local.T
    back = np.clip((z - .003) / .018, 0.0, 1.0)
    back = back * back * (3.0 - 2.0 * back)
    # Different metacarpal profiles read as one padded glove, not added spheres.
    mid = np.exp(-((y-.054)/.031)**2)
    ridges = (np.exp(-((x+.011)/.0068)**2)*.00088
              + np.exp(-((x-.008)/.0073)**2)*.00108
              + np.exp(-((x-.028)/.0088)**2)*.00045)
    growth = mid * ridges
    # Wrap the leather around the individual real joint positions. Zero
    # deformation at the pads on the contact side, wrist and thumb web.
    for digit in ("index", "middle", "ring", "pinky"):
        for segment in (1, 2):
            center = np.asarray(bp.BONE_SEGMENTS[f"{digit}.0{segment}.{side}"][0] - origin)
            dx, dy = x-center[0], y-center[1]
            mask = np.exp(-(dx/.0068)**2)
            initial = np.exp(-((dy-.0042)/.0038)**2)
            crease = np.exp(-((dy+.0018)/.0027)**2)
            growth += mask * (.00125*initial - .00064*crease)
    return source + np.column_stack((np.zeros_like(x), np.zeros_like(y), np.clip(growth, -.0008, .00225)*back))


PILOT_HEM_PROFILE = {}
PILOT_SLEEVE_HEM_Y = -.017
PILOT_GLOVE_HEM_Y = -.0061


def sew_pilot_glove_opening(glove, origin, side):
    """Plane the old ragged scan cut and turn the leather inward at its edge."""
    bm = bmesh.new()
    bm.from_mesh(glove.data)
    boundary = [e for e in bm.edges if e.is_boundary
                and all(abs(v.co.y-origin.y) < .022 for v in e.verts)]
    ring = {v for e in boundary for v in e.verts}
    if not boundary or any(len([e for e in v.link_edges if e in boundary]) != 2 for v in ring):
        bm.free()
        raise RuntimeError("The pilot glove opening must be a single closed edge loop.")
    original = {v:v.co.copy() for v in ring}
    hem_y = origin.y + PILOT_GLOVE_HEM_Y
    inner = {}
    for v in ring:
        nbrs = [e.other_vert(v) for e in v.link_edges if e in boundary]
        avg = (original[nbrs[0]]+original[nbrs[1]])*.5
        smooth = original[v].lerp(avg,.30)
        # A level hem, only on the opening, never on the palm or fingers.
        v.co = Vector((smooth.x,hem_y,smooth.z))
        inner[v] = bm.verts.new(Vector((origin.x+(smooth.x-origin.x)*.945, hem_y+.00145,
                                       origin.z+(smooth.z-origin.z)*.945)))
    PILOT_HEM_PROFILE[side] = [((e.verts[0].co.x-origin.x, e.verts[0].co.z-origin.z),
                                (e.verts[1].co.x-origin.x, e.verts[1].co.z-origin.z)) for e in boundary]
    for e in boundary:
        a,b = e.verts
        bm.faces.new((a,b,inner[b],inner[a]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    bm.verts.index_update()
    controlled = [v.index for v in ring] + [v.index for v in inner.values()]
    bm.to_mesh(glove.data)
    bm.free()
    return controlled


def pilot_leather_glove(side, source, faces):
    """A separately rendered pilot glove. The legacy rig and other weapons retain their look."""
    origin = _wrist(side)
    sc = pilot_scan_sculpt(side, source)
    glove = _mesh_from(f"pilot_anatomical_glove.{side}", sc, faces)
    bp._decimate(glove, PILOT_GLOVE_DENSITY, keep_uv=False)
    hem_vertices = sew_pilot_glove_opening(glove, origin, side)
    bp.add("PilotAnatomicalGlove", glove, (.78,.79,.81,1), {})
    skin_glove(glove, side)
    # All hem vertices follow exactly the same blend, so the cut stays
    # level as the wrist bends and the normal folding continues above it.
    for g in glove.vertex_groups:
        if g.name == f"hand.{side}":
            g.add(hem_vertices, .91, "REPLACE")
        elif g.name == f"forearm.{side}":
            g.add(hem_vertices, .09, "REPLACE")
        else:
            g.remove(hem_vertices)
    dorsal_color = glove.data.color_attributes.active_color
    for loop in glove.data.loops:
        x, y, z = glove.data.vertices[loop.vertex_index].co - origin
        dorsal = bp._smooth(-.011,.019,z)
        hips = bp._smooth(.004,.024,y) * (1.0-bp._smooth(.116,.165,y))
        # Nearly black contact leather. Variation is tonal and continuous.
        v = .68 + .17 * hips + .055*dorsal
        shade = (v*.954, v*.98, v*.997)
        dorsal_color.data[loop.index].color = (*shade,1)
    mesh = glove.data
    tree = BVHTree.FromPolygons([v.co for v in mesh.vertices], [list(p.vertices) for p in mesh.polygons])

    def on_dorsum(x, y, clearance):
        p, n, _, _ = tree.ray_cast(origin + Vector((x,y,.083)), Vector((0,0,-1)), .13)
        return (p + n*clearance) if p is not None and n.z > .18 else None

    # The dorsal reinforcement is a single shaped and stitched panel.
    # Taper it toward the knuckles, leaving the five fingers continuous.
    widths = [.010,.0165,.0225,.0234,.020,.0123]
    panel_vs, panel_fs, outline = [], [], []
    for row, w in enumerate(widths):
        y = .019 + .011*row
        samples = []
        for j in range(7):
            u = j/3 - 1.0
            px = u*w + .0027*math.sin(row*.9)
            py = y + .0030 * (1.0-abs(u)) * (row/5)
            v = on_dorsum(px,py,.00065 + .00155*(1-u*u)*math.sin(math.pi*(row+.25)/5.5))
            samples.append(v)
        if not all(v is not None for v in samples):
            break
        i0 = len(panel_vs)
        panel_vs.extend(samples)
        outline.append((samples[0],samples[-1]))
        if row:
            for col in range(6):
                n = i0+col
                panel_fs.append((n-7,n-6,n+1,n))
    if panel_fs:
        panel = _mesh_from(f"pilot_stitched_dorsal_panel.{side}", panel_vs, panel_fs)
        bp.add("PilotLeatherPanels", panel, (.68,.80,.99,1), {})
        skin_glove(panel, side)
    # Flat seam dashes laid along the panel edges; each dash stays soft on
    # the same hand weights. They are not raised plastic dots.
    seam_v, seam_f = [], []
    for edge in (0,1):
        for j in range(len(outline)-1):
            p0, p1 = outline[j][edge], outline[j+1][edge]
            for a, b in ((.14,.32),(.58,.77)):
                q0, q1 = p0.lerp(p1,a),p0.lerp(p1,b)
                if (q1-q0).length < .0008:
                    continue
                h = len(seam_v)
                o = Vector((.00042,0,.00045))
                z = Vector((0,0,.00027))
                seam_v.extend([q0-o+z,q0+o+z,q1+o+z,q1-o+z])
                seam_f.append((h,h+1,h+2,h+3))
    if seam_f:
        seam = _mesh_from(f"pilot_dorsal_thread.{side}", seam_v, seam_f)
        bp.add("PilotLeatherPanels", seam, (.87,.91,.94,1), {})
        skin_glove(seam, side)

    # Different viewpoints see the side of the thumb, not the dorsal
    # panel. Give this load-bearing gusset its own curved, sewn edge.
    thumb_base = bp.BONE_SEGMENTS[f"thumb.01.{side}"][0]
    inner = 1 if thumb_base.x > origin.x else -1
    pv, pf, ribs = [], [], []
    for row, width in enumerate((.0075,.0115,.0124,.010,.0067)):
        y = .024+.009*row
        samples = []
        for col in range(5):
            u = col/2-1
            z = -.003 + .0024*math.sin(row*.72) + width*u
            p, n, _, _ = tree.ray_cast(origin+Vector((inner*.081,y,z)), Vector((-inner,0,0)), .14)
            samples.append(p + n*(.00052+.0013*(1-u*u)) if p is not None and n.x*inner>.18 else None)
        if not all(v is not None for v in samples):
            if row:
                break
            continue
        n = len(pv)
        pv.extend(samples)
        ribs.append((samples[0], samples[-1]))
        if n:
            for col in range(4):
                m = n+col
                pf.append((m-5,m-4,m+1,m))
    if pf:
        gusset = _mesh_from(f"pilot_thumb_gusset.{side}", pv, pf)
        bp.add("PilotLeatherPanels", gusset, (.77,.87,.98,1), {})
        skin_glove(gusset, side)
    thread, faces_th = [], []
    for i in range(len(ribs)-1):
        a, b = ribs[i][0], ribs[i+1][0]
        for x0, x1 in ((.11,.32),(.60,.82)):
            n = len(thread)
            lift = Vector((inner*.00035,0,0))
            rib = Vector((0,0,.00037))
            p0 = a.lerp(b,x0)+lift
            p1 = a.lerp(b,x1)+lift
            thread.extend([p0-rib,p0+rib,p1+rib,p1-rib])
            faces_th.append((n,n+1,n+2,n+3))
    if faces_th:
        seam = _mesh_from(f"pilot_gusset_thread.{side}", thread, faces_th)
        bp.add("PilotLeatherPanels", seam, (.92,.94,.97,1), {})
        skin_glove(seam, side)


def tailored_field_cuff(center, handedness):
    """Continuous single-layer jacket sleeve, shaped shoulder to wrist."""
    # Join the original shoulder silhouette to a slim fabric forearm.
    # A crease displaces the actual surface; no second sleeve sits beneath it.
    rings = [
        (-(UPPER_LEN+FORE_LEN), .0550, .0560, .0),
        (-.499, .0522, .0518, .0),
        (-.381, .0470, .0475, .0006),
        (-.327, .0454, .0450, .0013),
        (-.263, .0429, .0428, .0013),
        (-.190, .0407, .0405, .0009),
        (-.122, .0396, .0380, .0013),
        (-.109, .0392, .0374, .0014),
        (-.099, .0389, .0366, .0014),
        (-.091, .0385, .0360, .0014),
        (-.083, .0379, .0357, .0013),
        (-.074, .0373, .0352, .0011),
        (-.066, .0369, .0350, .0011),
        (-.058, .0368, .0346, .0013),
        (-.051, .0363, .0341, .0013),
        (-.044, .0355, .0332, .0011),
        (-.037, .0346, .0321, .0009),
        (-.031, .0342, .0320, .0005),
        (-.0285, .0335, .0313, .0),
        (-.022, .0324, .0302, .0),
        (PILOT_SLEEVE_HEM_Y, .0316, .0293, .0),
    ]
    # Extra axial samples resolve the narrow valleys in the bunched fabric.
    # Leave the four canelado rows and the two actual wrist edges untouched.
    legacy_row = {ring[0]: i for i, ring in enumerate(rings)}
    dense_rings = [rings[0]]
    for lo, hi in zip(rings, rings[1:]):
        n = math.ceil((hi[0]-lo[0])/.0066) if -.264 < lo[0] and hi[0] < -.031 else 1
        for step in range(1, n):
            f = step/n
            dense_rings.append(tuple(x + (z-x)*f for x, z in zip(lo, hi)))
        dense_rings.append(hi)
    rings = dense_rings
    # Crease group draped between elbow and ribbed cuff. Vary length,
    # inclination and depth so the sleeve doesn't look like banded armor.
    folds = (
        (-.215, 1.78, .0092, .0136, .0200),
        (-.186, 2.33, .0098, .0120, -.0190),
        (-.161, 1.12, .0106, .0092, .0100),
        (-.142, 2.45, .0109, .0098, -.0140),
        (-.123, 1.70, .0108, .0087, .0120),
        (-.103, 2.24, .0109, .0083, -.0125),
        (-.085, 1.11, .0106, .0073, .0110),
        (-.068, 2.24, .0106, .0070, -.0097),
        (-.052, 1.65, .0104, .0062, .0065),
        (-.039, 2.01, .0088, .0044, -.0052),
    )
    sides = 12
    verts, faces, creases = [], [], []
    for i, (y, rx, rz, drape) in enumerate(rings):
        for j in range(sides):
            a = math.tau * j / sides
            wrinkle = drape * (.54*math.cos(3*a+handedness*(1.1+y*14.0))
                              + .27*math.sin(2*a+y*24.0))
            gather = 0.0
            cavity = 0.0
            for mid, direction, amplitude, width, bias in folds:
                phi = a - direction*handedness
                lobe = max(0.0, .28 + .72*math.cos(phi))**1.25
                arc = .23 + .77*lobe
                d = y - mid + bias*math.sin(phi) + .0034*(1.0-math.cos(2*phi))
                roll = math.exp(-((d+.0032)/(width*1.08))**2)
                trough = math.exp(-((d-.0049)/(width*.61))**2)
                gather += amplitude*arc*(.58*roll-1.06*trough)
                cavity = max(cavity, arc*trough)
            taper = 1.0-bp._smooth(-.0365,-.031,y)
            # Gain depth principally by pulling valleys in, not inflating
            # the whole outer profile or adding a second skin of fabric.
            wrinkle += max(-.0115, min(gather,.0055))*taper
            t = y
            sag = -.0007 * bp._smooth(-.24, -.12, y)*taper
            if -.122 <= y < -.031:
                wrinkle = min(wrinkle, .0428-max(rx,rz))
            if y >= -.031:
                # Keep the previously approved knit and sleeve/skin join
                # byte-equivalent at the source vertices.
                k = legacy_row[y]
                wrinkle = drape * (.54*math.cos(3*a+handedness*(1.1+k*.27))
                                  + .27*math.sin(2*a-k*.37))
                ease = min(1.0, k*.44, (len(legacy_row)-1-k)*.46) * bp._smooth(-.24, -.12, y)
                ease *= 1.0-bp._smooth(-.038,-.029,y)
                t += ease*(.0028*math.sin(2*a+handedness*.42+k*.53)
                           + .0012*math.cos(a-handedness*.65))
                sag = -.0007*ease
            verts.append(center + Vector(((rx+wrinkle)*math.cos(a),
                                          t, (rz+wrinkle)*math.sin(a)+sag)))
            creases.append(cavity*taper)
        if i:
            v = i*sides
            for j in range(sides):
                k = (j+1) % sides
                faces.append((v-sides+j, v-sides+k, v+k, v+j))
    knit_start = len(rings)-4
    cut = knit_start*sides
    # Shared row coordinates and skin weights: this is a sewn join between
    # two portions of one sleeve, not a second sleeve hidden under it.
    cuff = _mesh_from("field_jacket_draped_cuff", verts[:cut+sides], faces[:knit_start*sides])
    knit_verts = verts[cut:]
    knit_faces = [[idx-cut for idx in face] for face in faces[knit_start*sides:]]
    knit = _mesh_from("field_jacket_ribbed_cuff", knit_verts, knit_faces)
    uv = knit.data.uv_layers.new(name="UVMap")
    for poly in knit.data.polygons:
        indices = [knit.data.loops[li].vertex_index for li in poly.loop_indices]
        wraps = 0 in [idx%sides for idx in indices] and sides-1 in [idx%sides for idx in indices]
        for li, idx in zip(poly.loop_indices, indices):
            row, col = divmod(idx,sides)
            uv.data[li].uv = (1.0 if wraps and col==0 else col/sides, row/3)
    bp.add("PilotKnitCuff", knit, (.85, .85, .85, 1), {})
    bp.add("PilotSleeveCuff", cuff, (.77, .77, .78, 1.0), {})
    color = cuff.data.color_attributes.active_color
    for loop in cuff.data.loops:
        i, j = divmod(loop.vertex_index, sides)
        a = math.tau*j/sides
        # Fabric panel and a subtle gathered hem. Pigment stays black.
        shade = .88 + .075*math.cos(a + handedness*.45) - .23*creases[loop.vertex_index]
        color.data[loop.index].color = (shade, shade, shade, 1)
    # A single tailored seam with saddle stitches crosses the outer panel.
    # Sample the actual cloth quads so the stitch line follows the folds.
    seam_p, seam_f = [], []
    def on_panel(row, t, angle):
        j = math.floor(angle) % sides
        k = (j+1) % sides
        width = angle-math.floor(angle)
        low = verts[row*sides+j].lerp(verts[row*sides+k], width)
        high = verts[(row+1)*sides+j].lerp(verts[(row+1)*sides+k], width)
        radial = (low-center).lerp(high-center, t)
        return low.lerp(high, t) + Vector((radial.x, 0, radial.z)).normalized() * .00037
    for row in range(len(rings)-9, knit_start):
        base_angle = (2.85 if handedness < 0 else 3.35) + .10*(row-(len(rings)-9))
        for t0 in (.16, .61):
            t1 = t0 + .17
            i = len(seam_p)
            seam_p.extend([on_panel(row, t0, base_angle-.027), on_panel(row, t0, base_angle+.027),
                           on_panel(row, t1, base_angle+.043), on_panel(row, t1, base_angle-.011)])
            seam_f.append((i,i+1,i+2,i+3))
    seam = _mesh_from("field_jacket_flat_stitches", seam_p, seam_f)
    bp.add("PilotSleeveCuff", seam, (.94, .94, .94, 1.0), {})
    sleeve_rim = verts[-sides:]
    profile = [((v.x-center.x, v.z-center.z),
                (sleeve_rim[(i+1)%sides].x-center.x, sleeve_rim[(i+1)%sides].z-center.z))
               for i,v in enumerate(sleeve_rim)]
    return cuff, seam, knit, profile


def skin_single_sleeve(obj, up, fore, hand, center):
    groups = {name: obj.vertex_groups.new(name=name) for name in (up, fore, hand)}
    for v in obj.data.vertices:
        d = v.co.y - center.y
        upper = 1.0-bp._smooth(-.366, -.280, d)
        wrist = bp._smooth(-.041, .019, d)
        for name, w in ((up, upper), (fore, (1.0-upper)*(1.0-wrist)), (hand,(1.0-upper)*wrist)):
            if w > .000001:
                groups[name].add([v.index],w,"REPLACE")


def build_pilot_wrist_details(side, handedness, fore, hand, center):
    """Optional Vortex pieces. Follow the original wrist and never lengthen a bone."""
    cuff, seam, knit, sleeve_rim = tailored_field_cuff(center, handedness)
    skin_single_sleeve(cuff, f"upperarm.{side}", fore, hand, center)
    skin_single_sleeve(seam, f"upperarm.{side}", fore, hand, center)
    skin_single_sleeve(knit, f"upperarm.{side}", fore, hand, center)
    glove_rim = PILOT_HEM_PROFILE[side]

    def perimeter_radius(edges, cx, cz):
        hits = []
        for (x0,z0),(x1,z1) in edges:
            ex,ez=x1-x0,z1-z0
            det=cx*ez-cz*ex
            if abs(det)<1e-8:
                continue
            t=(x0*ez-z0*ex)/det
            u=(x0*cz-z0*cx)/det
            if t>0 and -.0001<=u<=1.0001:
                hits.append(t)
        return max(hits,default=.025)

    # Derive the skin outline from the real garment and glove borders.
    # A straight ruled surface between them prevents a false notch.
    rows = (-.039,-.029,-.022,PILOT_SLEEVE_HEM_Y,-.0135,-.010,PILOT_GLOVE_HEM_Y,-.002,.007)
    sides = 20
    verts, faces = [], []
    for k,y in enumerate(rows):
        t = min(1,max(0,(y-PILOT_SLEEVE_HEM_Y)/(PILOT_GLOVE_HEM_Y-PILOT_SLEEVE_HEM_Y)))
        for j in range(sides):
            a=math.tau*j/sides
            cx,cz=math.cos(a),math.sin(a)
            r0=perimeter_radius(sleeve_rim,cx,cz)-.00054
            r1=perimeter_radius(glove_rim,cx,cz)-.00058
            radius=r0+(r1-r0)*t
            # The hidden ends tuck in. The exposed section keeps a direct
            # contour; do not narrow prematurely before entering the glove.
            radius-= .0027*bp._smooth(PILOT_GLOVE_HEM_Y,.005,y)
            radius-= .0014*(1.0-bp._smooth(-.038,PILOT_SLEEVE_HEM_Y,y))
            verts.append(center+Vector((cx*radius,y,cz*radius)))
        if k:
            i0=k*sides
            for j in range(sides):
                j1=(j+1)%sides
                faces.append((i0-sides+j,i0+j,i0+j1,i0-sides+j1))
    skin = _mesh_from(f"pilot_exposed_wrist.{side}", verts, faces)
    bp.add("PilotWristSkin", skin, (.90,.90,.91,1.0), {})
    color = skin.data.color_attributes.active_color
    for item in skin.data.loops:
        i, j = divmod(item.vertex_index, sides)
        a = math.tau*j/sides
        warm = .91 + .044*math.cos(a+.4*handedness) + .018*math.sin(i*.96 + 2*a)
        color.data[item.index].color = (warm, warm*.98, warm*.973,1)
    # The visible strip should not collapse when two rotations are blended.
    # Interpolate mainly inside the sleeve, and keep the uncovered section
    # close to one rotation as the hand rolls the magazine through the pose.
    g_fore = skin.vertex_groups.new(name=fore)
    g_hand = skin.vertex_groups.new(name=hand)
    seam_weight = bp._smooth(-.041,.019,PILOT_SLEEVE_HEM_Y)
    for v in skin.data.vertices:
        y = v.co.y-center.y
        t = min(1,max(0,(y-PILOT_SLEEVE_HEM_Y)/(PILOT_GLOVE_HEM_Y-PILOT_SLEEVE_HEM_Y)))
        w = seam_weight + (.91-seam_weight)*t
        if y < PILOT_SLEEVE_HEM_Y:
            w *= bp._smooth(-.041,PILOT_SLEEVE_HEM_Y,y)
        g_fore.add([v.index],1.0-w,"REPLACE")
        if w > 0:
            g_hand.add([v.index],w,"REPLACE")


def build_meshes():
    for s, k in (("R", 1), ("L", -1)):
        up, fore, hand = f"upperarm.{s}", f"forearm.{s}", f"hand.{s}"
        ua, fa, hd = bp.BONE_SEGMENTS[up], bp.BONE_SEGMENTS[fore], bp.BONE_SEGMENTS[hand]
        # Macacão (manga) contínuo do ombro ao punho.
        pts = [ua[0], ua[0].lerp(ua[1], 0.5), ua[0].lerp(ua[1], 0.9), ua[1], fa[0].lerp(fa[1], 0.12),
               fa[0].lerp(fa[1], 0.5), fa[0].lerp(fa[1], 0.86), fa[1] + Vector((0, 0.012, 0))]
        # Manga na proporção do soldado do jogo (antes fina perto do aro do volante).
        radii = [0.072, 0.068, 0.062, 0.060, 0.055, 0.052, 0.042, 0.034]
        bp.add("Suit", nb.loft("sleeve", pts, radii, sides=12, up=(0, 0, 1)), bp.SUIT, [up, fore, hand])
        # Mantém o antebraço unido à manga; a peça do bíceps fica fora da câmera.
        elbow = nb.ellipsoid("elbow", (0.058, 0.058, 0.052), fa[0] + Vector((0.006 * k, 0.0, -0.03)), u_segments=8, v_segments=4)
        bp.add("Armor", elbow, bp.DARK, {fore: 0.6, up: 0.4})
        # Manopla NOVA: metal fosco, acabamento grafite e uma pequena marca carmim.
        gaunt = lambda t: (0.058 - 0.014 * t, 0.056 - 0.015 * t)  # noqa: E731
        bp.add("Armor", bp.bevel(plate("gauntlet", fore, (-40, 205), (0.14, 0.605), gaunt, k, 0.012, 0.004, 8, 4), 0.004), FP_PLATE, {fore: 1.0})
        bp.add("Armor", bp.bevel(plate("gauntlet_ridge", fore, (60, 120), (0.22, 0.565), gaunt, k, 0.008, 0.020, 3, 2), 0.003), bp.GREY, {fore: 1.0})
        bp.add("Armor", plate("gauntlet_under", fore, (215, 320), (0.2, 0.61), gaunt, k, 0.012, 0.0, 4, 3), bp.GREY, {fore: 1.0})
        # v3.1: placa vermelha no antebraço, perto do cotovelo (como o corpo)
        bp.add("Armor", bp.bevel(plate("gauntlet_red", fore, (-30, 100), (0.03, 0.13), gaunt, k, 0.012, 0.016, 5, 1), 0.003), bp.RED, {fore: 1.0})
        # The lower wrist is textile, not a rigid floating wrist ring.
        bp.add("Lights", plate("gauntlet_led", fore, (16, 26), (0.3, 0.57), gaunt, k, 0.004, 0.0215, 1, 3), bp.LIGHT_RED, {fore: 1.0})
        bp.add("Lights", plate("gauntlet_led2", fore, (19, 24), (0.713, 0.737), gaunt, k, 0.004, 0.0215, 1, 1), bp.LIGHT_RED, {fore: 1.0})
        # Punho da luva e mão: palma, placa das costas com LED, falanges com placas.
        # An actual layered transition, avoiding a hard crease on the wrist.
        cuff_offsets = [-.059, -.041, -.021, .000, .021]
        cuff_section = [(.031, .027), (.032, .029), (.032, .029), (.031, .027), (.028, .024)]
        cuff = nb.loft("elastic_glove_cuff", [fa[1] + Vector((0, off, 0)) for off in cuff_offsets],
                       cuff_section, sides=10, up=(0, 0, 1))
        bp.add("GloveTextile", cuff, GLOVE_SLATE, {})
        skin_wrist_cuff(cuff, fore, hand, fa[1])
        # Separate soft binding at the cut of the cuff, with the fabric edge
        # rolling into the sleeve instead of an unbroken hard armor cylinder.
        binding = nb.loft("woven_cuff_binding", [fa[1] - Vector((0, 0.015, 0)), fa[1] - Vector((0, 0.007, 0))],
                          [(0.0324, 0.0286), (0.0316, 0.0278)], sides=10, up=(0, 0, 1))
        bp.add("GloveTextile", binding, (0.55, 0.48, 0.48, 1.0), {})
        skin_wrist_cuff(binding, fore, hand, fa[1])
        # Luva = mão humana (MakeHuman CC0) reduzida, com pesos pelos ossos da mão/dedos.
        verts, faces, _ = human_hand(s)
        glove = _mesh_from(f"glove.{s}", verts, faces)  # rotação própria nos dois lados: sem espelho
        bp._decimate(glove, GLOVE_RATIO, keep_uv=False)
        bp.add("Gloves", glove, GLOVE_COAL, {})
        skin_glove(glove, s)
        color_leather_panels(glove, s)
        stitch_thumb_web(glove, s)
        top = max(v[2] for v in verts if 0.03 < v[1] - hd[0].y < 0.075)
        # Recessed wrist plate, curved fabric back, and separate grippy wraps.
        # Each fingertip detail is weighted to its own phalanx.
        back = nb.ellipsoid("dorsal_pad", (0.026, 0.035, 0.0058),
                            (hd[0].x + 0.002*k, hd[0].y + 0.048, top - 0.002), u_segments=10, v_segments=4)
        bp.add("GloveTextile", back, GLOVE_SLATE, {hand: 1.0})
        # A second layer of cut leather under the knuckle line gives the
        # standing pose its padded silhouette without swelling the fingers.
        y_pad = hd[0].y + 0.074
        for lateral in (-1, 1):
            x_pad = hd[0].x + lateral * 0.011
            neighborhood = [v[2] for v in verts if (v[0] - x_pad) ** 2 + (v[1] - y_pad) ** 2 < 0.014 ** 2]
            z_pad = min(top, max(neighborhood) if neighborhood else top - 0.002)
            bridge = nb.ellipsoid("knuckle_bridge", (0.0090, 0.0095, 0.00235),
                                  (x_pad, y_pad, z_pad - 0.0005), rotation=(0, 0, 10 * lateral),
                                  u_segments=6, v_segments=3)
            bp.add("Gloves", bridge, (0.73, 0.77, 0.80, 1.0), {hand: 1.0})
        stitch = nb.ellipsoid("seam_spine", (0.0014, 0.025, 0.0016),
                              (hd[0].x - 0.011*k, hd[0].y + 0.045, top + 0.004), u_segments=6, v_segments=3)
        bp.add("GloveTextile", stitch, GLOVE_STITCH, {hand: 1.0})
        # Staggered double-thread follows the side of the flexible dorsal insert.
        # Embedded into the textile surface (not bright floating beads).
        for side in (-1, 1):
            for dash in range(4):
                t = (dash - 1.5) / 2.0
                x = hd[0].x + 0.002 * k + side * (0.022 - 0.006 * t * t)
                y = hd[0].y + 0.048 + 0.024 * t
                z = top + 0.00075 - 0.0023 * t * t
                ang = math.degrees(math.atan(-side * 0.30 * t))
                thread = nb.ellipsoid("dorsal_topstitch", (0.00068, 0.0026, 0.00072),
                                      (x, y, z), rotation=(0, 0, ang), u_segments=5, v_segments=3)
                bp.add("GloveTextile", thread, (0.68, 0.65, 0.60, 1.0), {hand: 1.0})
        for name in ("thumb", "index", "middle", "ring", "pinky"):
            # Low textile ribs follow each phalanx. The toe is continuous
            # leather, not a rigid cap which separates during a tight grip.
            pad_specs = [(1, 0.45, (0.58, 0.63, 0.67, 1.0)),
                         (2, 0.38, (0.54, 0.56, 0.57, 1.0))]
            for segment, f, color in pad_specs:
                bone = f"{name}.0{segment}.{s}"
                a, b = bp.BONE_SEGMENTS[bone]
                mid = a.lerp(b, f)
                near = [v for v in verts if (Vector(v) - mid).length < 0.010]
                ztop = max(v[2] for v in near) if near else mid.z + 0.006
                # Taper with finger circumference so folds stay human-sized.
                width = (0.0066 if name in ("thumb", "index", "middle") else 0.0059) * (0.83 if segment == 2 else 1.0)
                d = b - a
                rotation = (0, 0, math.degrees(math.atan2(-d.x, d.y)))
                knuckle = nb.ellipsoid("finger_wrap", (width, min(d.length * 0.35, 0.010), 0.0018 if segment == 2 else 0.0022),
                                       (mid.x, mid.y, ztop - 0.0009), rotation=rotation, u_segments=7, v_segments=3)
                bp.add("GloveTextile", knuckle, color, {bone: 1.0})
        pilot_leather_glove(s, verts, faces)
        build_pilot_wrist_details(s, k, fore, hand, fa[1])


GLOVE_RATIO = 0.31
GLOVE_PAD = 1.10


def _mesh_from(name, verts, faces):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in verts], [], faces)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    return obj


# --- Poses ------------------------------------------------------------------------
pb = bp.pb


def ik(arm, s, wrist, pole):
    bp.update()
    ua, fa = pb(arm, f"upperarm.{s}"), pb(arm, f"forearm.{s}")
    shoulder = ua.matrix.translation.copy()
    l1, l2 = ua.bone.length, fa.bone.length
    to = Vector(wrist) - shoulder
    d = min(to.length, (l1 + l2) * 0.999)
    direction = to.normalized()
    cos_a = max(-1.0, min(1.0, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)))
    a = math.acos(cos_a)
    side = Vector(pole) - shoulder
    side = (side - direction * side.dot(direction)).normalized()
    elbow = shoulder + (direction * math.cos(a) + side * math.sin(a)) * l1
    bp.point_bone(arm, f"upperarm.{s}", elbow)
    bp.point_bone(arm, f"forearm.{s}", shoulder + direction * d)
    return (shoulder + direction * d - Vector(wrist)).length


def set_hand(arm, s, wrist, rotation, pole):
    error = ik(arm, s, wrist, pole)
    # Metade do giro da mão vai para o antebraço (a manopla acompanha, sem quebrar o punho).
    fa = pb(arm, f"forearm.{s}")
    rf = fa.matrix.to_3x3()
    rel = (rf.inverted() @ rotation).to_quaternion()
    twist = Quaternion((rel.w, 0.0, rel.y, 0.0))
    if twist.magnitude > 1e-6:
        twist.normalize()
        angle = 2.0 * math.atan2(twist.y, twist.w)
        new = rf @ Matrix.Rotation(angle * 0.62, 3, "Y")
        bp.set_world_rotation(arm, f"forearm.{s}", new)
    bp.set_world_rotation(arm, f"hand.{s}", rotation)
    return error


def fingers(arm, s, curl1, curl2, index=None, thumb=(-20.0, 25.0, -25.0)):
    """Dobra os dedos em volta do eixo X local (negativo = fecha para a palma)."""
    for name in ("index", "middle", "ring", "pinky"):
        c1, c2 = (index if (index and name == "index") else (curl1, curl2))
        pb(arm, f"{name}.01.{s}").rotation_quaternion = Quaternion((1, 0, 0), math.radians(c1))
        pb(arm, f"{name}.02.{s}").rotation_quaternion = Quaternion((1, 0, 0), math.radians(c2 * .74))
        pb(arm, f"{name}.03.{s}").rotation_quaternion = Quaternion((1, 0, 0), math.radians(c2 * .43))
    k = 1 if s == "R" else -1
    tx, tz, t2 = thumb
    pb(arm, f"thumb.01.{s}").rotation_quaternion = (Quaternion((0, 0, 1), math.radians(tz * k)) @ Quaternion((1, 0, 0), math.radians(tx)))
    pb(arm, f"thumb.02.{s}").rotation_quaternion = Quaternion((1, 0, 0), math.radians(t2))
    bp.update()


def gun_frame(grip, pitch=0.0, yaw=0.0, roll=0.0):
    return Vector(grip), bp.gun_basis(pitch, yaw, roll)


def right_on_grip(arm, grip, gun):
    rotation = gun @ HAND_IN_GUN_R
    wrist = grip - rotation @ PALM_R
    return set_hand(arm, "R", wrist, rotation, SHOULDER["R"] + Vector((0.35, 0.1, -0.35)))


def left_rotation_on_handguard(gun):
    """Mão esquerda sob o guarda-mão: palma para cima, dedos para a direita e à frente."""
    right, upv, back = gun.col[0], gun.col[1], gun.col[2]
    y = (right * 0.28 - back * 0.94 + upv * 0.06).normalized()
    z = (-upv * 0.88 - right * 0.46)
    z = (z - y * z.dot(y)).normalized()
    return Matrix((y.cross(z), y, z)).transposed()


def left_palm(arm, palm, rotation):
    wrist = palm - rotation @ PALM_L
    return set_hand(arm, "L", wrist, rotation, SHOULDER["L"] + Vector((-0.35, 0.0, -0.35)))


def grip_left_point(grip, gun):
    return grip + bp.gun_offset(gun, bp.GRIP_LEFT_G - bp.GRIP_RIGHT_G)


ERRORS: dict = {}
CURRENT = [""]


def hold(arm, grip, gun, trigger=(-24.0, -25.0), left=True):
    right_on_grip(arm, grip, gun)
    fingers(arm, "R", -69, -64, index=trigger, thumb=(-25.0, 18.0, -26.0))
    if left:
        e = left_palm(arm, grip_left_point(grip, gun), left_rotation_on_handguard(gun))
        ERRORS[CURRENT[0]] = max(ERRORS.get(CURRENT[0], 0.0), e)
        fingers(arm, "L", -39, -42, thumb=(-19.0, 14.0, -20.0))


def pose_idle(arm, t, f):
    p = 2 * math.pi * t
    breath = math.sin(p)
    grip, gun = gun_frame(GRIP_IDLE + Vector((0.002 * math.sin(p + 0.7), 0.0, 0.004 * breath)), 1.0 + 0.5 * breath, 3.5, 0.4 * math.sin(p + 1.3))
    hold(arm, grip, gun)


def pose_fire(arm, t, f):
    kick = t / 0.25 if t < 0.25 else (1.0 - (t - 0.25) / 0.75) ** 2
    grip, gun = gun_frame(GRIP_IDLE + Vector((0.004 * kick, -0.028 * kick, 0.008 * kick)), 1.0 + 4.5 * kick, 2.0 - 0.8 * kick, 1.2 * kick)
    squeeze = min(1.0, t / 0.15) if t < 0.5 else max(0.0, 1.0 - (t - 0.5) / 0.5)
    hold(arm, grip, gun, trigger=(-28.0 - 18.0 * squeeze, -30.0 - 20.0 * squeeze))


# Carregador: a mesma curva de weapons/weapon_model_animator.gd (magazine_pose).
MAG_PIVOT = Vector((0.0, -0.078, -0.078))
INSERT_FRACTION = 0.68


def magazine_pose(p, insert=INSERT_FRACTION):
    unlatch, eject, span, seat = 0.1, 0.3, 0.2, 0.08
    start = max(insert - span, eject)
    if p <= 0.0 or p >= 1.0:
        return 0.0, 0.0, True
    if p < unlatch:
        x = p / unlatch
        return 0.012 * x * x * (3 - 2 * x), 0.0, True
    if p < eject:
        e = ((p - unlatch) / (eject - unlatch)) ** 2
        return 0.012 + (0.26 - 0.012) * e, 18.0 * e, e < 0.999
    if p < start:
        return 0.26, 18.0, False
    if p < insert:
        tt = (p - start) / (insert - start)
        e = 1.0 - (1.0 - tt) ** 2
        return 0.26 * (1 - e), 9.0 * (1 - e), True
    if p < insert + seat:
        return -0.006 * math.sin((p - insert) / seat * math.pi), 0.0, True
    return 0.0, 0.0, True


def magazine_grab_point(grip, gun, p):
    """Ponto sob o fundo do carregador (onde a palma esquerda o segura), no mundo."""
    drop, pitch, _ = magazine_pose(p)
    a = math.radians(pitch)
    local = Vector((0.0, -0.125, -0.01))
    rotated = Vector((local.x, local.y * math.cos(a) - local.z * math.sin(a), local.y * math.sin(a) + local.z * math.cos(a)))
    in_model = MAG_PIVOT + rotated + Vector((0.0, -drop, 0.0))
    return grip + bp.gun_offset(gun, in_model - bp.GRIP_RIGHT_G)


def _smooth(a, b, x):
    return bp._smooth(a, b, x)


def pose_reload(arm, t, f):
    tilt = math.sin(math.pi * min(1.0, t / 0.9)) if t < 0.9 else 0.0
    grip, gun = gun_frame(GRIP_IDLE + Vector((-0.03 * tilt, -0.02 * tilt, 0.03 * tilt)), 1.0 + 12 * tilt, 2.0 + 10 * tilt, 28 * tilt)
    right_on_grip(arm, grip, gun)
    fingers(arm, "R", -69, -64, index=(-12.0, -10.0), thumb=(-25.0, 18.0, -26.0))
    handguard = grip_left_point(grip, gun)
    cup = Matrix((Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)))).transposed()
    right, upv = gun.col[0], gun.col[1]
    y = (right * 0.35 - gun.col[2] * 0.8).normalized()
    z = -upv
    z = (z - y * z.dot(y)).normalized()
    cup = Matrix((y.cross(z), y, z)).transposed()  # palma para cima, sob o carregador
    away = Vector((0.0, 0.2, -0.62))                 # fora da tela, na cintura
    if t < 0.1:
        palm = handguard.lerp(magazine_grab_point(grip, gun, 0.0), _smooth(0.0, 0.1, t))
        rot, curl = left_rotation_on_handguard(gun), (-40, -45)
    elif t < 0.3:
        palm, rot, curl = magazine_grab_point(grip, gun, t), cup, (-55, -60)
    elif t < 0.48:
        last = magazine_grab_point(grip, gun, 0.299)
        palm = last.lerp(away, _smooth(0.3, 0.38, t)).lerp(magazine_grab_point(grip, gun, 0.48), _smooth(0.4, 0.48, t))
        rot, curl = cup, (-55, -60)
    elif t < 0.76:
        palm, rot, curl = magazine_grab_point(grip, gun, t), cup, (-50, -55) if t < 0.68 else (-20, -15)
    else:
        palm = magazine_grab_point(grip, gun, 0.76).lerp(handguard, _smooth(0.76, 0.94, t))
        rot = cup.to_quaternion().slerp(left_rotation_on_handguard(gun).to_quaternion(), _smooth(0.76, 0.98, t)).to_matrix()
        curl = (-39, -42)
    left_palm(arm, palm, rot)
    fingers(arm, "L", curl[0], curl[1], thumb=(-19.0, 16.0, -20.0))


def pose_equip(arm, t, f):
    e = 1.0 - (1.0 - min(1.0, t / 0.85)) ** 3
    low = 1.0 - e
    grip, gun = gun_frame(GRIP_IDLE + Vector((0.05 * low, -0.08 * low, -0.30 * low)), 1.0 - 55 * low, 2.0 - 20 * low, 35 * low)
    right_on_grip(arm, grip, gun)
    fingers(arm, "R", -69, -64, index=(-24.0, -25.0), thumb=(-25.0, 18.0, -26.0))
    join = _smooth(0.45, 0.85, t)
    rest = Vector((-0.06, 0.32, -0.55))
    palm = rest.lerp(grip_left_point(grip, gun), join)
    left_palm(arm, palm, left_rotation_on_handguard(gun))
    fingers(arm, "L", -20 - 19 * join, -20 - 22 * join, thumb=(-19.0, 14.0, -20.0))


def pose_sprint(arm, t, f):
    p = 2 * math.pi * t
    bob = math.sin(2 * p)
    grip, gun = gun_frame(GRIP_IDLE + Vector((0.02 + 0.012 * math.sin(p), -0.05, -0.07 + 0.012 * bob)), -9 + 2 * bob, 10 + 3 * math.sin(p), -10)
    hold(arm, grip, gun, trigger=(-12.0, -10.0))


def pose_melee(arm, t, f):
    # Soco com a esquerda; a arma desce para a direita no golpe.
    out = _smooth(0.05, 0.25, t) * (1.0 - _smooth(0.55, 0.9, t))
    grip, gun = gun_frame(GRIP_IDLE + Vector((0.05 * out, -0.03 * out, -0.07 * out)), 1.0 - 16 * out, 2.0 - 14 * out, -18 * out)
    right_on_grip(arm, grip, gun)
    fingers(arm, "R", -69, -64, index=(-24.0, -25.0), thumb=(-25.0, 18.0, -26.0))
    handguard = grip_left_point(grip, gun)
    wind = Vector((-0.10, 0.30, -0.22))
    strike = Vector((-0.02, 0.62, -0.10))
    if t < 0.22:
        palm = handguard.lerp(wind, _smooth(0.0, 0.22, t))
    elif t < 0.36:
        palm = wind.lerp(strike, _smooth(0.22, 0.34, t))
    elif t < 0.5:
        palm = strike
    else:
        palm = strike.lerp(handguard, _smooth(0.5, 0.92, t))
    fist = Matrix((Vector((0, 0, -1)), Vector((0, 1, 0)), Vector((1, 0, 0)))).transposed()  # nós dos dedos para a frente
    blend = _smooth(0.04, 0.2, t) * (1.0 - _smooth(0.7, 0.9, t))
    rot = left_rotation_on_handguard(gun).to_quaternion().slerp(fist.to_quaternion(), blend).to_matrix()
    left_palm(arm, palm, rot)
    close = blend
    fingers(arm, "L", -39 - 48 * close, -42 - 47 * close, thumb=(-19.0 - 26 * close, 14.0, -20.0 - 23 * close))


ANIMATIONS = [  # nome, quadros (30 fps), pose
    ("fp_idle", 60, pose_idle), ("fp_fire", 6, pose_fire), ("fp_reload", 54, pose_reload),
    ("fp_equip", 18, pose_equip), ("fp_sprint", 20, pose_sprint), ("fp_melee", 21, pose_melee)]
LOOPS = ["fp_idle", "fp_sprint"]


def build_animations(arm):
    for name, frames, fn in ANIMATIONS:
        CURRENT[0] = name
        bp.make_action(arm, name, frames, fn, DEFORM_BONES)
        for fc in bp._fcurves(arm.animation_data.action):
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
    bp.reset_pose(arm)


def build():
    nb.reset()
    bpy.context.scene.render.fps = FPS
    bp.PARTS.clear()
    bp.BONE_SEGMENTS.clear()
    armature = build_armature()
    for name, head, tail, _ in bone_layout():
        bp.BONE_SEGMENTS[name] = (Vector(head), Vector(tail))
    build_meshes()
    bp.SMOOTH_ANGLE["Gloves"] = 78.0
    bp.SMOOTH_ANGLE["GloveTextile"] = 82.0
    bp.SMOOTH_ANGLE["PilotAnatomicalGlove"] = 90.0
    bp.SMOOTH_ANGLE["PilotLeatherPanels"] = 86.0
    bp.SMOOTH_ANGLE["PilotWristSkin"] = 93.0
    bp.KEEP_UV.add("PilotKnitCuff")
    report = bp.assemble(armature, bp.PARTS, MESH_MATERIALS)
    build_animations(armature)
    bpy.context.scene.frame_set(0)
    nb.export_glb(GLB, export_force_sampling=False)
    bp.write_glb_import(GLB, MESH_MATERIALS)
    for name, tris in sorted(report.items()):
        print(f"  {name:8s} {tris:6d} triângulos")
    for name, err in sorted(ERRORS.items()):
        print(f"  mão esquerda fora do alcance em '{name}': até {err * 100:.1f} cm")
    print(f"BRACOS_FP {sum(report.values())} triângulos, {len(armature.data.bones)} ossos, "
          f"{len(ANIMATIONS)} animações -> {GLB.relative_to(ROOT)}")


if __name__ == "__main__":
    build()

