"""NOVA: production art rebuild for the three fictional compact Aurora props.

blender -b -t 4 --python tools/blender/remodel_aurora_compacts.py -- .
The values below are scene-space art coordinates, not physical designs.
"""
import bpy
import bmesh
from mathutils import Vector
from pathlib import Path
from math import cos, sin, tau
import sys

ROOT = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
OUT = ROOT / "assets/models/weapons/aurora/estudio"
OUT.mkdir(parents=True, exist_ok=True)

PALETTES = {
    "relay": [("cerâmica azul ardósia","426977",.10,.54),("grafite óxido","333d42",.31,.56),
              ("titânio queimado","9daca7",.58,.43),("bronze das aletas","a97745",.49,.46),
              ("polímero de empunhadura","202728",.04,.8),("Guia azul relé","58cdf3",.06,.31,1.25)],
    "zephyr": [("cerâmica porcelana zéfiro","aeb7b6",.10,.52),("grafite polido a seco","404f56",.30,.48),
               ("titânio polido claro","96aab0",.64,.44),("pintura azul ultramar","39506e",.12,.48),
               ("polímero texturizado","232c31",.04,.79),("Celula do feixe zéfiro","5cdbe5",.09,.34,1.18)],
    "vesper": [("cerâmica petróleo","4c6964",.10,.51),("grafite estrutural","333a42",.27,.49),
               ("titânio cetim","8d9a98",.57,.43),("âmbar oxidado","b37c50",.36,.44),
               ("polímero fosco","242a2e",.04,.82),("Luz de ionização vesper","72bfdb",.07,.36,.87)],
}


def lin(x):
    return x / 12.92 if x < 0.04045 else ((x + .055) / 1.055) ** 2.4


def material(name, colour, metal, rough, strength=0):
    col = (*[lin(int(colour[i:i+2],16)/255) for i in (0,2,4)],1)
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = col
    mat.use_nodes = True
    shader = mat.node_tree.nodes["Principled BSDF"]
    for key, value in [("Base Color",col),("Metallic",metal),("Roughness",rough),
                       ("Emission Color",col),("Emission Strength",float(strength))]:
        shader.inputs[key].default_value = value
    return mat


