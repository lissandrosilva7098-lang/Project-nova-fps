"""Biblioteca de modelagem do Projeto NOVA para o Blender (bpy) em modo headless.

Roda com o Blender oficial como módulo Python (pacote `bpy` do PyPI, publicado
pela Blender Foundation) ou dentro do executável do Blender:
    python tools/blender/build_assets.py              (com o pacote bpy instalado)
    blender --background --python tools/blender/build_assets.py

Convenções (iguais às do jogo):
  - unidade = metro; frente do objeto = +Y do Blender (vira -Z no Godot), cima = +Z;
  - as malhas saem com UV em projeção de caixa na escala do mundo
    (1 unidade de UV = UV_METERS metros), para a densidade de textura ser a mesma
    em todas as peças;
  - cada peça é exportada como .obj (um material por arquivo) para o Godot.
"""
import math
from pathlib import Path

import bpy  # precisa vir antes de bmesh/mathutils no pacote bpy do PyPI
import bmesh
from mathutils import Euler, Matrix, Vector

UV_METERS = 1.0


def reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def mesh_object(name: str, bm: bmesh.types.BMesh):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    return _link(bpy.data.objects.new(name, mesh))


def box(name, size, location=(0, 0, 0), rotation=(0, 0, 0), bevel=0.0, segments=2):
    """Caixa com chanfro real (modificador Bevel aplicado depois)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    obj = mesh_object(name, bm)
    obj.location = location
    obj.rotation_euler = Euler([math.radians(a) for a in rotation])
    if bevel > 0.0:
        add_bevel(obj, bevel, segments)
    return obj


def cylinder(name, radius, depth, location=(0, 0, 0), rotation=(0, 0, 0), sides=12, bevel=0.0, segments=2):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=sides, radius1=radius, radius2=radius, depth=depth)
    obj = mesh_object(name, bm)
    obj.location = location
    obj.rotation_euler = Euler([math.radians(a) for a in rotation])
    if bevel > 0.0:
        add_bevel(obj, bevel, segments)
    return obj


def wedge(name, size, location=(0, 0, 0), rotation=(0, 0, 0), taper=0.5, bevel=0.0):
    """Caixa cujo topo é mais estreito na frente (formas de coronha, empunhadura, ombreira)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        if v.co.z > 0 and v.co.y > 0:
            v.co.z -= taper * 0.5
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    obj = mesh_object(name, bm)
    obj.location = location
    obj.rotation_euler = Euler([math.radians(a) for a in rotation])
    if bevel > 0.0:
        add_bevel(obj, bevel, 2)
    return obj


def add_bevel(obj, width, segments=2, angle=35.0):
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(angle)
    mod.harden_normals = True
    return mod


def cut(target, cutter, apply_now=False):
    """Diferença booleana (ventilações, rasgos, encaixes). O cortador some no fim."""
    mod = target.modifiers.new(f"Cut_{cutter.name}", "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.solver = "EXACT"
    mod.object = cutter
    cutter.display_type = "WIRE"
    cutter.hide_render = True
    cutter["nova_cutter"] = True
    # Booleanos antes do chanfro: o bevel trabalha também as bordas do corte.
    target.modifiers.move(len(target.modifiers) - 1, 0)
    return mod


def array(obj, count, offset):
    mod = obj.modifiers.new("Array", "ARRAY")
    mod.count = count
    mod.use_relative_offset = False
    mod.use_constant_offset = True
    mod.constant_offset_displace = offset
    obj.modifiers.move(len(obj.modifiers) - 1, 0)
    return mod


def join(name, objects):
    """Aplica modificadores e junta as peças em um objeto (uma malha por material)."""
    for obj in objects:
        apply_modifiers(obj)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    if len(objects) > 1:
        bpy.ops.object.join()
    result = bpy.context.view_layer.objects.active
    result.name = name
    result.data.name = name
    return result


def apply_modifiers(obj):
    bpy.context.view_layer.objects.active = obj
    for mod in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)


def delete_cutters():
    for obj in list(bpy.data.objects):
        if obj.get("nova_cutter"):
            bpy.data.objects.remove(obj, do_unlink=True)


def finish(obj, smooth_angle=35.0):
    """Normais com sombreamento suave por ângulo e UV de caixa na escala do mundo."""
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0001)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv = bm.loops.layers.uv.verify()
    origin = obj.location
    for face in bm.faces:
        n = face.normal
        axis = max(range(3), key=lambda i: abs(n[i]))
        for loop in face.loops:
            p = loop.vert.co + origin
            if axis == 0:
                u, v = p.y, p.z
            elif axis == 1:
                u, v = p.x, p.z
            else:
                u, v = p.x, p.y
            loop[uv].uv = (u / UV_METERS, v / UV_METERS)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = True
    # Suaviza só onde o ângulo é pequeno (bordas duras continuam duras).
    if hasattr(mesh, "set_sharp_from_angle"):
        mesh.set_sharp_from_angle(angle=math.radians(smooth_angle))
    return obj


