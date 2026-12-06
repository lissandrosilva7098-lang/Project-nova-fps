"""Verify selected GLB data survived the rebuild, even if accessors moved.
Usage: python3 verify_silhouette_source.py before.glb after.glb
"""
import json
import struct
import sys
from pathlib import Path

SIZES={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4}
N={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT2":4,"MAT3":9,"MAT4":16}
PRESERVED={"Helmet","CombatHelmet","Hair","Cape","Hood","Undersuit","Core"}
EDITED={"Torso","Pauldron_L","Pauldron_R","Arms","Legs","Belt"}

class GLB:
    def __init__(self,name):
        raw=Path(name).read_bytes()
        assert raw[:4]==b"glTF"
        ln,tag=struct.unpack_from("<II",raw,12)
        assert tag==0x4e4f534a
        self.doc=json.loads(raw[20:20+ln])
        self.data=raw[28+ln:]
        self.nodes={n["name"]:n for n in self.doc["nodes"]}

    def accessor(self,i):
        a=self.doc["accessors"][i]
        v=self.doc["bufferViews"][a["bufferView"]]
        size=SIZES[a["componentType"]]*N[a["type"]]
        off=v.get("byteOffset",0)+a.get("byteOffset",0)
        stride=v.get("byteStride",size)
        overflow=off+stride*(a["count"]-1)+size
        assert overflow<=v.get("byteOffset",0)+v["byteLength"]
        meta={k:value for k,value in a.items() if k not in ("bufferView","byteOffset")}
        return meta,b"".join(self.data[i:i+size] for i in range(off,overflow,stride))

    def animations(self):
        result=[]
        for a in self.doc["animations"]:
            samples=[(self.accessor(s["input"]),self.accessor(s["output"]),s.get("interpolation","LINEAR")) for s in a["samplers"]]
            result.append((a["name"],a["channels"],samples))
        return result

    def mesh(self,name):
        return self.doc["meshes"][self.nodes[name]["mesh"]]

    def mesh_signature(self,name):
        return [(self.accessor(p["indices"]),{k:self.accessor(v) for k,v in p["attributes"].items()},p.get("material")) for p in self.mesh(name)["primitives"]]

    def triangles(self):
        return sum(self.doc["accessors"][p["indices"]]["count"]//3 for m in self.doc["meshes"] for p in m["primitives"])

before,after=[GLB(name) for name in sys.argv[1:]]
assert before.doc["nodes"]==after.doc["nodes"],"Bone transforms and scene nodes changed"
assert len(after.doc["skins"][0]["joints"])==32
assert before.accessor(before.doc["skins"][0]["inverseBindMatrices"])==after.accessor(after.doc["skins"][0]["inverseBindMatrices"])
assert before.animations()==after.animations() and len(after.animations())==11
for part in PRESERVED:
    assert before.mesh_signature(part)==after.mesh_signature(part),part
for part in EDITED:
    assert before.mesh_signature(part)!=after.mesh_signature(part),part
assert 20500<after.triangles()<=23500
print(f"32 bone/rest/bind nodes and 11 animations are byte-identical; {len(PRESERVED)} preserved surfaces; {len(EDITED)} real rebuilt modules; {after.triangles()} triangles.")
