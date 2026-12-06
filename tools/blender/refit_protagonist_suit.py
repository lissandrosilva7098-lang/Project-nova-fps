"""Refaz o volume da armadura em torno das juntas humanas existentes.

Uso: blender -b --python-exit-code 1 -P tools/blender/refit_protagonist_suit.py -- original.glb novo.glb
Só os acessores de posição e normal das placas selecionadas mudam. Dessa
forma o rosto, mãos, corpo, pesos, UV, esqueleto e clipes não são reexportados.
"""
import json
from pathlib import Path
import struct
import sys

import numpy as np


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def deform(positions, group):
    Q = positions.copy()
    x, y, z = positions.T
    side = np.where(x < 0.0, -1.0, 1.0)
    u = np.abs(x)
    if group.startswith("Pauldron"):
        # Tira o excesso lateral e arredonda o pico da concha, sem
        # afundar a borda interna na cava ou deslocar o fecho da capa.
        Q[:, 0] -= side * .023 * smooth(.245, .377, u)
        Q[:, 1] -= .019 * smooth(1.505, 1.61, y) * smooth(.19, .29, u)
    if group in ("Arms", "Core"):
        # O punho estreita mais que a parte alta do antebraço. As luzes
        # da manga recebem o mesmo campo contínuo que suas placas.
        s = smooth(.89, .97, y) * (1 - smooth(1.145, 1.205, y)) * smooth(.201, .24, u)
        middle_x = .269 - .023 * smooth(.94, 1.198, y)
        middle_z = -.058 + .041 * smooth(.94, 1.198, y)
        Q[:, 0] -= side * .11 * (u - middle_x) * s
        Q[:, 2] -= .09 * (z - middle_z) * s
    if group in ("Legs", "Core"):
        # Joelho permanece no lugar. A perneira acompanha a panturrilha,
        # o tendão e o tornozelo mais estreitos; a sola mantém a altura.
        s = smooth(.09, .17, y) * (1 - smooth(.44, .55, y)) * smooth(.04, .09, u)
        Q[:, 0] -= side * .17 * (u - .126) * s
        Q[:, 2] -= .14 * (z - .001) * s
        boot = 1 - smooth(.08, .15, y)
        Q[:, 0] -= side * .11 * (u - .126) * boot
        Q[:, 2] -= .10 * np.minimum(z + .07, 0.0) * boot
    return Q


def refit(source, target):
    data = source.read_bytes()
    magic, version, total, json_length, json_kind = struct.unpack_from("<4sIIII", data)
    assert (magic, version, total, json_kind) == (b"glTF", 2, len(data), 0x4E4F534A)
    doc = json.loads(data[20:20 + json_length])
    length, kind = struct.unpack_from("<II", data, 20 + json_length)
    assert kind == 0x004E4942 and len(doc["skins"][0]["joints"]) == 32 and len(doc["animations"]) == 11
    payload = bytearray(data[28 + json_length:28 + json_length + length])

    def view(accessor_id):
        field = doc["accessors"][accessor_id]
        buffer = doc["bufferViews"][field["bufferView"]]
        assert field["componentType"] == 5126 and field["type"] == "VEC3" and buffer["buffer"] == 0
        return np.ndarray((field["count"], 3), dtype="<f4", buffer=payload,
                          offset=buffer.get("byteOffset", 0) + field.get("byteOffset", 0),
                          strides=(buffer.get("byteStride", 12), 4))

    groups = ("Pauldron_L", "Pauldron_R", "Arms", "Legs", "Core")
    changed = 0
    seen = set()
    for node in doc["nodes"]:
        group = node["name"]
        if group not in groups:
            continue
        for part in doc["meshes"][node["mesh"]]["primitives"]:
            attr = part["attributes"]
            pos, normals = attr["POSITION"], attr["NORMAL"]
            assert not ({pos, normals} & seen) and "TANGENT" not in attr
            seen.update((pos, normals))
            vertices = view(pos)
            p = vertices.astype(np.float64)
            updated = deform(p, group)
            # Normal inversa-transposta do jacobiano local do campo.
            eps = 0.0001
            responses = [(deform(p + axis * eps, group) - deform(p - axis * eps, group)) / (2 * eps)
                         for axis in np.eye(3)]
            gradient = np.stack(responses, axis=-1)
            normal_view = view(normals)
            n = np.linalg.solve(np.swapaxes(gradient, 1, 2), normal_view.astype(np.float64)[..., None])[..., 0]
            normal_view[:] = n / np.maximum(0.000001, np.linalg.norm(n, axis=1, keepdims=True))
            vertices[:] = updated
            field = doc["accessors"][pos]
            field["min"], field["max"] = vertices.min(0).tolist(), vertices.max(0).tolist()
            changed += len(vertices)
    assert changed > 6500
    chunk = json.dumps(doc, separators=(",", ":")).encode()
    chunk += b" " * (-len(chunk) % 4)
    result = struct.pack("<4sIIII", b"glTF", 2, 28 + len(chunk) + len(payload), len(chunk), json_kind)
    result += chunk + struct.pack("<II", len(payload), kind) + payload
    target.write_bytes(result)
    print(f"NOVA TRAJE: {changed} vértices avaliados; 32 ossos e 11 clipes preservados.")


if __name__ == "__main__":
    refit(*map(Path, sys.argv[sys.argv.index("--") + 1:]))
