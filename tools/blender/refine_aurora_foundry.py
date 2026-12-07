"""NOVA: visual-only, non-functional sci-fi exterior art for Meridiano, Caldeira and Lúmen.

blender --background --factory-startup -t 2 -P tools/blender/refine_aurora_foundry.py -- /path/to/project
The original game transforms, collision, animation pivots, and markers are untouched.
"""
from pathlib import Path
import sys

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_long_aurora as long
import build_aurora_sidearms as compact

ROOT = compact.ROOT
OUT = ROOT / "assets/models/weapons/aurora"
long.PALETTE.update({
    "salt": ("Cerâmica fosca cristal", "BBC4BD", .06, .63),
    "edge": ("Friso acetinado", "A5A596", .61, .40),
    "phos": ("Encaixe fosfatizado", "242924", .15, .62),
    "iris": ("Óxido cobre Caldeira", "A36944", .53, .58),
})


def enamel(name, silhouette, x, width, color, crown, sweep=.0015):
    """Closed four-ring styling panel, softly rounded without a flat extrusion.

    Centers and outer reaches inherit the previous pass; only the intermediate
    surfaces roll inwards. Nothing extends into any animation envelope.
    """
    sy = sum(y for y, _ in silhouette) / len(silhouette)
    sz = sum(z for _, z in silhouette) / len(silhouette)
    handedness = 1.0 if x > 0.0 else -1.0
    n = len(silhouette)
    vertices = []
    for reach, scale, shift in ((-.5,.85,0.0),(-.18,1.0,0.0),(.20,.975,.30),(.50,crown,1.0)):
        vertices.extend((x + handedness*width*reach, sy + (y - sy)*scale, sz + (z - sz)*scale + sweep*shift)
                        for y, z in silhouette)
    faces = [tuple(reversed(range(n))), tuple(range(3*n, 4*n))]
    for ring in range(3):
        a, b = ring*n, (ring+1)*n
        faces.extend((a+i, a+(i+1)%n, b+(i+1)%n, b+i) for i in range(n))
    return long.mesh(name, vertices, faces, color)

def precision():
    """A slim second layer of ceramic weaves the side of the R7 into the optic."""
    for side in (-1, 1):
        x = side * .050
        enamel("Nervura abaulada em cerâmica R7", [
            (-.077, .056),(-.038,.068),(.071,.064),(.122,.050),(.192,.046),(.208,.036),
            (.117,.036),(.065,.049),(-.012,.049),(-.052,.039),(-.071,.044)
        ],x,.011,"salt",.77)
        long.plate("Lâmina fosfatizada de travamento R7", [
            (.102,.031),(.167,.027),(.210,.029),(.223,.018),(.198,.013),(.171,.016),(.115,.018)
        ],side*.052,.008,"phos",.0016)
        enamel("Filete acetinado da longarina", [
            (.288,.045),(.331,.054),(.494,.046),(.567,.036),(.543,.030),(.433,.036),(.354,.039),(.319,.032)
        ],side*.042,.006,"edge",.84)
        for i in range(3):
            yy=.302+i*.010
            long.plate("Insígnia tripla R7",[(yy,-.024),(yy+.008,-.024),(yy+.011,-.018),(yy+.003,-.018)],side*.043,.0024,
                       "red" if i == 0 else "phos",.00045)
        long.torque_heads(side,[(.176,.040,.052),(.326,.043,.044)],"emenda_R7")
        long.pin("Colar escultórico óptica",.006,.004,(side*.024,.083,.120),"edge","x",12,.0006)
        # Longa calha de cerâmica chanfrada, estreitando em direção à ponta.
        # A parte iluminada é apenas um pequeno traço; não é um tubo exposto.
        enamel("Longarina inferior de precisão R7", [
            (.277,-.028),(.343,-.038),(.506,-.033),(.581,-.024),
            (.549,-.014),(.451,-.019),(.353,-.021),(.305,-.021)
        ],side*.041,.007,"phos",.79)
        long.plate("Assinatura coral da longarina R7", [
            (.327,-.033),(.405,-.030),(.435,-.027),(.417,-.022),(.350,-.025)
        ],side*.045,.0036,"red",.00085)
        long.plate("Encosto cerâmico polido R7", [
            (-.212,-.036),(-.175,-.010),(-.103,.003),(-.096,-.002),(-.114,-.012),(-.171,-.020),(-.211,-.046)
        ],side*.026,.008,"salt",.0022)


