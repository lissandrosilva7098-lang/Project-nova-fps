"""NOVA armored helmet · pass 5 (moving collar clearance).

blender -b -t 6 --python-exit-code 1 -P build_nova_helmet.py -- --out PATH [--source PROJECT] [--render]
GLTF axes: X sideways, Y up, -Z front. Blender axes: X sideways, Z up, +Y front.
The standalone GLB contains only the helmet and named materials; merge it against
the existing character head joint. The Blender project also includes the photo set.
"""
import argparse
import math
from pathlib import Path
import sys
import bmesh
import bpy
from mathutils import Vector

ap=argparse.ArgumentParser()
ap.add_argument("--out", type=Path, required=True)
ap.add_argument("--source", type=Path)
ap.add_argument("--render", action="store_true")
args=ap.parse_args(sys.argv[sys.argv.index("--")+1:])
out=args.out.resolve()
out.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
M=[]
GEOMETRY=[]
SWATCH=[]
def make_mat(name,color,metal,rough,emit=None,pbr=None):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    m.diffuse_color=(*color,1)
    shader=m.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=(*color,1)
    shader.inputs["Metallic"].default_value=metal
    shader.inputs["Roughness"].default_value=rough
    if emit:
        shader.inputs["Emission Color"].default_value=(*emit[0],1)
        shader.inputs["Emission Strength"].default_value=emit[1]
    M.append(m)
    SWATCH.append((color,metal,rough,pbr))
    return len(M)-1

CARBON=make_mat("nova_helmet_charcoal",(.024,.026,.030),.31,.44,pbr="fabric")
GUN=make_mat("nova_helmet_gunmetal",(.065,.071,.079),.55,.41,pbr="armor")
WHITE=make_mat("nova_helmet_silver_ceramic",(.60,.62,.64),.30,.39,pbr="armor")
EDGE=make_mat("nova_helmet_titanium",(.28,.30,.33),.62,.38,pbr="armor")
SEAL=make_mat("nova_helmet_seal",(.014,.015,.017),.10,.68,pbr="fabric")
RED=make_mat("nova_helmet_crimson",(.52,.010,.026),.30,.32,pbr="armor")
GLASS=make_mat("nova_helmet_visor_glass",(.018,.076,.14),.72,.22,((.012,.11,.35),.30))
WAVE=make_mat("nova_helmet_visor_blue",(.017,.16,.62),.12,.26,((.005,.11,.93),2.35))
LUMEN=make_mat("nova_helmet_visor_core",(.12,.49,.92),.06,.23,((.022,.30,.96),3.2))
STATUS=make_mat("nova_helmet_red_indicator",(.51,.025,.04),.12,.30,((.74,.010,.045),1.3))

def mesh(label,v,faces,materials):
    m=bpy.data.meshes.new(label)
    # Sculpt a more compact and anatomical fit around the existing head.
    def collar_clearance(x,y,z):
        # Small raised disconnect along the nape and cheek rear; most visible
        # front jaw remains longer while the collar gets room for head turns.
        low=max(0,min(1,(1.692-z)/.138))
        low=low*low*(3-2*low)
        rear=max(0,min(1,(.176-y)/.123))
        press=max(0,min(1,abs(x)/.11))
        resolved_z=z + low*(.027+.031*rear+.013*press)
        resolved_x=x*(.936-.12*low*(.55+.45*rear))
        resolved_y=.047+(y-.047)*(1-.095*low*(.45+.55*rear))
        return resolved_x, resolved_y-max(0,z-1.77)*.036, 1.712+(resolved_z-1.712)*(.976 if resolved_z<1.712 else .998)
    v=[collar_clearance(x,y,z) for x,y,z in v]
    m.from_pydata(v,[],faces)
    b=bmesh.new()
    b.from_mesh(m)
    bmesh.ops.recalc_face_normals(b,faces=list(b.faces))
    b.to_mesh(m)
    b.free()
    for mat in M: m.materials.append(mat)
    for poly,idx in zip(m.polygons,materials):
        poly.material_index=idx
    uv=m.uv_layers.new(name="HelmetUV")
    for poly in m.polygons:
        for li in poly.loop_indices:
            x,y,z=m.vertices[m.loops[li].vertex_index].co
            n=poly.normal
            uv.data[li].uv=(y*4.2,(z-1.53)*4.2) if abs(n.x)>.76 else (x*4.2+.5,(z-1.53)*4.2) if abs(n.y)>.47 else (x*4+.5,y*4)
    o=bpy.data.objects.new(label,m)
    bpy.context.collection.objects.link(o)
    GEOMETRY.append(o)
    return o

