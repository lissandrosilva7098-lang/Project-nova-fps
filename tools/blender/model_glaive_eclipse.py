"""Original decorative NOVA Eclipse game asset. Blender 4.3+.

blender -b -P tools/blender/model_glaive_eclipse.py -- eclipse_glaive.glb 3
Iterations 1 (silhouette), 2 (modules), 3 (finish with PBR textures), 4 (atelier with tapered head bridges).
"""
import bpy
import math
from mathutils import Vector
import numpy as np
from pathlib import Path
import sys

args = sys.argv[sys.argv.index("--") + 1:]
output = Path(args[0]).resolve()
phase = int(args[1]) if len(args) > 1 else 3
bpy.ops.wm.read_factory_settings(use_empty=True)


def palette(name, color, metal=0., rough=.5, glow=0.):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.diffuse_color = (*color, 1.)
    bs = mat.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = mat.diffuse_color
    bs.inputs["Metallic"].default_value = metal
    bs.inputs["Roughness"].default_value = rough
    if glow:
        bs.inputs["Emission Color"].default_value = mat.diffuse_color
        bs.inputs["Emission Strength"].default_value = glow
    return mat


clay = palette("Argila de silhueta", (.36,.40,.49), .1, .57)
graphite = palette("Grafite anodizado", (.064,.071,.091), .71, .46)
alloy = palette("Titânio acetinado", (.31,.37,.45), .77, .35)
white = palette("Cerâmica cinza lunar", (.49,.54,.64), .21, .46)
bronze = palette("Liga violeta oxidada", (.18,.10,.22), .66, .37)
rubber = palette("Empunhadura de fibra", (.024,.033,.048), .02, .75)
recess = palette("Canal carbono escuro", (.017,.024,.033), .39, .55)
crystal = palette("Cristal de fase violeta", (.40,.055,.95), .27, .25, 1.65)
edge_glow = palette("Filete violeta pulsado", (.47,.15,1.), .10, .21, 3.8)


def texture(mat, flavor):
    """Bake small repeatable wear and roughness to actual image channels."""
    resolution=256
    rng=np.random.default_rng(711+(0 if flavor=="shaft" else 47))
    x,y=np.meshgrid(np.arange(resolution)/resolution,np.arange(resolution)/resolution)
    grain=np.sin(math.tau*(52*y + .7*np.sin(6*math.tau*x))) * .030
    mottling=(.023*np.sin(7*math.tau*x+4*math.tau*y)+.018*np.sin(19*math.tau*y-2*math.tau*x))
    fleck=rng.normal(0,.017,(resolution,resolution))
    wear=np.zeros((resolution,resolution))
    for _ in range(150):
        sy=int(rng.integers(0,resolution)); sx=int(rng.integers(0,resolution))
        length=int(rng.integers(1,20)); scale=float(rng.uniform(.08,.25))
        cols=np.arange(sx,sx+length)%resolution
        wear[sy,cols]=np.maximum(wear[sy,cols],scale*np.sin(np.linspace(.1,math.pi-.1,length)))
    value=np.clip(.79+grain+mottling+fleck+wear,.57,1.)
    rough=np.clip((.49 if flavor=="shaft" else .36)+4*grain+.55*mottling-1.14*wear,.17,.72)
    height=grain*.32+wear*.34+fleck*.06
    du=(height-np.roll(height,1,axis=1))*.85
    dv=(height-np.roll(height,1,axis=0))*.85
    nrm=np.dstack((-du,-dv,np.ones_like(du)))
    nrm=nrm/np.linalg.norm(nrm,axis=2,keepdims=True)*.5+.5
    bs=mat.node_tree.nodes.get("Principled BSDF")
    original=np.array(mat.diffuse_color[:3])
    base=np.clip(value[:,:,None]*original + wear[:,:,None]*.20,0,1)
    for label, pixels, is_linear in [
        ("albedo",base,False),("roughness",np.dstack([rough]*3),True),("normal",nrm,True)]:
        img=bpy.data.images.new("eclipse_%s_%s"%(flavor,label),resolution,resolution,alpha=True)
        img.colorspace_settings.name="Non-Color" if is_linear else "sRGB"
        img.pixels.foreach_set(np.dstack((pixels,np.ones_like(value))).astype('float32').ravel())
        img.pack()
        node=mat.node_tree.nodes.new("ShaderNodeTexImage")
        node.image=img
        if label=="normal":
            normal=mat.node_tree.nodes.new("ShaderNodeNormalMap")
            normal.inputs["Strength"].default_value=.33
            mat.node_tree.links.new(node.outputs["Color"],normal.inputs["Color"])
            mat.node_tree.links.new(normal.outputs["Normal"],bs.inputs["Normal"])
        else:
            mat.node_tree.links.new(node.outputs["Color"],bs.inputs["Roughness" if is_linear else "Base Color"])