class Prop:
    def __init__(self, name):
        self.pieces = {}
        self.mats = [material(*v) for v in PALETTES[name]]
        self.mats.extend([material("encaixe fosfatizado","22292c",.21,.64),
                          material("friso acetinado","929588",.54,.43),
                          material("marcação técnica NOVA","ccd1c3",.03,.65),
                          material("indicador de cerâmica âmbar","eeb576",.04,.40,.42)])

    def add(self, group, mat, verts, faces, bevel=0, smooth=False):
        mesh = bpy.data.meshes.new(group)
        mesh.from_pydata([(x,-z,y) for x,y,z in verts],[],faces)
        mesh.materials.append(self.mats[mat])
        mesh.update()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
        node = bpy.data.objects.new(group,mesh)
        bpy.context.scene.collection.objects.link(node)
        bpy.context.view_layer.objects.active=node
        if smooth:
            for polygon in mesh.polygons:
                polygon.use_smooth = True
        if bevel > 0:
            mod=node.modifiers.new("Raio de usinagem","BEVEL")
            mod.width=bevel
            mod.segments=2
            mod.use_clamp_overlap=True
            bpy.ops.object.modifier_apply(modifier=mod.name)
            norm=node.modifiers.new("Normais de painel","WEIGHTED_NORMAL")
            bpy.ops.object.modifier_apply(modifier=norm.name)
        self.pieces.setdefault(group,[]).append(node)

    def skin(self, mat, levels, *, group="main", cut=.31, bevel=.002):
        """Polygonal section loft. x is half span; lo/hi form side silhouette."""
        positions=[]
        for z,w,lo,hi,cx in levels:
            a=min(w*cut,(hi-lo)*.39)
            positions.extend((cx+x,y,z) for x,y in [(-w+a,lo),(w-a,lo),(w,lo+a),(w,hi-a),
                (w-a,hi),(-w+a,hi),(-w,hi-a),(-w,lo+a)])
        count=len(levels)
        faces=[tuple(reversed(range(8))),tuple(range(8*(count-1),8*count))]
        faces.extend((8*k+i,8*k+(i+1)%8,8*(k+1)+(i+1)%8,8*(k+1)+i)
                     for k in range(count-1) for i in range(8))
        self.add(group,mat,positions,faces,bevel)

    def sculpt_cell(self, mat, rings, *, group="mag", sides=16):
        # Circular sections shaped into a rounded oblong. Lower sections lean
        # and taper independently of the seam on the static receiver.
        positions=[]
        for y,z,w,d,twist in rings:
            for i in range(sides):
                a=tau*i/sides+twist
                x, zz=cos(a), sin(a)
                positions.append((w*abs(x)**.72*(1 if x >= 0 else -1),y,
                                  z+d*abs(zz)**.82*(1 if zz >= 0 else -1)))
        n=len(rings)
        faces=[tuple(reversed(range(sides))),tuple(range(sides*(n-1),sides*n))]
        faces.extend((sides*k+i,sides*k+(i+1)%sides,sides*(k+1)+(i+1)%sides,sides*(k+1)+i)
                     for k in range(n-1) for i in range(sides))
        self.add(group,mat,positions,faces,smooth=True)

    def panel(self, mat, path, x0, x1, *, sign=1, group="main", bevel=.0016):
        n=len(path)
        # Optional per-vertex offsets let sections roll into a curved shell.
        vertices=[(sign*(x+(p[2] if len(p)>2 else 0)),p[1],p[0])
                  for x in (x0,x1) for p in path]
        faces=[tuple(reversed(range(n))),tuple(range(n,n*2))]
        faces.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
        self.add(group,mat,vertices,faces,bevel)

    def annulus(self, mat, center, shape, *, sides=28, zaxis=True, group="main", elliptic=1., angle=0):
        cx,cy,cz=center
        coords=[]
        for d,r in shape:
            for j in range(sides):
                a=(tau*j/sides)+angle
                x,y=cos(a)*r*elliptic,sin(a)*r
                coords.append((cx+x,cy+y,cz+d) if zaxis else (cx+d,cy+y,cz+x))
        n=len(shape)
        faces=[(k*sides+j,k*sides+(j+1)%sides,((k+1)%n)*sides+(j+1)%sides,((k+1)%n)*sides+j)
               for k in range(n) for j in range(sides)]
        self.add(group,mat,coords,faces,smooth=sides>=20)

    def collar(self, mat, center, outer, inner, depth, **kw):
        a=outer-inner
        self.annulus(mat,center,[(0,outer-a*.24),(depth*.18,outer),
            (depth*.78,outer),(depth,outer-a*.18),(depth,inner+a*.13),
            (depth*.83,inner),(depth*.11,inner),(0,inner+a*.16)],**kw)

    def screw(self,s,x,y,z,r=.0042,group="main"):
        self.collar(2,(s*x,y,z),r,r*.34,s*.0023,sides=10,zaxis=False,group=group)

    def port(self,s,x,y,z,r,group="main"):
        self.collar(6,(s*x,y,z),r,r*.43,s*.0034,sides=20,zaxis=False,group=group)
        self.collar(7,(s*(x+.0027),y,z),r*.75,r*.51,s*.0014,sides=20,zaxis=False,group=group)

    def badge(self,s,x,y,z,length=0.018,group="main"):
        for i in range(4):
            zz=z+length*i
            self.panel(8,[(zz,y),(zz+.004,y),(zz+.011,y+.008),(zz+.007,y+.008)],
                       x,x+.0007,sign=s,group=group,bevel=.00015)

    def fins(self,s,x,start,count,y_step=0.,spacing=.013,group="main"):
        for i in range(count):
            z=start+spacing*i
            u=y_step*i
            self.panel(2 if i%3 else 3,
                [(z-.008,.010+u),(z+.002,.018+u),(z+.013,-.013+u),(z+.004,-.021+u)],
                x+i*.0005,x+.005+i*.0005,sign=s,group=group,bevel=.00075)

    def sight(self,z,y,w=0.031,profile="relay"):
        # Genuinely open window, so the artist doesn't obstruct the optic marker.
        n,ellipse,finish = {"relay":(12,1.28,2),"zephyr":(22,1.45,2),"vesper":(8,1.34,3)}[profile]
        self.collar(1,(0,y,z-.016),w,w*.67,.030,sides=n,elliptic=ellipse,angle=tau/(n*2))
        self.collar(finish,(0,y,z-.018),w*.88,w*.70,.005,sides=n,elliptic=ellipse,angle=tau/(n*2))
        for s in (-1,1):
            self.panel(2,[(z-.025,y-.056),(z-.018,y-.022),(z+.012,y-.020),(z+.027,y-.044)],
                .022,.043,sign=s,bevel=.0013)
        self.skin(1,[(z-.026,.031,y-.060,y-.048,0),(z+.022,.035,y-.062,y-.045,0)],bevel=.0015)

    def finish(self, group, title):
        bpy.ops.object.select_all(action="DESELECT")
        pieces=self.pieces[group]
        for p in pieces:
            p.select_set(True)
        bpy.context.view_layer.objects.active=pieces[0]
        bpy.ops.object.join()
        node=bpy.context.object
        node.name=title
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=1.10,island_margin=.004)
        bpy.ops.object.mode_set(mode="OBJECT")
        node.data.calc_loop_triangles()
        return node


