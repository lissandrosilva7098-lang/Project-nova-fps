"""Visual NOVA surface pass, authored on Project NOVA Git 1c69508.

Run with Blender 4.3+ in background; output the actual Lúmen P4 Slide GLB,
the Lúmen Receiver GLB, the actual Vórtice Nêmesis Body OBJ, and two
UV descriptors. Input paths
must point to the corresponding untouched Git-base assets. The remaining
model parts, optical anchor, contact surfaces and moving-node roles stay
exactly as the game authored them.
"""
from __future__ import annotations

import argparse
import itertools
import json
from pathlib import Path
import sys

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
ATLAS_SIZE = (2048, 1024)
CHART = (1024, 256)
PAD = 12
DIRS = [(0, 1), (0, -1), (2, 1), (2, -1), (1, 1), (1, -1)]
RECEIVER_CHARTS = [(0, 1), (0, -1)]
RECEIVER_BOUNDS = [(-.040, .040), (-.064, .255), (-.035, .045)]
BOUNDS = {
    "lumen": [(-.050, .050), (-.062, .291), (-.018, .090)],
    "vortex": [(-.060, .060), (-.179, .577), (-.060, .103)],
}


def project(p, idx, bounds, directions=DIRS):
    axis, sign = directions[idx]
    u, v = {0: (1, 2), 2: (1, 0), 1: (0, 2)}[axis]
    cu = (p[u] - bounds[u][0]) / (bounds[u][1] - bounds[u][0])
    cv = (p[v] - bounds[v][0]) / (bounds[v][1] - bounds[v][0])
    if sign == -1:
        cu = 1 - cu
    if not (-.001 <= cu <= 1.001 and -.001 <= cv <= 1.001):
        raise ValueError(f"Projected point outside authored chart: {p}")
    return tuple(((idx % 2, idx // 2)[i] * CHART[i] + PAD + c * (CHART[i] - 2 * PAD)) / ATLAS_SIZE[i]
                 for i, c in enumerate((cu, cv)))


def chart_index(n):
    a = max(range(3), key=lambda i: abs(n[i]))
    return DIRS.index((a, 1 if n[a] >= 0 else -1))


def write_descriptor(shapes, variant, cfg, directions=DIRS, receiver_bounds=None):
    meta = {"mesh": variant, "atlas": ATLAS_SIZE, "chart": CHART, "pad": PAD,
            "directions": directions, "bounds": BOUNDS[variant], "shapes": shapes,
            "receiver_bounds": receiver_bounds}
    (cfg / f"{variant}_uv.json").write_text(json.dumps(meta), encoding="utf-8")


def pixels(co):
    return tuple(round(x * sz, 3) for x, sz in zip(co, ATLAS_SIZE))



def service_plates(slide, coat_index):
    """Make two shallow satin-steel shoulders on the moving cover.

    Ray-project the cosmetic part onto the original cover; the rest of the
    pistol (especially the glove contact region) is never consulted or moved.
    """
    import bmesh
    from mathutils.bvhtree import BVHTree
    original = slide.data
    body = [p.vertices[:] for p in original.polygons if p.material_index == coat_index]
    tree = BVHTree.FromPolygons([v.co for v in original.vertices], body, all_triangles=True)
    outline = [(-.016,.053),(-.007,.061),(.000,.064),(.023,.063),(.029,.061),
               (.020,.057),(.004,.057),(-.003,.053)]
    titanium = next(m for m in original.materials if m.name == "Titânio Cetim")
    chart_center = tuple(sum(q[i] for q in outline)/len(outline) for i in range(2))
    plates = []
    for side in (-1,1):
        verts = []
        for inset, rise in ((1.0,-.00027),(1.0,.00050),(.86,.00106)):
            for py,pz in outline:
                y = chart_center[0]+(py-chart_center[0])*inset
                z = chart_center[1]+(pz-chart_center[1])*inset
                hit,_,_,_ = tree.ray_cast(Vector((side*.08,y,z)),Vector((-side,0,0)),.08)
                if hit is None:
                    raise ValueError(f"Service plate crossed the original shell: {y}, {z}")
                x = min(abs(hit.x)+rise,.0388)
                verts.append((side*x,y,z))
        width = len(outline)
        faces = [tuple(range(width*2,width*3)),tuple(reversed(range(width)))]
        for j in range(2):
            faces.extend((j*width+n,j*width+(n+1)%width,
                          (j+1)*width+(n+1)%width,(j+1)*width+n)
                         for n in range(width))
        mesh = bpy.data.meshes.new("Chapa de serviço")
        mesh.from_pydata(verts,[],faces)
        mesh.update(calc_edges=True)
        bm = bmesh.new(); bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        bm.to_mesh(mesh); bm.free()
        uv_name = original.uv_layers.active.name if original.uv_layers.active else "UVMap"
        uv = mesh.uv_layers.new(name=uv_name)
        for i,loop in enumerate(mesh.loops):
            point = mesh.vertices[loop.vertex_index].co
            uv.data[i].uv = (point.y*5,point.z*5)
        ob = bpy.data.objects.new("Chapa de serviço",mesh)
        bpy.context.collection.objects.link(ob)
        mesh.materials.append(titanium)
        plates.append(ob)
    bpy.ops.object.select_all(action="DESELECT")
    slide.select_set(True)
    for p in plates:
        p.select_set(True)
    bpy.context.view_layer.objects.active=slide
    bpy.ops.object.join()

def finish_lumen(source, receiver_source, cfg):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    slide = next(o for o in bpy.context.scene.objects if o.type == "MESH")
    assert slide.name == "Slide"
    original_coat_index = next(i for i,m in enumerate(slide.data.materials) if m.name == "Cerâmica Gelo")
    service_plates(slide, original_coat_index)
    mesh = slide.data
    shapes = [[] for _ in DIRS]
    uv = mesh.uv_layers.active or mesh.uv_layers.new(name="UVMap")
    coat_index = next(i for i, m in enumerate(mesh.materials) if m.name == "Cerâmica Gelo")
    coat = mesh.materials[coat_index]
    # Import preset binds the authored atlas only to this polarized shell.
    # The contour is still the modular canonical Slide and moves in game.
    coat.name = "nova_lumen_shell"
    p = coat.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (.17, .23, .32, 1)
    p.inputs["Roughness"].default_value = .50
    p.inputs["Metallic"].default_value = .22
    for f in mesh.polygons:
        if f.material_index != coat_index:
            continue
        idx = chart_index(f.normal)
        polygon = []
        for loop_idx in f.loop_indices:
            pos = mesh.vertices[mesh.loops[loop_idx].vertex_index].co
            pt = project(pos, idx, BOUNDS["lumen"])
            uv.data[loop_idx].uv = pt
            polygon.append(pixels(pt))
        shapes[idx].append(polygon)
    shapes.extend([[], []])
    bpy.ops.export_scene.gltf(filepath=str(ROOT / "assets/models/weapons/aurora/lumen_slide.glb"),
                              export_format="GLB", use_selection=True, export_yup=True,
                              export_extras=False, export_animations=False)
    mesh.calc_loop_triangles()
    print("NOVA Lúmen: módulo móvel com chapas de serviço:", len(mesh.loop_triangles), "triângulos")
    finish_receiver(receiver_source, shapes)
    write_descriptor(shapes, "lumen", cfg, DIRS + RECEIVER_CHARTS, RECEIVER_BOUNDS)


def finish_receiver(source, shapes):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    receiver = next(o for o in bpy.context.scene.objects if o.type=="MESH")
    assert receiver.name == "Receiver"
    mesh = receiver.data
    frame = next(i for i,m in enumerate(mesh.materials) if m.name=="Grafite Estrutural")
    # Deliberately exclude the lower palm and all polymer contact geometry.
    sides=[]
    for f in mesh.polygons:
        if f.material_index!=frame or abs(f.normal.x)<.68:
            continue
        points=[mesh.vertices[i].co for i in f.vertices]
        if any(not (-.034<p.z<.044 and -.063<p.y<.254 and abs(p.x)>.016) for p in points):
            continue
        sides.append((f,1 if f.center.x>0 else -1))
    assert len(sides)>20
    material = mesh.materials[frame].copy()
    material.name = "nova_lumen_receiver"
    mesh.materials.append(material)
    index = len(mesh.materials)-1
    uv = mesh.uv_layers.active or mesh.uv_layers.new(name="UVMap")
    for f,side in sides:
        f.material_index=index
        chart = 6 if side==1 else 7
        polygon=[]
        for loop_idx in f.loop_indices:
            pos=mesh.vertices[mesh.loops[loop_idx].vertex_index].co
            pt=project(pos,chart,RECEIVER_BOUNDS,DIRS+RECEIVER_CHARTS)
            uv.data[loop_idx].uv=pt
            polygon.append(pixels(pt))
        shapes[chart].append(polygon)
    bpy.ops.export_scene.gltf(filepath=str(ROOT / "assets/models/weapons/aurora/lumen.glb"),
                              export_format="GLB", use_selection=True, export_yup=True,
                              export_extras=False, export_animations=False)
    mesh.calc_loop_triangles()
    print("NOVA Lúmen: receptor preservado", len(mesh.loop_triangles),
          "triângulos; faces do acabamento",len(sides))


def finish_vortex(source, cfg):
    # Only the OBJ's vt records change. v, vn, node grouping, original authored
    # face order and all corner vertex/normal references stay byte-for-byte.
    src = source.read_text(encoding="utf-8").splitlines()
    verts = [Vector(tuple(float(x) for x in l.split()[1:4])) for l in src if l.startswith("v ")]
    cooked = [Vector((pt.x, -pt.z, pt.y)) for pt in verts]
    shapes = [[] for _ in DIRS]
    uvs = {}
    uv_lines, output = [], []
    for l in src:
        if l.startswith("vt "):
            continue
        if not l.startswith("f "):
            output.append(l)
            continue
        corners = [token.split("/") for token in l.split()[1:]]
        coords = [cooked[int(c[0]) - 1] for c in corners]
        n = (coords[1] - coords[0]).cross(coords[2] - coords[0])
        idx = chart_index(n)
        polygon = []
        face = []
        for corner, co in zip(corners, coords):
            uv = tuple(round(u, 7) for u in project(co, idx, BOUNDS["vortex"]))
            if uv not in uvs:
                uv_lines.append("vt %.7f %.7f" % uv)
                uvs[uv] = len(uv_lines)
            polygon.append(pixels(uv))
            face.append(f"{corner[0]}/{uvs[uv]}/{corner[2]}")
        shapes[idx].append(polygon)
        output.append("f " + " ".join(face))
    write_descriptor(shapes, "vortex", cfg)
    first_face = next(i for i, elt in enumerate(output) if elt.startswith("f "))
    full = itertools.chain(output[:first_face], uv_lines, output[first_face:])
    target = ROOT / "assets/models/weapons/nemesis_body.obj"
    target.write_text("\n".join(full) + "\n", encoding="utf-8")
    print("NOVA Vórtice estrutura preservada:", sum(1 for row in output if row.startswith("f ")), "faces")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--lumen-slide-source", type=Path, required=True)
    parser.add_argument("--lumen-receiver-source", type=Path, required=True)
    parser.add_argument("--vortex-body-source", type=Path, required=True)
    parser.add_argument("--uv-dir", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    args.uv_dir.mkdir(parents=True, exist_ok=True)
    finish_lumen(args.lumen_slide_source, args.lumen_receiver_source, args.uv_dir)
    finish_vortex(args.vortex_body_source, args.uv_dir)
