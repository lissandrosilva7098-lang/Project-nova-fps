"""Reproducible Blender source for the fictional Vestígio Íon in NOVA.
blender -b -t 4 --python tools/blender/build_vestigio_dagger.py -- OUT.glb [STUDIO.png]
"""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector

target,*renders=sys.argv[sys.argv.index('--')+1:]
ROOT=Path(__file__).resolve().parents[2]
FIELD=ROOT/'assets/materials/atelier_finish'
GLOVE=ROOT/'assets/thirdparty/nova_gloves' 
bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(name,c,metal,rough):
    m=bpy.data.materials.new(name); m.diffuse_color=(*c,1); m.use_nodes=True
    node=m.node_tree.nodes.get('Principled BSDF')
    node.inputs['Base Color'].default_value=(*c,1)
    node.inputs['Metallic'].default_value=metal; node.inputs['Roughness'].default_value=rough
    return m
PALETTE=[
    mat('Ceramica lunar marfim',(.63,.60,.53),.14,.36),
    mat('Aco escovado azul',(.105,.155,.185),.69,.37),
    mat('Bisel acetinado',(.48,.53,.59),.80,.25),
    mat('Grafite fosco',(.032,.043,.055),.44,.48),
    mat('Borracha modular',(.020,.025,.029),.0,.8),
    mat('Latão ionico',(.44,.205,.072),.70,.44),
    mat('Incrustacao turquesa',(.036,.36,.32),.35,.32),
]
def surface_maps(material, normal, rough, strength):
    """Existing licensed micro-materials, not a texture copied from a game."""
    nodes=material.node_tree.nodes
    links=material.node_tree.links
    shader=nodes.get('Principled BSDF')
    detail=nodes.new('ShaderNodeNormalMap')
    detail.inputs['Strength'].default_value=strength
    for path,name in ((normal,'Normal'),(rough,'Roughness')):
        tex=nodes.new('ShaderNodeTexImage')
        tex.image=bpy.data.images.load(str(path), check_existing=True)
        tex.image.colorspace_settings.name='Non-Color'
        tex.extension='REPEAT'
        if name=='Normal':
            links.new(tex.outputs['Color'],detail.inputs['Color'])
            links.new(detail.outputs['Normal'],shader.inputs['Normal'])
        else:
            links.new(tex.outputs['Color'],shader.inputs['Roughness'])

# Only broad surfaces pick up wear; the polish along the thin bevel and the
# turquoise inlaid mark stay clean and legible in first person.
for slot in (0,1,3):
    surface_maps(PALETTE[slot],FIELD/'field_coat_512_normal.webp',FIELD/'field_coat_512_rough.webp',
                 (0.48,0.34,0.0,0.25)[slot])
surface_maps(PALETTE[4],GLOVE/'leather_normal_512.webp',GLOVE/'leather_roughness_512.webp',0.43)

verts=[]; faces=[]; mids=[]
def form(rings, slot, cap):
    k=len(rings[0]); n=len(verts); verts.extend(sum(rings,[]))
    faces.append(tuple(n+i for i in reversed(range(k)))); mids.append(cap)
    for j in range(len(rings)-1):
        for i in range(k):
            a=n+j*k+i;b=n+j*k+(i+1)%k
            faces.append((a,b,b+k,a+k)); mids.append(slot(j,i))
    faces.append(tuple(n+(len(rings)-1)*k+i for i in range(k))); mids.append(cap)
def section(y,x,z,zcenter=0):
    shape=[(1,.45),(.55,1),(-.55,1),(-1,.45),(-1,-.45),(-.55,-1),(.55,-1),(1,-.45)]
    return [(a*x,y,zcenter+b*z) for a,b in shape]
def cuff(stations,slot,cap):
    form([section(*coords) for coords in stations],slot,cap)
# Sculpted main shell: angular ceramic panels flank a recessed dark blade channel.
stations=[(.065,-.018,.020,.0087),(.080,-.026,.024,.0087),(.108,-.039,.025,.0105),
          (.141,-.039,.023,.0100),(.182,-.029,.019,.0090),(.241,-.025,.020,.0072),
          (.286,-.012,.015,.0054),(.323,.003,.013,.0031),(.343,.010,.0104,.00055)]
rings=[]
for y,l,r,t in stations:
    # Outer shoulder and real two-step relief. The narrower center stays dark.
    xs=[(0,.04),(.085,.44),(.205,.92),(.29,1.),(.40,.49),(.59,.49),(.68,.93),(.79,.81),(.94,.27),(1,.04)]
    side=[(t*h,y,l+f*(r-l)) for f,h in xs]
    rings.append(side+[( -x,yy,z) for x,yy,z in reversed(side)])
blade_slots=[2,2,0,1,3,1,0,0,2,2,2,2,0,0,1,3,1,0,2,2]
form(rings,lambda j,i: blade_slots[i] if j not in (0,7) else (2 if i in (0,1,7,8,9,10,11,17,18,19) else 1),1)
# Stepped bolster. Keep hand envelope and leave visual air below both shoulders.
cuff([(.045,.011,.017,.001),(.049,.015,.027,.003),(.054,.016,.029,.004),
      (.058,.016,.029,.004),(.062,.014,.025,.004),(.065,.013,.017,.002),(.076,.009,.018,.002)],
     lambda j,i: ([3,1,5,1,3,3][j]),3)