def triangles(obj) -> int:
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def export_obj(obj, path: Path) -> int:
    """Exporta só este objeto, em coordenadas do próprio objeto, com UV e normais."""
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    saved = obj.location.copy()
    obj.location = (0, 0, 0)
    bpy.ops.wm.obj_export(
        filepath=str(path), export_selected_objects=True, export_uv=True, export_normals=True,
        export_materials=False, export_triangulated_mesh=True, apply_modifiers=True,
        forward_axis="NEGATIVE_Z", up_axis="Y", global_scale=1.0)
    obj.location = saved
    return triangles(obj)


def godot_position(blender_location) -> tuple:
    """Posição do Blender (Z para cima, frente +Y) convertida para o Godot (Y para cima, frente -Z)."""
    x, y, z = blender_location
    return (round(x, 5), round(z, 5), round(-y, 5))


# --- Acréscimos da Fase 02.4 (Vórtice Nêmesis) -------------------------------------


def cone(name, radius1, radius2, depth, location=(0, 0, 0), rotation=(0, 0, 0), sides=12, bevel=0.0, segments=2):
    """Tronco de cone (raio1 embaixo, raio2 em cima, eixo Z local): bocais, anéis afunilados."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=sides, radius1=radius1, radius2=radius2, depth=depth)
    obj = mesh_object(name, bm)
    obj.location = location
    obj.rotation_euler = Euler([math.radians(a) for a in rotation])
    if bevel > 0.0:
        add_bevel(obj, bevel, segments)
    return obj


def ellipsoid(name, radii, location=(0, 0, 0), rotation=(0, 0, 0), u_segments=12, v_segments=8):
    """Esfera achatada/alongada (núcleos de energia)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u_segments, v_segments=v_segments, radius=1.0)
    bmesh.ops.scale(bm, vec=Vector(radii), verts=bm.verts)
    obj = mesh_object(name, bm)
    obj.location = location
    obj.rotation_euler = Euler([math.radians(a) for a in rotation])
    return obj


