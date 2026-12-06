"""Rerunnable Blender armor pass preserving the existing binary rig and clips.

blender -b --python-exit-code 1 -P tools/blender/overlay_protagonist.py -- ORIGINAL.glb OUTPUT.glb
Use the unmodified v3.1 asset as input. Shapes described in Godot rest coordinates;
Blender creates closed faceted meshes and tessellates them; only mesh buffers are
changed, so the original skeleton and animation channels survive byte-for-byte.
"""
import json
import math
from pathlib import Path
import struct
import sys

import bmesh
import bpy
import numpy as np

base, target = map(Path, sys.argv[sys.argv.index("--")+1:])
original = base.read_bytes()
_, version, total, length, kind = struct.unpack_from("<4sIIII", original)
assert version == 2 and total == len(original) and kind == 0x4E4F534A
doc = json.loads(original[20:20+length])
old_len, old_kind = struct.unpack_from("<II", original, 20+length)
assert old_kind == 0x004E4942
blob = bytearray(original[28+length:28+length+old_len])
FORMAT = {5126:"<f4", 5123:"<u2", 5121:"u1", 5125:"<u4"}
WIDTH = {"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}
original_nodes = {node["name"]: node for node in doc["nodes"]}
joints = {doc["nodes"][i]["name"]: j for j,i in enumerate(doc["skins"][0]["joints"])}
assert len(joints)==32 and "CombatHelmet" not in original_nodes

def read(id):
    a=doc["accessors"][id]
    b=doc["bufferViews"][a["bufferView"]]
    count=WIDTH[a["type"]]
    return np.frombuffer(blob,dtype=FORMAT[a["componentType"]],count=a["count"]*count,
            offset=b.get("byteOffset",0)+a.get("byteOffset",0)).copy().reshape(-1,count)

def write(data, template, index=False, extents=False):
    blob.extend(bytes(-len(blob)%4))
    a=template.copy()
    a.pop("byteOffset",None)
    a.pop("min",None)
    a.pop("max",None)
    a["bufferView"]=len(doc["bufferViews"])
    a["count"]=len(data)
    encoded=np.asarray(data,dtype=FORMAT[a["componentType"]]).tobytes()
    doc["bufferViews"].append({"buffer":0,"byteLength":len(encoded),"byteOffset":len(blob),"target":34963 if index else 34962})
    blob.extend(encoded)
    if extents:
        a["min"],a["max"]=data.min(0).tolist(),data.max(0).tolist()
    doc["accessors"].append(a)
    return len(doc["accessors"])-1

# Geometry placements and colors in the project's rest pose (front is −Z).
SILVER=(.81,.85,.92,1)
PALE=(.91,.94,.98,1)
GUNMETAL=(.18,.21,.27,1)
DARK=(.10,.12,.16,1)
RED=(.78,.043,.075,1)
WINE=(.38,.014,.031,1)
RIVET=(.33,.35,.39,1)
BLUE=(.40,.81,1.,1)
patches={}

def mesh(bucket, vertices, faces, color, bone):
    converted=[(x,-z,y) for x,y,z in vertices]
    m=bpy.data.meshes.new(bucket)
    m.from_pydata(converted, [], faces)
    work=bmesh.new()
    work.from_mesh(m)
    bmesh.ops.recalc_face_normals(work, faces=list(work.faces))
    work.to_mesh(m)
    work.free()
    m.calc_loop_triangles()
    rows=patches.setdefault(bucket,([], []))
    dst, ids=rows
    for tri in m.loop_triangles:
        for vi in tri.vertices:
            x,minus_z,y=m.vertices[vi].co
            nx,nminus_z,ny=tri.normal
            dst.append(((x,y,-minus_z),(nx,ny,-nminus_z),(x*2.8+.35, 1-y*2.8),color,joints[bone]))
            ids.append(len(dst)-1)
    bpy.data.meshes.remove(m)

def plate(bucket, front, inset, depth, color, bone):
    """Raised polygon with actual beveled sides; no floating decal planes."""
    n=len(front)
    x0=sum(p[0] for p in front)/n
    y0=sum(p[1] for p in front)/n
    upper=[(x0+(x-x0)*(1-inset), y0+(y-y0)*(1-inset),z-depth) for x,y,z in front]
    rear=[(x,y,z+depth*.25) for x,y,z in front]
    faces=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
    faces += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh(bucket,upper+rear,faces,color,bone)

def reflected(points,s):
    return [(x*s,y,z) for x,y,z in points]

for s in [-1,1]:
    # Layered breastplate echoing the concept: light ceramic face; darker
    # separations, overlap depth, and the lower free edge remain visible.
    chest=[(.020,1.431,-.175),(.058,1.467,-.166),(.112,1.458,-.153),
           (.153,1.405,-.151),(.133,1.356,-.160),(.101,1.332,-.168),(.068,1.354,-.177)]
    plate("Torso",reflected(chest,s),.10,.014,SILVER,"chest")
    facet=[(.041,1.428,-.187),(.069,1.445,-.181),(.105,1.439,-.172),
           (.125,1.415,-.172),(.105,1.410,-.180),(.066,1.413,-.183)]
    plate("Torso",reflected(facet,s),.11,.006,PALE,"chest")
    for i,(y,bone) in enumerate([(1.27,"chest"),(1.205,"spine"),(1.143,"spine")]):
        front=[(.009,y+.015,-.169+i*.007),(.061,y+.017,-.164+i*.007),
               (.097-i*.006,y+.033,-.149+i*.005),(.091-i*.005,y-.012,-.152+i*.005),
               (.052,y-.027,-.164+i*.006),(.012,y-.024,-.169+i*.007)]
        plate("Torso",reflected(front,s),.14,.008,(.37,.41,.49,1) if i==0 else GUNMETAL,bone)
    # Red raised shoulder caps divided by dark riveted trim.
    prefix="Pauldron_R" if s>0 else "Pauldron_L"
    bone="shoulder.R" if s>0 else "shoulder.L"
    p=[(.177,1.540,-.148),(.208,1.565,-.131),(.255,1.548,-.120),
       (.291,1.505,-.127),(.301,1.465,-.126),(.255,1.476,-.153),(.196,1.488,-.177)]
    plate(prefix,reflected(p,s),.065,.014,RED,bone)
    p=[(.202,1.486,-.169),(.252,1.475,-.151),(.302,1.457,-.129),(.307,1.434,-.121),
       (.267,1.443,-.139),(.221,1.456,-.158)]
    plate(prefix,reflected(p,s),.12,.007,WINE,bone)
    # Two low-profile fasteners on each breastplate.
    for x,y,z in [(.060,1.449,-.179),(.117,1.388,-.179)]:
        p=[(x+.004*math.cos(i*math.tau/5),y+.004*math.sin(i*math.tau/5),z) for i in range(5)]
        plate("Torso",reflected(p,s),.15,.003,RIVET,"chest")

# Angular helmet shell. Existing head and hair remain selectable/unchanged.
ring_count=16
rings=[
    (1.554,.062,.106,-.046),(1.581,.094,.129,-.049),(1.630,.110,.142,-.053),
    (1.700,.113,.144,-.053),(1.755,.110,.142,-.052),
    (1.803,.102,.127,-.049),(1.842,.079,.100,-.042),(1.864,.039,.060,-.037)]
positions=[(math.sin(a*math.tau/ring_count)*rx,y,center-math.cos(a*math.tau/ring_count)*rz)
    for y,rx,rz,center in rings for a in range(ring_count)]
faces=[tuple(reversed(range(ring_count))),tuple(range((len(rings)-1)*ring_count,len(rings)*ring_count))]
for j in range(len(rings)-1):
    for i in range(ring_count):
        n=(i+1)%ring_count
        faces.append((j*ring_count+i,j*ring_count+n,(j+1)*ring_count+n,(j+1)*ring_count+i))
mesh("helmet_shell",positions,faces,DARK,"head")
for s in [-1,1]:
    p=[(.065,1.620,-.166),(.095,1.633,-.125),(.108,1.681,-.107),
       (.101,1.729,-.111),(.080,1.751,-.142),(.083,1.710,-.154),
       (.061,1.677,-.180),(.040,1.599,-.153)]
    plate("helmet_shell",reflected(p,s),.10,.009,SILVER,"head")
    p=[(.018,1.789,-.181),(.030,1.833,-.135),(.052,1.828,-.139),(.047,1.777,-.177)]
    plate("helmet_shell",reflected(p,s),.15,.006,GUNMETAL,"head")
    p=[(.010,1.592,-.164),(.030,1.596,-.162),(.033,1.607,-.170),(.008,1.608,-.171)]
    plate("helmet_shell",reflected(p,s),.14,.005,RED,"head")
    # Inset visor: dark shroud and a thin cobalt angular seam, no giant glow.
    dark=[(.0,1.691,-.202),(.031,1.691,-.201),(.083,1.713,-.174),
          (.087,1.728,-.166),(.043,1.724,-.190),(.0,1.710,-.205)]
    plate("helmet_shell",reflected(dark,s),.04,.002,GUNMETAL,"head")
    stripe=[(.0,1.698,-.208),(.024,1.698,-.208),(.041,1.709,-.201),(.080,1.719,-.179),
            (.080,1.724,-.174),(.039,1.716,-.202),(.023,1.705,-.211),(.0,1.705,-.211)]
    plate("helmet_visor",reflected(stripe,s),.025,.002,BLUE,"head")

reference=doc["meshes"][original_nodes["Torso"]["mesh"]]["primitives"][0]
def appended(name, template, old=None):
    vertices, ids=patches[name]
    data={"POSITION":[v[0] for v in vertices],"NORMAL":[v[1] for v in vertices],
          "TEXCOORD_0":[v[2] for v in vertices],
          "COLOR_0":[tuple(round(c*65535) for c in v[3]) for v in vertices],
          "JOINTS_0":[(v[4],0,0,0) for v in vertices],"WEIGHTS_0":[(1.,0.,0.,0.) for v in vertices]}
    nold=doc["accessors"][old["attributes"]["POSITION"]]["count"] if old else 0
    output={"attributes":{}}
    for k,values in data.items():
        a=doc["accessors"][template["attributes"][k]]
        arr=np.asarray(values,dtype=FORMAT[a["componentType"]])
        if old:
            arr=np.concatenate((read(old["attributes"][k]),arr))
        output["attributes"][k]=write(arr,a,extents=k=="POSITION")
    ia=doc["accessors"][template["indices"]]
    new=np.asarray(ids,dtype=FORMAT[ia["componentType"]]).reshape(-1,1)+nold
    if old: new=np.concatenate((read(old["indices"]),new))
    assert int(np.max(new))<nold+len(vertices)
    output["indices"]=write(new,ia,index=True)
    return output

for part in ("Torso","Pauldron_L","Pauldron_R"):
    obj=doc["meshes"][original_nodes[part]["mesh"]]
    old=obj["primitives"][0]
    new=appended(part,old,old)
    new["material"]=old["material"]
    obj["primitives"]=[new]
# A separate skinned optional node; the original face remains intact.
helmet_id=len(doc["meshes"])
mesh_surfaces=[]
visor_id=len(doc["materials"])
doc["materials"].append({"name":"protagonist_visor","pbrMetallicRoughness":
    {"baseColorFactor":[.22,.62,1.,1.],"roughnessFactor":.32,"metallicFactor":0.0},
    "emissiveFactor":[.08,.38,.93]})
for key,m in [("helmet_shell",reference["material"]),("helmet_visor",visor_id)]:
    new=appended(key,reference)
    new["material"]=m
    mesh_surfaces.append(new)
doc["meshes"].append({"name":"CombatHelmet","primitives":mesh_surfaces})
root=original_nodes["Armature"]
root["children"].append(len(doc["nodes"]))
doc["nodes"].append({"mesh":helmet_id,"name":"CombatHelmet","skin":0})
triangles=sum(doc["accessors"][p["indices"]]["count"]//3
       for m in doc["meshes"] for p in m["primitives"])
assert 15500 <= triangles <= 16000, triangles
doc["buffers"][0]["byteLength"]=len(blob)
encoded=json.dumps(doc,separators=(",",":")).encode()
encoded+=b" "*(-len(encoded)%4)
blob.extend(bytes(-len(blob)%4))
target.parent.mkdir(parents=True,exist_ok=True)
target.write_bytes(struct.pack("<4sIIII",b"glTF",2,28+len(encoded)+len(blob),len(encoded),0x4E4F534A)
     +encoded+struct.pack("<II",len(blob),0x004E4942)+blob)
print(f"Protagonista: {triangles} triângulos, {len(joints)} ossos, {len(doc['animations'])} animações originais")
