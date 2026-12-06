"""Pose-aware seam metric on the actual skinned asset, not a static mesh guess.

blender -b --python-exit-code 1 -P tools/blender/verify_atelier_poses.py -- PREFIT.glb FITTED.glb REPORT.json
Counts only neighboring rigid mesh sections; authored resting intersections can
remain. The case counts compare fit before and after under identical animation.
"""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector
from mathutils.bvhtree import BVHTree

SAMPLES=(("idle_lobby",.4),("walk",.21),("walk",.46),("walk",.71),("run",.13),("run",.39),("run",.67),
         ("aim",.53),("reload",.30),("reload",.52),("reload",.79),("crouch",.5))

def pose(arm,key,part):
    clip="idle_lobby" if key=="crouch" else key
    action=arm.animation_data.nla_tracks[clip].strips[0].action
    ad=arm.animation_data;ad.action=action;ad.use_nla=False
    if hasattr(ad,"action_slot") and action.slots:ad.action_slot=action.slots[0]
    start,end=action.frame_range
    sub=math.fmod(start+(end-start)*part,1.)
    bpy.context.scene.frame_set(int(start+(end-start)*part),subframe=sub)
    if key=="crouch":
        # Reproduce setting PlayerBodyAnimator._apply_crouch_pose at weight 1.
        hips=arm.pose.bones["hips"]
        axis=hips.bone.matrix_local.to_3x3().inverted()
        hips.location+=(axis @ Vector((0,-.07,-.38)))
        for body,degree in (("thigh.L",50),("thigh.R",50),("shin.L",-95),("shin.R",-95),("foot.L",45),("foot.R",45),("spine",-12)):
            bone=arm.pose.bones[body]
            turn=bone.bone.matrix_local.to_3x3().inverted()@Vector((1,0,0))
            bone.rotation_mode="QUATERNION"
            bone.rotation_quaternion=bone.rotation_quaternion@Quaternion(turn,math.radians(degree))
    bpy.context.view_layer.update()

def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    arm=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
    groups={}
    for obj in bpy.context.scene.objects:
        if obj.type!="MESH":continue
        # The glTF primitive names are kept; authoring base and result use same IDs.
        if obj.name not in ("Arms","Legs","CombatHelmet","Torso","Pauldron_L","Pauldron_R"):
            continue
        vgm={x.index:x.name for x in obj.vertex_groups}
        dom=[vgm[max(v.groups,key=lambda g:g.weight).group] if v.groups else "" for v in obj.data.vertices]
        obj.data.calc_loop_triangles()
        sections={}
        for tri in obj.data.loop_triangles:
            verts=tuple(tri.vertices)
            bones=[dom[i] for i in verts]
            if len(set(bones)) != 1:
                continue
            bone=bones[0]
            if not bone:continue
            y=sum(obj.data.vertices[i].co.z for i in verts)/3
            key=None
            if obj.name=="Arms" and 1.105<y<1.285 and bone.startswith(("upper_arm.","forearm.")):key=bone
            if obj.name=="Legs" and .442<y<.665 and bone.startswith(("thigh.","shin.")):key=bone
            if obj.name=="Legs" and .105<y<.220 and bone.startswith(("foot.","shin.")):key="ankle_"+bone
            if obj.name.startswith("Pauldron") and 1.410<y<1.620:key=obj.name
            if obj.name=="Torso" and y>1.38:key="upper_torso"
            if key is not None:sections.setdefault(key,[]).append(verts)
        if sections:groups[obj.name]=(obj,sections)
    return arm,groups

def measure(path):
    arm,groups=load(path)
    rows=[]
    variants=[]
    for side in ("L","R"):
        variants.extend((f"{a}.{side}",f"{b}.{side}",label) for a,b,label in [
          ("upper_arm","forearm","elbow"),("thigh","shin","knee"),("ankle_shin","ankle_foot","ankle")])
        variants.append((f"Pauldron_{side}","upper_torso","pauldron"))
    for key,percentage in SAMPLES:
        pose(arm,key,percentage); deps=bpy.context.evaluated_depsgraph_get()
        per={}
        for obj,sections in groups.values():
            ev=obj.evaluated_get(deps)
            pts=[ev.matrix_world @ v.co for v in ev.data.vertices]
            for label,tri in sections.items():
                per[label]=BVHTree.FromPolygons(pts,tri,all_triangles=True,epsilon=0.0)
        hits={}
        for a,b,label in variants:
            if a not in per or b not in per:continue
            hits[f"{label}.{a[-1]}"]=len(per[a].overlap(per[b]))
        rows.append({"clip":key,"fraction":percentage,"tri_pairs":hits})
    return rows
if __name__=="__main__":
    orig,final,report=map(Path,sys.argv[sys.argv.index("--")+1:])
    before=measure(orig);after=measure(final)
    sums=lambda rows:{k:sum(r["tri_pairs"].get(k,0) for r in rows)
                      for k in sorted(set(k for r in rows for k in r["tri_pairs"]))}
    out={"note":"Triangle-intersection pair count at selected poses; does not claim all authored seams are contact-free.",
         "samples":len(SAMPLES),"before":sums(before),"after":sums(after),"poses_before":before,"poses_after":after}
    report.write_text(json.dumps(out,indent=2)+"\n")
    print(json.dumps({k:out[k] for k in ("samples","before","after")},indent=2))
