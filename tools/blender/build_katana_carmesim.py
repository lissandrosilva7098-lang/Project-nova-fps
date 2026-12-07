"""Blender background source for NOVA's fictional CC-BY-derived katana.
blender -b -t 4 --python tools/blender/build_katana_carmesim.py -- ORIGINAL.glb OUTPUT.glb [RENDER_DIR]
Passes: inherited fit and contour; designed parts and PBR; comparative render.
"""
import bpy, math, pathlib, sys
from mathutils import Vector
from math import sin, cos, pi

source, output, *preview = sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=source)
old = [o for o in bpy.context.scene.objects if o.type == 'MESH']
original = [o.matrix_world @ v.co for o in old for v in o.data.vertices]
for index,o in enumerate(old):
    o.name = f"Reference_Katana_{index}"
for mat in bpy.data.materials:
    mat.name = "Reference_" + mat.name
lo, hi = min(v.y for v in original), max(v.y for v in original)
assert abs(lo+0.1184)<.001 and abs(hi-.9116)<.001, 'Use the normalized project source'
def material(name, rgb, metal, rough):
    m=bpy.data.materials.new(name); m.diffuse_color=(*rgb,1); m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*rgb,1)
    p.inputs['Metallic'].default_value=metal; p.inputs['Roughness'].default_value=rough
    return m
steel=material('01 • Aço acetinado',(.34,.40,.49),.79,.31)
edge=material('02 • Gume prateado',(.60,.67,.75),.91,.23)
ridge=material('03 • Estria escurecida',(.10,.145,.195),.79,.39)
wall=material('04 • Aresta escovada',(.23,.28,.35),.81,.36)
black=material('05 • Grafite brunido',(.036,.042,.055),.75,.38)
red=material('06 • Trama carmesim',(.25,.010,.028),.08,.62)
redlip=material('07 • Trama, luz',(.36,.025,.043),.08,.53)
skin=material('08 • Couro escuro',(.048,.028,.035),.06,.75)
bronze=material('09 • Latão avermelhado',(.34,.14,.078),.78,.35)

NEW=[]
def mesh(n,v,f, mats, slots):
    data=bpy.data.meshes.new(n); data.from_pydata(v,[],f); data.update()
    for m in mats: data.materials.append(m)
    for p,i in zip(data.polygons,slots): p.material_index=i
    obj=bpy.data.objects.new(n,data); bpy.context.scene.collection.objects.link(obj); NEW.append(obj)
    return obj
def rings(n, rs, mats, strip, cap=0):
    q=len(rs[0]); v=sum(rs,[]); f=[tuple(reversed(range(q)))]; slots=[cap]
    for j in range(len(rs)-1):
        for i in range(q):
            a=j*q+i; b=j*q+(i+1)%q
            f.append((a,b,b+q,a+q)); slots.append(strip(j,i))
    f.append(tuple(range((len(rs)-1)*q,len(rs)*q))); slots.append(cap)
    return mesh(n,v,f,mats,slots)
def ellipse(y,rx,rz,z,num=16,phase=0):
    return [(rx*cos(2*pi*i/num+phase),y,z+rz*sin(2*pi*i/num+phase)) for i in range(num)]
# Blender axes use +Y along the prop → Godot -Z; sample the recovered silhouette.
# Guard and grip center have the same inherited stations; blade ends at exactly +.9116.
profiles=[(.183,-.028,.014),(.212,-.028,.013),(.256,-.027,.010),
          (.36,-.028,.0084),(.46,-.0271,.0088),(.56,-.0247,.011),
          (.661,-.0211,.0131),(.751,-.0156,.0181),(.810,-.009,.025),
          (.852,-.002,.0275),(.875,.0055,.0258),(.897,.014,.022),
          (hi,.0198,.020)]
# Profile walks clockwise around axis. Each face has a real double bevel and a shallow inset.
line=[(0,.0020),(.12,.0046),(.23,.0051),(.36,.0046),(.43,.00285),
      (.58,.00285),(.64,.0045),(.77,.0037),(.94,.00072),(1,.00018)]
blade=[]
for y,back,sharp in profiles:
    t=max(.025,min(1,(sharp-back)/.022))
    pair=[(x*t,y,back+k*(sharp-back)) for k,x in line]
    blade.append([(-x,yy,z) for x,yy,z in pair]+list(reversed(pair)))
slots=[3,0,0,3,2,3,0,1,1,1,1,1,0,3,2,3,0,0,3,3]
rings('01 Folha assimétrica • estria rebaixada e dois biséis',blade,[steel,edge,ridge,wall],lambda j,i:slots[i],3)

# Keep the inherited palm envelope and curvature. Raised strips weave across a textured dark core.
def gripz(y): return .0013-.040*y
rings('02 Base de couro, afinada à palma',
      [ellipse(y,x,z,gripz(y)) for y,x,z in [(lo+.009,.010,.016),(-.098,.0125,.0205),(-.051,.0117,.0205),(.026,.0107,.0204),(.103,.0108,.0202),(.147,.0116,.020),(.164,.010,.017)]],
      [skin],lambda j,i:0)