def mesh(label, vertices, faces, material, smooth=False):
    dat=bpy.data.meshes.new(label)
    dat.from_pydata(vertices,[],faces)
    dat.update()
    obj=bpy.data.objects.new(label,dat)
    bpy.context.collection.objects.link(obj)
    dat.materials.append(clay if phase==1 else material)
    for p in dat.polygons:
        p.use_smooth=smooth
    return obj


def fillet(obj, width, steps=2):
    if not width:
        return obj
    b=obj.modifiers.new("Raio físico de ferramenta","BEVEL")
    b.width=width; b.segments=steps
    normal=obj.modifiers.new("Apoio de normal das placas","WEIGHTED_NORMAL")
    normal.keep_sharp=True
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.modifier_apply(modifier=b.name)
    bpy.ops.object.modifier_apply(modifier=normal.name)
    return obj


def spindle(label, sections, material, sides=24):
    verts=[]
    for z,cx,cy,r in sections:
        verts.extend([(cx+math.cos(math.tau*i/sides)*r,cy+math.sin(math.tau*i/sides)*r,z) for i in range(sides)])
    quads=[tuple(reversed(range(sides)))]
    for h in range(len(sections)-1):
        quads.extend([(sides*h+i,sides*h+(i+1)%sides,sides*(h+1)+(i+1)%sides,sides*(h+1)+i) for i in range(sides)])
    quads.append(tuple(range(sides*(len(sections)-1),sides*len(sections))))
    obj=mesh(label,verts,quads,material,sides>=16)
    obj.data.polygons[0].use_smooth=False
    obj.data.polygons[-1].use_smooth=False
    return obj


def collar(label,z,length,r,material,sides=22):
    return spindle(label,[(z,0,0,r*.82),(z+length*.13,0,0,r),
        (z+length*.81,0,0,r),(z+length,0,0,r*.86)],material,sides)


def panel(label,plan,y1,y2,material,rounding=.0018):
    n=len(plan)
    vs=[(x,y,z) for y in (y1,y2) for x,z in plan]
    fs=[tuple(reversed(range(n))),tuple(range(n,n*2))]
    fs.extend([(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)])
    return fillet(mesh(label,vs,fs,material),rounding)


def curve(keys,factor):
    length=len(keys)
    k=min(math.floor(factor*(length-1)),length-2)
    frac=factor*(length-1)-k
    a,b,c,d=[Vector(keys[min(length-1,max(0,j))]) for j in (k-1,k,k+1,k+2)]
    return .5*((2*b)+(-a+c)*frac+(2*a-5*b+4*c-d)*frac*frac+(-a+3*b-3*c+d)*frac**3)


outer=[(-.03,1.400),(.145,1.494),(.258,1.648),(.251,1.805),(.167,1.940),(-.009,2.030),(-.222,2.024)]
inner=[(-.032,1.425),(.082,1.522),(.170,1.651),(.165,1.773),(.096,1.864),(-.035,1.945),(-.222,2.024)]
ribs=36


