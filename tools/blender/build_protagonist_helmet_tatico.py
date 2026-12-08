"""Capacete tático do protagonista do Project NOVA (referência 2026-12-07).

Uso:
  blender -b --python-exit-code 1 -P build_protagonist_helmet_tatico.py -- --out PASTA [--render]

Eixos Blender: X lateral, +Y frente, Z cima. Origem no centro do capacete,
na altura dos olhos; ao anexar ao osso da cabeça, ajustar o offset conforme
o README gerado junto aos arquivos.
Dimensões externas alvo: 21,0 cm (largura) x 29,0 cm (altura) x 27,0 cm
(profundidade), para cabeça adulta de referência ~15,5 x 24 x 20 cm com
folga interna e espessura de casco de ~8-15 mm nas placas.
"""
import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

ap = argparse.ArgumentParser()
ap.add_argument("--out", type=Path, required=True)
ap.add_argument("--render", action="store_true")
args = ap.parse_args(sys.argv[sys.argv.index("--") + 1:])
OUT = args.out.resolve()
OUT.mkdir(parents=True, exist_ok=True)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for coll in list(bpy.data.collections):
    if coll.name != "Collection":
        bpy.data.collections.remove(coll)


def material(name, color, metallic, roughness):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.diffuse_color = (*color, 1.0)
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


PRETO_FOSCO = material("capacete_preto_fosco", (0.012, 0.013, 0.015), 0.25, 0.52)
GRAFITE = material("capacete_grafite", (0.020, 0.022, 0.026), 0.30, 0.48)
METAL_ESCURO = material("capacete_metal_escuro", (0.035, 0.038, 0.042), 0.60, 0.38)
VISOR = material("capacete_visor", (0.004, 0.006, 0.010), 0.65, 0.16)
EMBLEMA = material("capacete_emblema", (0.55, 0.58, 0.62), 0.65, 0.32)
BORRACHA = material("capacete_borracha", (0.008, 0.008, 0.009), 0.05, 0.78)

PARTS = []


