"""Outer cosmetic trim for five fictional NOVA props; original game volumes untouched.

Run: blender -b --python-exit-code 1 -P tools/blender/refine_atelier_panels.py
Trims have one mesh per gun, and are placed against the real imported surfaces.
Perspective: +Y points to the muzzle in Blender, Z is up.
"""
import math
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
MODELS = ROOT / "assets/models/weapons/aurora"
OUTPUT = ROOT / "assets/models/weapons/atelier_top"
OUTPUT.mkdir(parents=True, exist_ok=True)

# id, donor mesh, distinctive metal/paint swatch and surface recipes. Coordinates
# deliberately keep out of the grips, sight aperture, and barrel/cell pivots.
CATALOG = {
    "relay": ("relay_atelier", "BC8759", [
        ("bus", -.024, -.112, .021, .046), ("bus", .024, -.112, .021, .046),
        ("rails", -.037, .204, .023, .068), ("rails", .037, .204, .023, .068),
    ]),
    "zephyr_pulse": ("zephyr_atelier", "B3583A", [
        ("tiles", -.020, -.061, .016, .047), ("tiles", .020, -.061, .016, .047),
        ("fins", -.031, .192, .020, .108), ("fins", .031, .192, .020, .108),
    ]),
    "vesper": ("vesper_slide", "C48E6B", [
        ("slide", -.022, -.021, .015, .051), ("slide", .022, -.021, .015, .051),
    ]),
    "caldera": ("caldera", "AC4939", [
        ("tiles", -.019, -.093, .016, .039), ("tiles", .019, -.093, .016, .039),
        ("fins", -.042, .228, .026, .108), ("fins", .042, .228, .026, .108),
    ]),
    "meridian": ("meridian", "879B91", [
        ("bus", -.019, -.112, .015, .051), ("bus", .019, -.112, .015, .051),
        ("rails", -.025, .340, .015, .082), ("rails", .025, .340, .015, .082),
    ]),
}


def material(name, rgb, metal, roughness):
    value = [int(rgb[i:i+2], 16) / 255 for i in (0, 2, 4)]
    linear = [c/12.92 if c < .04045 else ((c+.055)/1.055)**2.4 for c in value]
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*linear, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = mat.diffuse_color
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def chamfer(x, y, w, l, k=.18, skew=0.0):
    return [(x + u*w + v*skew, y+v*l) for u,v in [
        (-.5+k,-.5),(.5-k,-.5),(.5,-.5+k),(.5,.5-k),
        (.5-k,.5),(-.5+k,.5),(-.5,.5-k),(-.5,-.5+k)
    ]]


def circle(x, y, r):
    return [(x+math.cos(math.tau*k/10)*r, y+math.sin(math.tau*k/10)*r) for k in range(10)]


def build(id, donor, color, details):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(MODELS / (donor + ".glb")))
    sources = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if len(sources) != 1:
        raise RuntimeError(f"Expected one solid donor for {donor}")
    original = sources[0]
    vertices = [original.matrix_world @ v.co for v in original.data.vertices]
    polygons = [p.vertices[:] for p in original.data.polygons]
    panel_surface = BVHTree.FromPolygons(vertices, polygons)

    points, faces, slots = [], [], []

    def extrusion(outline, slot, low, high, *, edge=.07):
        x_center = sum(x for x, _ in outline) / len(outline)
        y_center = sum(y for _, y in outline) / len(outline)
        base = len(points)
        shape = []
        for shrink, z in ((0, low), (0, high-.00045), (edge, high)):
            for x0, y0 in outline:
                x = x0 + (x_center-x0) * shrink
                y = y0 + (y_center-y0) * shrink
                hit, *_ = panel_surface.ray_cast(Vector((x,y,.35)), Vector((0,0,-1)))
                if hit is None:
                    raise ValueError(f"{id} trim does not fit surface at ({x:.4f},{y:.4f})")
                shape.append((x,y,hit.z+z))
        top = [p[2] for p in shape[len(outline)*2:]]
        if max(top)-min(top) > .022:
            raise ValueError(f"{id} trim crosses discontinuous donor at ({x_center:.4f},{y_center:.4f})")
        points.extend(shape)
        n = len(outline)
        faces.append(tuple(base+q for q in range(n-1,-1,-1)))
        slots.append(slot)
        for row in range(2):
            for i in range(n):
                a = base+row*n+i
                b = base+row*n+(i+1)%n
                faces.append((a,b,b+n,a+n))
                slots.append(slot)
        # Triangulate fan against the body instead of one flat cap on a slope.
        h, *_ = panel_surface.ray_cast(Vector((x_center,y_center,.35)), Vector((0,0,-1)))
        if h is None or max(top+[h.z+high])-min(top+[h.z+high]) > .022:
            raise ValueError(f"{id} trim center crosses a discontinuous donor")
        middle = len(points)
        points.append((x_center,y_center,h.z+high))
        for i in range(n):
            faces.append((base+n*2+i, base+n*2+(i+1)%n, middle))
            slots.append(slot)

    def mark(shape, slot=2, lift=.0030):
        extrusion(shape, slot, lift-.0004, lift)

    for design, x, y, w, l in details:
        lean = w*.12*(1 if x>0 else -1)
        extrusion(chamfer(x,y,w,l,skew=lean), 0, -.0019, .0026)
        if design=="bus":
            mark(chamfer(x,y+.002,w*.41,l*.56,skew=lean*.4))
            for a in (-1,1):
                mark(circle(x,y+a*l*.36,w*.13),slot=1)
        elif design=="rails":
            for a in (-1,1):
                mark(chamfer(x+a*w*.22,y,w*.17,l*.76,skew=lean*.4),slot=1)
            for k in range(3):
                mark(chamfer(x,y+(k-1)*l*.17,w*.23,l*.095),slot=2 if k==0 else 1)
        elif design=="fins":
            for k in range(5):
                mark(chamfer(x,y+(k-2)*l*.158,w*.69,l*.078,skew=lean*2.2),slot=1 if k%3 else 2,lift=.0038)
        elif design=="tiles":
            mark(chamfer(x,y-.007,w*.57,l*.43,skew=lean*1.8))
            for k in range(2):
                mark(chamfer(x,y+.006+k*.005,w*.41,l*.053),slot=1)
        elif design=="slide":
            # Teeth are molded into a channel, not a solid block above the pistol.
            for k in range(5):
                mark(chamfer(x,y+(k-2)*l*.13,w*.58,l*.078,skew=lean*1.8),slot=1,lift=.0041)
            mark(chamfer(x,y+l*.37,w*.47,l*.09),lift=.0033)

    for obj in list(bpy.context.scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    mesh = bpy.data.meshes.new(id + "_outer_trim")
    mesh.from_pydata(points, [], faces)
    mesh.update()
    for mat in [
        material("Encaixe fosfatizado", "37434E", .30, .58),
        material("Friso acetinado", "7B8990", .62, .39),
        material("Insígnia do módulo", color, .16, .52),
    ]:
        mesh.materials.append(mat)
    for p, idx in zip(mesh.polygons, slots):
        p.material_index = idx
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("Acabamento_" + id, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{id}_trim.glb"),
                              use_selection=True, export_animations=False)
    print(id, sum(len(p.vertices)-2 for p in mesh.polygons), "tris, 3 materials")


for name, recipe in CATALOG.items():
    build(name, *recipe)
