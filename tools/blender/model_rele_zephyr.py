"""Original NOVA fictional pulse props (Blender 4.3).

    blender -b --python tools/blender/model_rele_zephyr.py -- /path/to/aurora
Geometry is authored in game coordinates for consistent existing markers.
"""
import bpy
from mathutils import Vector
import math
from pathlib import Path
import sys

OUTPUT = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
OUTPUT.mkdir(parents=True, exist_ok=True)


def b(x, y, z):
    return Vector((x, -z, y))


def paint(name, rgb, alloy=0., rough=.48, power=0.):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1.)
    mat.use_nodes = True
    bs = mat.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = mat.diffuse_color
    bs.inputs["Metallic"].default_value = alloy
    bs.inputs["Roughness"].default_value = rough
    if power:
        bs.inputs["Emission Color"].default_value = mat.diffuse_color
        bs.inputs["Emission Strength"].default_value = power
    return mat


def surface(name, points, polygons, material):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([b(*p) for p in points], [], polygons)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(material)
    return obj


def bevel(obj, width, steps=2):
    if not width:
        return obj
    modifier = obj.modifiers.new("Continuous tool radius", "BEVEL")
    modifier.width = width
    modifier.segments = steps
    normal = obj.modifiers.new("Keep machined main faces", "WEIGHTED_NORMAL")
    normal.keep_sharp = True
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.ops.object.modifier_apply(modifier=normal.name)
    return obj


def loft(name, sections, material, radius=.0015, roundness=.32):
    """Cross-section loft. Input tuples: z, center x/y, radii x/y."""
    loops = []
    c = roundness
    for z, x, y, w, h in sections:
        loops.extend([(x+w*u, y+h*v, z) for u,v in
            [(-1+c,-1),(1-c,-1),(1,-1+c),(1,1-c),(1-c,1),(-1+c,1),(-1,1-c),(-1,-1+c)]])
    polys = [tuple(reversed(range(8)))]
    for l in range(len(sections)-1):
        polys.extend([(l*8+i, l*8+(i+1)%8, (l+1)*8+(i+1)%8, (l+1)*8+i) for i in range(8)])
    polys.append(tuple(range((len(sections)-1)*8,len(sections)*8)))
    return bevel(surface(name, loops, polys, material), radius)


def side(name, plan, x0, x1, material, radius=.002):
    """Raked side panels defined by contours, recessed from the receiver."""
    n = len(plan)
    pts = [(x,y,z) for x in (x0,x1) for z,y in plan]
    faces = [tuple(reversed(range(n))), tuple(range(n,n*2))]
    faces += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return bevel(surface(name, pts, faces, material), radius)


def ring(name, center, profile, material, axis="Z", sides=32, squash=1.):
    """Open machined emitter annulus; profile joins inner and outer walls."""
    cx,cy,cz = center
    pts = []
    for a, r in profile:
        for i in range(sides):
            t = math.tau*i/sides
            u,v = math.cos(t)*r, math.sin(t)*r
            p = (cx+u*squash,cy+v,cz+a) if axis=="Z" else (cx+a,cy+u*squash,cz+v)
            pts.append(p)
    q=[]
    for i in range(len(profile)):
        for j in range(sides):
            q.append((i*sides+j,i*sides+(j+1)%sides,((i+1)%len(profile))*sides+(j+1)%sides,((i+1)%len(profile))*sides+j))
    result=surface(name,pts,q,material)
    for i,poly in enumerate(result.data.polygons):
        poly.use_smooth = i//sides in [0,1,len(profile)-2,len(profile)-1]
    return result


def ring_profile(depth, outer, inner):
    return [(0,outer*.90),(depth*.2,outer),(depth*.73,outer),(depth,outer*.91),
            (depth,inner*1.07),(depth*.76,inner),(.001,inner)]


