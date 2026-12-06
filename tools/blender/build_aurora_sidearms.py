"""Original fictional NOVA Lumen / Vesper geometry; Blender 4.3+.

Camera-aligned production axes: X right, Y up, -Z forward in game.
Each loose detail is batched into the appropriate authored assembly.
blender --background --factory-startup -t 2 -P tools/blender/build_aurora_sidearms.py -- <project>
"""
import math
import sys
from collections import defaultdict
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
OUT = ROOT / "assets/models/weapons/aurora"

def color(h):
    rgb = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return (*[(c/12.92 if c < .04045 else ((c+.055)/1.055)**2.4) for c in rgb], 1)

def material(name, h, metal, rough, emit=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    c = color(h)
    m.diffuse_color = c
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = c
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = rough
    if emit:
        p.inputs["Emission Color"].default_value = c
        p.inputs["Emission Strength"].default_value = emit
    return m

# All geometry coordinates below are Godot space, converted once at mesh creation.
def xyz(p):
    return (p[0], -p[2], p[1])

class Model:
    def __init__(self, style):
        self.groups = defaultdict(list)
        self.m = {
            "alloy": material("Titânio Cetim", "7b858a", .75, .34),
            "graph": material("Grafite Estrutural", "252d35", .53, .42),
            "dark": material("Polímero Fosco", "151c21", .10, .76),
            "plate": material("Cerâmica "+style, "bcc4c3" if style=="Gelo" else "526d73", .14, .41),
            "rim": material("Âmbar Oxidado", "b76a37", .48, .38),
            "ice": material("Guia ótica", "49d5e4", .06, .32, 1.10),
            "cell": material("Célula Aurora", "ff9151", .07, .34, .77),
        }

    def body(self, group, mat, verts, faces):
        self.groups[group].append((mat, list(verts), list(faces)))

    def loft(self, group, mat, rings, cut=.007, pockets=()):
        # Axial rings: (z, center x, half-width, lower Y, upper Y).
        v=[]
        for z,x,w,l,h in rings:
            b=min(w*.55,(h-l)*.42,cut)
            v.extend([(x-w+b,l,z),(x+w-b,l,z),(x+w,l+b,z),(x+w,h-b,z),
                      (x+w-b,h,z),(x-w+b,h,z),(x-w,h-b,z),(x-w,l+b,z)])
        f=[tuple(reversed(range(8)))]
        floors=[]
        for j in range(1,len(rings)):
            for i in range(8):
                face=(8*(j-1)+i,8*(j-1)+(i+1)%8,8*j+(i+1)%8,8*j+i)
                if j not in pockets or i not in (2,6):
                    f.append(face)
                    continue
                side=1 if i==2 else -1
                outer=[Vector(v[k]) for k in face]
                center=sum(outer,Vector())/4
                # Three concentric wall rings make a genuine recessed receiver:
                # outer bevel, wall, then the pocket floor below the plate line.
                span=[face]
                for uy,uz,depth in ((.82,.89,.0010),(.73,.82,.0048),(.66,.74,.0060)):
                    at=len(v)
                    for co in outer:
                        v.append((center.x+(co.x-center.x)*uz-side*depth,
                                  center.y+(co.y-center.y)*uy,
                                  center.z+(co.z-center.z)*uz))
                    span.append(tuple(range(at,at+4)))
                for a,b in zip(span,span[1:]):
                    f.extend((a[k],a[(k+1)%4],b[(k+1)%4],b[k]) for k in range(4))
                pad=[v[k] for k in span[-1]]
                floors.append(pad)
                # Flush titanium fastener heads inside the pocket; the outline
                # has true faceting while the exposed top gets a soft bevel.
                for gain in (-.19,.24):
                    wid=max(x.z for x in outer)-min(x.z for x in outer)
                    self.bolt(group,side,center.x-side*.0052,center.y-.003,center.z+wid*gain,.0036)
        f.append(tuple(range((len(rings)-1)*8,len(rings)*8)))
        self.body(group,mat,v,f)
        for pad in floors:
            self.body(group,"dark",pad,[(0,1,2,3)])

    def bolt(self,g,side,x,y,z,r):
        v=[]
        for mul,step in ((1,0),(.94,.0010),(.74,.0019)):
            for n in range(8):
                a=(n+.5)*math.tau/8
                v.append((x+side*step,y+math.cos(a)*r*mul,z+math.sin(a)*r*mul))
        f=[tuple(reversed(range(8))),tuple(range(16,24))]
        for j in range(2):
            f.extend((j*8+i,j*8+(i+1)%8,(j+1)*8+(i+1)%8,(j+1)*8+i) for i in range(8))
        self.body(g,"alloy",v,f)
        self.stripe(g,"graph",side,abs(x+side*.0020),[(y-.00045,z-r*.48),(y+.00045,z-r*.48),(y+.00045,z+r*.48),(y-.00045,z+r*.48)],.0004)

    def panel(self,g,mat,x,y,z,w,h,d, b=.002):
        b=min(b,d*.23,w*.34,h*.34)
        profile=[(z+d/2,x,w/2-b,y-h/2+b,y+h/2-b),
                 (z+d/2-b,x,w/2,y-h/2,y+h/2),
                 (z-d/2+b,x,w/2,y-h/2,y+h/2),
                 (z-d/2,x,w/2-b,y-h/2+b,y+h/2-b)]
        self.loft(g,mat,profile,b)

    def ring(self,g,mat,x,y,z,outer,inner,depth,segments=12, tall=1):
        # Washer with a real opening, axial chamfers and finite inner wall.
        v=[]
        for r,zz in [(outer*.85,z+depth/2),(outer,z+depth*.29),(outer,z-depth*.29),
                     (outer*.86,z-depth/2),(inner,z-depth/2),(inner,z+depth/2)]:
            for i in range(segments):
                a=(i+.5)/segments*math.tau
                v.append((x+r*math.cos(a),y+r*tall*math.sin(a),zz))
        f=[]
        for j in range(6):
            for i in range(segments):
                f.append((j*segments+i,j*segments+(i+1)%segments,
                          ((j+1)%6)*segments+(i+1)%segments,((j+1)%6)*segments+i))
        self.body(g,mat,v,f)

    def grip(self,g,mat,stations):
        # Grip and removable cassette follow Y. The palm markers are unchanged.
        v=[]
        for y,x,w,z,d in stations:
            b=min(.005,w*.42,d*.40)
            v.extend([(x-w+b,y,z-d),(x+w-b,y,z-d),(x+w,y,z-d+b),(x+w,y,z+d-b),
                      (x+w-b,y,z+d),(x-w+b,y,z+d),(x-w,y,z+d-b),(x-w,y,z-d+b)])
        f=[tuple(reversed(range(8)))]
        for j in range(1,len(stations)):
            f.extend((8*(j-1)+i,8*(j-1)+(i+1)%8,8*j+(i+1)%8,8*j+i) for i in range(8))
        f.append(tuple(range(len(v)-8,len(v))))
        self.body(g,mat,v,f)

    def stripe(self,g,mat,side,x,coords,depth=.0015):
        # Raised tapered panels, not shader-only lines.
        v=[(side*(x+k*depth), y,z) for k in (0,1) for y,z in coords]
        n=len(coords)
        f=[tuple(reversed(range(n))),tuple(range(n,n*2))]
        f.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
        self.body(g,mat,v,f)

    def lumen_sight(self,z):
        # Compact radiused round peep, with an actual stepped metal bezel.
        self.panel("main","graph",0,.084,z,.045,.018,.039,.0033)
        self.ring("main","graph",0,.112,z,.024,.016,.029,20,.94)
        self.ring("main","alloy",0,.112,z-.013,.020,.0167,.007,20,.94)
        self.ring("main","dark",0,.112,z+.012,.020,.017,.006,20,.94)
        self.panel("main","ice",0,.101,z-.016,.005,.002,.002,.0004)

    def vesper_sight(self,z):
        # Panoramic rounded window framed by forked support cheeks. Cross
        # section never occupies the actual optical center (0, .112, z).
        loop=[(-1,-.64),(-.92,-.87),(-.71,-1),(.71,-1),(.92,-.87),(1,-.64),
              (1,.55),(.89,.82),(.63,1),(-.63,1),(-.89,.82),(-1,.55)]
        v=[]
        for w,h,zz in [(.025,.021,z+.018),(.033,.027,z+.012),(.034,.027,z-.010),
                        (.029,.024,z-.021),(.023,.017,z-.021),(.022,.016,z+.018)]:
            v.extend((x*w,.112+y*h,zz) for x,y in loop)
        n=len(loop)
        faces=[]
        for j in range(6):
            a=j*n; b=((j+1)%6)*n
            faces.extend((a+i,a+(i+1)%n,b+(i+1)%n,b+i) for i in range(n))
        self.body("main","graph",v,faces)
        self.panel("main","alloy",0,.082,z,.046,.014,.043,.0028)
        for side in (-1,1):
            self.loft("main","plate",[(z+.020,side*.025,.005,.078,.094),(z+.010,side*.028,.007,.077,.109),
                (z-.010,side*.032,.006,.077,.118),(z-.020,side*.026,.005,.087,.104)],.003)
            self.panel("main","ice",side*.015,.098,z-.021,.004,.002,.002,.00045)

    def lumen(self):
        self.loft("main","graph",[(.055,0,.022,-.026,.031),(.034,0,.031,-.035,.043),(-.066,0,.032,-.035,.042),
                  (-.174,0,.028,-.024,.038),(-.249,0,.021,-.010,.031),(-.266,0,.017,.000,.024)],.008,pockets=(2,3,4))
        self.loft("slide","plate",[(.050,0,.022,.033,.055),(.026,0,.037,.028,.073),
                  (-.052,0,.036,.029,.073),(-.173,0,.034,.025,.065),(-.238,0,.028,.021,.051),
                  (-.267,0,.021,.018,.036)],.009)
        self.loft("slide","alloy",[(.036,0,.013,.072,.079),(-.028,0,.017,.072,.079),
                  (-.149,0,.014,.064,.073),(-.217,0,.010,.050,.058)],.003)
        self.ring("slide","alloy",0,.012,-.270,.021,.011,.018,14)
        self.ring("main","graph",0,.012,-.268,.012,.009,.014,12)
        self.grip("main","dark",[(-.031,0,.028,.012,.036),(-.065,0,.031,.015,.0375),
                  (-.108,0,.028,.023,.031),(-.142,0,.026,.027,.029)])
        self.grip("mag","graph",[(-.104,0,.021,.024,.026),(-.142,0,.023,.028,.026),
                  (-.150,0,.029,.028,.030),(-.158,0,.025,.028,.028)])
        self.panel("mag","rim",0,-.152,.032,.055,.007,.048,.0015)
        # Hollow bridge behind the front shroud, shown in three-quarter view.
        for side in (-1,1):
            self.stripe("main","graph",side,.018,[(-.026,-.041),(-.032,-.095),(-.066,-.119),(-.091,-.106),
                (-.089,-.055),(-.075,-.037),(-.070,-.053),(-.076,-.063),(-.079,-.099),(-.064,-.102),(-.043,-.088),(-.042,-.047)],.005)
            self.stripe("slide","graph",side,.033,[(.039,-.034),(.060,-.047),(.053,-.193),(.037,-.217)],.003)
            self.stripe("slide","rim",side,.036,[(.039,-.053),(.043,-.057),(.040,-.181),(.036,-.195)],.0012)
            for i in range(6):
                z=.019-i*.0083
                self.stripe("slide","graph",side,.034,[(.043,z),(.058,z-.005),(.057,z-.009),(.043,z-.005)],.002)
            for i in range(4):
                z=-.151-i*.019
                self.stripe("slide","alloy",side,.030-i*.002,[(.049,z),(.052,z-.004),(.033,z-.011),(.032,z-.007)],.004)
            for i in range(4):
                y=-.072-i*.013
                self.stripe("main","plate",side,.030-i*.001,[(y,.035),(y+.004,.030),(y+.005,-.002),(y,-.009)],.0015)
            self.stripe("slide","ice",side,.038,[(.050,-.048),(.052,-.052),(.052,-.080),(.050,-.077)],.001)
        self.lumen_sight(-.0360)

    def vesper(self):
        self.loft("main","graph",[(.074,0,.032,-.031,.030),(.049,0,.044,-.043,.045),(-.102,0,.044,-.047,.053),
                  (-.260,0,.037,-.049,.045),(-.389,0,.029,-.041,.035),(-.455,0,.018,-.022,.020)],.011,pockets=(2,3))
        self.loft("slide","plate",[(.056,0,.026,.021,.054),(.023,0,.044,.033,.076),
                  (-.137,0,.044,.027,.076),(-.209,0,.036,.018,.059),(-.257,0,.029,.016,.044)],.010)
        self.loft("main","plate",[(-.197,0,.030,-.028,.041),(-.225,0,.039,-.034,.052),(-.298,0,.039,-.035,.051),
                  (-.415,0,.031,-.027,.041),(-.453,0,.019,-.011,.027)],.009)
        self.loft("main","alloy",[(-.392,0,.019,-.006,.030),(-.448,0,.020,-.008,.032),(-.473,0,.019,-.007,.029)],.003)
        self.ring("main","alloy",0,.012,-.482,.0225,.012,.016,16)
        self.ring("main","graph",0,.012,-.479,.013,.010,.014,12)
        # Split fork stern: no huge solid rectangular stock filling the screen.
        for side in (-1,1):
            self.loft("main","graph",[(.052,side*.023,.014,-.019,.024),(.089,side*.021,.010,-.012,.020),
                      (.159,side*.012,.013,.000,.027),(.179,side*.014,.009,.008,.027)],.004)
            self.stripe("main","rim",side,.027,[(.002,.088),(.006,.088),(.015,.149),(.010,.143)],.0012)
        self.grip("main","dark",[(-.035,0,.028,.013,.043),(-.063,0,.031,.016,.040),
                  (-.110,0,.028,.024,.033),(-.146,0,.026,.029,.031)])
        self.grip("mag","graph",[(-.036,0,.023,-.141,.044),(-.055,0,.029,-.139,.045),
                  (-.104,0,.026,-.127,.038),(-.145,0,.023,-.116,.030),(-.149,0,.023,-.116,.028)])
        self.panel("mag","rim",0,-.144,-.111,.053,.012,.064,.0024)
        self.panel("mag","cell",0,-.109,-.159,.028,.034,.003,.001)
        self.panel("main","alloy",0,.063,-.155,.025,.012,.127,.003)
        for side in (-1,1):
            self.stripe("main","graph",side,.017,[(-.038,-.045),(-.041,-.090),(-.067,-.118),(-.091,-.109),
                (-.089,-.054),(-.076,-.038),(-.071,-.050),(-.080,-.064),(-.079,-.098),(-.066,-.101),(-.050,-.084),(-.050,-.044)],.005)
            self.stripe("slide","graph",side,.042,[(.037,.010),(.058,-.018),(.058,-.122),(.042,-.160),(.034,-.141)],.003)
            self.stripe("slide","ice",side,.045,[(.046,-.032),(.052,-.039),(.052,-.116),(.048,-.128),(.046,-.109)],.002)
            self.stripe("slide","rim",side,.046,[(.057,-.016),(.062,-.022),(.062,-.083),(.058,-.088)],.001)
            for i in range(6):
                z=-.251-i*.024
                x=.040 if i<3 else .041-i*.001
                self.stripe("main","graph",side,x,[(.028,z),(.033,z-.006),(.001,z-.015),(-.006,z-.012)],.004)
                self.stripe("main","alloy",side,x+.001,[(.031,z-.007),(.033,z-.009),(.001,z-.019),(.000,z-.016)],.003)
            for i in range(4):
                y=-.065-i*.012
                self.stripe("main","plate",side,.029-i*.001,[(y,.035),(y+.004,.029),(y+.003,-.001),(y,-.008)],.0015)
            self.stripe("mag","alloy",side,.022,[(-.064,-.146),(-.065,-.127),(-.134,-.098),(-.135,-.113)],.002)
        self.vesper_sight(-.0615)

    def mesh(self, group, name):
        import bmesh
        verts=[]; faces=[]; mats=[]; ids=[]
        for mat, vs, fs in self.groups[group]:
            a=len(verts); verts.extend(xyz(v) for v in vs)
            if mat not in mats: mats.append(mat)
            ids.extend([mats.index(mat)]*len(fs))
            faces.extend(tuple(a+i for i in f) for f in fs)
        m=bpy.data.meshes.new(name); m.from_pydata(verts,[],faces); m.update()
        for mat in mats: m.materials.append(self.m[mat])
        for p,idx in zip(m.polygons,ids): p.material_index=idx
        bm=bmesh.new(); bm.from_mesh(m); bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces)); bm.to_mesh(m); bm.free()
        o=bpy.data.objects.new(name,m); bpy.context.scene.collection.objects.link(o)
        return o