# Model grips as nested sculpted layers, leaving the exact palm origin centered on the core.
cuff([(-.065,.010,.014,-.001),(-.060,.013,.016),(-.039,.0115,.0145),
      (.018,.0113,.0145),(.045,.0115,.0145),(.052,.0088,.0120)],lambda j,i:4,3)
for a in range(5):
    y=-.042+a*.016
    cuff([(y,.0116,.0146),(y+.002,.0133,.0162),
          (y+.007,.0135,.0162),(y+.009,.0117,.0147)],lambda j,i: 1 if j==1 and i in (1,5) else 3,3)
cuff([(-.076,.010,.014),(-.072,.014,.017),(-.067,.014,.017),(-.064,.012,.015)],lambda j,i: [3,1,5][j],3)
# Exposed articulated inlay within the shallow central bed, geometry on
# the prop only. Approximate the local blade section so decals never float.
def surface(y,f):
    for a,b in zip(stations,stations[1:]):
        if a[0]<=y<=b[0]:
            w=(y-a[0])/(b[0]-a[0])
            left=a[1]+(b[1]-a[1])*w; right=a[2]+(b[2]-a[2])*w
            thick=a[3]+(b[3]-a[3])*w
            return thick*.49+.00032, left+(right-left)*f
    raise ValueError(y)
def inlay(side,plan,slot):
    n=len(verts)
    for y,f in plan:
        x,z=surface(y,f)
        verts.append((x*side,y,z))
    ids=tuple(range(n,len(verts)))
    faces.append(ids if side>0 else ids[::-1]); mids.append(slot)
for side in (-1,1):
    for y in (.114,.141,.169,.193):
        inlay(side,[(y,.425),(y+.011,.426),(y+.018,.478),(y+.013,.556),
                     (y+.003,.551),(y+.006,.484)],6)
    inlay(side,[(.224,.46),(.234,.50),(.248,.54),(.234,.47)],5)

geo=bpy.data.meshes.new('Vestigio | volumetria unica'); geo.from_pydata(verts,[],faces); geo.update()
for material in PALETTE: geo.materials.append(material)
for p,idx in zip(geo.polygons,mids):p.material_index=idx
import bmesh
bm=bmesh.new(); bm.from_mesh(geo); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(geo); bm.free()
# Physical UV density follows the long axis. The hard machined edge marks the
# seam and the finer scale on the grip carries the tactile pattern.
uv=geo.uv_layers.new(name='Aco e borracha')
geo.update()
for polygon in geo.polygons:
    scale=0.058 if polygon.material_index in (3,4) else 0.19
    axis=max(range(3),key=lambda a:abs(polygon.normal[a]))
    for loop_id in polygon.loop_indices:
        x,y,z=geo.vertices[geo.loops[loop_id].vertex_index].co
        u,v=(y,z) if axis==0 else ((x,z) if axis==1 else (y,x))
        uv.data[loop_id].uv=(u/scale,v/scale)
model=bpy.data.objects.new('Vestigio_Ion_Adaga',geo); bpy.context.collection.objects.link(model)
model.select_set(True); bpy.context.view_layer.objects.active=model
bpy.ops.export_scene.gltf(filepath=target,export_format='GLB',use_selection=True,export_image_format="AUTO")
geo.calc_loop_triangles(); print('VISIBLE TRIANGLES:',len(geo.loop_triangles))
if renders:
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=16; s.cycles.use_denoising=False
    s.render.resolution_x=1100; s.render.resolution_y=580; s.render.resolution_percentage=100
    s.world=bpy.data.worlds.new('Atelie')
    s.world.use_nodes=True
    s.world.node_tree.nodes['Background'].inputs[0].default_value=(.13,.17,.25,1)
    s.world.node_tree.nodes['Background'].inputs[1].default_value=.36
    def look(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(1.02,.19,.26)); cam=bpy.context.object
    s.camera=cam; look(cam,(0,.133,0)); cam.data.type='ORTHO'; cam.data.ortho_scale=.49
    cam.rotation_euler.rotate_axis('Z',-.19)
    for p,watts,size,color in [((.39,.10,.50),21,.50,(.78,.90,1)),((.30,.34,-.24),10,.31,(1,.63,.31)),((-.18,.15,.32),17,.37,(.42,.65,1))]:
        bpy.ops.object.light_add(type='AREA',location=p); light=bpy.context.object; light.data.energy=watts;light.data.size=size;light.data.color=color; look(light,(0,.125,0))
    bpy.ops.mesh.primitive_plane_add(size=5,location=(-.047,0,0),rotation=(0,math.pi/2,0))
    bpy.context.object.data.materials.append(mat('Estudio',(.018,.024,.033),.02,.8))
    s.render.filepath=renders[0];bpy.ops.render.render(write_still=True)
