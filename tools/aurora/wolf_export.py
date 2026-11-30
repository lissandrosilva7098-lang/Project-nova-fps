"""Build a mobile quadruped with rigid armour, retargeting the CC-BY Fox walk."""
import bpy
import json
import math
import numpy as np
from pathlib import Path
from mathutils import Quaternion
from struct import unpack_from

bpy.ops.wm.read_factory_settings(use_empty=True)
def empty(name, parent=None):
    node = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(node)
    node.parent = parent
    return node
# Track rotation of each upper limb in the source walk, relative to its rest sample.
def fox_swings():
    gltf=json.loads(Path('/tmp/Fox.gltf').read_text())
    binary=Path('/tmp/Fox.bin').read_bytes()
    def read(index):
        a=gltf['accessors'][index]
        v=gltf['bufferViews'][a['bufferView']]
        n={'VEC4':4,'SCALAR':1}[a['type']]
        assert a['componentType']==5126
        start=v.get('byteOffset',0)+a.get('byteOffset',0)
        stride=v.get('byteStride',4*n)
        return np.array([unpack_from('<'+'f'*n,binary,start+i*stride) for i in range(a['count'])])
    clip=next(a for a in gltf['animations'] if a['name'].lower()=='walk')
    output={}
    for channel in clip['channels']:
        idx=channel['target']['node']
        if channel['target']['path']!='rotation' or idx not in [12,9,18,22]:
            continue
        sampler=clip['samplers'][channel['sampler']]
        times=read(sampler['input']).ravel()
        quats=[Quaternion((w,x,y,z)) for x,y,z,w in read(sampler['output'])]
        axes=np.array([list(quats[0].rotation_difference(q).to_exponential_map()) for q in quats])
        curve=axes[:,np.argmax(axes.std(axis=0))]
        output[idx]=(times,(curve-curve.mean()).clip(-0.85,0.85))
    assert len(output)==4,output.keys()
    return output
clips=fox_swings()
parts=[]
for path in sorted(Path('/tmp/wolfparts').glob('*.npz')):
    with np.load(path) as data:
        parts.append((data['points'],data['faces']))
points=np.vstack([p for p,f in parts])
lo, hi=points.min(axis=0),points.max(axis=0)
mid=(lo+hi)/2
s=1.45/(hi[2]-lo[2])
center=np.array([mid[0],mid[1],lo[2]])
root=empty('Wolf_Reaper')
legs={}
for left,front,joint in [(1,1,12),(-1,1,9),(1,-1,18),(-1,-1,22)]:
    pivot=np.array([mid[0]+left*(hi[0]-lo[0])*0.25, mid[1]-front*(hi[1]-lo[1])*0.24, lo[2]+(hi[2]-lo[2])*0.52])
    node=empty('Limb_'+str(joint),root)
    node.location=(pivot-center)*s
    legs[(left,front)]=(node,pivot,joint)
metals=[]
for name,color,metal,rough in [('Titânio',(0.34,.37,.4,1),.75,.34),('Grafite',(.11,.13,.16,1),.68,.46)]:
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    bsdf=mat.node_tree.nodes.get('Principled BSDF')
    for key,val in [('Base Color',color),('Metallic',metal),('Roughness',rough)]:
        bsdf.inputs[key].default_value=val
    metals.append(mat)
# Partition lower plates by anatomical quadrant. A single connected export mesh
# per joint avoids hundreds of draw calls inherited from the source assembly.
groups={}
for p,faces in parts:
    pos=p[faces].mean(axis=1)
    labels=np.where(pos[:,2]<lo[2]+(hi[2]-lo[2])*.52,1+(pos[:,0]>mid[0]).astype(int)+2*(pos[:,1]>mid[1]).astype(int),0)
    for label in np.unique(labels):
        ids,fs=np.unique(faces[labels==label],return_inverse=True)
        groups.setdefault(label,[]).append((p[ids],fs.reshape(-1,3)))
for label,chunks in groups.items():
    node,pivot=(root,center) if label==0 else legs[(1 if (label-1)%2 else -1,1 if label<=2 else -1)][:2]
    verts=[]
    faces=[]
    offset=0
    for p,f in chunks:
        verts.extend(((p-pivot)*s).tolist())
        faces.extend((f+offset).tolist())
        offset+=len(p)
    mesh=bpy.data.meshes.new('Placas')
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj=bpy.data.objects.new('Couraça_'+str(label),mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent=node
    obj.data.materials.append(metals[int(label!=0)])
    if len(faces)>4500:
        bpy.context.view_layer.objects.active=obj
        mod=obj.modifiers.new('Mobile','DECIMATE')
        mod.ratio=4500/len(faces)
        bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.context.scene.render.fps=30
def clip_track(node, name, path, poses):
    for frame, value in poses:
        setattr(node, path, value)
        node.keyframe_insert(data_path=path, frame=frame)
    action=node.animation_data.action
    track=node.animation_data.nla_tracks.new()
    track.name=name
    track.strips.new(name,1,action)
    node.animation_data.action=None

for node,pivot,joint in legs.values():
    times,angles=clips[joint]
    clip_track(node,'walk','rotation_euler',[(float(t*30)+1,(float(a),0,0)) for t,a in zip(times,angles)])
    for name,end in [('idle',45),('attack',18),('hurt_heavy',18)]:
        clip_track(node,name,'rotation_euler',[(1,(0,0,0)),(end,(0,0,0))])
clip_track(root,'idle','location',[(1,(0,0,0)),(23,(0,0,.012)),(45,(0,0,0))])
clip_track(root,'walk','location',[(1,(0,0,0)),(int(round(max(times)*30))+1,(0,0,0))])
clip_track(root,'attack','location',[(1,(0,0,0)),(6,(0,.08,-.06)),(10,(0,-.26,.07)),(18,(0,0,0))])
clip_track(root,'hurt_heavy','location',[(1,(0,0,0)),(9,(0,.08,-.09)),(18,(0,0,-.19))])
destination=Path('assets/models/enemies/aurora/wolf.glb')
destination.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(destination.resolve()),export_format='GLB',export_animations=True,export_nla_strips=True)
raw=destination.read_bytes()
gltf=json.loads(raw[20:20+int.from_bytes(raw[12:16],'little')])
assert {'walk','idle','attack','hurt_heavy'} <= {a['name'] for a in gltf['animations']}
print('Verified',destination,len(raw),'bytes;',len(gltf['meshes']),'mesh groups')