def relay(p):
    # Long fork and diagonal castings; blue-ceramic and dark structure remain
    # unmistakably Relé, but the bulbous continuous shell has been eliminated.
    p.skin(1,[(-.528,.025,-.018,.044,0),(-.466,.040,-.029,.059,0),(-.395,.054,-.043,.064,0),
        (-.305,.052,-.052,.072,0),(-.214,.048,-.053,.090,0),(-.108,.056,-.050,.086,0),
        (.040,.052,-.042,.075,0),(.125,.034,-.032,.053,0),(.179,.022,-.014,.026,0)],cut=.58,bevel=.0042)
    p.skin(0,[(-.427,.037,.023,.069,0),(-.313,.047,.028,.079,0),(-.254,.055,.038,.101,0),
        (-.183,.034,.045,.098,0),(-.107,.045,.042,.086,0),(.039,.052,.038,.087,0),
        (.122,.041,.020,.056,0)],cut=.61,bevel=.0040)
    p.sculpt_cell(4,[(-.008,-.007,.028,.063,0),(-.021,.005,.030,.047,0),
        (-.046,.014,.028,.038,.018),(-.074,.024,.026,.031,.020),(-.109,.039,.023,.032,.020),
        (-.136,.045,.023,.036,.026),(-.144,.047,.019,.030,.032)],group="main")
    p.skin(4,[(-.358,.029,-.069,-.029,0),(-.306,.040,-.080,-.032,0),(-.212,.044,-.072,-.027,0),
        (-.162,.035,-.057,-.023,0)],bevel=.003)
    for s in (-1,1):
        p.panel(0,[(-.499,.017,-.012),(-.460,.042,-.005),(-.391,.048,.002),(-.307,.029,.006),
            (-.242,.042,.003),(-.164,.035,0),(-.124,.015,0),(-.174,-.038,0),
            (-.282,-.054,.002),(-.366,-.037,.010),(-.459,-.021,-.004)],.054,.076,sign=s,bevel=.003)
        p.panel(2,[(-.494,.023,-.012),(-.457,.053,-.006),(-.375,.064,.006),(-.313,.052,.006),
            (-.280,.049,.004),(-.308,.035,.004),(-.373,.047,.006),(-.451,.037,-.006)],
            .074,.079,sign=s,bevel=.0014)
        p.panel(1,[(-.437,-.001,-.005),(-.393,.017,.004),(-.323,.013,.006),(-.292,-.003,.004),
            (-.326,-.021,.006),(-.389,-.019,.004)], .075,.080,sign=s)
        p.panel(5,[(-.423,.000,-.004),(-.391,.009,.004),(-.366,.007,.006),(-.352,-.003,.006),
            (-.386,-.011,.004),(-.415,-.009,-.002)],.080,.081,sign=s,bevel=.00045)
        p.fins(s,.048,-.477,5,y_step=.002)
        p.panel(0,[(-.248,.009),(-.207,.043),(-.126,.037),(-.096,.014),(-.133,-.011),(-.212,-.017)],
            .072,.090,sign=s,bevel=.003)
        p.panel(2,[(-.243,.015),(-.205,.047),(-.098,.039),(-.072,.027),(-.098,.022),(-.135,.028),(-.209,.035)],
            .068,.083,sign=s,bevel=.0020)
        p.panel(3,[(-.152,-.020),(-.118,-.015),(-.103,-.007),(-.116,-.006),(-.151,-.010)],
            .090,.092,sign=s,bevel=.0005)
        p.panel(0,[(.015,.029),(.078,.032),(.149,.020),(.204,.032),(.213,.019),(.205,.003),(.161,.007),
            (.121,.011),(.049,.014)],.027,.047,sign=s,bevel=.0022)
        p.panel(1,[(.091,-.024),(.112,-.038),(.174,-.052),(.205,-.050),(.197,-.037),(.163,-.034),(.129,-.022)],
            .027,.045,sign=s,bevel=.002)
        p.port(s,.084,-.012,-.305,.009)
        p.badge(s,.068,.047,-.163)
        for x,y,z in [(.072,.045,-.427),(.087,-.008,-.201),(.048,.032,.065)]:
            p.screw(s,x,y,z)
    p.skin(4,[(.179,.043,-.066,.037,0),(.200,.054,-.074,.050,0),(.216,.051,-.068,.045,0)],cut=.45,bevel=.003)
    p.collar(1,(0,.012,-.616),.043,.027,.143,sides=22)
    p.collar(1,(0,.012,-.616),.052,.031,.028,sides=18,elliptic=1.18)
    p.collar(2,(0,.012,-.501),.047,.039,.022,sides=16)
    p.collar(2,(0,.012,-.616),.047,.031,.015,sides=24,elliptic=1.1)
    p.collar(5,(0,.012,-.605),.034,.025,.022,sides=22,elliptic=1.03)
    for i in range(5):
        p.collar(3 if i in (1,3) else 2,(0,.012,-.584+i*.022),.053-.001*i,.037,.008,sides=16)
    for sign in (-1,1):
        x=.026*sign
        p.skin(1,[(-.305,.010,.075,.079,x),(-.247,.009,.096,.103,x),
            (-.202,.009,.097,.104,x),(-.165,.008,.088,.092,x)],bevel=.0015)
        p.skin(2,[(-.119,.007,.083,.091,x),(-.107,.008,.083,.093,x),
            (-.093,.007,.081,.088,x)],bevel=.0011)
    p.sight(-.0675,.112)
    cell(p,-.10,.046,-.145,.076,"relay")


