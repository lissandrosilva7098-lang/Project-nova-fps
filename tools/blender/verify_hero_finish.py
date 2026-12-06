"""Assert that only .28 body UV coordinates and asset provenance metadata changed."""
import json
import struct
import sys
from pathlib import Path

def load(path):
    src=Path(path).read_bytes()
    a,b=struct.unpack_from("<II",src,12)
    assert src[:4]==b"glTF" and b==0x4e4f534a
    return json.loads(src[20:20+a]),bytearray(src[28+a:])

old,before=load(sys.argv[1])
new,after=load(sys.argv[2])
pop=new["asset"]["extras"].pop("nova_material_finish")
assert pop=="atelier_finish"
assert old==new, "Material finish changed glTF nodes or structure"
parts={"Arms","Legs","Belt","Pauldron_L","Pauldron_R","Torso"}
for entry in old["nodes"]:
    if entry["name"] in parts:
        p=old["meshes"][entry["mesh"]]["primitives"][0]
        uv=old["accessors"][p["attributes"]["TEXCOORD_0"]]
        view=old["bufferViews"][uv["bufferView"]]
        start=view.get("byteOffset",0)
        end=start+view["byteLength"]
        assert before[start:end] != after[start:end],entry["name"]
        before[start:end]=after[start:end]
assert before==after, "A non-UV byte changed"
tris=sum(new["accessors"][p["indices"]]["count"]//3 for m in new["meshes"] for p in m["primitives"])
assert (len(new["skins"][0]["joints"]),len(new["animations"]),tris)==(32,11,23293)
print("Identical 23,293 triangles, positions/normals, weights, 32 bones and 11 clips; six UV-only updates.")
