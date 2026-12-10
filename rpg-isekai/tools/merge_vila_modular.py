#!/usr/bin/env python3
"""Junta as 10.339 malhas da vila modular Sketchfab por material (9 materiais).

Preserva toda a geometria (posicoes/normais/UVs/indices), texturas e
materiais originais; apenas assa as transformacoes dos nos e concatena
as primitivas de mesmo material. Sem simplificacao/decimacao.
Uso: python3 tools/merge_vila_modular.py
"""
import json, struct, math, os, sys
import numpy as np

BASE = os.path.join(os.path.dirname(__file__), "..", "assets", "models", "sketchfab")
SRC = os.path.join(BASE, "modular_medieval_environment.glb")
DST = os.path.join(BASE, "modular_medieval_environment_merged.glb")

data = open(SRC, "rb").read()
jlen = struct.unpack("<I", data[12:16])[0]
g = json.loads(data[20:20 + jlen])
off = 20 + jlen
blen = struct.unpack("<I", data[off:off + 4])[0]
bin_chunk = data[off + 8:off + 8 + blen]

COMP = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}
NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

def read_accessor(idx):
    a = g["accessors"][idx]
    bv = g["bufferViews"][a["bufferView"]]
    start = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    n = a["count"]; nc = NCOMP[a["type"]]
    dt = np.dtype(COMP[a["componentType"]])
    stride = bv.get("byteStride")
    if stride and stride != dt.itemsize * nc:
        raw = np.frombuffer(bin_chunk, dtype=np.uint8, count=stride * n, offset=start)
        raw = raw.reshape(n, stride)[:, :dt.itemsize * nc].copy()
        return raw.view(dt).reshape(n, nc)
    return np.frombuffer(bin_chunk, dtype=dt, count=n * nc, offset=start).reshape(n, nc).copy()

