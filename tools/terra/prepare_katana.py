"""Prepare Dari's original paired-sword GLB as an unsheathed NOVA game asset."""
import json
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix

source, destination = map(Path, sys.argv[sys.argv.index("--") + 1:])
destination = destination.resolve()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source.resolve()))
objects = [obj for obj in bpy.context.scene.objects if obj.type == "MESH" and obj.data.polygons]
assert objects
triangles = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
report = []
points = {}

for obj in objects:
    points[obj.name] = np.array([tuple(obj.matrix_world @ v.co) for v in obj.data.vertices])
    report.append({
        "name": obj.name, "mesh": obj.data.name,
        "parents": [obj.parent.name] if obj.parent else [],
        "materials": [m.name for m in obj.data.materials if m],
        "uv": [l.name for l in obj.data.uv_layers], "triangles": triangles(obj),
        "bounds_min": points[obj.name].min(axis=0).tolist(),
        "bounds_max": points[obj.name].max(axis=0).tolist(),
    })
print("SOURCE", json.dumps(report, ensure_ascii=False))

# Fit the long axis of the two parallel props and detect their transverse split.
# The sword is longer than the aligned sheath; its handle projects beyond it.
vertices = np.concatenate(list(points.values()), axis=0)
origin = np.mean(vertices, axis=0)
_, axes = np.linalg.eigh(np.cov((vertices - origin).T))
long0 = axes[:, 2]
side0 = axes[:, 1]
split = None
centered = vertices - origin
# A longer projecting handle can tilt whole-pair PCA. Check corrected headings
# before requiring a clean data-driven gap, independent of arbitrary node names.
for angle in np.radians(np.arange(-12, 12.01, 0.75)):
    test_long = np.cos(angle) * long0 - np.sin(angle) * side0
    test_side = np.sin(angle) * long0 + np.cos(angle) * side0
    dist = centered @ test_side
    order = np.sort(dist)
    bound = round(0.12 * len(order))
    candidates = range(bound, len(order)-bound-1)
    i = max(candidates, key=lambda k: order[k+1]-order[k])
    width = order[i+1]-order[i]
    if split is None or width > split[0]:
        split = width, test_long, test_side, dist, (order[i]+order[i+1])/2
width, long, side, cross, cut = split
assert width > np.ptp(vertices @ long) * .009, (
    f"Cannot certify reliable physical gap between blades: {width}; source inventory above."
)
left = cross < cut
axial = ((vertices - origin) @ long)
options = [axial[left], axial[~left]]
length = np.array([np.ptp(option) for option in options])
sword_index = int(np.argmax(length))
assert length[sword_index] > length[1-sword_index] * 1.07, f"Longer grip side is ambiguous: {length}"
sword_long = options[sword_index]
sheath = options[1-sword_index]
extra_pos = np.max(sword_long) - np.max(sheath)
extra_neg = np.min(sheath) - np.min(sword_long)
assert abs(extra_pos-extra_neg) > length[sword_index] * .06, "Cannot identify projecting grip"

# Use a right-handed Blender basis (+Y runs toward the blade tip and +Z up).
# Standard glTF converts the authored +Y axis to Godot -Z and Blender +Z to +Y.
if extra_pos > extra_neg:
    long = -long
