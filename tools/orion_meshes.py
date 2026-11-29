from pathlib import Path
import numpy as np
import trimesh

folder = Path("assets/thirdparty/orion/apollo")
# Normalise to metres in Godot's Y-up frame. Keep roof glazing and console screens separate.
for name, extent, budget in [("cupola",18.0,2200), ("navigation",1.8,850), ("cargo",2.4,650)]:
    scene = trimesh.load_scene(folder / (name+".glb"), process=False)
    bounds = scene.bounds
    center = [(bounds[0,0]+bounds[1,0]) / 2, bounds[0,1], (bounds[0,2]+bounds[1,2])/2]
    scale = extent / (bounds[1,1]-bounds[0,1] if name=="navigation" else max(scene.extents))
    groups = {}
    for node in scene.graph.nodes_geometry:
        pose, geom_name = scene.graph[node]
        mesh = scene.geometry[geom_name].copy()
        mesh.apply_transform(pose)
        mat = str(getattr(mesh.visual.material,"name","")).lower()
        label = (node+" "+mat).lower()
        accent = ("glass" in node.lower() if name=="cupola" else
                  any(key in label for key in ("display","monitor","screen","bildschirm")) if name=="navigation" else False)
        mesh.vertices = (mesh.vertices - center)*scale
        groups.setdefault("accent" if accent else "body", []).append(mesh)
    for group, parts in groups.items():
        merged = trimesh.util.concatenate(parts)
        merged.visual = trimesh.visual.ColorVisuals()
        merged.merge_vertices()
        if len(merged.faces)>budget:
            merged = merged.simplify_quadric_decimation(face_count=budget)
        target = folder / (name+"_"+group+".obj")
        target.write_text(trimesh.exchange.obj.export_obj(merged,include_texture=False,include_color=False,include_normals=True))
        print(target,len(merged.faces),merged.bounds.tolist())