def node_matrix(n):
    if "matrix" in n:
        return np.array(n["matrix"], dtype=np.float64).reshape(4, 4).T  # column-major -> row
    m = np.eye(4)
    t = n.get("translation", [0, 0, 0]); r = n.get("rotation", [0, 0, 0, 1]); s = n.get("scale", [1, 1, 1])
    x, y, z, w = r
    rot = np.array([
        [1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
        [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
        [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
    m[:3, :3] = rot @ np.diag(s)
    m[:3, 3] = t
    return m

# percorre a cena acumulando transformacoes
groups = {}  # material -> dict pos/nor/uv/idx lists
total_tris = 0
def walk(idx, parent):
    global total_tris
    n = g["nodes"][idx]
    world = parent @ node_matrix(n)
    if "mesh" in n:
        mesh = g["meshes"][n["mesh"]]
        nmat = np.linalg.inv(world[:3, :3]).T
        det = np.linalg.det(world[:3, :3])
        for pr in mesh["primitives"]:
            mat = pr.get("material", -1)
            pos = read_accessor(pr["attributes"]["POSITION"]).astype(np.float64)
            nor = read_accessor(pr["attributes"]["NORMAL"]).astype(np.float64)
            uv = read_accessor(pr["attributes"]["TEXCOORD_0"]).astype(np.float32)
            pos_w = pos @ world[:3, :3].T + world[:3, 3]
            nor_w = nor @ nmat.T
            ln = np.linalg.norm(nor_w, axis=1, keepdims=True); ln[ln == 0] = 1
            nor_w = nor_w / ln
            if "indices" in pr:
                idxs = read_accessor(pr["indices"]).reshape(-1).astype(np.int64)
            else:
                idxs = np.arange(len(pos), dtype=np.int64)
            if det < 0:  # espelhamento: inverte winding p/ manter faces
                idxs = idxs.reshape(-1, 3)[:, ::-1].reshape(-1)
            total_tris += len(idxs) // 3
            grp = groups.setdefault(mat, {"pos": [], "nor": [], "uv": [], "idx": [], "count": 0})
            grp["idx"].append(idxs + grp["count"])
            grp["pos"].append(pos_w.astype(np.float32))
            grp["nor"].append(nor_w.astype(np.float32))
            grp["uv"].append(uv)
            grp["count"] += len(pos)
    for c in n.get("children", []):
        walk(c, world)

for root in g["scenes"][g.get("scene", 0)]["nodes"]:
    walk(root, np.eye(4))

# monta novo GLB: buffers = imagens originais + geometria fundida
out_bin = bytearray()
buffer_views, accessors = [], []
def add_view(blob, target=None):
    while len(out_bin) % 4:
        out_bin.append(0)
    bv = {"buffer": 0, "byteOffset": len(out_bin), "byteLength": len(blob)}
    if target:
        bv["target"] = target
    out_bin.extend(blob)
    buffer_views.append(bv)
    return len(buffer_views) - 1

images = []
for img in g.get("images", []):
    bv = g["bufferViews"][img["bufferView"]]
    start = bv.get("byteOffset", 0)
    blob = bin_chunk[start:start + bv["byteLength"]]
    ni = dict(img); ni["bufferView"] = add_view(blob)
    images.append(ni)

meshes, nodes = [], []
all_min = np.array([1e9]*3); all_max = np.array([-1e9]*3)
for mat in sorted(groups):
    grp = groups[mat]
    pos = np.concatenate(grp["pos"]); nor = np.concatenate(grp["nor"])
    uv = np.concatenate(grp["uv"]); idx = np.concatenate(grp["idx"]).astype(np.uint32)
    all_min = np.minimum(all_min, pos.min(axis=0)); all_max = np.maximum(all_max, pos.max(axis=0))
    def acc(arr, typ, target):
        bv = add_view(arr.tobytes(), target)
        a = {"bufferView": bv, "componentType": 5126 if arr.dtype == np.float32 else 5125,
             "count": len(arr), "type": typ}
        if typ == "VEC3":
            a["min"] = arr.min(axis=0).tolist(); a["max"] = arr.max(axis=0).tolist()
        accessors.append(a)
        return len(accessors) - 1
    prim = {"attributes": {"POSITION": acc(pos, "VEC3", 34962),
                           "NORMAL": acc(nor, "VEC3", 34962),
                           "TEXCOORD_0": acc(uv, "VEC2", 34962)},
            "indices": acc(idx, "SCALAR", 34963), "mode": 4}
    if mat >= 0:
        prim["material"] = mat
    name = g["materials"][mat]["name"] if mat >= 0 else "sem_material"
    meshes.append({"name": "vila_" + name, "primitives": [prim]})
    nodes.append({"name": "vila_" + name, "mesh": len(meshes) - 1})
    print(f"material {mat} ({name}): {len(pos)} verts, {len(idx)//3} tris")

new_g = {
    "asset": {"version": "2.0", "generator": "merge_vila_modular.py (juncao por material, sem simplificar)"},
    "scene": 0,
    "scenes": [{"name": "VilaModularFundida", "nodes": list(range(len(nodes)))}],
    "nodes": nodes, "meshes": meshes,
    "materials": g.get("materials", []),
    "textures": g.get("textures", []), "images": images,
    "samplers": g.get("samplers", []),
    "accessors": accessors, "bufferViews": buffer_views,
    "buffers": [{"byteLength": len(out_bin)}],
}
if g.get("extensionsUsed"):
    new_g["extensionsUsed"] = g["extensionsUsed"]
js = json.dumps(new_g).encode()
js += b" " * ((4 - len(js) % 4) % 4)
while len(out_bin) % 4:
    out_bin.append(0)
new_g["buffers"][0]["byteLength"] = len(out_bin)
js = json.dumps(new_g).encode(); js += b" " * ((4 - len(js) % 4) % 4)
total = 12 + 8 + len(js) + 8 + len(out_bin)
with open(DST, "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, total))
    f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
    f.write(struct.pack("<II", len(out_bin), 0x004E4942)); f.write(out_bin)
print(f"malhas: {len(g['meshes'])} -> {len(meshes)} | tris preservados: {total_tris}")
print(f"bounds min {all_min.tolist()} max {all_max.tolist()} size {(all_max-all_min).tolist()}")
print(f"arquivo: {DST} ({os.path.getsize(DST)/1e6:.1f} MB, original {os.path.getsize(SRC)/1e6:.1f} MB)")