def swept(label, portion, across, depth, relief, material):
    # A real beveled cross section: shoulder, broad face, sloped cutting-side
    # chamfer. Separate off-center layers and coils share the same swept axis.
    vs=[]
    ratios=[(0.,.33),(.11,1.),(.67,.76),(1.,.03),(.67,-.76),(.11,-1.),(0.,-.33)]
    count=max(5, int(ribs*(portion[1]-portion[0])+1))
    for k in range(count):
        t=portion[0]+(portion[1]-portion[0])*k/(count-1)
        a,b=curve(inner,t),curve(outer,t)
        falloff=max(.075, min(1.,t*9.,(1.-t)*10.))
        for lateral,y in ratios:
            xy=a.lerp(b,across[0]+lateral*(across[1]-across[0]))
            vs.append((xy.x,relief+depth*y*falloff,xy.y))
    k=len(ratios)
    fs=[tuple(reversed(range(k)))]
    for n in range(count-1):
        fs.extend([(n*k+j,n*k+(j+1)%k,(n+1)*k+(j+1)%k,(n+1)*k+j) for j in range(k)])
    fs.append(tuple(range((count-1)*k,count*k)))
    return mesh(label,vs,fs,material)


def ring(label,x,z,y,outer_r,inner_r,depth,material):
    # Open eclipse medallion. The central disk is deliberately not solid.
    n=38
    vertices=[]
    for r,yy in [(outer_r*.92,y-depth),(outer_r,y-depth*.65),(outer_r,y+depth*.64),
                 (outer_r*.94,y+depth),(inner_r,y+depth),(inner_r,y-depth)]:
        vertices.extend([(x+r*math.cos(t*math.tau/n),yy,z+r*math.sin(t*math.tau/n)) for t in range(n)])
    fs=[(k*n+t,k*n+(t+1)%n,((k+1)%6)*n+(t+1)%n,((k+1)%6)*n+t) for k in range(6) for t in range(n)]
    return mesh(label,vertices,fs,material,True)


shaft_parts=[]
head_parts=[]
def add(group, ob):
    group.append(ob)
    return ob


add(shaft_parts,spindle("Haste de perfil usinado",[(.055,0,0,.022),(.16,0,0,.029),(.44,0,0,.027),
    (.61,0,0,.030),(.81,0,0,.026),(1.00,0,0,.028),(1.15,0,0,.026),(1.36,0,0,.030),
    (1.477,0,0,.039),(1.527,.011,0,.028)],graphite,24))
add(shaft_parts,spindle("Contrapeso facetado",[(.016,0,0,.010),(.030,0,0,.028),(.056,0,0,.038),
    (.091,0,0,.035),(.137,0,0,.028)],alloy,14))
add(head_parts,swept("Silhueta crescente Eclipse",(.0,1.),(0.,1.),.037,0.,graphite))
add(head_parts,spindle("Berço da cabeça",[(1.323,0,0,.028),(1.382,0,0,.037),
    (1.452,.014,0,.058),(1.509,.031,0,.056),(1.553,.056,0,.036)],bronze,14))

