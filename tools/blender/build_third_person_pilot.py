"""Retarget the actual NOVA pilot hand/sleeve meshes to the original full-body rig.

Run from the repo: python tools/blender/build_third_person_pilot.py
Requires Python and NumPy, no model training, rendering, or source GLB edits.
"""
import copy
import json
from pathlib import Path
import struct

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
CHARACTERS = ROOT / "assets/models/characters"
PARTS = ("PilotSleeveCuff", "PilotKnitCuff", "PilotWristSkin",
         "PilotAnatomicalGlove", "PilotLeatherPanels")
DTYPES = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Glb:
    def __init__(self, path):
        data = path.read_bytes()
        size, tag = struct.unpack_from("<II", data, 12)
        assert tag == 0x4E4F534A, path
        self.json = json.loads(data[20:20 + size])
        self.binary = data[28 + size:]
        self.joints = [self.json["nodes"][i]["name"] for i in self.json["skins"][0]["joints"]]
        self.binds = self.read(self.json["skins"][0]["inverseBindMatrices"])
        self.rest = {name: np.linalg.inv(m.reshape(4, 4).T)
                     for name, m in zip(self.joints, self.binds)}

    def read(self, i):
        a = self.json["accessors"][i]
        v = self.json["bufferViews"][a["bufferView"]]
        dtype = np.dtype(DTYPES[a["componentType"]])
        width = WIDTHS[a["type"]]
        return np.ndarray((a["count"], width), dtype=dtype, buffer=self.binary,
                          offset=v.get("byteOffset", 0) + a.get("byteOffset", 0),
                          strides=(v.get("byteStride", width * dtype.itemsize), dtype.itemsize)).copy()

    def mesh(self, name):
        primitive, = next(m["primitives"] for m in self.json["meshes"] if m["name"] == name)
        return ({k: self.read(v) for k, v in primitive["attributes"].items()},
                self.read(primitive["indices"]).reshape(-1, 3))


class Writer:
    def __init__(self):
        self.accessors = []
        self.views = []
        self.binary = bytearray()

    def add(self, array, kind, code, target=None, bound=False):
        array = np.ascontiguousarray(array, dtype=DTYPES[code])
        data = array.tobytes()
        self.binary.extend(bytes((-len(self.binary)) % 4))
        view = dict(buffer=0, byteOffset=len(self.binary), byteLength=len(data))
        if target:
            view["target"] = target
        accessor = dict(bufferView=len(self.views), componentType=code,
                        count=len(array), type=kind)
        if bound:
            accessor.update(min=array.min(axis=0).tolist(), max=array.max(axis=0).tolist())
        self.views.append(view)
        self.accessors.append(accessor)
        self.binary.extend(data)
        return len(self.accessors) - 1

    def primitive(self, attrib, faces, material):
        out = {}
        for field, data in attrib.items():
            width = data.shape[1]
            out[field] = self.add(data, f"VEC{width}", 5123 if field == "JOINTS_0" else 5126,
                                  34962, field == "POSITION")
        return dict(attributes=out, indices=self.add(faces.ravel(), "SCALAR", 5123, 34963),
                    material=material, mode=4)


