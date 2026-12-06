#!/usr/bin/env python3
"""Bind the independent Blender helmet shell to NOVA's unchanged head joint.

python tools/blender/compose_hero_helmet.py HERO_BODY.glb HELMET_REST.glb HERO.glb
Only CombatHelmet's mesh primitives are replaced, not the face, skin, or animation.
"""
import json
from pathlib import Path
import struct
import sys

src, part, dst = map(Path, sys.argv[1:4])

def read(p):
    d=p.read_bytes()
    m,v,l,n,t=struct.unpack_from("<4sIIII",d)
    assert (m,v,l,t)==(b"glTF",2,len(d),0x4E4F534A)
    bsize,btag=struct.unpack_from("<II",d,n+20)
    assert btag==0x004E4942 and bsize==len(d)-n-28
    return json.loads(d[20:20+n]),bytearray(d[n+28:])
s,data=read(src)
h,payload=read(part)
assert not h.get("images") and not h.get("textures") and len(h["meshes"])==1
assert len(h["nodes"])==1 and not any(k in h["nodes"][0] for k in ("matrix","scale","rotation","translation"))
target=next(n for n in s["nodes"] if n["name"]=="CombatHelmet")
skin=s["skins"][target["skin"]]
head=next(i for i,n in enumerate(skin["joints"]) if s["nodes"][n]["name"]=="head")
b0=len(s["bufferViews"]); a0=len(s["accessors"])
# Metallic patina tint must stay neutral. Keep the per-corner wear values,
# but remove unwanted green/violet camera accents from the silver surface.
for prim in h["meshes"][0]["primitives"]:
    name=h["materials"][prim["material"]]["name"]
    if not (name.endswith("silver_ceramic") or name.endswith("titanium")):
        continue
    if "COLOR_0" not in prim["attributes"]:
        continue
    acc=h["accessors"][prim["attributes"]["COLOR_0"]]
    view=h["bufferViews"][acc["bufferView"]]
    if acc["componentType"]!=5123 or acc["type"]!="VEC4":
        raise ValueError("Helmet wear remap requires normalized 16-bit colors")
    position=view.get("byteOffset",0)+acc.get("byteOffset",0)
    for corner in range(acc["count"]):
        offset=position+corner*view.get("byteStride",8)
        red,green,blue,alpha=struct.unpack_from("<HHHH",payload,offset)
        gray=round(red*.2126+green*.7152+blue*.0722)
        struct.pack_into("<HHHH",payload,offset,gray,gray,gray,alpha)
data.extend(bytes(-len(data)%4)); byte0=len(data)
data.extend(payload)
for v in h["bufferViews"]:
    assert v.get("buffer",0)==0
    s["bufferViews"].append(dict(v,byteOffset=v.get("byteOffset",0)+byte0))
for a in h["accessors"]:
    assert "sparse" not in a
    s["accessors"].append(dict(a, bufferView=a["bufferView"]+b0))
# Reuse the known IDs so Godot keeps the exact named external resource mappings.
material_ids={}
existing={m["name"]:i for i,m in enumerate(s["materials"]) if m.get("name")}
for i,m in enumerate(h["materials"]):
    name=m["name"]
    if name in existing:
        material_ids[i]=existing[name]
        s["materials"][existing[name]]=m
    else:
        material_ids[i]=len(s["materials"])
        s["materials"].append(m)
for key in ("extensionsUsed","extensionsRequired"):
    if h.get(key):s[key]=sorted(set(s.get(key,[])+h[key]))

def write(count, comp, datum):
    data.extend(bytes(-len(data)%4))
    view=len(s["bufferViews"])
    s["bufferViews"].append({"buffer":0,"byteOffset":len(data),"byteLength":len(datum)*count,"target":34962})
    data.extend(datum*count)
    idx=len(s["accessors"])
    s["accessors"].append({"bufferView":view,"componentType":comp,"count":count,"type":"VEC4"})
    return idx

cache={}
primitives=[]
for p in h["meshes"][0]["primitives"]:
    q={**p,"attributes":{k:i+a0 for k,i in p["attributes"].items()},"indices":p["indices"]+a0,"material":material_ids[p["material"]]}
    assert q.get("mode",4)==4 and "POSITION" in q["attributes"]
    pos=s["accessors"][q["attributes"]["POSITION"]]
    lo,hi=pos["min"],pos["max"]
    assert -.125<lo[0] and hi[0]<.125 and lo[1]>1.50 and 1.60<hi[1]<1.90
    assert lo[2]>-.24 and hi[2]<.115
    n=pos["count"]
    if n not in cache:
        cache[n]=write(n,5121,bytes((head,0,0,0))),write(n,5126,struct.pack("<ffff",1,0,0,0))
    q["attributes"]["JOINTS_0"],q["attributes"]["WEIGHTS_0"]=cache[n]
    primitives.append(q)
s["meshes"][target["mesh"]]["primitives"]=primitives
tris=sum(s["accessors"][p["indices"]]["count"]//3 for m in s["meshes"] for p in m["primitives"])
assert tris<=25000, tris
s["buffers"][0]["byteLength"]=len(data)
j=json.dumps(s,separators=(",",":")).encode();j+=b" "*(-len(j)%4)
data.extend(bytes(-len(data)%4))
dst.write_bytes(struct.pack("<4sIIII",b"glTF",2,len(j)+len(data)+28,len(j),0x4E4F534A)+j+struct.pack("<II",len(data),0x004E4942)+data)
print(f"Hero composed: {tris} triangles; {len(primitives)} helmet surfaces; {len(s['animations'])} untouched clips.")