# Continuous armored silhouette, with its normal contour beneath the stacked plates.
RINGS=[(1.551,.047,.091,.042),(1.562,.060,.105,.043),(1.585,.078,.124,.044),
       (1.635,.102,.140,.046),(1.685,.108,.146,.049),(1.732,.110,.143,.050),
       (1.777,.102,.131,.049),(1.812,.092,.113,.047),(1.840,.070,.088,.047),
       (1.859,.038,.051,.040),(1.868,.012,.018,.034)]
def dim(z):
    for a,b in zip(RINGS,RINGS[1:]):
        if z<=b[0]:
            t=min(max((z-a[0])/(b[0]-a[0]),0),1)
            return tuple(a[i]*(1-t)+b[i]*t for i in range(1,4))
    return RINGS[-1][1:]

def px(x,z,facing=1,lift=0):
    rx,ry,c=dim(z)
    factor=math.sqrt(max(1-(x/rx)**2,.019))
    return Vector((x,c+facing*(ry*factor+lift),z))

def rad(angle,z,lift=0,X=0):
    rx,ry,c=dim(z)
    return Vector((math.sin(angle)*(rx+lift)+X,c+math.cos(angle)*(ry+lift),z))

def core():
    n=16
    verts=[tuple(rad(i*math.tau/n,z)) for z,*_ in RINGS for i in range(n)]
    f=[tuple(range(n)),tuple((len(RINGS)-1)*n+i for i in range(n))]
    f += [(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(RINGS)-1) for i in range(n)]
    shell=mesh("UnderShell",verts,f,[CARBON]*len(f))
    for poly in shell.data.polygons: poly.use_smooth=True
core()

def panel(name,pts,material,trim=GUN,bevel=.07,depth=.006,axis=None):
    n=len(pts)
    ctr=sum(pts,Vector((0,0,0)))/n
    def normal(p):
        return axis if axis is not None else Vector((p.x*1.16,p.y-.045,(p.z-1.710)*.84)).normalized()
    rv=[p-normal(p)*depth*.24 for p in pts]
    mid=[p+normal(p)*depth*.67 for p in pts]
    cap=[p.lerp(ctr,bevel)+normal(p)*depth for p in pts]
    f=[tuple(range(n)),tuple(range(2*n,3*n))]
    f.extend((t*n+i,t*n+(i+1)%n,(t+1)*n+(i+1)%n,(t+1)*n+i) for t in range(2) for i in range(n))
    return mesh(name,rv+mid+cap,f,[trim,material]+[SEAL]*n+[trim]*n)

def front(name,outline,mat,trim=GUN,side=1,lift=.002,depth=.006,bevel=.07,facing=1):
    return panel(name,[px(side*x,z,facing,lift) for x,z in outline],mat,trim,bevel,depth)

def corridor(name,xs,ys,upper,lower,mat,depth,trim=None):
    points=[Vector((x,y,z)) for x,y,z in zip(xs,ys,upper)]+[Vector((x,y,z)) for x,y,z in zip(reversed(xs),reversed(ys),reversed(lower))]
    n=len(xs)
    v=points+[p+Vector((0,depth,0)) for p in points]
    f=[(i,i+1,2*n-2-i,2*n-1-i) for i in range(n-1)]
    f += [(2*n+i,2*n+i+1,4*n-2-i,4*n-1-i) for i in range(n-1)]
    f += [(i,(i+1)%(2*n),(i+1)%(2*n)+2*n,i+2*n) for i in range(2*n)]
    mesh(name,v,f,[mat]*((n-1)*2)+[trim if trim is not None else mat]*(n*2))