def smooth(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t*t*(3 - 2*t)


def blend(a, b, factor):
    return a * (1.0 - factor[:, None]) + b * factor[:, None]


def body_points(local, body, side):
    """A continuous fit: both source seam edges use this exact same map."""
    shoulder, elbow, hand = (body.rest[f"{n}.{side}"] for n in ("upper_arm", "forearm", "hand"))
    upper_len = np.linalg.norm(elbow[:3, 3] - shoulder[:3, 3])
    fore_len = np.linalg.norm(hand[:3, 3] - elbow[:3, 3])
    x, y, z = local.T
    # Extend under the red pauldron and close the seam into the rest of the suit.
    upper = np.stack((x*.99, -0.047 + (y+.65)*(upper_len+.047)/.33, z*.97), axis=1)
    fore = np.stack((x*.92, (y+.32)*fore_len/.32, z*.91), axis=1)
    # FPS palms are enlarged for framing. Keep the original full-body dimensions.
    wrist_to_fingers = smooth(.012, .090, y)
    palm = np.stack((x*(.89-.17*wrist_to_fingers),
                     np.where(y < 0, y*fore_len/.32, y*.68),
                     z*(.89-.16*wrist_to_fingers)), axis=1)

    def project(rest, offsets):
        return offsets @ rest[:3, :3].T + rest[:3, 3]
    elbow_fit = blend(project(shoulder, upper), project(elbow, fore), smooth(-.365, -.275, y))
    return blend(elbow_fit, project(hand, palm), smooth(-.082, -.023, y))


def convert_pilot_part(pilot, body, name):
    attrs, faces = pilot.mesh(name)
    V, N = attrs["POSITION"], attrs["NORMAL"]
    J, W = attrs["JOINTS_0"], attrs["WEIGHTS_0"]
    labels = np.asarray(pilot.joints)
    dominant = labels[J[np.arange(len(V)), W.argmax(axis=1)]]
    Vnew = np.empty_like(V)
    Nnew = np.empty_like(N)
    Jnew = np.zeros_like(J, dtype=np.uint16)
    Wnew = np.zeros_like(W)
    for side in ("L", "R"):
        mask = np.char.endswith(dominant, "." + side)
        origin = pilot.rest["hand." + side]
        local = (V[mask] - origin[:3, 3]) @ origin[:3, :3]
        Vnew[mask] = body_points(local, body, side)
        # Transform normals by the same smooth geometric map (inverse-transpose).
        eps = 1.0e-4
        jac = np.stack([(body_points(local + axis*eps, body, side)
                         - body_points(local - axis*eps, body, side))/(2*eps)
                        for axis in np.eye(3)], axis=1)
        normal_local = N[mask] @ origin[:3, :3]
        normal_world = (np.linalg.inv(jac) @ normal_local[:, :, None]).squeeze(2)
        Nnew[mask] = normal_world / np.linalg.norm(normal_world, axis=1)[:, None]

        target = [body.joints.index(f"{n}.{side}") for n in ("upper_arm", "forearm", "hand")]
        Jnew[mask, :3] = target
        src_names = labels[J[mask]]
        weights = W[mask]
        upper = (weights * (src_names == f"upperarm.{side}")).sum(1)
        lower = (weights * (src_names == f"forearm.{side}")).sum(1)
        hand = (weights * np.char.endswith(src_names, "." + side)).sum(1) - upper - lower
        Wnew[mask, :3] = np.maximum(0, np.stack((upper, lower, hand), axis=1))
    if not np.allclose(Wnew.sum(1), 1, atol=.001):
        raise ValueError(f"Weights or side lost in {name}")
    attrs.update(POSITION=Vnew, NORMAL=Nnew, JOINTS_0=Jnew, WEIGHTS_0=Wnew)
    return attrs, faces


def trim_under_sleeves(body):
    attrs, faces = body.mesh("Undersuit")
    V, J, W = attrs["POSITION"], attrs["JOINTS_0"], attrs["WEIGHTS_0"]
    covered = np.zeros(len(faces), dtype=bool)
    for side in ("L", "R"):
        indices = [body.joints.index(f"{name}.{side}") for name in ("upper_arm", "forearm", "hand")]
        body_weight = (W * np.isin(J, indices)).sum(1)
        shoulder = body.rest[f"upper_arm.{side}"]
        along = (V - shoulder[:3, 3]) @ shoulder[:3, 1]
        # Preserve the original armpit and torso. ONLY remove geometry underneath
        # the new tapered tube; the original wrist must not overlap the skin seam.
        covered |= (body_weight[faces].min(1) > .52) & (along[faces].min(1) > .025)
    if not covered.any():
        raise ValueError("Expected duplicate arm surfaces in the body undersuit")
    return filter_faces(attrs, faces[~covered])


def trim_retired_gauntlet_lights(body):
    attrs, faces = body.mesh("Core")
    J, W = attrs["JOINTS_0"], attrs["WEIGHTS_0"]
    lights = [body.joints.index("forearm." + side) for side in ("L", "R")]
    retired = (np.isin(J, lights) * W).sum(1) > .5
    return filter_faces(attrs, faces[~retired[faces].any(1)])


def filter_faces(attrs, kept):
    used, remapped = np.unique(kept, return_inverse=True)
    return {name: array[used] for name, array in attrs.items()}, remapped.reshape(-1, 3)


def build():
    body = Glb(CHARACTERS / "nova_protagonist.glb")
    pilot = Glb(CHARACTERS / "nova_fp_arms.glb")
    writer = Writer()
    # Keep the exact bone hierarchy and inverse binds of the full-body asset.
    original = body.json["skins"][0]["joints"]
    renumber = {old: new for new, old in enumerate(original)}
    bones = [copy.deepcopy(body.json["nodes"][old]) for old in original]
    for bone in bones:
        if "children" in bone:
            bone["children"] = [renumber[old] for old in bone["children"]]
    child_bones = {child for bone in bones for child in bone.get("children", [])}
    roots = [i for i in range(len(bones)) if i not in child_bones]
    skin = dict(joints=list(range(len(bones))), inverseBindMatrices=writer.add(body.binds, "MAT4", 5126))
    arms = [writer.primitive(*convert_pilot_part(pilot, body, name), index)
            for index, name in enumerate(PARTS)]
    suit = writer.primitive(*trim_under_sleeves(body), len(PARTS))
    core = writer.primitive(*trim_retired_gauntlet_lights(body), len(PARTS) + 1)
    nodes = bones + [dict(name="Arms", mesh=0, skin=0), dict(name="Undersuit", mesh=1, skin=0),
                     dict(name="Core", mesh=2, skin=0),
                     dict(name="Armature", children=[len(bones), len(bones)+1, len(bones)+2, *roots])]
    writer.binary.extend(bytes((-len(writer.binary)) % 4))
    doc = dict(asset=dict(version="2.0", generator="NOVA pilot rest retarget"), scene=0,
               scenes=[dict(nodes=[len(nodes)-1])], nodes=nodes, skins=[skin],
               meshes=[dict(name="Arms", primitives=arms), dict(name="Undersuit", primitives=[suit]),
                       dict(name="Core", primitives=[core])],
               materials=[dict(name=name) for name in (*PARTS, "Undersuit", "Core")],
               buffers=[dict(byteLength=len(writer.binary))],
               bufferViews=writer.views, accessors=writer.accessors)
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * ((-len(js)) % 4)
    glb = struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(writer.binary))
    glb += struct.pack("<II", len(js), 0x4E4F534A) + js
    glb += struct.pack("<II", len(writer.binary), 0x004E4942) + writer.binary
    output = CHARACTERS / "nova_third_person_pilot.glb"
    output.write_bytes(glb)
    print(f"{output}: {len(glb):,} bytes, {len(arms)} material groups")


if __name__ == "__main__":
    build()

