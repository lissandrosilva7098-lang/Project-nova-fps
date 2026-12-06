"""Measure stretched body edges after applying the actual GLB animation.

Usage: blender -b --python tools/blender/audit_hero_skin_motion.py -- model.glb
Optional --json report.json. This measures the skinned render meshes, not
collision, occlusion, garment/self contacts or a phone performance profile.
Very short (<2 mm) edges are omitted from ratios; the report also counts
large absolute elongations so thin details do not dominate the review.
"""
import argparse
import json
import math
import sys
from collections import defaultdict
from pathlib import Path

import bpy


def _args():
    parser = argparse.ArgumentParser()
    parser.add_argument("glb", type=Path)
    parser.add_argument("--json", type=Path)
    parser.add_argument("--samples", type=int, default=7)
    return parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])


def _frames(action, samples):
    start, end = action.frame_range
    return [round(start + (end - start) * i / max(1, samples - 1), 3) for i in range(samples)]


def _edge_snapshot(objects):
    """Get world-space positions from actual Armature deformation on the CPU."""
    graph = bpy.context.evaluated_depsgraph_get()
    graph.update()
    mapped = {}
    for obj in objects:
        evaluated = obj.evaluated_get(graph)
        mesh = evaluated.to_mesh()
        if mesh is None:
            continue
        try:
            coords = [evaluated.matrix_world @ vertex.co for vertex in mesh.vertices]
            edges = [(a, b) for a, b in (edge.vertices for edge in mesh.edges)]
            mapped[obj.name] = (edges, [(coords[a] - coords[b]).length for a, b in edges])
        finally:
            evaluated.to_mesh_clear()
    return mapped


def _percentile(values, qt):
    values = sorted(values)
    return values[min(len(values) - 1, int((len(values) - 1) * qt))] if values else 0.0


def audit(args):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(args.glb.resolve()))
    scene = bpy.context.scene
    rig = next((o for o in scene.objects if o.type == "ARMATURE"), None)
    if rig is None:
        raise RuntimeError("O modelo não contém armadura.")
    art = [o for o in scene.objects if o.type == "MESH" and
           any(m.type == "ARMATURE" and m.object == rig for m in o.modifiers)]
    actions = sorted(bpy.data.actions, key=lambda action: action.name)
    if not actions or not art:
        raise RuntimeError("O modelo não contém ação ou malha ligada à armadura.")
    anim = rig.animation_data_create()
    anim.use_nla = False
    for strip_track in anim.nla_tracks:
        strip_track.mute = True
    rig.data.pose_position = "REST"
    bpy.context.view_layer.update()
    rest = _edge_snapshot(art)
    rig.data.pose_position = "POSE"
    samples = max(2, min(21, args.samples))
    summary = {}
    for act in actions:
        anim.action = act
        if hasattr(anim, "action_slot") and len(act.slots):
            anim.action_slot = act.slots[0]
        summary[act.name] = {}
        ratio_by_part = defaultdict(list)
        long_by_part = defaultdict(int)
        max_mm = defaultdict(float)
        for f in _frames(act, samples):
            integral = math.floor(f)
            scene.frame_set(integral, subframe=f - integral)
            bpy.context.view_layer.update()
            sample = _edge_snapshot(art)
            for part, (edges, initial) in rest.items():
                if part not in sample or sample[part][0] != edges:
                    raise RuntimeError(f"Topologia mudou durante avaliação de {part} / {act.name}")
                for r, s in zip(initial, sample[part][1]):
                    delta_mm = abs(s - r) * 1000.0
                    max_mm[part] = max(max_mm[part], delta_mm)
                    if r >= .002:
                        ratio_by_part[part].append(max(s / r, r / max(s, .00001)))
                        if s / r > 1.7 and delta_mm > 10:
                            long_by_part[part] += 1
        for part in sorted(rest):
            summary[act.name][part] = {
                "stretch_or_compression_p95": round(_percentile(ratio_by_part[part], .95), 3),
                "max_absolute_edge_change_mm": round(max_mm[part], 1),
                "large_stretches_over_samples": long_by_part[part],
            }
    return {
        "asset": args.glb.name,
        "bones": len(rig.data.bones),
        "clips": len(actions),
        "samples_per_clip": samples,
        "skinned_parts": len(art),
        "results": summary,
    }


if __name__ == "__main__":
    options = _args()
    data = json.dumps(audit(options), indent=2, ensure_ascii=False)
    if options.json:
        options.json.write_text(data + "\n", encoding="utf-8")
    else:
        print(data)