def zephyr(p):
    # Porcelain double keel and airy, skeletal rear supports. Silver strip
    # stays sculpted along the upper edge; color is not the only difference.
    p.skin(1,[(-.482,.025,-.023,.034,0),(-.421,.034,-.025,.063,0),
        (-.345,.045,-.035,.066,0),(-.259,.051,-.049,.068,0),(-.167,.053,-.045,.080,0),
        (-.082,.059,-.034,.080,0),(.024,.048,-.041,.086,0),(.115,.026,-.034,.054,0)],cut=.48,bevel=.0025)
    p.skin(0,[(-.425,.027,.037,.079,0),(-.371,.035,.043,.087,0),(-.285,.039,.050,.094,0),
        (-.222,.044,.049,.100,0),(-.177,.038,.050,.102,0),(-.105,.039,.051,.087,0),
        (-.021,.047,.055,.090,0),(.059,.041,.042,.080,0),(.108,.028,.026,.061,0)],
        cut=.61,bevel=.0040)
    p.sculpt_cell(4,[(-.020,.045,.029,.047,0),(-.040,.049,.029,.039,0),
        (-.068,.055,.028,.032,.018),(-.094,.065,.026,.028,.020),(-.125,.075,.024,.025,.030),
        (-.151,.083,.025,.027,.035),(-.156,.084,.021,.022,.04)],group="main")
    p.skin(4,[(-.400,.026,-.054,-.016,0),(-.326,.042,-.071,-.030,0),(-.254,.041,-.069,-.025,0),
        (-.198,.033,-.057,-.016,0)],bevel=.0028)
    for s in (-1,1):
        p.panel(0,[(-.496,.015,-.011),(-.469,.057,-.004),(-.403,.076,.001),(-.359,.076,.004),
            (-.263,.068,.010),(-.239,.047,.010),(-.302,.028,.007),(-.378,.019,.004),(-.465,-.014,-.008)],
            .034,.054,sign=s,bevel=.0031)
        p.panel(2,[(-.468,.051,-.004),(-.415,.077,.002),(-.347,.082,.007),(-.293,.077,.008),
            (-.312,.069,.008),(-.361,.070,.006),(-.414,.061,.002)],.053,.057,sign=s,bevel=.0013)
        p.panel(1,[(-.454,.016,-.002),(-.423,.036,0),(-.358,.041,.005),(-.319,.035,.006),
            (-.337,.016,.005),(-.401,.009,.002),(-.434,.005,0)],.054,.057,sign=s,bevel=.001)
        p.panel(5,[(-.440,.017,-.001),(-.421,.026,.001),(-.375,.030,.004),(-.345,.026,.005),
            (-.361,.020,.004),(-.413,.017,.001)],.057,.058,sign=s,bevel=.0006)
        p.panel(0,[(-.249,.039,.002),(-.220,.074,.005),(-.175,.089,.003),(-.119,.082,.002),
            (-.050,.067,0),(-.024,.042,0),(-.052,.022,0),(-.144,.006,.002),(-.194,.017,.004)],
            .050,.060,sign=s,bevel=.0028)
        p.panel(3,[(-.212,.045,.006),(-.174,.064,.003),(-.104,.061,.003),(-.070,.048,.002),
            (-.086,.031,.002),(-.177,.025,.003)],.059,.063,sign=s,bevel=.0015)
        p.panel(0,[(-.066,.051),(-.042,.075),(.026,.075),(.071,.055),(.077,.036),(.021,.029),(-.040,.033)],
            .043,.059,sign=s,bevel=.003)
        p.panel(2,[(.074,.035),(.110,.040),(.163,.036),(.233,.053),(.238,.039),(.192,.020),(.121,.016)],
            .019,.032,sign=s,bevel=.0020)
        p.panel(0,[(.060,.015),(.122,.004),(.194,-.057),(.218,-.057),(.227,-.043),(.201,-.031),(.167,-.008),(.098,.024)],
            .022,.037,sign=s,bevel=.0024)
        p.panel(1,[(.178,.010),(.202,.017),(.217,.013),(.198,-.037),(.188,-.027)],
            .032,.039,sign=s,bevel=.0016)
        p.fins(s,.031,-.453,5,y_step=.001,spacing=.015)
        p.badge(s,.065,.047,-.203,length=.012)
        p.port(s,.063,.034,-.148,.010)
        for x,y,z in [(.055,.053,-.420),(.065,.062,-.186),(.058,.051,.047),(.039,-.024,.189)]:
            p.screw(s,x,y,z,.0036)
    p.skin(4,[(.202,.038,-.063,.044,0),(.230,.043,-.071,.050,0),(.243,.036,-.065,.041,0)],cut=.40,bevel=.003)
    p.collar(1,(0,.015,-.505),.030,.016,.118,sides=32)
    p.collar(2,(0,.015,-.505),.038,.018,.019,sides=32,elliptic=1.12)
    p.collar(5,(0,.015,-.495),.024,.015,.021,sides=24)
    for i in range(6):
        p.collar(2 if i%3==0 else 3,(0,.015,-.465+i*.014),.031+.0012*i,.026,.005,sides=12)
    p.skin(3,[(-.359,.011,.085,.088,0),(-.292,.016,.091,.095,0),
        (-.225,.011,.098,.102,0),(-.198,.007,.098,.101,0)],bevel=.0012)
    p.skin(2,[(-.203,.009,.099,.103,0),(-.191,.010,.101,.105,0),
        (-.174,.008,.100,.103,0)],bevel=.0012)
    p.sight(-.070,.105,.027,"zephyr")
    cell(p,-.105,.035,-.145,.071,"zephyr")