def screw(name, x,y,z, sign, material, r=.0055):
    return ring(name,(x,y,z),[(0,r*.9),(.002*sign,r),(.0033*sign,r*.83),(.0034*sign,r*.39),
                             (.001*sign,r*.39)],material,"X",10)


def rib(name,z,x,y,w,thick, material):
    return loft(name,[(z-thick/2,x,y,w*.84,.012),(z-thick*.34,x,y,w,.022),
        (z+thick*.34,x,y,w,.022),(z+thick/2,x,y,w*.85,.013)],material,.0009,.43)


def marks(prefix, contour, center, sign, finish, inset):
    # Three machined service traces: stamped-looking raised rim with dark line.
    for i in range(3):
        z,y = contour
        z += i*.016
        side(prefix+" service stripe",[(z,y),(z+.008,y+.003),(z+.015,y+.022),(z+.008,y+.022)],
             center,center+sign*.0014,finish,.0003)
        side(prefix+" service inset",[(z+.003,y+.006),(z+.007,y+.009),(z+.012,y+.019),(z+.009,y+.019)],
             center+sign*.00145,center+sign*.0019,inset,.0002)


def renderables_since(ids):
    return [obj for obj in bpy.context.scene.objects if obj.name not in ids and obj.type == "MESH"]


def prepare(objects, name):
    # Grouping by material is carried by surfaces of one mesh, not a forest of
    # draw-call-heavy nodes. Fix manifold face winding before exporting.
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    ob = bpy.context.object
    ob.name = name
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.uv.smart_project(angle_limit=1.0, island_margin=.01)
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def export(ob, name):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active=ob
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT/name),use_selection=True,export_animations=False,
                             export_yup=True,export_apply=True,export_texcoords=True)
    return sum(len(p.vertices)-2 for p in ob.data.polygons)


