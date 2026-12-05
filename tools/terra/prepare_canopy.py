"""Export the complete Poly Haven Tree Small 02 low-detail source with PBR."""
import sys
from pathlib import Path
import bmesh
import bpy

target = Path(sys.argv[-1]).resolve()
sources = [o for o in bpy.data.objects if o.type == 'MESH' and o.name.lower() == 'tree_small_02_lod1']
assert len(sources) == 1, "Expected the assembled tree (trunk, branches and leaves), not a leaf template"
source = sources[0]
assert len(source.data.materials) >= 3 and source.data.uv_layers
tree = bpy.data.objects.new("Tree Small 02", source.data.copy())
bpy.context.scene.collection.objects.link(tree)
tree.rotation_euler = source.matrix_world.to_euler()
tree.scale = source.matrix_world.to_scale()
bpy.context.view_layer.update()
tree.location.z = -min((tree.matrix_world @ v.co).z for v in tree.data.vertices)
tree.select_set(True)
bpy.context.view_layer.objects.active = tree
for selected in bpy.context.selected_objects:
    if selected != tree:
        selected.select_set(False)
for image in bpy.data.images:
    if image.source == 'FILE' and not image.packed_file:
        filename = bpy.path.basename(image.filepath)
        path = Path(bpy.data.filepath).parent / "textures" / filename
        if not path.is_file():
            continue
        image.filepath = str(path)
        image.reload()
        width, height = image.size
        if max(width, height) > 1024:
            ratio = 1024 / max(width, height)
            image.scale(max(1, round(width * ratio)), max(1, round(height * ratio)))
        image.pack()
# Keep the original canopy, UVs and three materials; Godot makes extra mesh LODs on import.
modifier = tree.modifiers.new('LOD móvel', 'DECIMATE')
modifier.ratio = min(1.0, 3800 / sum(len(p.vertices) - 2 for p in tree.data.polygons))
bpy.ops.object.modifier_apply(modifier=modifier.name)
# Leaf cards are disconnected; Decimate cannot collapse many of them. Thin
# whole leaf islands across the canopy, never delete individual triangles.
mesh = bmesh.new()
mesh.from_mesh(tree.data)
leaf_slots = {idx for idx, mat in enumerate(tree.data.materials) if "leaves" in mat.name.lower()}
remaining = {face for face in mesh.faces if face.material_index in leaf_slots}
clusters = []
while remaining:
    seed = remaining.pop()
    cluster = [seed]
    for face in cluster:
        for edge in face.edges:
            for adjacent in edge.link_faces:
                if adjacent in remaining:
                    remaining.remove(adjacent)
                    cluster.append(adjacent)
    clusters.append(cluster)
buckets = {}
for cluster in clusters:
    center = cluster[0].calc_center_median()
    cell = tuple(round(coord / .27) for coord in center)
    buckets.setdefault(cell, []).append(cluster)
def tri_count(faces):
    return sum(len(face.verts) - 2 for face in faces)
non_leaf = sum(len(face.verts) - 2 for face in mesh.faces if face.material_index not in leaf_slots)
scrap = []
budget = 9500 - non_leaf
assert budget > 1500, non_leaf
for index in range(max(map(len, buckets.values()))):
    for cell in sorted(buckets):
        if index >= len(buckets[cell]):
            continue
        cluster = buckets[cell][index]
        # Give every occupied grid cell first pass so the boundary remains intact.
        cost = tri_count(cluster)
        if cost <= budget:
            budget -= cost
        else:
            scrap.extend(cluster)
bmesh.ops.delete(mesh, geom=scrap, context='FACES')
mesh.to_mesh(tree.data)
mesh.free()
count = sum(len(p.vertices) - 2 for p in tree.data.polygons)
assert 2500 <= count <= 10500, count
print(f"Tree mobile LOD: {count} triangles")
assert len({p.material_index for p in tree.data.polygons}) >= 3 and tree.data.uv_layers
bpy.ops.export_scene.gltf(filepath=str(target), use_selection=True, export_apply=True, export_animations=False, export_lights=False)
assert target.is_file()