def cell(p,z,w,y,h,name):
    g="mag"
    top=y+h
    # Shape cues carry through the fixed cradle and mobile shell, rather
    # than joining a separate rectangular extrusion under the frame.
    bias, belly, shell, accent = {
        "relay": (.18,.92,0,3), "zephyr":(-.09,.88,2,3), "vesper":(.27,.82,0,3)
    }[name]
    p.sculpt_cell(6,[(top-.008,z,w*.80,.050,.018),(top+.006,z,w*.94,.060,.010),
                    (top+.027,z-.006,w*.91,.070,0),(top+.050,z-.012,w*.71,.068,0)],group="main")
    p.sculpt_cell(1,[(top+.005,z,w*.79,.049,.02),(top-.010,z,w*.86,.052,.02),
                    (y+.024,z+bias*.010,w*.96,.054,.04),(y-.009,z+bias*.026,w*belly,.051,.07),
                    (y-h*.72,z+bias*.064,w*.70,.041,.07),(y-h*.94,z+bias*.078,w*.57,.033,.06)])
    p.sculpt_cell(4,[(y-h*.67,z+bias*.064,w*.73,.043,.07),(y-h*.76,z+bias*.078,w*.70,.042,.07),
                    (y-h*.94,z+bias*.080,w*.59,.035,.06),(y-h*1.04,z+bias*.083,w*.48,.028,.05)])
    for side in (-1,1):
        p.panel(shell,[(z-.042,y+.011,-.004),(z-.029,y+.032,-.003),
            (z+.019,y+.043,-.004),(z+.038,y+.030,-.007),(z+.029,y-.005,-.002),
            (z+.008+bias*.024,y-h*.59,-.009),(z-.021+bias*.024,y-h*.46,-.006)],
            w*.87,w*.99,sign=side,group=g,bevel=.0017)
        p.panel(accent,[(z-.031,y+.022,-.002),(z+.017,y+.034,-.001),(z+.023,y+.027,-.002),
            (z+.011,y+.019,0),(z-.025,y+.015,-.001)],w*.99,w*1.015,sign=side,group=g,bevel=.00065)
        if name=="vesper":
            p.collar(6,(side*w*.98,y+.006,z+.003),.010,.005,side*.0017,zaxis=False,sides=16,group=g)
            p.collar(9,(side*w*1.04,y+.006,z+.003),.0075,.0057,side*.0009,zaxis=False,sides=16,group=g)
        else:
            for i in range(3 if name=="relay" else 2):
                q=z-.020+i*.010
                p.panel(5,[(q,y+.012),(q+.004,y+.015),(q+.008,y+.009),
                    (q+.003,y+.001)],w*.981,w*1.018,sign=side,group=g,bevel=.00038)