def relay():
    colors = {
        "shell": paint("Cerâmica azul ardósia",(.085,.162,.193),.21,.44),
        "iron": paint("Grafite óxido",(.052,.058,.065),.52,.39),
        "edge": paint("Titânio queimado",(.35,.39,.38),.77,.29),
        "warm": paint("Bronze das aletas",(.29,.145,.068),.72,.34),
        "rubber": paint("Polímero de empunhadura",(.018,.024,.028),.04,.72),
        "mark": paint("Marcação porcelana fosca",(.40,.49,.49),.26,.65),
        "energy": paint("Câmara pulso gelo",(.08,.62,.91),.08,.25,1.55),
        "amber": paint("Registro ambar",(.95,.36,.08),.12,.48,.25),
    }
    c=colors
    loft("Espinha ventilada", [(-.47,0,.020,.067,.047),(-.39,0,.026,.088,.067),(-.31,0,.030,.081,.065),
        (-.21,0,.027,.076,.055),(-.10,0,.043,.071,.055),(.047,0,.037,.068,.054),(.140,0,.022,.052,.048),
        (.19,0,.013,.041,.039)],c["iron"],.0030)
    loft("Envelope superior afunilado", [(-.383,0,.062,.067,.040),(-.311,0,.068,.075,.046),
        (-.15,0,.061,.060,.041),(-.085,0,.058,.073,.038),(.04,0,.053,.064,.036),
        (.143,0,.032,.045,.033)],c["shell"],.004)
    loft("Berço de empunhadura", [(-.067,0,-.071,.035,.062),(-.031,0,-.079,.037,.071),(.026,0,-.081,.032,.073),
        (.070,0,-.064,.019,.055)],c["rubber"],.003)
    loft("Apoio longo revestido", [(-.361,0,-.041,.039,.034),(-.29,0,-.050,.051,.034),
        (-.16,0,-.036,.050,.032),(-.086,0,-.023,.044,.023)],c["rubber"],.0028)
    for s in (-1,1):
        side("Travessa rebaixada", [(-.373,.018),(-.351,-.031),(-.255,-.044),(-.180,-.019),
            (-.097,-.009),(-.122,.031),(-.207,.071),(-.305,.064)],s*.067,s*.091,c["shell"],.004)
        side("Borda de impacto", [(-.397,.044),(-.358,.074),(-.257,.082),(-.230,.067),(-.31,.056),(-.388,.025)],
            s*.072,s*.087,c["edge"],.0025)
        side("Janela reentrante", [(-.327,.025),(-.302,.049),(-.239,.043),(-.204,.027),(-.235,.013),(-.29,.010)],
            s*.091,s*.093,c["iron"],.001)
        side("Segmento relé óptico", [(-.310,.028),(-.296,.040),(-.274,.040),(-.278,.026),(-.307,.022)],
            s*.093,s*.094,c["energy"],.00045)
        side("Aviso âmbar", [(-.256,.026),(-.246,.036),(-.235,.031),(-.241,.021)],
            s*.093,s*.094,c["amber"],.0004)
        for i in range(7):
            z=-.456+i*.021
            rib("Aleta fresada de radiador",z,s*.060,.014+.007*math.sin(.43*i),.025+.002*(i%2),.010,c["warm"] if i%3==0 else c["edge"])
        marks("Relé",(-.207,-.023),s*.091,s,c["edge"],c["iron"])
        for y,z in [(0.,-.36),(.06,-.319),(.072,-.151),(.023,.093)]:
            screw("Fixador escareado",s*.084,y,z,s,c["edge"])
        side("Persiana do suporte",[(.065,.002),(.110,-.053),(.153,-.057),(.172,-.004),(.145,.024),(.089,.028)],
             s*.024,s*.058,c["shell"],.004)
    loft("Batente traseiro amortecido",[(.147,0,-.002,.052,.044),(.174,0,-.005,.058,.066),
        (.197,0,-.013,.059,.069),(.207,0,-.011,.045,.059)],c["rubber"],.003)
    ring("Bobina axial seccionada",(0,.012,-.562),ring_profile(.151,.043,.022),c["iron"],sides=32)
    for i in range(4):
        z=-.541+i*.026
        ring("Anel de cobre do acelerador",(0,.012,z),ring_profile(.009,.049-.002*i,.036),
            c["warm"] if i%2==0 else c["edge"],sides=24)
    ring("Bocal: dupla borda cerâmica",(0,.012,-.616),ring_profile(.062,.065,.029),c["shell"],sides=32,squash=1.14)
    ring("Bocal: garganta metálica",(0,.012,-.616),ring_profile(.025,.045,.023),c["edge"],sides=32)
    ring("Bocal: cavidade iluminada",(0,.012,-.608),ring_profile(.017,.028,.017),c["energy"],sides=32)
    rail(c,-.061,.112,.052,True)
    return c


def rail(c,z,h,width,relay_spec=False):
    # Rings have actual negative space through the viewer's line of sight.
    ring("Arco ótico vazado",(0,h,z),ring_profile(.027,width*.71,width*.49),c["iron"],sides=16)
    ring("Contorno do visor",(0,h,z-.001),ring_profile(.004,width*.60,width*.53),c["edge"],sides=16)
    for s in (-1,1):
        side("Braço diagonal do visor",[(z-.021,h-.059),(z-.025,h-.028),(z+.013,h-.012),(z+.027,h-.047)],
             s*width*.31,s*width*.57,c["shell"],.0022)
    loft("Mira frontal baixa",[(-.481,0,.067,.019,.012),(-.456,0,.079,.015,.024),
        (-.444,0,.077,.010,.019)],c["iron"],.0017)
    loft("Ponto frontal óptico",[(-.454,0,.101,.004,.005),(-.446,0,.101,.004,.005)],c["energy"],.0006)