def ring(name, radius, tube, location=(0, 0, 0), rotation=(0, 0, 0), sides=16, tube_sides=6, arc=360.0, arc_start=0.0):
    """Toro (eixo Z local). Com `arc` < 360 vira um arco aberto, com as pontas fechadas."""
    bm = bmesh.new()
    closed = arc >= 359.9
    steps = sides if closed else max(2, int(round(sides * arc / 360.0)))
    columns = []
    for i in range(steps + (0 if closed else 1)):
        a = math.radians(arc_start + arc * i / steps)
        center = Vector((math.cos(a) * radius, math.sin(a) * radius, 0.0))
        out = Vector((math.cos(a), math.sin(a), 0.0))
        col = []
        for j in range(tube_sides):
            b = 2.0 * math.pi * j / tube_sides
            col.append(bm.verts.new(center + out * (math.cos(b) * tube) + Vector((0, 0, math.sin(b) * tube))))
        columns.append(col)
    count = len(columns) if closed else len(columns) - 1
    for i in range(count):
        a, b = columns[i], columns[(i + 1) % len(columns)]
        for j in range(tube_sides):
            k = (j + 1) % tube_sides
            bm.faces.new((a[j], b[j], b[k], a[k]))
    if not closed:
        bm.faces.new(list(reversed(columns[0])))
        bm.faces.new(columns[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = mesh_object(name, bm)
    obj.location = location
    obj.rotation_euler = Euler([math.radians(a) for a in rotation])
    return obj


def set_pivot(obj, pivot) -> None:
    """Move a malha para que `pivot` (coordenada do Blender) vire a origem local.

    Peças animadas pelo jogo (núcleo que pulsa, carregador que sai) precisam do pivô
    no próprio centro; a posição vai para o nó da cena (ver godot_position)."""
    offset = Vector(pivot)
    for v in obj.data.vertices:
        v.co -= offset
    obj.data.update()


def godot_triangle_count(objs) -> int:
    return sum(triangles(o) for o in objs)


# --- Acréscimos da Fase 02.4 (personagem com esqueleto) -----------------------
# Funções novas, usadas por build_protagonist.py. Nada acima mudou.

def grid_box(name, size, location=(0, 0, 0), rotation=(0, 0, 0), cuts=1):
    """Caixa subdividida (cortes em todas as arestas), base para placas curvas."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    if cuts > 0:
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    obj = mesh_object(name, bm)
    obj.location = location
    obj.rotation_euler = Euler([math.radians(a) for a in rotation])
    return obj


def deform(obj, fn):
    """Aplica fn(Vector local) -> Vector a cada vértice (modela curvas, afunilamentos, bojos)."""
    for v in obj.data.vertices:
        v.co = Vector(fn(v.co.copy()))
    obj.data.update()
    return obj


def loft(name, points, radii, sides=8, caps=True, up=(0.0, 1.0, 0.0)):
    """Tubo ao longo de uma polilinha: um anel elíptico (rx, ry) por ponto.

    Os anéis ficam perpendiculares ao caminho; `up` orienta o eixo ry. Serve para
    membros com articulação suave (vários anéis perto do joelho/cotovelo), cabos e golas.
    """
    pts = [Vector(p) for p in points]
    bm = bmesh.new()
    rings = []
    ref = Vector(up)
    for i, c in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        u = t.cross(ref)
        if u.length < 1e-4:
            u = t.cross(Vector((1.0, 0.0, 0.0)))
        u.normalize()
        w = u.cross(t).normalized()
        rx, ry = radii[i] if isinstance(radii[i], (tuple, list)) else (radii[i], radii[i])
        ring = []
        for k in range(sides):
            a = 2.0 * math.pi * k / sides
            ring.append(bm.verts.new(c + u * (math.cos(a) * rx) + w * (math.sin(a) * ry)))
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(sides):
            bm.faces.new((r0[k], r0[(k + 1) % sides], r1[(k + 1) % sides], r1[k]))
    if caps:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mesh_object(name, bm)


def set_color(obj, rgba, name="Color"):
    """Cor por vértice (canto de face) para zonas de cor num só material."""
    mesh = obj.data
    attr = mesh.color_attributes.get(name) or mesh.color_attributes.new(name=name, type="BYTE_COLOR", domain="CORNER")
    for item in attr.data:
        item.color = rgba
    mesh.color_attributes.active_color = attr
    return obj


def bind(obj, weights):
    """Pesos fixos por osso para todos os vértices (peça rígida ou mistura constante)."""
    total = sum(weights.values())
    indices = list(range(len(obj.data.vertices)))
    for bone, w in weights.items():
        group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
        group.add(indices, w / total, "REPLACE")
    return obj


def export_glb(path: Path, **extra) -> None:
    """GLB com esqueleto, pele e uma animação por faixa NLA (Y para cima, frente -Z no Godot)."""
    path.parent.mkdir(parents=True, exist_ok=True)
    options = dict(
        filepath=str(path), export_format="GLB", export_yup=True, export_apply=False,
        export_skins=True, export_animations=True, export_animation_mode="NLA_TRACKS",
        export_materials="EXPORT", export_image_format="NONE", export_vertex_color="ACTIVE",
        export_def_bones=False, export_optimize_animation_size=True)
    options.update(extra)
    bpy.ops.export_scene.gltf(**options)


# --- Acréscimos da Fase 3 (protagonista v2 e braços em 1ª pessoa) ---------------
# Funções novas; nada acima mudou.

def shell(name, fn, nu, nv, thickness, inside=None, offset=0.0):
    """Placa sólida que acompanha uma superfície paramétrica `fn(u, v) -> ponto` (u, v em [0, 1]).

    A face de baixo fica a `offset` da superfície e a de cima a `offset + thickness`, ao
    longo da normal (calculada por diferenças finitas). `inside` (ponto ou função
    ponto -> ponto) diz para que lado é "dentro": a normal é virada para fora dele.
    As paredes da borda saem a 90°, então um Bevel por ângulo chanfra só o contorno.
    """
    bm = bmesh.new()
    eps = 1e-3
    top, bot = [], []
    for j in range(nv + 1):
        v = j / nv
        row_top, row_bot = [], []
        for i in range(nu + 1):
            u = i / nu
            p = Vector(fn(u, v))
            du = Vector(fn(min(u + eps, 1.0), v)) - Vector(fn(max(u - eps, 0.0), v))
            dv = Vector(fn(u, min(v + eps, 1.0))) - Vector(fn(u, max(v - eps, 0.0)))
            n = du.cross(dv)
            n = n.normalized() if n.length > 1e-12 else Vector((0.0, 0.0, 1.0))
            if inside is not None:
                c = Vector(inside(p)) if callable(inside) else Vector(inside)
                if n.dot(p - c) < 0.0:
                    n = -n
            row_bot.append(bm.verts.new(p + n * offset))
            row_top.append(bm.verts.new(p + n * (offset + thickness)))
        top.append(row_top)
        bot.append(row_bot)
    for j in range(nv):
        for i in range(nu):
            bm.faces.new((top[j][i], top[j][i + 1], top[j + 1][i + 1], top[j + 1][i]))
            bm.faces.new((bot[j][i], bot[j + 1][i], bot[j + 1][i + 1], bot[j][i + 1]))
    rim = ([(0, i) for i in range(nu)] + [(j, nu) for j in range(nv)]
           + [(nv, i) for i in range(nu, 0, -1)] + [(j, 0) for j in range(nv, 0, -1)])
    for a, b in zip(rim, rim[1:] + rim[:1]):
        bm.faces.new((bot[a[0]][a[1]], bot[b[0]][b[1]], top[b[0]][b[1]], top[a[0]][a[1]]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mesh_object(name, bm)


def limb_surface(a, b, radii, angles, span, hint=(0.0, 1.0, 0.0), power=2.0):
    """Superfície em volta do segmento a→b para `shell`: u percorre `angles` (graus; 0 = lado
    perpendicular a `hint`, 90 = lado de `hint`), v percorre `span` (fração do segmento).
    `radii` = (rx, ry) ou função t -> (rx, ry); `power` > 2 deixa a seção mais quadrada."""
    a, b = Vector(a), Vector(b)
    axis = b - a
    d = axis.normalized()
    side = d.cross(Vector(hint))
    if side.length < 1e-6:
        side = d.cross(Vector((1.0, 0.0, 0.0)))
    side.normalize()
    front = side.cross(d).normalized()
    e = 2.0 / power

    def fn(u, v):
        t = span[0] + (span[1] - span[0]) * v
        th = math.radians(angles[0] + (angles[1] - angles[0]) * u)
        rx, ry = radii(t) if callable(radii) else radii
        c, s = math.cos(th), math.sin(th)
        return a + axis * t + side * (math.copysign(abs(c) ** e, c) * rx) + front * (math.copysign(abs(s) ** e, s) * ry)
    return fn


def axis_inside(a, b):
    """Para `shell(inside=...)`: ponto mais próximo no segmento a→b."""
    a, b = Vector(a), Vector(b)
    ab = b - a

    def fn(p):
        t = max(0.0, min(1.0, (Vector(p) - a).dot(ab) / ab.length_squared))
        return a + ab * t
    return fn


def star_outline(points=4, outer=1.0, inner=0.16, minor=0.42, stretch=1.35):
    """Contorno da estrela do NOVA (unitário, plano XY): 4 pontas principais (a vertical
    mais longa), 4 pontas diagonais curtas e cintura fina entre elas."""
    out = []
    for i in range(points * 2):
        a = math.pi / 2 + math.pi * i / points
        r = outer if i % 2 == 0 else minor
        if i % 2 == 0 and i % 4 == 0:
            r *= stretch  # pontas de cima e de baixo mais longas
        out.append((math.cos(a) * r, math.sin(a) * r))
        a2 = a + math.pi / (points * 2)
        out.append((math.cos(a2) * inner, math.sin(a2) * inner))
    return out


def extrude_outline(name, outline, scale, depth, location=(0, 0, 0), normal=(0, 0, 1), up=(0, 1, 0)):
    """Prisma a partir de um contorno 2D (estrela, emblemas), de frente para `normal`."""
    bm = bmesh.new()
    n = Vector(normal).normalized()
    upv = Vector(up)
    x = upv.cross(n)
    if x.length < 1e-6:
        x = Vector((1.0, 0.0, 0.0)).cross(n)
    x.normalize()
    y = n.cross(x).normalized()
    c = Vector(location)
    lo, hi = [], []
    for px, py in outline:
        p = c + x * (px * scale) + y * (py * scale)
        lo.append(bm.verts.new(p))
        hi.append(bm.verts.new(p + n * depth))
    center_lo = bm.verts.new(c)
    center_hi = bm.verts.new(c + n * depth)
    count = len(outline)
    for i in range(count):
        j = (i + 1) % count
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
        bm.faces.new((center_hi, hi[i], hi[j]))
        bm.faces.new((center_lo, lo[j], lo[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mesh_object(name, bm)


def finish_keep_uv(obj, smooth_angle=60.0):
    """Como `finish`, mas preserva o UV já gravado (capa com textura própria)."""
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    mesh = obj.data
    for poly in mesh.polygons:
        poly.use_smooth = True
    if hasattr(mesh, "set_sharp_from_angle"):
        mesh.set_sharp_from_angle(angle=math.radians(smooth_angle))
    return obj
