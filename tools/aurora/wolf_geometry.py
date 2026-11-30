"""Extract one of the three Wolf Reaper variants from the private FBX."""
import bpy
import numpy as np
from mathutils import Vector
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath='/tmp/Wolf.fbx')
objects = [obj for obj in bpy.context.scene.objects if obj.type == 'MESH']
def bounds(obj):
    return np.array([tuple(obj.matrix_world @ Vector(v)) for v in obj.bound_box])
boxes = [bounds(obj) for obj in objects]
xmin = min(b[:,0].min() for b in boxes)
xmax = max(b[:,0].max() for b in boxes)
limit = xmin + (xmax - xmin) / 3
pieces = []
for obj, box in zip(objects, boxes):
    if box[:,0].min() >= limit:
        continue
    mesh = obj.data
    points = np.empty(len(mesh.vertices)*3, np.float32)
    mesh.vertices.foreach_get('co', points)
    matrix = np.asarray(obj.matrix_world)
    points = points.reshape(-1,3) @ matrix[:3,:3].T + matrix[:3,3]
    mesh.calc_loop_triangles()
    faces = np.empty(len(mesh.loop_triangles)*3, np.int32)
    mesh.loop_triangles.foreach_get('vertices', faces)
    faces = faces.reshape(-1,3)
    if box[:,0].max() >= limit:
        faces = faces[points[faces,0].max(axis=1)<limit]
    if not len(faces):
        continue
    if np.linalg.det(matrix[:3,:3]) < 0:
        faces = faces[:,[0,2,1]]
    # Vertex clustering before handing geometry to the second, small Blender process.
    keys, mapping = np.unique(np.rint(points / 0.049).astype(np.int32),axis=0,return_inverse=True)
    tris = mapping[faces]
    tris = tris[(tris[:,0]!=tris[:,1]) & (tris[:,1]!=tris[:,2]) & (tris[:,0]!=tris[:,2])]
    if not len(tris):
        continue
    _, keep = np.unique(np.sort(tris,axis=1),axis=0,return_index=True)
    indices, compact = np.unique(tris[keep], return_inverse=True)
    averages = np.column_stack([np.bincount(mapping,weights=points[:,i])/np.bincount(mapping) for i in range(3)])
    pieces.append((averages[indices],compact.reshape(-1,3)))
assert pieces
folder = Path('/tmp/wolfparts')
folder.mkdir(exist_ok=True)
for i,(points,faces) in enumerate(pieces):
    np.savez(folder/f'{i}.npz',points=points,faces=faces)
print('Selected parts, triangles',len(pieces),sum(len(f) for _,f in pieces),flush=True)
