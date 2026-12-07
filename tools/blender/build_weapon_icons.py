"""Rasteriza as malhas do Godot como ícones PNG transparentes.
1. godot --headless --path . --script res://tools/ui/export_weapon_icon_models.gd -- /tmp/nova-icon-models
2. blender -b --python-exit-code 1 -P tools/blender/build_weapon_icons.py -- /tmp/nova-icon-models assets/ui/icons
"""
import math
from pathlib import Path
import sys

import bpy
from mathutils import Quaternion, Vector

source, output = map(lambda p: Path(p).resolve(), sys.argv[sys.argv.index("--")+1:])
output.mkdir(parents=True, exist_ok=True)


def area(name, point, color, power, size):
    data = bpy.data.lights.new(name, "AREA")
    data.color, data.energy, data.shape, data.size = color, power, "DISK", size
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.location = point
    obj.rotation_euler = (-obj.location).to_track_quat('-Z', 'Y').to_euler()


def capture(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    scene = bpy.context.scene
    models = [o for o in scene.objects if o.type == "MESH"]
    if not models:
        raise ValueError(f"Nenhuma mesh exportada: {path.name}")
    mesh_points = [o.matrix_world @ Vector(v) for o in models for v in o.bound_box]
    low = Vector([min(p[i] for p in mesh_points) for i in range(3)])
    high = Vector([max(p[i] for p in mesh_points) for i in range(3)])
    center = (low + high) * .5
    dimensions = high - low
    # Apresentação de catálogo: cano à esquerda, leve vista de cima.
    direction = Vector((-1, .11, .27)).normalized()
    if dimensions.z > dimensions.y * 2.0:
        direction = Vector((-1, .27, .16)).normalized()
    if path.stem == "eclipse_glaive":
        # Show the face of the crescent rather than the thin blade edge.
        direction = Vector((-.28, -1.0, .12)).normalized()
    camera_data = bpy.data.cameras.new("Orthographic thumbnail")
    camera_data.type = "ORTHO"
    camera = bpy.data.objects.new("Orthographic thumbnail", camera_data)
    bpy.context.collection.objects.link(camera)
    scene.camera = camera
    camera.location = center + direction * 3
    rotation = (-direction).to_track_quat('-Z', 'Y')
    camera.rotation_euler = rotation.to_euler()
    if dimensions.z > dimensions.y * 2.0:
        camera.rotation_euler = (rotation @ Quaternion((0, 0, 1), math.radians(75))).to_euler()
    inv = camera.rotation_euler.to_quaternion().inverted()
    projected = [inv @ (p-center) for p in mesh_points]
    local_center = Vector(tuple((min(p[i] for p in projected) + max(p[i] for p in projected)) * .5 for i in range(3)))
    camera.location += camera.rotation_euler.to_quaternion() @ Vector((local_center.x,local_center.y,0))
    surface = (max(p.x for p in projected)-min(p.x for p in projected), max(p.y for p in projected)-min(p.y for p in projected))
    camera_data.ortho_scale = max(surface[0], surface[1] * 1.78) * 1.12
    world = bpy.data.worlds.new("Neutral")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (.54,.60,.70,1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = .7
    scene.world = world
    area("Softbox cima", (-2.1, -.8, 1.9), (.82,.90,1.0), 480, 2.1)
    area("Softbox miolo", (-1.55, 1.4, .62), (1.0,.88,.73), 330, 1.7)
    area("Contorno de baixo", (-.35, .3, -1.95), (.70,.78,1.0), 168, 1.45)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 38
    scene.cycles.use_denoising = False
    scene.render.resolution_x, scene.render.resolution_y = 448, 252
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.filepath = str(output / ("weapon_" + path.stem + ".png"))
    bpy.ops.render.render(write_still=True)


for path in sorted(source.glob("*.glb")):
    capture(path)
