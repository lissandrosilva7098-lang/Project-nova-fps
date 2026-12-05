"""Run with Blender in background. Produces one record per original FBX."""
import collections
import json
import os
from pathlib import Path
import subprocess
import tempfile
import zipfile

import bpy

def inspect(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    result = bpy.ops.import_scene.fbx(filepath=str(path), use_image_search=False)
    if 'FINISHED' not in result:
        raise RuntimeError(str(result))
    meshes = list(bpy.data.meshes)
    return {
        "objects": len(bpy.data.objects),
        "meshes": len(meshes),
        "vertices": sum(len(m.vertices) for m in meshes),
        "polygons": sum(len(m.polygons) for m in meshes),
        "uv_layers": {m.name: len(m.uv_layers) for m in meshes},
        "custom_normals": sum(m.has_custom_normals for m in meshes),
        "degenerate_faces": sum(p.area < 1e-12 for m in meshes for p in m.polygons),
        "mesh_transforms": {o.name: {"dimensions_m": list(o.dimensions), "rotation_rad": list(o.rotation_euler), "scale": list(o.scale)} for o in bpy.data.objects if o.type == 'MESH'},
        "rigs": {a.name: len(a.bones) for a in bpy.data.armatures},
        "actions": {a.name: list(a.frame_range) for a in bpy.data.actions},
        "materials": {m.name: [n.image.name for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image] if m.use_nodes else [] for m in bpy.data.materials},
        "images": [{"name": i.name, "reference": i.filepath, "embedded": bool(i.packed_file)} for i in bpy.data.images],
    }

def run():
    prefix = 'repos/' + os.environ['GITHUB_REPOSITORY']
    assets = json.loads(subprocess.check_output(['gh', 'api', prefix+'/releases/461264983/assets?per_page=100']))
    report = {}
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        for a in assets:
            if not (a['name'].lower().endswith('.fbx') or a['name'].startswith('Modular_SciFi_MegaKit')):
                continue
            package = root / a['name']
            with package.open('wb') as out:
                subprocess.run(['gh','api','-H','Accept: application/octet-stream',prefix+'/releases/assets/'+str(a['id'])], stdout=out,check=True)
            if package.suffix.lower()=='.fbx':
                report[a['name']] = inspect(package)
            else:
                with zipfile.ZipFile(package) as z:
                    for name in z.namelist():
                        if name.lower().endswith('.fbx'):
                            model = root / Path(name).name
                            model.write_bytes(z.read(name))
                            report[name] = inspect(model)
                            model.unlink()
            package.unlink()
    Path('docs/auditoria/fbx-terra.json').write_text(json.dumps(report, ensure_ascii=False, indent=1)+'\n')

run()