def finish(obj, mat, smooth=True, bevel=0.0):
    if mat:
        obj.data.materials.append(mat)
    if smooth:
        for poly in obj.data.polygons:
            poly.use_smooth = True
    if bevel > 0:
        mod = obj.modifiers.new("Chanfro", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        mod.limit_method = "ANGLE"
    wn = obj.modifiers.new("NormaisPonderadas", "WEIGHTED_NORMAL")
    wn.keep_sharp = True
    # UV simples por projeção frontal, suficiente para materiais sem textura.
    if not obj.data.uv_layers:
        uv = obj.data.uv_layers.new(name="UVMap")
        for poly in obj.data.polygons:
            for li in poly.loop_indices:
                v = obj.data.vertices[obj.data.loops[li].vertex_index].co
                uv.data[li].uv = (v.x * 2.0 + 0.5, v.z * 2.0 + 0.5)
    PARTS.append(obj)
    return obj


def mesh_object(name, verts, faces, mat, smooth=False, bevel=0.0):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return finish(obj, mat, smooth, bevel)


def superellipse_point(angle, rx, ry, cy, exponent=3.3):
    c, s = math.cos(angle), math.sin(angle)
    x = rx * math.copysign(abs(c) ** (2.0 / exponent), c)
    y = cy + ry * math.copysign(abs(s) ** (2.0 / exponent), s)
    return x, y


# Perfil do casco: (z, raio_x, raio_y, centro_y). Frente = +Y.
SHELL_PROFILE = [
    (-0.150, 0.066, 0.088, -0.014),
    (-0.125, 0.080, 0.102, -0.012),
    (-0.085, 0.090, 0.117, -0.008),
    (-0.035, 0.103, 0.125, -0.004),
    (0.015, 0.104, 0.126, -0.003),
    (0.065, 0.100, 0.121, -0.005),
    (0.105, 0.090, 0.109, -0.007),
    (0.132, 0.073, 0.095, -0.009),
    (0.148, 0.046, 0.061, -0.011),
]


def shell_radius_at(z):
    prof = SHELL_PROFILE
    if z <= prof[0][0]:
        return prof[0][1:]
    for a, b in zip(prof, prof[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * t for i in (1, 2, 3))
    return prof[-1][1:]


def loft(name, profile, mat, segments=24, angle_start=0.0, angle_end=math.tau,
         cap_top=False, exponent=3.3):
    verts, faces = [], []
    full = abs((angle_end - angle_start) - math.tau) < 1e-6
    cols = segments if full else segments + 1
    for z, rx, ry, cy in profile:
        for i in range(cols):
            ang = angle_start + (angle_end - angle_start) * i / segments
            x, y = superellipse_point(ang, rx, ry, cy, exponent)
            verts.append((x, y, z))
    rows = len(profile)
    for r in range(rows - 1):
        for i in range(segments):
            a = r * cols + i
            b = r * cols + (i + 1) % cols
            c = (r + 1) * cols + (i + 1) % cols
            d = (r + 1) * cols + i
            faces.append((a, b, c, d))
    if cap_top:
        top_z = profile[-1][0] + 0.012
        center = len(verts)
        verts.append((0.0, profile[-1][3], top_z))
        base = (rows - 1) * cols
        for i in range(segments):
            faces.append((base + i, base + (i + 1) % cols, center))
    return mesh_object(name, verts, faces, mat)


# 1) Estrutura principal
loft("EstruturaPrincipal", SHELL_PROFILE, PRETO_FOSCO, cap_top=True)

# 2) Painéis superiores (grafite): faixa sobre o topo, seguindo o casco.
top_profile = [(z, rx + 0.0025, ry + 0.0025, cy)
               for z, rx, ry, cy in SHELL_PROFILE if z >= 0.065]
loft("PaineisSuperiores", top_profile, PRETO_FOSCO, cap_top=True)

# 3) Proteção traseira: placa na nuca.
back_profile = [(z, rx + 0.003, ry + 0.003, cy)
                for z, rx, ry, cy in SHELL_PROFILE if -0.13 <= z <= 0.09]
loft("ProtecaoTraseira", back_profile, GRAFITE, segments=14,
     angle_start=math.radians(205), angle_end=math.radians(335))


def front_patch(name, rows, mat, lift=0.0035):
    """Placa sobre a frente do casco. rows: (z, meia_largura_relativa)."""
    verts, faces = [], []
    cols = 13
    for z, half in rows:
        rx, ry, cy = shell_radius_at(z)
        for i in range(cols):
            t = -1.0 + 2.0 * i / (cols - 1)
            ang = math.pi / 2 - t * half
            x, y = superellipse_point(ang, rx + lift, ry + lift, cy)
            verts.append((x, y, z))
    for r in range(len(rows) - 1):
        for i in range(cols - 1):
            a = r * cols + i
            faces.append((a, a + 1, a + cols + 1, a + cols))
    obj = mesh_object(name, verts, faces, mat)
    sol = obj.modifiers.new("Espessura", "SOLIDIFY")
    sol.thickness = 0.004
    sol.offset = 0.0
    return obj


# 4) Moldura profunda + visor recuado, largo e fechando em V.
front_patch("MolduraVisor", [
    (-0.072, 0.08), (-0.042, 0.46), (-0.006, 0.80),
    (0.028, 0.85), (0.056, 0.78), (0.072, 0.62),
], BORRACHA, lift=0.0015)
front_patch("VisorFrontal", [
    (-0.066, 0.04), (-0.038, 0.40), (-0.004, 0.73),
    (0.026, 0.78), (0.050, 0.70), (0.064, 0.54),
], VISOR, lift=0.006)

# 5) Proteção da mandíbula/queixo, abaixo do visor.
front_patch("ProtecaoMandibula", [
    (-0.152, 0.08), (-0.132, 0.36), (-0.102, 0.60),
    (-0.078, 0.68), (-0.060, 0.38),
], GRAFITE, lift=0.003)

# 6) Sobrancelha / barra frontal acima do visor.
front_patch("BarraFrontal", [
    (0.082, 0.60), (0.104, 0.68), (0.128, 0.52),
], PRETO_FOSCO, lift=0.004)


def box(name, loc, size, mat, rot=(0, 0, 0), bevel=0.003):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(obj, mat, smooth=False, bevel=bevel)


def cylinder(name, loc, radius, depth, mat, rot=(0, math.pi / 2, 0), vertices=36):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    return finish(obj, mat, smooth=True, bevel=0.002)


# 7) Módulos laterais: disco auricular + bloco tecnológico, espelhados.
for side, label in ((1, "Direito"), (-1, "Esquerdo")):
    cylinder(f"ModuloLateral{label}", (side * 0.102, -0.008, -0.012),
             0.044, 0.014, GRAFITE)
    cylinder(f"ModuloLateral{label}Anel", (side * 0.108, -0.008, -0.012),
             0.032, 0.010, PRETO_FOSCO)
    cylinder(f"ModuloLateral{label}Centro", (side * 0.112, -0.008, -0.012),
             0.020, 0.010, METAL_ESCURO)

# 8) Emblema triangular frontal (contorno) + triângulo pequeno no queixo.
def triangle_emblem(name, center, size, mat, tilt=0.0):
    cx, cy, cz = center
    pts = [(0.0, size * 0.62), (-size * 0.55, -size * 0.45), (size * 0.55, -size * 0.45)]
    for i in range(3):
        x1, z1 = pts[i]
        x2, z2 = pts[(i + 1) % 3]
        length = math.hypot(x2 - x1, z2 - z1)
        ang = math.atan2(z2 - z1, x2 - x1)
        box(f"{name}{i + 1}",
            (cx + (x1 + x2) / 2, cy, cz + (z1 + z2) / 2),
            (length, 0.003, abs(size) * 0.10), mat,
            rot=(tilt, -ang, 0), bevel=0.001)


rx, ry, cy = shell_radius_at(0.104)
triangle_emblem("EmblemaTriangular", (0.0, cy + ry + 0.009, 0.104), -0.036, EMBLEMA, tilt=-0.18)
rx, ry, cy = shell_radius_at(-0.128)
triangle_emblem("EmblemaQueixo", (0.0, cy + ry + 0.008, -0.128), 0.016, EMBLEMA, tilt=0.30)



# 10) Passada de detalhe fino (qualidade acima de leveza, a pedido do dono).
# Linhas de junção entre placas.
for nome, z in (("JuncaoSuperior", 0.065), ("JuncaoInferior", -0.032)):
    rx, ry, cy = shell_radius_at(z)
    loft(nome, [(z - 0.002, rx + 0.0012, ry + 0.0012, cy),
                (z + 0.002, rx + 0.0012, ry + 0.0012, cy)], BORRACHA)
# Placa da testa sob a barra frontal.
# Crista central e placas laterais do topo.



# Placas independentes angulares (silhueta facetada da referência).
box("PlacaTopoCentral", (0, -0.012, 0.140), (0.072, 0.150, 0.010), GRAFITE,
    rot=(0.07, 0, 0), bevel=0.004)
for side, label in ((1, "Direita"), (-1, "Esquerda")):
    box(f"PlacaTopo{label}", (side * 0.064, -0.010, 0.118),
        (0.048, 0.145, 0.008), PRETO_FOSCO, rot=(0.05, side * 0.55, 0), bevel=0.003)
    box(f"PlacaLateral{label}", (side * 0.096, 0.012, 0.042),
        (0.010, 0.105, 0.085), GRAFITE, rot=(0.12, 0, side * 0.18), bevel=0.003)
    box(f"PlacaMandibula{label}", (side * 0.066, 0.062, -0.082),
        (0.040, 0.032, 0.095), PRETO_FOSCO, rot=(0.28, side * 0.15, side * 0.38), bevel=0.003)
    box(f"PlacaSobreModulo{label}", (side * 0.104, -0.010, 0.038),
        (0.010, 0.085, 0.040), PRETO_FOSCO, rot=(0, 0, side * 0.25), bevel=0.004)
    box(f"PlacaSobModulo{label}", (side * 0.100, 0.020, -0.078),
        (0.010, 0.068, 0.048), GRAFITE, rot=(0.15, 0, side * -0.45), bevel=0.004)

# Placas segmentadas curvas da nuca e junções do topo (referência).
for i, (z0, z1) in enumerate(((0.045, 0.085), (-0.005, 0.038), (-0.058, -0.012), (-0.112, -0.065))):
    prof = []
    for z in (z0, z1):
        rx, ry, cy = shell_radius_at(z)
        prof.append((z, rx + 0.006, ry + 0.006, cy))
    loft(f"PlacaNuca{i + 1}", prof, GRAFITE if i % 2 == 0 else PRETO_FOSCO,
         segments=24, angle_start=math.radians(212), angle_end=math.radians(328))
for nome, z in (("JuncaoTopo1", 0.092), ("JuncaoTopo2", 0.122)):
    rx, ry, cy = shell_radius_at(z)
    loft(nome, [(z - 0.0018, rx + 0.0012, ry + 0.0012, cy),
                (z + 0.0018, rx + 0.0012, ry + 0.0012, cy)], BORRACHA)


for side, label in ((1, "Direita"), (-1, "Esquerda")):
    box(f"PlacaDiagonal{label}", (side * 0.094, 0.032, -0.055),
        (0.008, 0.078, 0.105), GRAFITE, rot=(0.55, 0, side * 0.12), bevel=0.003)
    box(f"PlacaTemporal{label}", (side * 0.096, -0.020, 0.075),
        (0.012, 0.120, 0.070), PRETO_FOSCO, rot=(-0.35, 0, side * 0.10), bevel=0.003)
for i, (z, w) in enumerate(((0.070, 0.135), (0.012, 0.150), (-0.048, 0.140), (-0.105, 0.118))):
    rx, ry, cy = shell_radius_at(z)
    box(f"PainelTraseiro{i + 1}", (0, cy - ry - 0.004, z),
        (w, 0.012, 0.050), PRETO_FOSCO,
        rot=(-0.10, 0, 0), bevel=0.005)
box("JuncaoTraseiraCentral", (0, -0.132, -0.010), (0.008, 0.010, 0.210),
    BORRACHA, bevel=0.002)

# Raiz modular para anexar ao osso da cabeça.
root = bpy.data.objects.new("CapaceteProtagonista", None)
bpy.context.collection.objects.link(root)
for obj in PARTS:
    obj.parent = root

# Estatísticas e dimensões reais.
deps = bpy.context.evaluated_depsgraph_get()
tris = 0
mins = Vector((1e9, 1e9, 1e9))
maxs = Vector((-1e9, -1e9, -1e9))
for obj in PARTS:
    ev = obj.evaluated_get(deps)
    tris += sum(len(p.vertices) - 2 for p in ev.data.polygons)
    for corner in ev.bound_box:
        world = ev.matrix_world @ Vector(corner)
        mins = Vector(map(min, mins, world))
        maxs = Vector(map(max, maxs, world))
dims = maxs - mins
print(f"CAPACETE triangulos={tris} dimensoes_cm="
      f"{dims.x * 100:.1f}x{dims.z * 100:.1f}x{dims.y * 100:.1f} "
      f"min={tuple(round(v, 3) for v in mins)} max={tuple(round(v, 3) for v in maxs)}")

bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "capacete_protagonista.blend"))
for obj in bpy.data.objects:
    obj.select_set(obj in PARTS or obj is root)