def zephyr():
    c = {
        "shell":paint("Cerâmica porcelana Zéfiro",(.55,.64,.68),.18,.39),
        "iron":paint("Grafite polido a seco",(.034,.056,.072),.56,.39),
        "edge":paint("Titânio polido claro",(.31,.40,.46),.76,.28),
        "warm":paint("Latão do isolador",(.26,.17,.08),.69,.38),
        "rubber":paint("Polímero texturizado",(.024,.034,.043),.09,.75),
        "mark":paint("Pintura azul ultramar",(.065,.13,.29),.21,.53),
        "energy":paint("Luz condensador Zéfiro",(.105,.80,1.),.07,.23,1.45),
        "amber":paint("Alerta coral",(.69,.13,.095),.24,.49),
    }
    loft("Longarina estrutural", [(-.427,0,.026,.042,.036),(-.356,0,.030,.053,.047),
        (-.22,0,.028,.058,.055),(-.107,0,.036,.061,.053),(.05,0,.036,.055,.052),
        (.118,0,.027,.049,.039),(.154,0,.014,.032,.028)],c["iron"],.0027)
    loft("Capa inclinada", [(-.39,0,.051,.036,.019),(-.27,0,.065,.049,.031),(-.19,0,.072,.051,.032),
        (-.083,0,.067,.060,.027),(.06,0,.061,.049,.030),(.107,0,.048,.038,.024)],c["shell"],.0034)
    loft("Cabo curto estriado", [(-.014,0,-.067,.028,.042),(.028,0,-.091,.033,.066),
        (.081,0,-.093,.028,.065),(.111,0,-.070,.025,.044)],c["rubber"],.003)
    loft("Protetor térmico bilateral", [(-.409,0,-.014,.031,.024),(-.343,0,-.029,.044,.031),(-.244,0,-.037,.051,.033),
        (-.159,0,-.030,.042,.026),(-.076,0,-.021,.033,.025)],c["rubber"],.0027)
    loft("Haste de empunhadura traseira", [(.077,0,.034,.040,.027),(.121,0,.018,.031,.034),
        (.185,0,.026,.023,.012),(.231,0,.017,.022,.014)],c["edge"],.003)
    for s in (-1,1):
        side("Painel diagonal cerâmico",[(-.348,.022),(-.318,.053),(-.248,.060),(-.201,.050),(-.165,.064),
            (-.066,.052),(-.022,.021),(-.096,-.016),(-.203,-.023),(-.299,-.008)],
            s*.052,s*.064,c["shell"],.0033)
        side("Canal lateral de alumínio",[(-.327,.009),(-.284,.034),(-.246,.037),(-.205,.030),(-.175,.037),
            (-.156,.022),(-.211,.009),(-.258,.012),(-.301,-.003)],s*.064,s*.066,c["iron"],.001)
        side("Fibra de leitura fracionada",[(-.308,.009),(-.273,.028),(-.225,.027),(-.205,.022),(-.223,.016),
            (-.27,.018),(-.301,.002)],s*.066,s*.067,c["energy"],.0004)
        side("Tampa de acesso ranhurada",[(-.147,.021),(-.117,.047),(-.064,.047),(-.040,.033),
            (-.064,.015),(-.119,.006)],s*.064,s*.069,c["mark"],.0018)
        side("Chanfro interno superior",[(-.31,.061),(-.241,.072),(-.207,.068),(-.262,.059)],
            s*.048,s*.062,c["edge"],.0014)
        side("Braço superior do esqueleto traseiro",[(.085,.029),(.151,.019),(.208,.037),(.218,.025),(.176,.010),
            (.118,.008)],s*.023,s*.036,c["shell"],.0025)
        side("Braço inferior do esqueleto traseiro",[(.086,.011),(.146,-.022),(.203,-.043),(.214,-.040),
            (.202,-.055),(.147,-.037),(.097,-.012)],s*.024,s*.037,c["edge"],.0025)
        side("Retentor dianteiro do condensador",[(-.505,.031),(-.486,.044),(-.449,.038),(-.435,.025),
            (-.450,-.028),(-.489,-.023),(-.505,-.009)],s*.024,s*.041,c["shell"],.0023)
        side("Dente recuado do condensador",[(-.497,.022),(-.482,.031),(-.458,.028),(-.468,-.013),
            (-.489,-.013)],s*.040,s*.045,c["iron"],.0011)
        side("Inserto de identificação coral",[(.102,.021),(.120,.024),(.113,.015),(.100,.011)],
            s*.035,s*.037,c["amber"],.00055)
        for i in range(5):
            z=-.403+.012*i
            rib("Fresagem de alumínio",z,s*.036,.009,.016,.007,c["edge"])
        marks("Zéfiro",(-.156,-.029),s*.057,s,c["edge"],c["iron"])
        for y,z in [(0.,-.321),(.049,-.214),(.024,-.046),(-.007,.161)]:
            screw("Fixador niquelado",s*(.066 if z<0 else .041),y,z,s,c["edge"],.0044)
    loft("Almofada traseira",[(.177,0,-.007,.038,.045),(.209,0,-.007,.046,.054),
                            (.232,0,-.007,.045,.061),(.241,0,-.010,.032,.050)],c["rubber"],.003)
    ring("Condutor longitudinal",(0,.015,-.498),ring_profile(.168,.029,.016),c["edge"],sides=28)
    for i in range(3):
        ring("Segmento do condensador",(0,.015,-.464+i*.019),ring_profile(.008,.036,.026),c["iron"],sides=24)
    ring("Frente cerâmica com boca vazada",(0,.015,-.505),ring_profile(.048,.029,.016),c["iron"],sides=32)
    ring("Garganta do pulso",(0,.015,-.505),ring_profile(.031,.022,.012),c["edge"],sides=28)
    ring("Garganta iluminada recuada",(0,.015,-.497),ring_profile(.018,.018,.010),c["energy"],sides=32)
    rail(c,-.079,.105,.040)
    return c