if phase>=2:
    for z,l,r in [(.105,.038,.038),(.260,.033,.036),(.587,.042,.040),(.829,.035,.035),
        (1.08,.040,.037),(1.289,.045,.038),(1.378,.030,.043)]:
        add(shaft_parts,collar("Abraçadeira chanfrada",z,l,r,alloy))
    for z in (.291,.905):
        add(shaft_parts,spindle("Punho com dupla conicidade",[(z,0,0,.024),(z+.029,0,0,.036),
            (z+.064,0,0,.033),(z+.239,0,0,.032),(z+.269,0,0,.038),(z+.299,0,0,.029)],rubber,16))
        for j in range(13):
            xx=z+.047+j*.0162
            add(shaft_parts,collar("Canelura de fibra",xx,.0071,.036,rubber if j%3 else bronze,14))
    for side in (-1,1):
        add(shaft_parts,panel("Vazada cerâmica da haste",[(-.024,.634),(-.029,.694),(-.018,.791),
            (.018,.818),(.023,.749),(.016,.664)],side*.028,side*.036,white))
        add(shaft_parts,panel("Linha indicadora",[(.001,.672),(.007,.690),(.006,.776),(-.001,.793)],
            side*.035,side*.040,crystal,.001))
        add(head_parts,swept("Ombro de aço segmentado",(.045,.973),(.47,1.),.007,side*.023,alloy))
        add(head_parts,swept("Canal de sombra embaixo do cristal",(.095,.896),(-.24,.37),.010,side*.027,recess))
        for a,b in [(.153,.37),(.395,.61),(.638,.855)]:
            add(head_parts,swept("Cristal suspenso do eclipse",(a,b),(-.21,.29),.009,side*.041,crystal))
            add(head_parts,swept("Traço de refração violeta",(a+.014,b-.013),(-.171,-.045),.004,side*.050,edge_glow))
        position=side*.030
        add(head_parts,ring("Medalhão vazado Eclipse",.013,1.493,position,.067,.050,.010,alloy))
        add(head_parts,ring("Anel gravitacional índigo",.013,1.493,position+side*.010,.047,.039,.004,crystal))
        add(head_parts,panel("Coluna de fixação facetada",[(-.046,1.315),(-.063,1.383),(-.041,1.457),
            (.002,1.472),(.030,1.417),(.017,1.365)],side*.034,side*.049,graphite,.004))
        for offset in range(4):
            q=offset*.017
            add(head_parts,panel("Ranhura de corpo usinado",[(-.021,1.376+q),(-.018,1.381+q),
                (.005,1.392+q),(.009,1.385+q)],side*.048,side*.052,alloy,.0009))

if phase>=3:
    texture(graphite,"shaft")
    texture(alloy,"edge")
    for z in (.163,.188,.227,.665,.813,1.243,1.273):
        add(shaft_parts,collar("Linha de cautela de oficina",z,.006,.0308,bronze,24))
    for side in (-1,1):
        for a in (.24,.32,.47,.56,.69,.76):
            u=curve(outer,a);v=curve(inner,a);p=u.lerp(v,.31)
            r=.0036
            add(head_parts,ring("Ponto de manutenção",p.x,p.y,side*.033,r,r*.52,.0012,bronze))

if phase>=4:
    # Tight transitions framing the existing concave Eclipse silhouette.
    # All additions stay within the old outer bounds and share its materials.
    for side in (-1,1):
        for q in (.21,.49,.740):
            p=curve(inner,q); n=curve(outer,q); center=p.lerp(n,.57)
            a,b=p.lerp(n,.39),p.lerp(n,.73)
            d=.0042
            slot=[(a.x-d,a.y-.012),(a.x+d,a.y-.015),(b.x+d,b.y+.007),(b.x-d,b.y+.013)]
            add(head_parts,panel("Ponte recortada do ressonador",slot,side*.025,side*.036,bronze,.0011))
            add(head_parts,ring("Ilhó baixo do ressonador",center.x,center.y,side*.035,.0062,.0033,.0015,alloy))
        # Inset segmented traces, dull enough to distinguish the crystal.
        for a,b in [(.20,.29),(.43,.49),(.70,.79)]:
            add(head_parts,swept("Prateado interno de fabricação",(a,b),(.72,.80),.0021,side*.031,white))
    for z in (.428,.825,1.19):
        add(shaft_parts,collar("Friso torneado acetinado",z,.005,.032,alloy,16))

    
def compact(group,name):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in group:
        ob.select_set(True)
    bpy.context.view_layer.objects.active=group[0]
    bpy.ops.object.join()
    active=bpy.context.object;active.name=name
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.uv.smart_project(angle_limit=1.,island_margin=.012)
    bpy.ops.object.mode_set(mode="OBJECT")
    return active


shaft=compact(shaft_parts,"Haste e empunhaduras Eclipse")
head=compact(head_parts,"Crescente e emissores Eclipse")
bpy.ops.object.select_all(action="DESELECT")
shaft.select_set(True);head.select_set(True)
output.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(output),use_selection=True,export_animations=False,export_yup=True,
                         export_apply=True,export_texcoords=True,export_image_format="AUTO")
print("Glaive Eclipse phase",phase,"triangles",sum(len(p.vertices)-2 for o in [shaft,head] for p in o.data.polygons))
