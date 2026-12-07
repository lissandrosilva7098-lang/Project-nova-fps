"""Renderiza as próprias malhas de jogo em fotografias RGBA para o balcão e o Farol.
1. godot --headless --path . --script res://tools/ui/export_weapon_icon_models.gd -- /tmp/nova-icon-models
2. blender -b --python-exit-code 1 -P tools/blender/build_counter_weapon_renders.py -- /tmp/nova-icon-models /tmp/nova-counter-renders
"""
import math
from pathlib import Path
import sys

import bpy
from mathutils import Quaternion, Vector

source, output = map(lambda p: Path(p).resolve(), sys.argv[sys.argv.index("--")+1:])
output.mkdir(parents=True, exist_ok=True)


def area(center, radius, name, point, color, power, size):
    data = bpy.data.lights.new(name, "AREA")
    data.color, data.energy, data.shape, data.size = color, power * radius ** 2, "DISK", size * radius
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.location = center + Vector(point) * radius
    obj.rotation_euler = (center - obj.location).to_track_quat('-Z', 'Y').to_euler()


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
    direction = Vector((-1, .29, .25)).normalized()
    if dimensions.z > dimensions.y * 2.0:
        direction = Vector((-1, .31, .15)).normalized()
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
    camera_data.ortho_scale = max(surface[0], surface[1] * (16 / 9)) * 1.12
    world = bpy.data.worlds.new("Neutral")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (.66, .66, .66, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = .32
    scene.world = world
    radius = max(dimensions)
    area(center, radius, "Softbox principal", (-1.25, -0.55, 1.32), (1.0, .965, .918), 140, 1.5)
    area(center, radius, "Janela frontal", (-1.55, .70, .32), (.95, .97, 1.0), 37, 1.35)
    area(center, radius, "Recorte superior", (.30, 1.25, 1.28), (.96, .97, 1.0), 131, 1.1)
    area(center, radius, "Rebatedor inferior", (-.70, .11, -1.00), (1.0, .98, .94), 18, 0.85)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 72
    scene.cycles.adaptive_threshold = 0.025
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 6
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = -0.62
    scene.render.resolution_x, scene.render.resolution_y = 1024, 576
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.filepath = str(output / (path.stem + ".png"))
    bpy.ops.render.render(write_still=True)


paths = sorted(source.glob("*.glb"))
if not paths:
    raise RuntimeError(f"Nenhum modelo em {source}")
for path in paths:
    capture(path)