def heavy():
    """Faceted heat baffles sit apart from the warm oxidized armor shell."""
    for side in (-1, 1):
        enamel("Casco abaulado grafite Caldeira", [
            (.083,.057),(.142,.055),(.193,.037),(.218,.006),(.190,-.018),(.148,-.011),(.125,.002),(.096,.015)
        ],side*.076,.018,"phos",.77)
        enamel("Embutido de cobre curtido Caldeira",[
            (.105,.046),(.151,.043),(.186,.027),(.203,.008),(.182,.005),(.142,.024),(.110,.029)
        ],side*.086,.007,"iris",.82)
        long.plate("Friso estrutural M6",[
            (.215,-.024),(.258,-.032),(.402,-.035),(.462,-.020),(.455,-.012),(.388,-.023),(.258,-.022)
        ],side*.079,.010,"edge",.0018)
        for i in range(4):
            y=.267 + i*.038
            x=side*(.076 - i*.0010)
            enamel(f"Escama de cobre e aço M6 {i}",[
                (y,.043),(y+.017,.054),(y+.034,.049),(y+.030,.046),(y+.013,.038),(y+.004,.034)
            ],x,.010,"iris" if i % 2 == 0 else "edge",.75, .00055)
        long.torque_heads(side,[(.130,.031,.089),(.177,.017,.088),(.258,-.027,.086)],"painel_M6")
        enamel("Detalhe ovalado frontal M6", [
            (.458,.020),(.477,.044),(.503,.048),(.515,.037),(.499,.030),(.487,.016),(.472,.013)
        ],side*.061,.010,"iris",.76)
        long.plate("Capota térmica angulada M6", [
            (.325,.063),(.368,.078),(.442,.065),(.469,.049),(.458,.043),(.415,.057),(.372,.062),(.339,.054)
        ],side*.055,.013,"phos",.0019)


def build_long(name, plan):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    long.materials()
    long.STATIC.clear()
    long.MAGAZINE.clear()
    long.PARTS = long.STATIC
    plan()
    long.prep_normals()
    path=OUT/f"{name}_foundry_trim.glb"
    joined=long.nb.join(name+"_foundry",long.STATIC)
    # The two complete bodies must remain under their prior <13.5k mobile
    # budgets, including the already-approved first-person top trim.
    reduce=joined.modifiers.new("Orçamento do módulo exterior", "DECIMATE")
    reduce.ratio=min(1.0,420.0 / long.nb.triangles(joined))
    long.nb.apply_modifiers(joined)
    joined.data.validate(verbose=False, clean_customdata=False)
    joined.data.update()
    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",use_selection=True,export_yup=True,export_apply=True)
    print("FOUNDRY",name,long.nb.triangles(joined),path.stat().st_size)