def vesper(p):
    # Low, forward-weighted visual styling: smoky graphite envelope and
    # satin amber knife-edge, not a recolored Zéfiro or Relé.
    p.skin(1,[(-.463,.020,-.020,.030,0),(-.404,.026,-.036,.048,0),(-.331,.036,-.046,.048,0),
        (-.244,.037,-.049,.043,0),(-.175,.034,-.053,.046,0),(-.117,.040,-.045,.051,0),
        (-.050,.040,-.040,.053,0),(.032,.033,-.039,.052,0),(.074,.021,-.023,.033,0)],cut=.48,bevel=.0025)
    p.sculpt_cell(4,[(-.015,-.026,.025,.044,0),(-.031,-.023,.028,.042,0),
        (-.051,-.010,.028,.034,.012),(-.075,.012,.025,.032,.018),
        (-.107,.026,.022,.030,.027),(-.135,.029,.023,.028,.031),
        (-.142,.030,.019,.024,.035)],group="main")
    p.skin(0,[(-.274,.026,.017,.052,0),(-.253,.035,.020,.064,0),(-.185,.037,.026,.074,0),
        (-.097,.041,.029,.083,0),(-.019,.038,.024,.083,0),(.030,.030,.025,.071,0),
        (.058,.024,.020,.055,0)],group="slide",bevel=.0038,cut=.60)
    p.skin(2,[(-.245,.022,.057,.064,0),(-.178,.024,.071,.081,0),(-.092,.027,.080,.088,0),
        (.013,.022,.077,.085,0),(.054,.013,.049,.060,0)],group="slide",bevel=.0013)
    for s in (-1,1):
        p.panel(0,[(-.458,.013,-.014),(-.421,.044,-.009),(-.338,.065,.003),(-.289,.057,.005),
            (-.239,.025,.003),(-.262,-.030,.002),(-.331,-.044,.006),(-.410,-.031,-.004),(-.447,-.014,-.010)],
            .033,.043,sign=s,bevel=.0028)
        p.panel(2,[(-.452,.018,-.011),(-.417,.050,-.006),(-.339,.069,.003),(-.294,.065,.003),
            (-.308,.054,.003),(-.347,.057,.003),(-.415,.036,-.007)],.041,.047,sign=s,bevel=.0012)
        p.panel(6,[(-.420,.009,-.005),(-.392,.025,.001),(-.328,.039,.004),(-.293,.031,.004),
            (-.316,.007,.004),(-.374,-.005,.001),(-.409,-.007,-.004)],.043,.048,sign=s,bevel=.0011)
        p.panel(3,[(-.406,.007,-.003),(-.384,.015,0),(-.338,.027,.003),(-.323,.025,.004),
            (-.342,.016,.003),(-.387,.008,0)],.048,.049,sign=s,bevel=.0007)
        p.panel(5,[(-.364,.007),(-.346,.013),(-.327,.019),(-.319,.019),(-.326,.014),(-.345,.009)],
            .0485,.0495,sign=s,bevel=.00045)
        p.panel(1,[(-.248,.042,-.004),(-.207,.070,-.002),(-.134,.079,.001),(-.070,.074,.002),
            (-.023,.067,.001),(-.048,.040,.002),(-.121,.030,.001),(-.211,.029,-.002)],
            .035,.043,sign=s,group="slide",bevel=.0015)
        p.panel(3,[(-.219,.041),(-.188,.054),(-.133,.057),(-.091,.051),(-.105,.043),(-.156,.042),(-.202,.037)],
            .043,.045,sign=s,group="slide",bevel=.0012)
        p.panel(5,[(-.163,.050),(-.145,.054),(-.127,.055),(-.114,.051),(-.125,.048),(-.151,.047)],
            .045,.046,sign=s,group="slide",bevel=.0005)
        p.panel(0,[(.049,.019),(.100,.018),(.152,.038),(.180,.036),(.177,.021),(.145,.010),(.079,.005)],
            .014,.031,sign=s,bevel=.0026)
        p.panel(1,[(.056,-.011),(.110,-.032),(.153,-.034),(.181,-.020),(.169,-.010),(.131,-.017),(.086,-.004)],
            .017,.029,sign=s,bevel=.0022)
        p.port(s,.044,-.012,-.228,.008)
        p.badge(s,.046,.058,-.094,length=.012,group="slide")
        p.fins(s,.032,-.421,4,y_step=.002,spacing=.016)
        for x,y,z in [(.043,.027,-.362),(.036,-.034,-.175),(.036,.029,.041)]:
            p.screw(s,x,y,z,.0036)
    p.skin(4,[(.150,.027,-.039,.035,0),(.172,.032,-.044,.042,0),(.190,.026,-.035,.035,0)],bevel=.0026)
    p.collar(1,(0,.012,-.4908),.023,.014,.09,sides=30)
    p.collar(2,(0,.012,-.4908),.028,.016,.013,sides=28,elliptic=1.19)
    p.collar(3,(0,.012,-.467),.028,.023,.007,sides=24)
    p.skin(3,[(-.212,.011,.055,.065,0),(-.172,.010,.078,.084,0),
        (-.108,.009,.087,.092,0),(-.091,.006,.083,.088,0)], group="slide", bevel=.0013)
    p.sight(-.0615,.112,.025,"vesper")
    cell(p,-.100,.028,-.105,.046,"vesper")


