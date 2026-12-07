"""Blender --factory-startup --disable-autoexec -b IN -P this.py -- catalog KEY DEST.
Imports a single official Quaternius Sci-Fi Gun with its source triangles and palette.
"""
from pathlib import Path
import json
import sys

import bpy
from mathutils import Matrix, Vector

catalog, key, dest = sys.argv[sys.argv.index("--") + 1:]
spec = json.loads(Path(catalog).read_text())[key]
objects = [o for o in bpy.context.scene.objects if o.type == "MESH"]
assert len(objects) == 1, "The official Blend contains a single complete authored weapon."
source = objects[0]
geom = source.data.copy()
world = source.matrix_world.copy()
points = [world @ v.co for v in geom.vertices]
extent = max(v.y for v in points) - min(v.y for v in points)
scale = spec["length"] / extent
grip = Vector(spec["grip"])
geom.transform(Matrix.Scale(scale, 4) @ Matrix.Translation(-grip) @ world)
geom.update()
for mat in geom.materials:
    color = tuple(mat.diffuse_color)
    mat.use_nodes = True
    mat.node_tree.nodes.clear()
    shader = mat.node_tree.nodes.new("ShaderNodeBsdfPrincipled")
    output = mat.node_tree.nodes.new("ShaderNodeOutputMaterial")
    mat.node_tree.links.new(shader.outputs["BSDF"], output.inputs["Surface"])
    shader.inputs["Base Color"].default_value = color
    polymer = any(term in mat.name.lower() for term in ("handle", "trigger", "dark"))
    shader.inputs["Metallic"].default_value = 0.09 if polymer else 0.42
    shader.inputs["Roughness"].default_value = 0.72 if polymer else 0.51
    if mat.name == spec["emit"]:
        shader.inputs["Emission Color"].default_value = color
        shader.inputs["Emission Strength"].default_value = 0.28
for node in list(bpy.context.scene.objects):
    bpy.data.objects.remove(node, do_unlink=True)
mesh = bpy.data.objects.new("Quaternius Receiver", geom)
bpy.context.collection.objects.link(mesh)
mesh.select_set(True)
bpy.context.view_layer.objects.active = mesh
bpy.ops.export_scene.gltf(filepath=str(Path(dest).resolve()), export_format="GLB",
                          use_selection=True, export_tangents=False,
                          export_animations=False, export_cameras=False, export_lights=False)
geom.calc_loop_triangles()
def to_game(mark):
    p = (Vector(mark) - grip) * scale
    return [round(x, 6) for x in (p.x, p.z, -p.y)]
info = {"id": spec["id"], "triangles": len(geom.loop_triangles),
        **{k: to_game(spec[k]) for k in ("grip", "support", "sight", "muzzle")}}
Path(dest).with_suffix(".markers").write_text(json.dumps(info))