def screw(name,center,axis,r=.0041,material=EDGE,sides=7):
    """Closed countersink housing with dark recess and a low slotted head."""
    aux=Vector((0,0,1))
    u=axis.cross(aux).normalized() if abs(axis.dot(aux))<.95 else axis.cross(Vector((0,1,0))).normalized()
    v=axis.cross(u).normalized()
    steps=[(.990,-.0011),(1.0,.0001),(.80,.00115),(.65,.00115),(.53,.00017),(.37,.00017)]
    verts=[center+axis*height+(u*math.cos(i*math.tau/sides)+v*math.sin(i*math.tau/sides))*r*radius
           for radius,height in steps for i in range(sides)]
    faces=[tuple(range(sides)),tuple(range((len(steps)-1)*sides,len(steps)*sides))]
    mats=[GUN,SEAL]
    for j,material_index in enumerate([GUN,material,material,SEAL,GUN]):
        for i in range(sides):
            faces.append((j*sides+i,j*sides+(i+1)%sides,(j+1)*sides+(i+1)%sides,(j+1)*sides+i))
            mats.append(material_index)
    mesh(name,verts,faces,mats)
    slot=[center+axis*.00028+u*dx*r+v*dy*r for dx,dy in ((-.3,-.06),(.3,-.06),(.3,.06),(-.3,.06))]
    mesh(name+" key",slot,[(0,1,2,3)],[EDGE])


def visor_module(xs,ys,upper,lower):
    """Single manifold front optic; rim is physically in front of the diffuser."""
    profiles=[
        (1.0,.007,.004,GUN),
        (1.0,.004,.010,EDGE),
        (1.0,.001,.0107,GUN),
        (1.0,-.003,.0068,GLASS),
        (.50,.0028,.0080,WAVE),
        (.50,.00105,.0091,LUMEN),
        (.50,-.0009,.0091,WAVE),
        (.50,-.0028,.0080,GLASS),
        (0.0,.0029,.0069,GUN),
        (0.0,-.0019,.0104,EDGE),
        (0.0,-.0044,.0041,GUN),
        (0.0,-.0044,-.0006,SEAL),
        (1.0,.007,-.0006,SEAL),
    ]
    n=len(xs)
    vertices=[]
    for fraction,bump,depth,_ in profiles:
        vertices.extend((x,y+depth,l+(u-l)*fraction+bump) for x,y,u,l in zip(xs,ys,upper,lower))
    face=[]; mats=[]
    for band in range(len(profiles)):
        nxt=(band+1)%len(profiles)
        for x in range(n-1):
            face.append((band*n+x,band*n+x+1,nxt*n+x+1,nxt*n+x))
            mats.append(profiles[band][3])
    face.append(tuple(band*n for band in range(len(profiles))))
    face.append(tuple(band*n+(n-1) for band in range(len(profiles))))
    mats += [GUN,GUN]
    mesh("Manifold optic with recessed emitter",vertices,face,mats)


# Strong crown ridge and paired blue-black forehead armor. A secondary short step
# at brow level keeps the helmet from reading as an unbroken cone.
panel("Central crown crest", [px(x,z,1,.003) for x,z in [(-.017,1.859),(.016,1.859),(.034,1.834),(.031,1.797),
        (.018,1.778),(-.018,1.778),(-.031,1.797),(-.034,1.834)]],GUN,EDGE,.082,.009)
