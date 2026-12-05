"""Extract one independently renderable asset from each supplied forest library."""
import re
import sys
from pathlib import Path
import bpy
from mathutils import Vector

source, category, target = sys.argv[sys.argv.index("--") + 1:]
target = Path(target).resolve()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=source)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.data.polygons]
opts = {
    "conifer": (r"fir|pine|spruce|conifer", 8500),
    "deciduous": (r"oak|maple|birch|apple|cherry|plum|deciduous", 8500),
    "boulder": (r"boulder|outcrop|stone|rock", 2700),
}
match, triangles = opts[category]
is_rock = category == "boulder"


def names(obj):
    return " ".join((obj.name, obj.data.name, *(m.name for m in obj.data.materials if m))).lower()


def ancestors(obj):
    yield obj
    while obj.parent is not None:
        obj = obj.parent
        yield obj


def parts(obj):
    return [m for m in meshes if obj in ancestors(m)]


def dims(objects):
    corners = [o.matrix_world @ Vector(c) for o in objects for c in o.bound_box]
    low = Vector(tuple(min(c[i] for c in corners) for i in range(3)))
    high = Vector(tuple(max(c[i] for c in corners) for i in range(3)))
    return low, high


def contains_maps(objects):
    all_materials = {m for o in objects for m in o.data.materials if m and m.use_nodes}
    return {n.image for m in all_materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image}


def count(objects):
    return sum(len(p.vertices) - 2 for o in objects for p in o.data.polygons)


groups = []
seen = set()
for obj in bpy.context.scene.objects:
    candidates = parts(obj)
    if not candidates or (obj not in meshes and not re.search(match, obj.name, re.I)):
        continue
    signature = frozenset(o.name for o in candidates)
    if signature in seen:
        continue
    seen.add(signature)
    if len(candidates) > 10 or any(not o.data.uv_layers for o in candidates):
        continue
    name = " ".join(names(o) for o in candidates)
    matched = re.search(match, name + " " + obj.name, re.I)
    textures = contains_maps(candidates)
    if not textures:
        continue
    lo, hi = dims(candidates)
    size = hi - lo
    num_triangles = count(candidates)
    if not 70 <= num_triangles <= (60000 if is_rock else 90000):
        continue
    if is_rock:
        if not matched or max(size) < 0.25 or size.z > 1.5 * max(size.x, size.y):
            continue
        groups.append(((not re.search(r"boulder", name), num_triangles), obj, candidates))
    else:
        has_foliage = bool(re.search(r"leaf|leaves|branch|needle|foliage", name + " " + " ".join(i.name.lower() for i in textures)))
        has_trunk = bool(re.search(r"trunk|bark|wood", name + " " + " ".join(i.name.lower() for i in textures)))
        if not (has_foliage and has_trunk and size.z >= 1.2 and max(size.x, size.y) < 2.8 * size.z):
            continue
        groups.append(((not matched, abs(num_triangles - 6500)), obj, candidates))

if not groups:
    raise ValueError(f"No complete textured {category}: {[(o.name, names(o), tuple(o.dimensions)) for o in meshes]}")
_, root, selected = min(groups, key=lambda t: t[0])
lo, hi = dims(selected)
print(f"Selected {category}: {root.name}, {[(o.name, names(o)) for o in selected]}, {count(selected)} triangles")
origin = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
ratio = min(1.0, triangles / count(selected))
bpy.ops.object.select_all(action="DESELECT")
output = []
for original in selected:
    obj = bpy.data.objects.new(original.name + "_Mobile", original.data.copy())
    bpy.context.scene.collection.objects.link(obj)
    matrix = original.matrix_world.copy()
    matrix.translation -= origin
    obj.matrix_world = matrix
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    if ratio < 1:
        modifier = obj.modifiers.new("Mobile", "DECIMATE")
        modifier.ratio = ratio
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.select_set(False)
    output.append(obj)

for image in contains_maps(output):
    if max(image.size) > 1024:
        w, h = image.size
        scale = 1024 / max(w, h)
        image.scale(max(1, round(w * scale)), max(1, round(h * scale)))
        image.pack()
for obj in output:
    obj.select_set(True)
assert contains_maps(output) and 70 <= count(output) <= triangles + 32
target.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(target), use_selection=True, export_apply=True, export_animations=False)
assert target.is_file()
