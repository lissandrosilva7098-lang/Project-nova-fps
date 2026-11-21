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