class LumenFoundry(compact.Model):
    def __init__(self):
        super().__init__("Gelo")
        self.m["coat"]=compact.material("Cerâmica resina polar Lúmen","B3C3BF",.15,.59)
        self.m["matte"]=compact.material("Polímero escuro Lúmen","262C30",.04,.70)
        self.m["lock"]=compact.material("Titânio escovado claro Lúmen","9CA8A5",.61,.51)

    def loft(self, group, mat, rings, cut=.007, pockets=()):
        # Intercept only the original Lúmen receiver loft. Blend the tail and
        # front through rolled sections, leaving one meaningful side recess.
        if group == "main" and mat == "graph" and pockets == (2,3,4):
            rings = [(.055,0,.018,-.012,.023),(.043,0,.026,-.024,.035),
                     (.018,0,.032,-.031,.041),(-.049,0,.032,-.034,.042),
                     (-.146,0,.030,-.028,.040),(-.197,0,.025,-.019,.035),
                     (-.245,0,.019,-.008,.029),(-.266,0,.015,.001,.023)]
            cut, pockets = .014, (4,)
        super().loft(group,mat,rings,cut,pockets)

    def rebuild(self):
        self.lumen()
        # Reshape the removable heel without moving its animation origin.
        # The smaller lower section wraps into the grip contour.
        self.groups["mag"].clear()
        self.grip("mag","matte",[(-.112,0,.022,.025,.024),(-.141,0,.0225,.028,.024),
                  (-.148,0,.025,.030,.025),(-.155,0,.024,.032,.022),(-.160,0,.020,.032,.018)])
        self.grip("mag","lock",[(-.146,0,.0255,.030,.025),(-.150,0,.026,.031,.025),
                  (-.153,0,.025,.032,.023)])
        # Replace the original slab housing with continuous tapered rings
        # and true relief pockets, keeping the scope mount and grip locator.
        self.groups["slide"].pop(0)
        self.loft("slide","coat",[
            (.050,0,.018,.033,.051),(.034,0,.027,.027,.064),(.009,0,.034,.028,.071),
            (-.040,0,.0365,.028,.074),(-.081,0,.035,.025,.071),(-.146,0,.034,.025,.069),
            (-.180,0,.033,.026,.060),(-.205,0,.029,.023,.057),(-.239,0,.026,.019,.049),
            (-.260,0,.022,.019,.040),(-.269,0,.019,.020,.034)
        ],.012,pockets=(4,6,8))
        for side in (-1,1):
            self.stripe("slide","lock",side,.034,[
                (.064,-.056),(.066,-.122),(.061,-.190),(.056,-.209),(.055,-.188),(.057,-.125),(.059,-.060)
            ],.0018)
            self.stripe("slide","matte",side,.027,[
                (.025,-.197),(.031,-.212),(.033,-.249),(.026,-.264),(.021,-.243),(.022,-.207)
            ],.0026)
            self.stripe("slide","lock",side,.023,[
                (.032,-.244),(.034,-.250),(.033,-.264),(.030,-.270),(.028,-.260),(.030,-.250)
            ],.002)
            self.stripe("slide","rim",side,.0355,[
                (.055,-.091),(.058,-.094),(.057,-.129),(.054,-.138),(.053,-.107)
            ],.002)
            self.stripe("main","lock",side,.029,[
                (-.035,.023),(-.034,.010),(-.046,.001),(-.054,.010),(-.061,.019),(-.051,.029)
            ],.0032)
            self.stripe("mag","matte",side,.024,[
                (-.150,.012),(-.153,.016),(-.151,.049),(-.147,.052),(-.146,.022)
            ],.002)



def build_lumen():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m=LumenFoundry()
    m.rebuild()
    for group,objname,suffix in [("main","Receiver",""),("slide","Slide","_slide"),("mag","Magazine","_mag")]:
        ob=m.mesh(group,objname)
        bpy.context.view_layer.objects.active=ob
        edge=ob.modifiers.new("Micro-raio de acabamento", "BEVEL")
        edge.width=.00065 if group=="main" else .0008
        edge.segments=1
        edge.limit_method="ANGLE"
        edge.angle_limit=.82
        edge.harden_normals=True
        bpy.ops.object.modifier_apply(modifier=edge.name)
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        dest=OUT/f"lumen_foundry{suffix}.glb"
        bpy.ops.export_scene.gltf(filepath=str(dest),use_selection=True,export_animations=False)
        ob.data.calc_loop_triangles()
        print("FOUNDRY","lumen",group,len(ob.data.loop_triangles),len(ob.data.materials),dest.stat().st_size)


if __name__ == "__main__":
    if "--lumen-only" not in sys.argv:
        build_long("meridian",precision)
        build_long("caldera",heavy)
    if "--longs-only" not in sys.argv:
        build_lumen()