bpy.ops.export_scene.gltf(
    filepath=str(OUT / "capacete_protagonista.glb"), export_format="GLB",
    use_selection=True, export_apply=True, export_yup=True)

if args.render:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 28
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 600
    scene.render.resolution_y = 600
    scene.render.film_transparent = False
    world = bpy.data.worlds.new("Fundo")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.16, 0.17, 0.19, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.7
    scene.world = world

    def light(name, loc, energy, size=0.6):
        data = bpy.data.lights.new(name, "AREA")
        data.energy = energy
        data.shape = "DISK"
        data.size = size
        obj = bpy.data.objects.new(name, data)
        obj.location = loc
        bpy.context.collection.objects.link(obj)
        obj.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()

    light("LuzPrincipal", (0.7, 0.9, 0.8), 60)
    light("LuzPreenchimento", (-0.8, 0.5, 0.2), 25)
    light("LuzContorno", (0.0, -0.9, 0.6), 45)

    cam_data = bpy.data.cameras.new("Camera")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 0.42
    cam = bpy.data.objects.new("Camera", cam_data)
    bpy.context.collection.objects.link(cam)
    scene.camera = cam
    views = {
        "frente": (0, 1.2, 0.0), "costas": (0, -1.2, 0.0),
        "perfil_direito": (1.2, 0, 0.0), "perfil_esquerdo": (-1.2, 0, 0.0),
        "superior": (0, 0.001, 1.2), "inferior": (0, 0.001, -1.2),
        "perspectiva": (0.75, 0.95, 0.45),
    }
    renders = OUT / "renders"
    renders.mkdir(exist_ok=True)
    for name, loc in views.items():
        cam.location = loc
        cam.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(renders / f"{name}.png")
        bpy.ops.render.render(write_still=True)
    print("CAPACETE renders ok")
print("CAPACETE pronto")