front("Brow central inset",[(-.022,1.772),(.022,1.772),(.019,1.754),(.011,1.744),(-.011,1.744),(-.019,1.754)],CARBON,EDGE,1,.005,.004,.14)
front("Brow service red",[(-.009,1.747),(.009,1.747),(.007,1.744),(-.007,1.744)],STATUS,RED,1,.010,.001,.07)
# Upper perimeter side to charging corner, bright ceramic and a secondary rim.
for s in (-1,1):
    front("Temple perimeter",[(.037,1.850),(.053,1.837),(.071,1.820),(.092,1.785),(.106,1.750),
          (.103,1.723),(.091,1.726),(.081,1.765),(.063,1.789),(.051,1.816),(.032,1.833)],WHITE,EDGE,s,.003,.009)
    front("Temple shadow cap",[(.040,1.830),(.058,1.808),(.074,1.779),(.083,1.753),(.072,1.755),(.054,1.775),(.038,1.789)],CARBON,GUN,s,.001,.004)
    front("Upper crimson accent",[(.032,1.838),(.041,1.833),(.055,1.811),(.049,1.806),(.039,1.825),(.033,1.827)],RED,GUN,s,.005,.004)
    # Cheekbone braces step down from eye corner to the inside edge of the chin.
    front("Cheek side foundation",[(.095,1.733),(.111,1.726),(.109,1.666),(.083,1.623),(.059,1.574),
          (.034,1.581),(.045,1.624),(.061,1.656),(.078,1.678),(.083,1.714)],GUN,EDGE,s,.003,.008)
    front("Upper ceramic cheek",[(.098,1.730),(.106,1.713),(.100,1.678),(.086,1.660),(.068,1.643),(.061,1.653),
          (.073,1.677),(.084,1.690),(.089,1.722)],WHITE,GUN,s,.009,.0065)
    front("Lower ceramic jaw",[(.069,1.641),(.084,1.656),(.081,1.629),(.059,1.586),(.049,1.571),
          (.032,1.576),(.041,1.598),(.052,1.615)],WHITE,GUN,s,.008,.0075)
    front("Jaw rail",[(.093,1.662),(.106,1.676),(.099,1.645),(.079,1.612),(.067,1.604),(.075,1.627)],EDGE,GUN,s,.013,.005)
    front("Slim cheek channel",[(.070,1.652),(.082,1.667),(.087,1.666),(.077,1.651),(.072,1.646)],SEAL,GUN,s,.019,.001)
    front("Chin red wedge",[(.013,1.574),(.030,1.573),(.041,1.582),(.032,1.585),(.019,1.581),(.013,1.581)],RED,GUN,s,.009,.004)
    for x,z in ((.098,1.713),(.078,1.668),(.046,1.592),(.081,1.781)):
        q=px(s*x,z,1,.020); screw("Recess bolt",q,Vector((s*.57,.81,-.08)).normalized(),.0037)
    # Three little brushed inserts and vents visible at three-quarter views.
    for k in range(3):
        theta=s*(1.28+k*.16)
        panel("Temple radiator fin",[rad(theta-.041,1.663,.007),rad(theta+.04,1.664,.007),
              rad(theta+.044,1.698,.007),rad(theta-.045,1.700,.007)],GUN,EDGE,.13,.004)
        panel("Temple gill red",[rad(theta-.039,1.702,.010),rad(theta+.037,1.702,.010),rad(theta+.029,1.707,.010),rad(theta-.036,1.708,.010)],
                RED,SEAL,.15,.0015)
    panel("Rear perimeter silver",[rad(s*theta,z,.003) for theta,z in [(1.47,1.760),(1.80,1.793),(2.13,1.822),(2.46,1.829),(2.55,1.803),
        (2.19,1.791),(1.98,1.753),(1.80,1.710),(1.59,1.692),(1.53,1.716)]],WHITE,GUN,.085,.009)
    panel("Rear auxiliary armor",[rad(s*theta,z,.003) for theta,z in [(1.83,1.704),(2.12,1.744),(2.58,1.739),(2.89,1.711),(2.79,1.657),(2.47,1.622),
        (2.21,1.624),(1.98,1.648)]],GUN,EDGE,.085,.007)