blade_end = float(np.max((vertices[left if sword_index == 0 else ~left] - origin) @ long))
pommel = float(np.min((vertices[left if sword_index == 0 else ~left] - origin) @ long))
span = blade_end - pommel
grip_axis = pommel + span * .115
selected_vertices = vertices[left if sword_index == 0 else ~left]
grip_distances = np.abs((selected_vertices-origin) @ long - grip_axis)
nearest = np.argsort(grip_distances, kind="stable")
# A low-poly source can have no vertices at the exact grip; estimate the local
# center from the nearest ring, then project back to the target axial station.
neighbor_limit = max(span * .025, float(grip_distances[nearest[11]]) + span * .002)
assert neighbor_limit < span * .13, "Could not locate hilt at grip pivot"
adjacent = selected_vertices[grip_distances <= neighbor_limit]
grip = np.mean(adjacent, axis=0)
grip += (grip_axis - np.dot(grip-origin, long)) * long
# Blade width/curvature plane is the up-facing axis, not the thin face normal.
# The broad face points toward local X so a conventional melee view can roll it deliberately.
blade_slice = selected_vertices[(selected_vertices-origin) @ long > pommel + span * .43]
blade_plane = blade_slice - np.mean(blade_slice, axis=0)
in_plane = blade_plane - (blade_plane @ long)[:, None] * long
_, blade_axes = np.linalg.eigh(np.cov(in_plane.T))
up = blade_axes[:, 2]
up = up - long * np.dot(up, long)
up /= np.linalg.norm(up)
fallback_up = np.array([0.0, 0.0, 1.0])
if abs(np.dot(up, fallback_up)) > .1 and np.dot(up, fallback_up) < 0:
    up = -up
elif abs(np.dot(up, fallback_up)) <= .1:
    index = int(np.argmax(np.abs(up)))
    if up[index] < 0:
        up = -up
right = np.cross(long, up)
scale = 1.03 / span
mesh_transform = Matrix(tuple(tuple((axis * scale).tolist()) + (-float(np.dot(axis, grip)) * scale,)
                              for axis in (right, long, up)) + ((0.0, 0.0, 0.0, 1.0),))
output = []
for obj in objects:
    local_side = (points[obj.name] - origin) @ side
    sword_mask = local_side < cut if sword_index == 0 else local_side > cut
    if not np.any(sword_mask):
        continue
    assert obj.data.uv_layers and obj.data.materials, obj.name
    mesh_copy = obj.data.copy()
    if not np.all(sword_mask):
        # A clean split removes whole disconnected topology; fail rather than slice live faces.
        for face in obj.data.polygons:
            keep = set(bool(sword_mask[i]) for i in face.vertices)
            assert len(keep) == 1, f"Face crosses the physical gap: {obj.name}:{face.index}"
        work = bmesh.new()
        work.from_mesh(mesh_copy)
        work.verts.ensure_lookup_table()
        deleted = [v for v in work.verts if not sword_mask[v.index]]
        bmesh.ops.delete(work, geom=deleted, context="VERTS")
        work.to_mesh(mesh_copy)
        work.free()
    mesh_copy.transform(mesh_transform @ obj.matrix_world)
    mesh_copy.update()
    exported = bpy.data.objects.new(f"CrimsonKatana{len(output)+1}", mesh_copy)
    bpy.context.scene.collection.objects.link(exported)
    output.append(exported)

bpy.ops.object.select_all(action="DESELECT")
assert output
for obj in output:
    obj.select_set(True)
bpy.context.view_layer.objects.active = output[0]
# Preserve original geometry and UVs; cap memory by shrinking textures instead.
materials = {m for obj in output for m in obj.data.materials if m and m.use_nodes}
images = {node.image for mat in materials for node in mat.node_tree.nodes if node.type == "TEX_IMAGE" and node.image}
assert len(images) >= 2, "Missing source maps"
for image in images:
    width, height = image.size
    assert width and height, image.name
    if max(width, height) > 1024:
        ratio = 1024 / max(width, height)
        image.scale(max(1, round(width * ratio)), max(1, round(height * ratio)))
        image.pack()
    elif not image.packed_file:
        image.pack()
print("OUTPUT", json.dumps({"parts": [o.name for o in output], "triangles": sum(map(triangles, output)),
                            "source_triangles": sum(map(triangles, objects)),
                            "length_m": 1.03, "grip_fraction": .115, "image_count": len(images)}))
assert 1000 <= sum(map(triangles, output)) < sum(map(triangles, objects))
destination.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(destination), use_selection=True, export_apply=False, export_animations=False)
assert destination.is_file()