def cell(c, model):
    # Sacável desde o cursor de recarga, no volume já acompanhado pela mão.
    broad=model=="relay"
    w=.052 if broad else .039
    y=-.140 if broad else -.144
    z=-.102 if broad else -.103
    h=.087 if broad else .075
    loft("Cassete do condensador",[(z-.069,0,y+.01,w*.84,h*.79),(z-.031,0,y,w,h),
        (z+.019,0,y-.012,w*.92,h),(z+.049,0,y-.009,w*.73,h*.81)],c["iron"],.0027)
    loft("Sapato removível da célula",[(z-.052,0,y-h,w*.88,.021),(z-.018,0,y-h-.008,w*1.1,.027),
        (z+.031,0,y-h-.009,w,.022),(z+.061,0,y-h+.001,w*.77,.019)],c["rubber"],.0029)
    for s in (-1,1):
        side("Laterais da célula",[(z-.055,y+.027),(z-.038,y+.054),(z+.036,y+.045),(z+.044,y-.020),
            (z+.007,y-.049),(z-.033,y-.046)],s*w*.82,s*w*1.05,c["shell"],.002)
        for i in range(3):
            zz=z-.031+i*.025
            side("Cátodos de indicação",[(zz,y-.014),(zz+.009,y-.015),(zz+.004,y+.025),(zz-.005,y+.027)],
                 s*w*1.051,s*w*1.082,c["energy"],.001)


for name, fn in [("relay",relay),("zephyr",zephyr)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    colors=fn()
    core=prepare(list(bpy.context.scene.objects),name.capitalize()+" custom shell")
    body_count=export(core,name+"_atelier.glb")
    ids={o.name for o in bpy.context.scene.objects}
    cell(colors,name)
    capsule=prepare(renderables_since(ids),name.capitalize()+" detachable cell")
    cell_count=export(capsule,name+"_atelier_cell.glb")
    print(f"NOVA Atelier {name}: {body_count} + {cell_count} triangulated faces")
