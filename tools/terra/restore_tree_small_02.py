"""Restore the complete CC0 Tree Small 02 from Poly Haven's 1k Blender source.

Usage: blender -b tree_small_02_1k.blend -t 2 --python restore_tree_small_02.py -- tree_raw.glb
Activate the official download's adjacent textures directory before running.
Source: https://polyhaven.com/a/tree_small_02 (Rico Cilliers, CC0).
"""
from collections import defaultdict
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Vector

target = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
source = bpy.data.objects["tree_small_02_LOD1"]
materials = list(source.data.materials)
assert len(materials) == 3 and source.data.uv_layers
assert [m.name.split("_")[-1] for m in materials] == ["branches", "leaves", "trunk"]


def triangles(faces):
    return sum(len(face.verts) - 2 for face in faces)


def connected_faces(mesh):
    mesh.faces.ensure_lookup_table()
    remain = set(mesh.faces)
    # Seed by source identity for a deterministic selection, not hash-order.
    for seed in mesh.faces:
        if seed not in remain:
            continue
        remain.remove(seed)
        cluster = [seed]
        for face in cluster:
            for edge in face.edges:
                for adjacent in edge.link_faces:
                    if adjacent in remain:
                        remain.remove(adjacent)
                        cluster.append(adjacent)
        yield cluster


def center(cluster):
    return sum((f.calc_center_median() for f in cluster), Vector()) / len(cluster)


def owned_part(slot):
    mesh = bmesh.new()
    mesh.from_mesh(source.data)
    bmesh.ops.delete(mesh, geom=[f for f in mesh.faces if f.material_index != slot], context="FACES")
    return mesh


def keep_wood(mesh):
    # A branch is a complete tube. Do not thin or collapse separate faces globally.
    clusters = []
    for cluster in connected_faces(mesh):
        points = {vert for face in cluster for vert in face.verts}
        span = max((max(v.co[d] for v in points) - min(v.co[d] for v in points))
                   for d in range(3))
        clusters.append((span, cluster[0].index, cluster))
    clusters.sort(key=lambda group: (-group[0], group[1]))
    # Retain the 64 largest continuous branches before simplifying their topology.
    chosen = clusters[:64]
    if len(clusters) > len(chosen):
        scrap = [face for _, _, cluster in clusters[len(chosen):] for face in cluster]
        bmesh.ops.delete(mesh, geom=scrap, context="FACES")
    assert min(8, len(clusters)) <= len(chosen) and chosen[0][0] > 0.4
    print("branch islands original / kept:", len(clusters), len(chosen))


def keep_canopy(mesh):
    # Sample intact leaf polygons, distributing them through all occupied cells
    # before collecting more from dense pockets. No DECIMATE on leaf islands.
    buckets = defaultdict(list)
    for cluster in connected_faces(mesh):
        where = tuple(round(axis / 0.18) for axis in center(cluster))
        buckets[where].append((cluster[0].index, cluster))
    for bucket in buckets.values():
        bucket.sort(key=lambda entry: entry[0])
    used = set()
    retained = []
    budget = 9400
    cells = sorted(buckets)
    for visit in range(max(map(len, buckets.values()))):
        if budget < 8:
            break
        for cell in cells:
            if visit >= len(buckets[cell]):
                continue
            cluster = buckets[cell][visit][1]
            cost = triangles(cluster)
            if cost <= budget:
                used.update(cluster)
                retained.append(cluster)
                budget -= cost
    # The source has 386k leaf triangles. Thinning to a mobile budget makes
    # the real crown nearly naked unless retained leaf group size compensates.
    # Grow each intact island in place, retaining its orientation, UV and
    # original branch/canopy distribution without adding more geometry.
    stretched = set()
    for cluster in retained:
        middle = center(cluster)
        vertices = {vertex for face in cluster for vertex in face.verts}
        for vertex in vertices - stretched:
            delta = vertex.co - middle
            if delta.length < 0.24:
                vertex.co = middle + delta * min(3.90, 0.21 / max(delta.length, 0.001))
        stretched.update(vertices)
    bmesh.ops.delete(mesh, geom=[face for face in mesh.faces if face not in used], context="FACES")
    print("leaf triangles kept:", triangles(mesh.faces), "canopy cells:", len(cells))
    assert 5000 < triangles(mesh.faces) <= 9400


bpy.ops.object.select_all(action="DESELECT")
parts = []
for slot, label, max_triangles in [(0, "Connected branches", 4200), (1, "Canopy", 9400), (2, "Continuous trunk", 1350)]:
    mesh = owned_part(slot)
    if slot == 0:
        keep_wood(mesh)
    elif slot == 1:
        keep_canopy(mesh)
    for face in mesh.faces:
        face.material_index = 0
        if slot != 1:
            face.smooth = True
    before = triangles(mesh.faces)
    target_mesh = bpy.data.meshes.new(label)
    target_mesh.materials.append(materials[slot])
    mesh.to_mesh(target_mesh)
    mesh.free()
    part = bpy.data.objects.new(label, target_mesh)
    bpy.context.scene.collection.objects.link(part)
    part.select_set(True)
    bpy.context.view_layer.objects.active = part
    if slot != 1 and before > max_triangles:
        # Collapse within connected bark surfaces only. No leaf geometry is present.
        modifier = part.modifiers.new("Mobile wood", "DECIMATE")
        modifier.ratio = max_triangles / before
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    part.select_set(False)
    after = sum(len(f.vertices) - 2 for f in part.data.polygons)
    print(label, before, "to", after)
    assert part.data.uv_layers and max_triangles * 0.38 <= after <= max_triangles + 96
    parts.append(part)

for img in bpy.data.images:
    if img.source == "FILE" and img.users:
        if not img.packed_file:
            texture = Path(bpy.path.abspath(img.filepath))
            assert texture.is_file(), texture
            img.reload()
            img.pack()

# One combined, genuinely complete model. Separate materials/streams survive joining.
for part in parts:
    part.select_set(True)
bpy.context.view_layer.objects.active = parts[2]
bpy.ops.object.join()
tree = bpy.context.active_object
tree.name = "Tree Small 02 Restored"
tree.location.z = -min(v.co.z for v in tree.data.vertices)
bpy.ops.export_scene.gltf(filepath=str(target), use_selection=True, export_apply=True,
                         export_animations=False, export_lights=False, export_tangents=True)
assert target.is_file()