def aim(obj, target):
    obj.rotation_euler=(Vector(target)-obj.location).to_track_quat("-Z", "Y").to_euler()

def render(label, before, gallery):
    s=bpy.context.scene
    s.render.engine="CYCLES"; s.cycles.samples=32; s.cycles.use_denoising=False
    s.render.resolution_x=1024; s.render.resolution_y=640; s.render.resolution_percentage=100
    s.world=bpy.data.worlds.new("Gallery"); s.world.use_nodes=True
    s.world.node_tree.nodes.get("Background").inputs[0].default_value=(.045,.065,.09,1)
    s.world.node_tree.nodes.get("Background").inputs[1].default_value=.44
    center=(0,.106 if label=="lumen" else .155,-.014)
    for name,coords,energy,col,size in [
        ("Key",(0.52,0.32,0.55),25,(.81,.92,1),.46),
        ("Warm",(-.40,0.68,.29),12,(1,.67,.48),.38),
        ("Rim",(-.42,-.25,.45),23,(.42,.84,1),.33),
        ("Fill",(-.21,.13,-.30),4,(.52,.76,1),.34),
    ]:
        data=bpy.data.lights.new(name,"AREA"); data.energy=energy; data.size=size; data.color=col
        ob=bpy.data.objects.new(name,data); s.collection.objects.link(ob); ob.location=coords; aim(ob,center)
    cam=bpy.data.objects.new("3By4",bpy.data.cameras.new("3By4")); s.collection.objects.link(cam)
    cam.location=(.83,.70,.33); cam.data.type="ORTHO"; cam.data.ortho_scale=.51 if label=="lumen" else .77
    aim(cam,center); s.camera=cam
    gallery.mkdir(exist_ok=True,parents=True)
    s.render.filepath=str(gallery/(label+("_before.png" if before else "_after.png")))
    bpy.ops.render.render(write_still=True)

def build(label):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m=Model("Gelo" if label=="lumen" else "Petróleo")
    (m.lumen if label=="lumen" else m.vesper)()
    objects={g:m.mesh(g,name) for g,name in [("main","Receiver"),("slide","Slide"),("mag","Magazine")]}
    for group,ob in objects.items():
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        path=OUT/(label+("" if group=="main" else "_"+group)+".glb")
        OUT.mkdir(exist_ok=True,parents=True)
        bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_animations=False)
        ob.data.calc_loop_triangles()
        print("GEO",label,group,len(ob.data.loop_triangles),len(ob.data.materials),path.stat().st_size)

if __name__=="__main__":
    args=sys.argv[sys.argv.index("--")+1:]
    for label in ("lumen","vesper"):
        if len(args)>2 and args[1]=="--gallery":
            bpy.ops.wm.read_factory_settings(use_empty=True)
            bpy.ops.import_scene.gltf(filepath=str(Path(args[2])/("assets/models/weapons/aurora/"+label+".glb")))
            render(label,True,ROOT/"renders")
        build(label)
        if len(args)>2 and args[1]=="--gallery":
            render(label,False,ROOT/"renders")
