"""Braços em 1ª pessoa do protagonista v2 (antebraços + luvas com dedos articulados).

Modelo ORIGINAL do Projeto NOVA, gerado por script no Blender (headless), com as mesmas
peças/paleta/materiais do protagonista v2 (build_protagonist.py): manopla branca, faixa
vermelha no punho, LED azul, luva preta com placas nos nós dos dedos.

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
  - malhas Armor (protagonist_arms), Suit (protagonist_undersuit) e Lights (protagonist_visor).
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import build_protagonist as bp  # noqa: E402
import nova_bpy as nb  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Quaternion, Vector  # noqa: E402

ROOT = bp.ROOT
GLB = ROOT / "assets/models/characters/nova_fp_arms.glb"
FPS = 30
MESH_MATERIALS = {"Armor": "protagonist_arms", "Suit": "protagonist_undersuit", "Lights": "protagonist_core"}

# --- Posição da arma em repouso (coordenadas da câmera no Blender: x direita, y frente,
# z cima). Origem do osso fp_weapon = GripRight da Vórtice Nêmesis.
GRIP_IDLE = Vector((0.205, 0.44, -0.255))
SHOULDER = {"R": Vector((0.25, -0.03, -0.36)), "L": Vector((-0.06, 0.31, -0.38))}
UPPER_LEN, FORE_LEN, HAND_LEN = 0.33, 0.32, 0.09
FINGERS = [  # nome, deslocamento lateral (para o lado do polegar = -), comprimentos
    ("index", -0.027, (0.046, 0.042)), ("middle", -0.009, (0.05, 0.045)),
    ("ring", 0.009, (0.047, 0.042)), ("pinky", 0.026, (0.038, 0.034))]
THUMB = ((-0.032, 0.018, -0.014), (-0.62, 0.78, -0.1), (0.042, 0.036))

# Mão direita na empunhadura: eixos da mão no espaço da arma (direita, cima, trás).
# y = punho → nós dos dedos (para a frente e para baixo, ao longo da empunhadura);
# z = costas da mão (para a direita da arma); a palma fica 3 cm para o lado da arma.
_Y = Vector((0.0, -0.6, -0.8)).normalized()
_Z = Vector((1.0, 0.0, 0.0))
HAND_IN_GUN_R = Matrix((_Y.cross(_Z), _Y, _Z)).transposed()
PALM_R = Vector((0.0, 0.05, -0.03))     # palma no espaço da mão (GripRight)
PALM_L = Vector((0.0, 0.05, -0.026))    # palma esquerda (lado -z = palma)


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
        for name, side, (l1, l2) in FINGERS:
            base = knuckle + Vector((side * k, 0.0, -0.004))
            mid = base + Vector((0, l1, 0))
            bones += [(f"{name}.01.{s}", base, mid, f"hand.{s}"), (f"{name}.02.{s}", mid, mid + Vector((0, l2, 0)), f"{name}.01.{s}")]
        off, direction, (l1, l2) = THUMB
        base = wrist + Vector((off[0] * k, off[1], off[2]))
        d = Vector((direction[0] * k, direction[1], direction[2])).normalized()
        bones += [(f"thumb.01.{s}", base, base + d * l1, f"hand.{s}"), (f"thumb.02.{s}", base + d * l1, base + d * (l1 + l2), f"thumb.01.{s}")]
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


DEFORM_BONES = [b[0] for b in bone_layout() if b[0] != "fp_root"]


# --- Malhas ----------------------------------------------------------------------
def plate(name, bone, angles, span, radii, k, thick, offset=0.0, nu=6, nv=4):
    a, b = bp.BONE_SEGMENTS[bone]
    fn = nb.limb_surface(a, b, radii, bp.mirror_angles(angles, k), span, hint=(0.0, 0.0, 1.0), power=2.3)
    return nb.shell(name, fn, nu, nv, thick, inside=nb.axis_inside(a, b), offset=offset)


def segment_box(name, bone, width, thick, extend=0.006, drop=0.0):
    """Falange: caixa chanfrada ao longo do osso (passa um pouco da junta)."""
    a, b = bp.BONE_SEGMENTS[bone]
    length = (b - a).length + extend
    obj = bp.rounded(name, (width, length, thick), (0, 0, 0), cuts=0)
    obj.location = a.lerp(b, 0.5) + Vector((0, 0, drop))
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = Vector((0, 1, 0)).rotation_difference((b - a).normalized())
    return obj


def build_meshes():
    for s, k in (("R", 1), ("L", -1)):
        up, fore, hand = f"upperarm.{s}", f"forearm.{s}", f"hand.{s}"
        ua, fa, hd = bp.BONE_SEGMENTS[up], bp.BONE_SEGMENTS[fore], bp.BONE_SEGMENTS[hand]
        # Macacão (manga) contínuo do ombro ao punho.
        pts = [ua[0], ua[0].lerp(ua[1], 0.5), ua[0].lerp(ua[1], 0.9), ua[1], fa[0].lerp(fa[1], 0.12),
               fa[0].lerp(fa[1], 0.5), fa[0].lerp(fa[1], 0.86), fa[1] + Vector((0, 0.012, 0))]
        radii = [0.056, 0.052, 0.047, 0.046, 0.045, 0.043, 0.039, 0.034]
        bp.add("Suit", nb.loft("sleeve", pts, radii, sides=12, up=(0, 0, 1)), bp.SUIT, [up, fore, hand])
        # Braço: placa branca do bíceps e cotoveleira preta.
        bp.add("Armor", bp.bevel(plate("bicep", up, (-60, 150), (0.35, 0.86), (0.06, 0.058), k, 0.016, 0.0, 6, 3), 0.004), bp.WHITE, {up: 1.0})
        elbow = nb.ellipsoid("elbow", (0.045, 0.045, 0.04), fa[0] + Vector((0.006 * k, 0.0, -0.03)), u_segments=10, v_segments=6)
        bp.add("Armor", elbow, bp.DARK, {fore: 0.6, up: 0.4})
        # Manopla: placa superior branca, inferior cinza, faixa vermelha e LED azul.
        gaunt = lambda t: (0.047 + 0.011 * t, 0.045 + 0.009 * t)  # noqa: E731
        bp.add("Armor", bp.bevel(plate("gauntlet", fore, (-40, 205), (0.14, 0.84), gaunt, k, 0.018, 0.004, 9, 5), 0.005), bp.WHITE, {fore: 1.0})
        bp.add("Armor", bp.bevel(plate("gauntlet_ridge", fore, (60, 120), (0.22, 0.74), gaunt, k, 0.008, 0.022, 3, 3), 0.003), bp.WHITE_2, {fore: 1.0})
        bp.add("Armor", plate("gauntlet_under", fore, (215, 320), (0.2, 0.8), gaunt, k, 0.012, 0.0, 4, 3), bp.GREY, {fore: 1.0})
        bp.add("Armor", bp.bevel(plate("wrist_red", fore, (-60, 240), (0.85, 0.95), (0.06, 0.056), k, 0.012, 0.004, 10, 1), 0.003), bp.RED, {fore: 1.0})
        bp.add("Lights", plate("gauntlet_led", fore, (16, 26), (0.3, 0.7), gaunt, k, 0.004, 0.0215, 1, 3), bp.LIGHT_RED, {fore: 1.0})
        bp.add("Lights", plate("gauntlet_led2", fore, (16, 26), (0.74, 0.79), gaunt, k, 0.004, 0.0215, 1, 1), bp.LIGHT_RED, {fore: 1.0})
        # Punho da luva e mão: palma, placa das costas com LED, falanges com placas.
        cuff = nb.loft("cuff", [fa[1] - Vector((0, 0.012, 0)), fa[1] + Vector((0, 0.016, 0))], [(0.041, 0.034), (0.039, 0.031)], sides=12, up=(0, 0, 1))
        bp.add("Suit", cuff, bp.DARK, {hand: 0.5, fore: 0.5})
        palm = bp.rounded("palm", (0.084, 0.094, 0.03), hd[0] + Vector((0.002 * k, 0.046, -0.004)), cuts=0)
        bp.add("Suit", bp.bevel(palm, 0.009, 2), bp.GLOVE, {hand: 1.0})
        back = bp.rounded("hand_plate", (0.066, 0.062, 0.01), hd[0] + Vector((0.004 * k, 0.05, 0.015)), cuts=0)
        bp.add("Armor", bp.bevel(back, 0.004, 1), bp.WHITE, {hand: 1.0})
        bp.add("Lights", nb.box("hand_led", (0.012, 0.012, 0.004), hd[0] + Vector((0.02 * k, 0.035, 0.021))), bp.LIGHT_RED, {hand: 1.0})
        for name, _, _ in FINGERS + [("thumb", 0, 0)]:
            for n in (1, 2):
                bone = f"{name}.0{n}.{s}"
                width = 0.021 if name != "pinky" else 0.018
                seg = segment_box("finger", bone, width, 0.021 if n == 1 else 0.019)
                bp.add("Suit", bp.bevel(seg, 0.0065, 2), bp.GLOVE, {bone: 1.0})
                if n == 1 and name != "thumb":
                    a, b = bp.BONE_SEGMENTS[bone]
                    knuckle = nb.box("knuckle", (width * 0.8, 0.022, 0.006), a.lerp(b, 0.42) + Vector((0, 0, 0.012)))
                    bp.add("Armor", bp.bevel(knuckle, 0.002, 1), bp.WHITE_2, {bone: 1.0})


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
        new = rf @ Matrix.Rotation(angle * 0.5, 3, "Y")
        bp.set_world_rotation(arm, f"forearm.{s}", new)
    bp.set_world_rotation(arm, f"hand.{s}", rotation)
    return error


def fingers(arm, s, curl1, curl2, index=None, thumb=(-20.0, 25.0, -25.0)):
    """Dobra os dedos em volta do eixo X local (negativo = fecha para a palma)."""
    for name, _, _ in FINGERS:
        c1, c2 = (index if (index and name == "index") else (curl1, curl2))
        pb(arm, f"{name}.01.{s}").rotation_quaternion = Quaternion((1, 0, 0), math.radians(c1))
        pb(arm, f"{name}.02.{s}").rotation_quaternion = Quaternion((1, 0, 0), math.radians(c2))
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
    y = (right * 0.62 - back * 0.55 + upv * 0.1).normalized()
    z = (-upv * 0.95 - right * 0.3)
    z = (z - y * z.dot(y)).normalized()
    return Matrix((y.cross(z), y, z)).transposed()


def left_palm(arm, palm, rotation):
    wrist = palm - rotation @ PALM_L
    return set_hand(arm, "L", wrist, rotation, SHOULDER["L"] + Vector((-0.35, 0.0, -0.35)))


def grip_left_point(grip, gun):
    return grip + bp.gun_offset(gun, bp.GRIP_LEFT_G - bp.GRIP_RIGHT_G)


ERRORS: dict = {}
CURRENT = [""]


def hold(arm, grip, gun, trigger=(-28.0, -30.0), left=True):
    right_on_grip(arm, grip, gun)
    fingers(arm, "R", -78, -82, index=trigger, thumb=(-35.0, 30.0, -30.0))
    if left:
        e = left_palm(arm, grip_left_point(grip, gun), left_rotation_on_handguard(gun))
        ERRORS[CURRENT[0]] = max(ERRORS.get(CURRENT[0], 0.0), e)
        fingers(arm, "L", -62, -70, thumb=(-10.0, 35.0, -15.0))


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
    fingers(arm, "R", -78, -82, index=(-12.0, -10.0), thumb=(-35.0, 30.0, -30.0))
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
        rot, curl = (cup if t < 0.85 else left_rotation_on_handguard(gun)), (-62, -70)
    left_palm(arm, palm, rot)
    fingers(arm, "L", curl[0], curl[1], thumb=(-10.0, 30.0, -15.0))


def pose_equip(arm, t, f):
    e = 1.0 - (1.0 - min(1.0, t / 0.85)) ** 3
    low = 1.0 - e
    grip, gun = gun_frame(GRIP_IDLE + Vector((0.05 * low, -0.08 * low, -0.30 * low)), 1.0 - 55 * low, 2.0 - 20 * low, 35 * low)
    right_on_grip(arm, grip, gun)
    fingers(arm, "R", -78, -82, index=(-28.0, -30.0), thumb=(-35.0, 30.0, -30.0))
    join = _smooth(0.45, 0.85, t)
    rest = Vector((-0.06, 0.32, -0.55))
    palm = rest.lerp(grip_left_point(grip, gun), join)
    left_palm(arm, palm, left_rotation_on_handguard(gun))
    fingers(arm, "L", -20 - 42 * join, -20 - 50 * join, thumb=(-10.0, 35.0, -15.0))


def pose_sprint(arm, t, f):
    p = 2 * math.pi * t
    bob = math.sin(2 * p)
    grip, gun = gun_frame(GRIP_IDLE + Vector((0.02 + 0.012 * math.sin(p), -0.05, -0.07 + 0.012 * bob)), -28 + 3 * bob, 38 + 4 * math.sin(p), -24)
    hold(arm, grip, gun, trigger=(-12.0, -10.0))


def pose_melee(arm, t, f):
    # Soco com a esquerda; a arma desce para a direita no golpe.
    out = _smooth(0.05, 0.25, t) * (1.0 - _smooth(0.55, 0.9, t))
    grip, gun = gun_frame(GRIP_IDLE + Vector((0.05 * out, -0.03 * out, -0.07 * out)), 1.0 - 16 * out, 2.0 - 14 * out, -18 * out)
    right_on_grip(arm, grip, gun)
    fingers(arm, "R", -78, -82, index=(-28.0, -30.0), thumb=(-35.0, 30.0, -30.0))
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
    rot = left_rotation_on_handguard(gun) if blend < 0.5 else fist
    left_palm(arm, palm, rot)
    close = blend
    fingers(arm, "L", -62 - 30 * close, -70 - 35 * close, thumb=(-10.0 - 40 * close, 35.0, -15.0 - 30 * close))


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