# The visor sits below raised gunmetal brows and has a dark cobalt pocket behind
# blue emitter, then a narrow pale diffuser. Its shape is depressed across the
# bridge but slashes upward toward both temples.
XS=[-.090,-.069,-.039,-.022,.022,.039,.069,.090]
Y=[.146,.170,.188,.197,.197,.188,.170,.146]
U=[1.736,1.733,1.725,1.713,1.713,1.725,1.733,1.736]
L=[1.724,1.720,1.712,1.700,1.700,1.712,1.720,1.724]
# Move the entire emitter beyond the under-shell at the center; collar remains
# proud of it along both sides yet leaves its face open.
Y=[y+.011 for y in Y]
visor_module([x*.989 for x in XS],Y,U,L)

# Individual neutral-gray breaks in raised ceramics read as coating wear, not
# random RGB or transparent scratches. Their normals and material remain metal.
for sign in (-1,1):
    for number,(x,z,dx,dz) in enumerate(((.095,1.700,.004,.002),(.093,1.681,.0031,.002),
                                          (.058,1.610,.004,.0021),(.083,1.787,.0037,.0015),
                                          (.070,1.813,.0030,.0013))):
        points=[px(sign*u,v,1,.023) for u,v in ((x,z),(x+dx,z+dz*.18),(x+dx*.6,z+dz),(x+dx*.12,z+dz*.82))]
        mesh("Wear notch %s %d"%(sign,number),points,[(0,1,2,3)],[EDGE if number%2==0 else GUN])
    front("Front seam return",[(.045,1.815),(.058,1.807),(.068,1.790),
          (.066,1.788),(.055,1.803),(.045,1.812)],SEAL,GUN,sign,.009,.002,.18)
# Tapered face plate, silver is restricted to the side braces like the concept.
for s in (-1,1):
    front("Mandible face facet",[(.002,1.678),(.022,1.677),(.048,1.694),(.057,1.683),(.039,1.638),(.032,1.611),
          (.023,1.596),(.004,1.599)],CARBON,EDGE,s,.010,.005)
    front("Mandible narrow bevel",[(.027,1.674),(.042,1.687),(.047,1.682),(.034,1.653),(.025,1.643),(.022,1.649)],GUN,SEAL,s,.019,.003)
front("Chin guard",[(-.022,1.604),(.022,1.604),(.032,1.587),(.018,1.569),(-.018,1.569),(-.032,1.587)],GUN,EDGE,1,.010,.008,.13)
front("Chin seam light",[(-.013,1.583),(.013,1.583),(.014,1.578),(-.014,1.578)],STATUS,RED,1,.020,.001)
for z in (1.621,1.631,1.640):
    front("Lower breathing slit",[(-.014,z),(.014,z),(.013,z-.004),(-.013,z-.004)],SEAL,GUN,1,.017,.002)