def trim(p,name):
    # Three finishes on one low-cost mesh, keyed to the remodel sections
    # instead of the retired blocky envelope. Vésper is local to Slide.
    table={
      "relay":(-.187,.081,.034,.049),
      "zephyr":(-.144,.062,.039,.038),
      "vesper":(-.119,.045,.062,.066),
    }
    z,x,y,d=table[name]
    for sign in (-1,1):
        p.panel(6,[(z-d,y-.006),(z-d+.008,y+.002),(z+d,y+.001),
            (z+d+.011,y-.005),(z+d-.002,y-.011),(z-d+.017,y-.011)],
            x,x+.0014,sign=sign,group="trim",bevel=.0007)
        p.panel(7,[(z-d+.009,y-.004),(z-d+.019,y+.003),(z+d-.008,y+.002),
            (z+d+.000,y-.002),(z+d-.009,y-.005),(z-d+.020,y-.007)],
            x+.0014,x+.0026,sign=sign,group="trim",bevel=.0006)
        for i in range(2):
            a=z+.012+i*.009
            p.panel(8,[(a,y-.007),(a+.003,y-.005),(a+.010,y-.005),
                (a+.007,y-.007)],x+.0022,x+.0029,sign=sign,group="trim",bevel=.00025)


def export(node, path):
    bpy.ops.object.select_all(action="DESELECT")
    node.select_set(True)
    bpy.context.view_layer.objects.active=node
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_animations=False,export_apply=False)
    print("NOVA COMPACT",path.name,len(node.data.loop_triangles),"tri",len(node.data.materials),"surface",path.stat().st_size)


for name,build in [("relay",relay),("zephyr",zephyr),("vesper",vesper)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    p=Prop(name)
    build(p)
    trim(p,name)
    for key,label in [("main","Core"),("mag","Magazine"),("slide","Slide"),("trim","Inlay")]:
        if key in p.pieces:
            export(p.finish(key,name.title()+label),OUT/f"{name}_{key}.glb")
