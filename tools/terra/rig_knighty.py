"""Blender -b -P rig_knighty.py -- input.glb output.glb. Input is the unrigged game mesh."""
import bpy
import math
import sys
from pathlib import Path
from mathutils import Vector, Quaternion, Matrix

src, dst = sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(Path(src).resolve()))
parts = [obj for obj in bpy.context.scene.objects if obj.type == 'MESH']
skeleton = bpy.data.armatures.new("Guarda do Farol")
arm = bpy.data.objects.new("KnightRig", skeleton)
bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
segments = {}
def bone(name, head, tail, parent=None):
    b = skeleton.edit_bones.new(name)
    b.head, b.tail = head, tail
    if parent:
        b.parent = skeleton.edit_bones[parent]
    segments[name] = (Vector(head), Vector(tail))

bone("hips",(0,0,.92),(0,0,1.12))
bone("chest",(0,0,1.12),(0,0,1.59),"hips")
bone("head",(0,0,1.59),(0,0,1.91),"chest")
for side,s in [('L',1),('R',-1)]:
    def limb(n,h,t,p):
        bone(n+'.'+side,(s*h[0],h[1],h[2]),(s*t[0],t[1],t[2]),p if p in ['hips','chest'] else p+'.'+side)
    limb("upper_arm",(.22,0,1.53),(.41,0,1.33),"chest")
    limb("forearm",(.41,0,1.33),(.56,0,1.19),"upper_arm")
    limb("hand",(.56,0,1.19),(.64,-.015,1.10),"forearm")
    limb("thigh",(.13,0,.97),(.15,-.02,.54),"hips")
    limb("shin",(.15,-.02,.54),(.16,0,.12),"thigh")
    limb("boot",(.16,0,.12),(.16,-.16,.04),"shin")
bpy.ops.object.mode_set(mode='OBJECT')

def material(name, color, metal, rough, texture=None):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*color,1)
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    if texture:
        tex=m.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image=bpy.data.images.load(str(texture))
        tex.image.scale(512,512)
        tex.image.pack()
        m.node_tree.links.new(tex.outputs['Color'],p.inputs['Base Color'])
    return m
metal=material("Aço escovado",(.26,.32,.36),.79,.4,Path(__file__).resolve().parents[2]/'assets/thirdparty/orion/polyhaven/metal_plate_02_diff_1k.jpg')
cloth=material("Trama de grafite",(.045,.052,.069),.10,.84)
trim=material("Bronze de Órion",(.29,.15,.056),.70,.38)
for obj in parts:
    world=obj.matrix_world.copy()
    obj.parent=None
    obj.data.transform(world)
    obj.matrix_world=Matrix.Identity(4)
    data=obj.data
    data.materials.clear()
    key=obj.name.lower()
    data.materials.append(cloth if 'cloth' in key else trim if 'cube3d' in key else metal)
    uv=data.uv_layers.active or data.uv_layers.new()
    for face in data.polygons:
        axis=max(range(3),key=lambda i:abs(face.normal[i]))
        for i in face.loop_indices:
            v=data.vertices[data.loops[i].vertex_index].co
            uv.data[i].uv=((v.y if axis==0 else v.x)*2,(v.y if axis==2 else v.z)*2)
    groups={n:obj.vertex_groups.new(name=n) for n in segments}
    for v in data.vertices:
        pos=v.co
        distances=[]
        for name,(a,b) in segments.items():
            line=b-a
            nearest=a+line*min(1,max(0,(pos-a).dot(line)/line.length_squared))
            distances.append(((nearest-pos).length,name))
        closest=sorted(distances)[:3]
        weights=[math.exp(-((d-closest[0][0])/.055)**2) for d,_ in closest]
        for (_,name),weight in zip(closest,weights):
            if weight>0.001: groups[name].add([v.index],weight/sum(weights),'REPLACE')
bpy.ops.object.select_all(action='DESELECT')
for obj in parts: obj.select_set(True)
bpy.context.view_layer.objects.active=parts[0]
bpy.ops.object.join()
body=bpy.context.object
body.name="Guarda"
body.parent=arm
modifier=body.modifiers.new('Armadura articulada','ARMATURE')
modifier.object=arm
arm.animation_data_create()
poses=arm.pose.bones

def turn(name,x=0,y=0,z=0):
    from mathutils import Euler
    basis=skeleton.bones[name].matrix_local.to_quaternion()
    q=Euler(tuple(math.radians(a) for a in (x,y,z))).to_quaternion()
    poses[name].rotation_quaternion=basis.inverted() @ q @ basis

for clip,frames in [('idle',48),('walk',30),('run',22),('attack',22),('hurt',12),('hurt_heavy',30)]:
    action=bpy.data.actions.new(clip)
    arm.animation_data.action=action
    for frame in range(frames+1):
        phase=frame/frames
        wave=math.sin(phase*math.tau)
        for b in poses:
            b.rotation_mode='QUATERNION';b.rotation_quaternion=Quaternion();b.location=(0,0,0)
        if clip in ('walk','run'):
            amp=26 if clip=='walk' else 42
            turn('hips',0,2*wave,5*wave);turn('chest',6 if clip=='run' else 2,0,-9*wave)
            for s,k in [('L',1),('R',-1)]:
                turn('thigh.'+s,amp*k*wave);turn('shin.'+s,-(8+amp*max(0,k*math.cos(phase*math.tau))))
                turn('boot.'+s,10*k*wave);turn('upper_arm.'+s,-(amp*.72)*k*wave,14*k,0)
                turn('forearm.'+s,20+9*k*wave)
        elif clip=='idle':
            turn('chest',1.8*wave,0,1.2*wave);turn('head',-wave,0,-2*wave)
        elif clip=='attack':
            swing=math.sin(math.pi*phase)
            turn('chest',12*swing,0,32*wave);turn('upper_arm.R',85*swing,-20*swing,-23*wave);turn('forearm.R',42*wave)
        elif clip=='hurt':
            turn('chest',-22*math.sin(phase*math.pi),0,7*wave)
        else:
            turn('hips',-82*phase);turn('chest',-7*phase);turn('shin.L',-45*phase)
            poses['hips'].location.y=-.73*phase
        for b in poses:
            b.keyframe_insert('rotation_quaternion',frame=frame,group=b.name)
        poses['hips'].keyframe_insert('location',frame=frame)
    track=arm.animation_data.nla_tracks.new()
    track.name=clip;track.strips.new(clip,0,action)
    track.mute=True
arm.animation_data.action=None
bpy.ops.object.select_all(action='DESELECT')
arm.select_set(True);body.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(Path(dst).resolve()),use_selection=True,export_animation_mode='NLA_TRACKS')
