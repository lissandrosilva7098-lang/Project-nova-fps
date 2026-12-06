"""Build an original cosmetic bezel for the fictional Vórtice status display.

Dimensions can change the shell only; they never affect the existing sights,
grip, emitter, charge state, or control logic. Run with Blender headless.
"""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import nova_bpy as nb
import bmesh

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/models/weapons"


def loop(w, h, c, z):
    points = [(-w+c,-h), (w-c,-h), (w,-h+c), (w,h-c),
              (w-c,h), (-w+c,h), (-w,h-c), (-w,-h+c)]
    return [(x, -z, y) for x, y in points]


def bezel():
    # Front flange to aperture: two bevels around an octagonal recess, no
    # geometry covering the text. Last wall sits behind the inset glass.
    rings = [
        (.0180, .0092, .0020, -.0059),
        (.0194, .0104, .0023, -.0042),
        (.0194, .0104, .0023,  .0038),
        (.0179, .0094, .0018,  .0065),
        (.0150, .0070, .0014,  .0065),
        (.0143, .0063, .0011,  .0038),
        (.0143, .0063, .0011, -.0059),
    ]
    mesh = bmesh.new()
    vertices = [[mesh.verts.new(v) for v in loop(*p)] for p in rings]
    for a,b in zip(vertices, vertices[1:]+vertices[:1]):
        for i in range(8):
            j=(i+1)%8
            mesh.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(mesh, faces=list(mesh.faces))
    obj = nb.mesh_object("vortex_readout_bezel", mesh)
    nb.export_obj(obj, OUT / "nemesis_readout_bezel.obj")


def glass():
    obj = nb.box("vortex_status_glass", (.0290, .0020, .0129), (0,-.0036,0),
                 bevel=.0008, segments=2)
    nb.export_obj(obj, OUT / "nemesis_readout_glass.obj")


if __name__ == "__main__":
    nb.reset()
    OUT.mkdir(exist_ok=True, parents=True)
    bezel()
    glass()