def cord(n, theta, winding):
    r=[]
    for i in range(69):
        t=i/68.; a=theta+winding*t*2*pi*5.0; y=-.101+t*.247
        cross=[]
        for e in range(8):
            phi=2*pi*e/8; bump=.00050*winding*cos((a-theta)*2+0.38)
            rad=.00140*cos(phi)+bump
            shift=.0058*sin(phi)
            cross.append(((.0125+rad)*cos(a),y+shift,gripz(y)+(.0209+rad)*sin(a)))
        r.append(cross)
    rings(n,r,[red,redlip],lambda j,i: int(i in (0,1,7) and j%6<5))
cord('03a Tecido carmesim • hélice principal',-.3,1)
cord('03b Tecido carmesim • cruzamento',.38,-1)

# Dark pommel and ferrule have actual three inset circumferential bands.
rings('04 Pomo grafite com canais anelares', [ellipse(y,x,z,gripz(y),16,.14) for y,x,z in
    [(lo,.008,.014),(lo+.003,.013,.019),(-.112,.0145,.0208),(-.109,.0140,.0205),
     (-.108,.0128,.019),(-.106,.0135,.0193),(-.104,.0147,.0209),(-.101,.0147,.021),
     (-.099,.0132,.0192),(-.097,.0135,.019),(-.095,.0149,.0210),(-.092,.012,.0185)]],
    [black,wall,bronze],lambda j,i:1 if j in (0,3,7,9) else (2 if j==8 else 0))
rings('05 Colar de latão com rebaixo', [ellipse(y,x,z,gripz(y),16,.14) for y,x,z in
    [(.129,.0117,.019),(.133,.0147,.0215),(.139,.0147,.0215),(.141,.0134,.0201),
     (.146,.0136,.0201),(.149,.0152,.0221),(.153,.0153,.0221),(.155,.014,.019)]],
    [black,wall,bronze],lambda j,i:1 if j in (0,2,4,6) else (2 if j in (1,5) else 0))
# Angular tsuba, with a sculpted perimeter. Curved polygon stations preserve finger clearance.
guard_outline=[(0,.043),(.014,.038),(.027,.027),(.033,.008),(.031,-.020),(.018,-.039),
    (0,-.047),(-.018,-.039),(-.031,-.020),(-.033,.008),(-.027,.027),(-.014,.038)]
def guard(y,m):
    return [(x*m,y+.014*abs(x)/.034,z*m-.006) for x,z in guard_outline]
rings('06 Tsuba poligonal laminada • núcleo e friso baixo', [guard(y,m) for y,m in
    [(.152,.58),(.154,.83),(.157,.96),(.161,1),(.165,1),(.167,.96),(.169,.86),(.171,.69),(.172,.55)]],
    [black,wall,bronze,red],lambda j,i: (1 if j in (0,2,4,6) else (3 if j==3 else (2 if j==7 else 0))))
rings('07 Habaki escovado e apoio escuro', [ellipse(y,x,z,-.006,12,.14) for y,x,z in
    [(.166,.012,.020),(.174,.014,.022),(.178,.013,.021),(.182,.0107,.019),(.191,.010,.019),
     (.203,.0074,.0188),(.212,.0061,.0177)]],
    [black,wall,bronze],lambda j,i:0 if j in (0,1) else 2 if j in (3,4) else 1)
# A few restrained scoring facets in the blade's recessed section, on both flat sides.
# They read as glints under a moving key, never as oversized painted stripes.
for side in (-1,1):
    vs=[]; fs=[]
    for i in range(13):
        y=.292+i*.0334
        for (ya,b,e),(yb,bb,ee) in zip(profiles,profiles[1:]):
            if ya<=y<=yb:
                t=(y-ya)/(yb-ya); z=(b+(bb-b)*t)*.52+(e+(ee-e)*t)*.48; break
        p=len(vs); x=.00288*side
        vs.extend([(x,y,z),(x,y+.0056,z+.0035),(x+.000065*side,y+.0010,z+.00012)])
        fs.append((p,p+1,p+2) if side<0 else (p+2,p+1,p))
    mesh('08 Marcas discretas de uso • '+str(side),vs,fs,[wall],[0]*len(fs))
# Tiny bronze bays follow the machined habaki, outside the hand envelope.
# Match the collar profile rather than letting metallic tags float above it.
collar_profile=[(.174,.014,.022),(.178,.013,.021),(.182,.0107,.019),(.191,.010,.019),
                (.203,.0074,.0188),(.212,.0061,.0177)]
def collar_skin(y,z):
    for (a,x,zr),(b,xx,zz) in zip(collar_profile,collar_profile[1:]):
        if a<=y<=b:
            t=(y-a)/(b-a)
            limit=zr+(zz-zr)*t
            return (x+(xx-x)*t)*math.sqrt(max(.0,1-((z+.006)/limit)**2))*.955+.00050
    raise ValueError(y)