for z in (1.552,1.561):
    n=18
    v=[tuple(rad(i*math.tau/n,z+k*.004,.003+k*.001)) for k in (0,1) for i in range(n)]
    fs=[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh("Collar weather seal",v,fs,[SEAL]*len(fs))

bpy.ops.object.select_all(action="DESELECT")
for o in GEOMETRY:o.select_set(True)
bpy.context.view_layer.objects.active=GEOMETRY[0]
bpy.ops.object.join()
joined=bpy.context.view_layer.objects.active
joined.name="NovaCombatHelmet"
joined.data.name="NovaCombatHelmet"
joined.data.calc_loop_triangles()
print("HELMET_TRIS",len(joined.data.loop_triangles),"SURFACES",len(M))
bpy.ops.export_scene.gltf(filepath=str(out/"nova_helmet.glb"),export_format="GLB",use_selection=True,export_vertex_color="NONE")
if args.source:
    # Reuse original PBR redistributable textures in the photo source, not in GLB,
    # where the imported Godot protagonist can share its existing maps.
    for material,(color,metal,rough,pbr) in zip(M,SWATCH):
        if not pbr: continue
        nt=material.node_tree
        shader=nt.nodes.get("Principled BSDF")
        src=args.source/"assets"/"textures"/"protagonist"
        def tex(label,cs):
            n=nt.nodes.new("ShaderNodeTexImage")
            n.image=bpy.data.images.load(str(src/f"{pbr}_{label}.png"),check_existing=True)
            n.image.colorspace_settings.name=cs
            return n
        mix=nt.nodes.new("ShaderNodeMixRGB")
        mix.blend_type="MULTIPLY";mix.inputs[0].default_value=.32;mix.inputs[1].default_value=(*color,1)
        nt.links.new(tex("albedo","sRGB").outputs["Color"],mix.inputs[2])
        nt.links.new(mix.outputs[0],shader.inputs["Base Color"])
        norm=nt.nodes.new("ShaderNodeNormalMap");norm.inputs["Strength"].default_value=.23
        nt.links.new(tex("normal","Non-Color").outputs["Color"],norm.inputs["Color"]);nt.links.new(norm.outputs["Normal"],shader.inputs["Normal"])
        sep=nt.nodes.new("ShaderNodeSeparateColor")
        orm=tex("orm","Non-Color")
        nt.links.new(orm.outputs["Color"],sep.inputs[0])
        remap=nt.nodes.new("ShaderNodeMapRange")
        remap.inputs["To Min"].default_value=max(rough-.13,.08)
        remap.inputs["To Max"].default_value=min(rough+.18,.95)
        nt.links.new(sep.outputs["Green"],remap.inputs["Value"]);nt.links.new(remap.outputs[0],shader.inputs["Roughness"])
    bpy.ops.file.pack_all()

scene=bpy.context.scene
scene.render.engine="CYCLES"
scene.cycles.samples=40
scene.cycles.use_denoising=False
scene.render.resolution_x=800
scene.render.resolution_y=800
scene.render.resolution_percentage=100
scene.world.use_nodes=True
world=scene.world.node_tree.nodes.get("Background")
world.inputs["Color"].default_value=(.031,.040,.064,1)
world.inputs["Strength"].default_value=.23
scene.view_settings.view_transform="AgX"
scene.view_settings.look="AgX - Medium High Contrast"
scene.use_nodes=True
nt=scene.node_tree
rl=nt.nodes.get("Render Layers")
glare=nt.nodes.new("CompositorNodeGlare")
glare.glare_type="FOG_GLOW"
glare.quality="HIGH"
glare.threshold=2.1
nt.links.new(rl.outputs["Image"],glare.inputs[0]);nt.links.new(glare.outputs[0],nt.nodes.get("Composite").inputs[0])
def point(o,target):
    o.rotation_euler=(Vector(target)-o.location).to_track_quat("-Z","Y").to_euler()
def area(name,loc,aim,watts,size,color):
    d=bpy.data.lights.new(name,"AREA");d.energy=watts;d.shape="DISK";d.size=size;d.color=color
    o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o);o.location=loc;point(o,aim)
area("Arctic key",(-.55,.65,2.12),(0,.03,1.70),24,.52,(.96,.97,1))
area("Soft white fill",(.61,.3,1.91),(0,.04,1.70),18,.62,(1,.99,.97))
area("Icy rim",(.25,-.5,1.97),(0,.04,1.72),31,.46,(.94,.96,1))
area("Red seam kicker",(-.28,-.23,1.56),(0,.03,1.67),7,.31,(1,.16,.11))
cam=bpy.data.objects.new("Product Camera",bpy.data.cameras.new("Product Camera"))
cam.data.type="ORTHO";cam.data.ortho_scale=.44
bpy.context.collection.objects.link(cam)
scene.camera=cam
views={"frente":((0,.83,1.699),(0,.045,1.703)),"tres_quartos":((.46,.79,1.791),(0,.045,1.704)),
       "traseira":((-.42,-.79,1.791),(0,.045,1.702))}
cam.location,aim=views["tres_quartos"];point(cam,aim)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/"nova_helmet_art.blend"))
if args.render:
    for name,(loc,aim) in views.items():
        cam.location=loc;point(cam,aim)
        scene.render.filepath=str(out/f"capacete_{name}.png")
        bpy.ops.render.render(write_still=True)