for side in (-1,1):
    vv=[]; ff=[]
    for i in range(4):
        y=.177+i*.0063
        z=-.009+.0012*(i%2)
        start=len(vv)
        for yy,zz in [(y,z),(y+.0019,z-.0030),(y+.0042,z-.0025),(y+.0022,z+.0010)]:
            vv.append((side*collar_skin(yy,zz),yy,zz))
        face=tuple(range(start,start+4))
        ff.append(face if side>0 else face[::-1])
    mesh('09 Incisão bronze no habaki • '+str(side),vv,ff,[bronze],[0]*len(ff))
# A long shallow inlaid line sits on the spine-side relief. Small staggered
# gaps keep the detail industrial / sci-fi without competing with the form.
def foil_section(y):
    for (ya,l,r),(yb,ll,rr) in zip(profiles,profiles[1:]):
        if ya<=y<=yb:
            t=(y-ya)/(yb-ya)
            back=l+(ll-l)*t
            end=r+(rr-r)*t
            return back,end
    raise ValueError(y)
for side in (-1,1):
    vv=[]; ff=[]
    for beginning, end in [(.264,.372),(.391,.507),(.531,.639),(.679,.749)]:
        for j in range(9):
            t=j/8
            y=beginning+(end-beginning)*t
            back, edge_foil=foil_section(y)
            width=edge_foil-back
            middle=back+width*(.474+.016*math.sin(math.tau*t))
            half=.00080*(.32+.68*math.sin(math.pi*t)**.5)
            x=side*(.00285*min(1,width/.022)+.00014)
            vv.extend([(x,y,middle-half),(x,y,middle+half)])
            if j:
                q=len(vv)-2
                row=(q-2,q-1,q+1,q)
                ff.append(row if side>0 else row[::-1])
    mesh('10 Friso no canal • '+str(side),vv,ff,[bronze],[0]*len(ff))
# Recompute outward normals and consolidate by material for mobile batching.
for o in NEW:
    import bmesh
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    bm.to_mesh(o.data); bm.free()
bpy.ops.object.select_all(action='DESELECT')
for o in NEW: o.select_set(True)
bpy.context.view_layer.objects.active=NEW[0]; bpy.ops.object.join()
model=bpy.context.object; model.name='CrimsonKatana_Carmesim_Atelie'
bpy.ops.export_scene.gltf(filepath=output, use_selection=True,export_format='GLB')
model.data.calc_loop_triangles()
print('CURATED TRIANGLES:',len(model.data.loop_triangles),'MATERIAL SLOTS:',len(model.data.materials))

if preview:
    scene=bpy.context.scene
    shop=pathlib.Path(preview[0]); shop.mkdir(parents=True,exist_ok=True)
    scene.render.engine='CYCLES'; scene.cycles.samples=32; scene.cycles.use_denoising=False
    scene.render.resolution_x=1440; scene.render.resolution_y=720; scene.render.resolution_percentage=100
    scene.world=bpy.data.worlds.new('Ateliê'); scene.world.use_nodes=True
    scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.12,.16,.26,1)
    scene.world.node_tree.nodes['Background'].inputs[1].default_value=.27
    def point(o,at): o.rotation_euler=(Vector(at)-o.location).to_track_quat('-Z','Y').to_euler()
    target=Vector((0,.32,-.04))
    bpy.ops.object.camera_add(location=(1.45,.43,.22)); camera=bpy.context.object
    point(camera,target); camera.data.type='ORTHO'; camera.data.ortho_scale=1.27
    # Camera roll brings the inherited curved profile across the frame.
    camera.rotation_euler.rotate_axis('Z',-.10); scene.camera=camera
    for name,loc,power,wh,clr in [
       ('Strip key',(.57,.23,.62),45,(1.46,.28),(.77,.86,1)),
       ('Warm edge',(.22,.14,-.46),27,(1.12,.12),(1,.62,.42)),
       ('Rim',(-.45,.52,.36),62,(1.45,.19),(.42,.63,1))]:
        bpy.ops.object.light_add(type='AREA',location=loc); l=bpy.context.object; l.name=name
        l.data.energy=power; l.data.shape='RECTANGLE'; l.data.size,l.data.size_y=wh; l.data.color=clr; point(l,target)
    bpy.ops.mesh.primitive_plane_add(size=20,location=(-.055,0,0),rotation=(0,pi/2,0))
    bpy.context.object.data.materials.append(material('Studio matte',(.014,.019,.029),.02,.87))
    for version in ('before','after'):
        model.hide_render=version=='before'
        for o in old:o.hide_render=version=='after'
        scene.render.filepath=str(shop/('katana_'+version+'.png')); bpy.ops.render.render(write_still=True)
    camera.location=Vector((.57,.065,.225))
    point(camera,(0,.042,-.010)); camera.rotation_euler.rotate_axis('Z',-.14)
    camera.data.ortho_scale=.421
    for version in ('before','after'):
        model.hide_render=version=='before'
        for o in old:o.hide_render=version=='after'
        scene.render.filepath=str(shop/('katana_hilt_'+version+'.png')); bpy.ops.render.render(write_still=True)
