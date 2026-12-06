"""Editáveis do Meridiano R7 e da Caldeira M6: modelagem visual fictícia, Blender.

Blender --background --python tools/blender/build_long_aurora.py -- --weapon both
Use --output <dir>, --source <dir> para salvar os .blend das peças e
--compare <dir-com-glb-antigo> --renders <dir> para os pares na mesma câmera.
Os GLBs de corpo e carregador mantêm +Y frontal Blender = -Z frontal Godot.
"""
import argparse
import math
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import nova_bpy as nb

ROOT = Path(__file__).resolve().parents[2]
PALETTE = {
    "ice": ("Ceramica_Gelo", "CAD5D9", 0.02, .35),
    "ice_alt": ("Ceramica_CinzaPolar", "879BA6", .06, .46),
    "navy": ("Grafite_Naval", "25374B", .43, .43),
    "black": ("Grafite_Basalto", "121A26", .26, .48),
    "steel": ("Titanio_Pardo", "73848D", .72, .33),
    "rubber": ("Elastomero_Escuro", "151B22", .03, .71),
    "red": ("Esmalte_Carmim", "9C2333", .13, .37),
    "black_glass": ("Vidro_Optico_Azul", "204459", .16, .20),
    "cyan": ("Indicador_Gelo", "54CEEA", .18, .24),
    "warm": ("Indicador_Ambar", "F78D57", .17, .34),
    "mark": ("Inscricao_Cinza", "AFC1CB", .12, .41),
}
MATS = {}
STATIC = []
MAGAZINE = []
PARTS = STATIC


def srgb(code):
    sr = [int(code[c:c+2], 16)/255.0 for c in (0, 2, 4)]
    return tuple(v/12.92 if v < .04045 else ((v+.055)/1.055)**2.4 for v in sr)


def materials():
    MATS.clear()
    for key, (name, code, metallic, roughness) in PALETTE.items():
        color = srgb(code)
        material = bpy.data.materials.new(name)
        material.diffuse_color = (*color, 1)
        material.use_nodes = True
        shader = material.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = (*color, 1)
        shader.inputs["Metallic"].default_value = metallic
        shader.inputs["Roughness"].default_value = roughness
        if key in ("cyan", "warm"):
            shader.inputs["Emission Color"].default_value = (*color, 1)
            shader.inputs["Emission Strength"].default_value = .42
        MATS[key] = material


def paint(obj, material):
    obj.data.materials.append(MATS[material])
    PARTS.append(obj)
    return obj


def mesh(name, vertices, faces, material, bevel=0.0, segments=2):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    data.update()
    bm=bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    if bevel:
        nb.add_bevel(obj, bevel, segments)
    return paint(obj, material)


def block(name, size, loc, material, edge=.003, rotation=(0,0,0)):
    return paint(nb.box(name, size, loc, rotation, edge, 2), material)


def pin(name, radius, depth, pos, material, axis="y", sides=12, edge=.001):
    rotation = (90, 0, 0) if axis=="y" else ((0, 90, 0) if axis=="x" else (0,0,0))
    return paint(nb.cylinder(name, radius, depth, pos, rotation, sides, edge, 2), material)


def tube(name, center, length, outer, inner, material, axis="y", sides=20, edge=.0012):
    cx, cy, cz = center
    verts = []
    for depth, radius in [(-length/2,outer),(length/2,outer),(length/2,inner),(-length/2,inner)]:
        for i in range(sides):
            a = 2 * math.pi * i / sides
            x, z = radius * math.cos(a), radius * math.sin(a)
            verts.append((cx+x,cy+depth,cz+z) if axis=="y" else (cx+depth,cy+x,cz+z))
    faces=[]
    for row in range(4):
        for i in range(sides):
            j=(i+1)%sides
            nxt=(row+1)%4
            faces.append((row*sides+i, row*sides+j, nxt*sides+j, nxt*sides+i))
    return mesh(name, verts, faces, material, edge)


def plate(name, outline, x, width, material, edge=.004):
    # Painéis com recorte próprio e chanfro nas arestas; outline em (Y,Z).
    n = len(outline)
    v = [(x + w*width/2, y,z) for w in (-1,1) for y,z in outline]
    f = [tuple(range(n-1,-1,-1)), tuple(n+i for i in range(n))]
    f.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    return mesh(name,v,f,material,edge)


def loft(name, sections, material, edge=.0025, sides=2):
    # Seções de encaixe com cantos cortados. Os trilhos mudam de largura e
    # inclinação entre cada seção, em lugar de caixa repetida.
    v=[]
    for y,w,lo,hi,d in sections:
        v.extend([(a,y,z) for a,z in [
            (-w,lo+d),(-w+d,lo),(w-d,lo),(w,lo+d),
            (w,hi-d),(w-d,hi),(-w+d,hi),(-w,hi-d)]])
    n=8
    f=[tuple(reversed(range(n)))]
    for row in range(len(sections)-1):
        for i in range(n):
            k=(i+1)%n
            f.append((n*row+i,n*row+k,n*(row+1)+k,n*(row+1)+i))
    f.append(tuple((len(sections)-1)*n+i for i in range(n)))
    return mesh(name,v,f,material,edge,sides)


def label(name, code, pos, size=.019, material="mark", side=1):
    curve=bpy.data.curves.new(name, type="FONT")
    curve.body=code
    curve.size=size
    curve.space_character=1.1
    curve.extrude=.00011
    obj=bpy.data.objects.new(name,curve)
    bpy.context.scene.collection.objects.link(obj)
    obj.location=pos
    obj.rotation_euler=(math.pi/2,0,math.pi/2*side)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.convert(target="MESH")
    return paint(bpy.context.object,material)


def line(name, a, b, radius, material, sides=8):
    aa,bb=Vector(a),Vector(b)
    obj=nb.cylinder(name,radius,(bb-aa).length,(aa+bb)*.5,sides=sides,bevel=radius*.15)
    obj.rotation_euler=(bb-aa).to_track_quat("Z","Y").to_euler()
    return paint(obj,material)


def torque_heads(side, locs, prefix):
    for i,(y,z,x) in enumerate(locs):
        pin(f"{prefix}_parafuso_{side}_{i}",.0036,.0028,(side*x,y,z),"steel","x",8,.00035)
        plate(f"{prefix}_miolo_{side}_{i}",[(y-.0016,z-.00035),(y+.0016,z-.00035),(y+.0016,z+.00035),(y-.0016,z+.00035)],side*(x+.00145),.00045,"black",.00010)


def vent_cuts(panel, side, y_list, z, w, h):
    for i,y in enumerate(y_list):
        cutter=nb.box(f"ventana_{side}_{i}",(.10,w,h),(side*.05,y,z),rotation=(-19,0,0),bevel=.0012)
        nb.cut(panel,cutter)
        block(f"tela_laminar_{side}_{i}",(.005,w*.94,h*.96),(side*.035,y,z),"black",.0015,(-19,0,0))
        block(f"grelha_{side}_{i}",(.002,w*.85,.002),(side*.039,y,z-.004),"steel",.0004,(-19,0,0))


def hand_grip(heavy=False):
    width=.025 if heavy else .021
    loft("Empunhadura ergonomica", [
        (-.073,width*.74,-.145,-.124,.005),(-.058,width,-.153,-.062,.007),
        (-.036,width,-.156,-.040,.006),(.008,width*.94,-.143,-.026,.005),
        (.037,width*.82,-.090,-.021,.005)],"rubber",.0033,3)
    for i in range(5):
        z=-.132 + .016*i
        y=-.068 + .007*i
        block("Sulco de aderencia "+str(i),(.035,.010,.004),(0,y,z),"black",.0009,(-3,0,0))
    guard = [(-.009,-.041),(.104,-.043),(.117,-.058),(.113,-.113),(.096,-.122),
             (.032,-.122),(.019,-.113),(.090,-.109),(.099,-.098),(.101,-.062),(.085,-.054),(-.011,-.054)]
    plate("Arco de protecao esculpido",guard,0,.021,"steel",.0025)
    plate("Detalhe interno do punho",[(.046,-.054),(.060,-.061),(.054,-.078),(.046,-.085),(.041,-.083),(.047,-.070)],0,.009,"black",.0013)


def stock(rifle=True):
    back = -.235 if rifle else -.173
    loft("Trilho de coronha",[(back,.022,-.026,.024,.005),(back+.036,.024,-.018,.035,.006),(-.057,.026,-.018,.036,.006)],"navy",.003)
    plate("Estribo triangular coronha",[(back+.008,-.061),(back+.017,-.076),(-.068,-.028),
                                       (-.071,-.012),(back+.065,-.028),(back+.028,-.055)],0,.037,"black",.004)
    loft("Ombreira texturizada", [(back-.003,.026,-.080,.047,.007),
                                  (back+.018,.032,-.078,.052,.009),
                                  (back+.026,.031,-.072,.046,.007)],"rubber",.0036,3)
    loft("Ombreira carenagem", [(back+.023,.033,-.070,.046,.007),
                               (back+.040,.033,-.059,.041,.006),
                               (back+.074,.024,-.031,.043,.006)],"ice_alt" if not rifle else "ice",.0038,2)
    loft("Apoio de bochecha", [(back+.047,.028,.026,.050,.006),
                              (back+.068,.031,.029,.056,.006),(-.074,.029,.027,.053,.006)],"black",.0031)


def optic_shell(heavy):
    if not heavy:
        for part,y,length,outer,inner,col in [
            ("Ocular serrilhada",.037,.033,.026,.016,"black"),
            ("Tubo da luneta",.126,.157,.018,.013,"navy"),
            ("Colar graduado",.095,.022,.023,.012,"steel"),
            ("Porta objetiva cônica",.196,.031,.025,.017,"navy"),
            ("Bisel frontal",.219,.025,.029,.021,"black"),
            ("Filete rubro óptico",.233,.0038,.030,.020,"red"),
        ]:
            tube(part,(0,y,.112),length,outer,inner,col,sides=28)
        for y in (.036,.047,.205,.219):
            tube("Aro direito luminoso",(0,y,.112),.0017,.0215,.0185,"black_glass",sides=24,edge=.0004)
        for y in (.066,.148):
            block("Pé hemisferico luneta",(.034,.022,.022),(0,y,.088),"navy",.004)
        pin("Dial de luz",.009,.012,(0,.112,.139),"black","z",16,.0011)
        pin("Dial lateral de mira",.009,.007,(.022,.112,.112),"steel","x",12,.001)
        block("Insígnia óptica",(.004,.032,.003),(.017,.149,.117),"mark",.0007)
    else:
        # Janela realmente aberta; câmera e a mira continuam centradas no ponto virtual.
        shroud=[(.027,.103),(.015,.137),(.027,.148),(.103,.150),(.122,.134),(.112,.104),(.092,.095),(.043,.095)]
        optic=plate("Capacete da mira prismática",shroud,0,.071,"navy",.0038)
        cutter=nb.box("vazio_linha_de_olhada",(.047,.132,.041),(0,.070,.119),bevel=.004)
        nb.cut(optic,cutter)
        loft("Suporte prismático",[(.026,.032,.075,.099,.004),(.050,.039,.078,.101,.004),(.126,.029,.077,.097,.004)],"black",.002)
        for side in (-1,1):
            block("Parafuso visada "+str(side),(.006,.029,.006),(side*.030,.065,.135),"red",.0012)
            block("Ponteiro de borda "+str(side),(.003,.043,.004),(side*.0245,.070,.109),"cyan",.0008)


def meridian():
    stock(True)
    hand_grip()
    loft("Estrutura usinada Meridiano",[
        (-.101,.028,-.042,.051,.008),(-.072,.040,-.054,.063,.011),
        (.14,.039,-.057,.072,.011),(.219,.033,-.045,.069,.009),
        (.264,.028,-.039,.062,.008)],"navy",.0032,3)
    loft("Tampa superior cônica",[
        (-.100,.022,.043,.064,.005),(-.048,.040,.034,.079,.008),
        (.151,.036,.036,.083,.008),(.219,.031,.030,.078,.007),
        (.285,.024,.027,.064,.006)],"ice",.0045,3)
    for side in (-1,1):
        outline=[(-.088,.026),(-.057,.059),(.082,.056),(.118,.040),(.194,.040),(.225,.017),
                 (.203,-.041),(.110,-.049),(.074,-.038),(-.059,-.038)]
        plate("Ombro superior Meridiano "+str(side),outline,side*.039,.016,"ice_alt",.0040)
        plate("Nervura branca esculpida "+str(side),[(-.077,.067),(.069,.067),(.111,.051),(.072,.034),(-.044,.036)],side*.041,.017,"ice",.004)
        plate("Portinhola escura angular "+str(side),[(.072,.014),(.107,.032),(.194,.027),(.216,.006),(.174,-.028),(.104,-.026)],side*.047,.006,"black",.0018)
        plate("Sinal vermelho Meridiano "+str(side),[(-.037,.026),(.087,.024),(.103,.016),(.091,.010),(-.023,.012)],side*.048,.003,"red",.0015)
        torque_heads(side,[(-.044,-.024,.046),(.127,-.016,.050),(.181,.012,.051)],"R7")
        label("Marca externa R7", "R7 / AURORA",(side*.0505,-.056 if side==1 else .074,-.012),.012,side=side)
        block("Sinal de linha discreto R7",(.0026,.017,.0036),(side*.0507,.202,.002),"cyan",.00055)
    loft("Encaixe compartimento R7",[(.110,.025,-.061,-.035,.004),(.132,.029,-.072,-.037,.004),
        (.247,.027,-.074,-.037,.004),(.256,.020,-.051,-.033,.003)],"steel",.0028)

    loft("Capa longitudinal ventilada",[(.239,.030,-.035,.052,.007),(.277,.036,-.047,.054,.009),
        (.377,.034,-.043,.044,.008),(.543,.029,-.033,.037,.007),(.622,.021,-.024,.027,.006)],"navy",.0039,3)
    for side in (-1,1):
        panel=plate("Longarina branca ventilada "+str(side),[(.278,.045),(.340,.055),(.524,.049),
            (.622,.026),(.628,.005),(.541,-.035),(.366,-.044),(.272,-.028)],side*.033,.018,"ice",.0037)
        vent_cuts(panel,side,[.350,.395,.440,.485,.530],.009,.028,.016)
        plate("Nervura vermelha R7 longa "+str(side),[(.278,-.035),(.400,-.036),(.430,-.028),(.393,-.021),(.288,-.023)],side*.042,.005,"red",.0019)
        plate("Pega dianteira conformada "+str(side),[(.320,-.022),(.421,-.031),(.471,-.028),(.443,-.054),(.347,-.057)],side*.024,.028,"rubber",.0036)
    for i in range(9):
        block("Trilho indexado R7 "+str(i),(.030,.012,.008),(0,.254+i*.034,.056-i*.0029),"steel",.0014)
    pin("Tubulação de pulso principal",.013,.320,(0,.721,.013),"steel",sides=16,edge=.0018)
    for i,y in enumerate((.622,.702,.744,.826)):
        tube("Anel de retenção R7 "+str(i),(0,y,.013),.024,.019 if i<3 else .017,.013,"black",sides=16)
    loft("Bocal cerâmico arrefecido",[(.829,.017,-.005,.032,.005),(.866,.024,-.013,.039,.007),
        (.927,.026,-.013,.039,.008),(.957,.019,-.007,.033,.006)],"navy",.0035)
    tube("Abertura frontal R7",(0,.957,.013),.009,.016,.009,"steel",sides=16,edge=.0008)
    for side in (-1,1):
        for i,y in enumerate((.885,.909,.932)):
            block("Interior ranura R7 "+str(i),(.002,.014,.010),(side*.0255,y,.012),"black",.0013)
    optic_shell(False)


def caldera():
    stock(False)
    hand_grip(True)
    loft("Estrutura maciça Caldeira",[
        (-.116,.036,-.051,.047,.009),(-.068,.061,-.065,.063,.014),
        (.106,.062,-.066,.077,.014),(.196,.071,-.050,.071,.015),
        (.320,.076,-.055,.074,.015),(.389,.064,-.053,.067,.013)],"navy",.0042,3)
    loft("Capô facetado cerâmico M6", [(-.104,.035,.028,.061,.007),(-.056,.060,.037,.082,.012),
        (.133,.064,.040,.087,.012),(.247,.071,.033,.088,.013),(.343,.070,.029,.082,.012),
        (.394,.061,.022,.067,.009)],"ice",.005,3)
    for side in (-1,1):
        shoulder=[(-.073,.035),(-.042,.074),(.089,.070),(.124,.051),(.218,.047),(.246,.014),(.208,-.045),(.110,-.051),(-.058,-.043)]
        plate("Escudo principal M6 "+str(side),shoulder,side*.058,.022,"ice",.005)
        plate("Colete diagonal aço "+str(side),[(.070,.057),(.126,.052),(.157,.021),
             (.191,-.009),(.171,-.024),(.109,-.005)],side*.070,.013,"steel",.004)
        plate("Faixa carmim M6 "+str(side),[(-.067,.028),(.005,.027),(.037,.013),(.027,.007),(-.055,.013)],side*.073,.004,"red",.0020)
        plate("Monitor angular Caldeira "+str(side),[(-.041,-.009),(.077,-.006),(.089,-.019),(.062,-.038),(-.051,-.034)],side*.070,.007,"black",.0023)
        for i,y in enumerate((-.027,-.004,.019,.042)):
            block("Indicador carga "+str(i),(.0026,.013,.004),(side*.074,y,-.020),"warm" if i==3 else "cyan",.0007)
        torque_heads(side,[(-.035,.045,.070),(.178,.036,.068),(.097,-.037,.070)],"M6")
        label("Marca fabricante M6", "M6",(side*.070,.040 if side==1 else .088,.040),.017,side=side)
    loft("Colar cônico alimentação",[(.093,.029,-.054,-.032,.004),(.125,.039,-.084,-.042,.006),
        (.235,.041,-.083,-.041,.006),(.264,.027,-.052,-.036,.004)],"steel",.0034)
    loft("Alça de apoio canhão",[(.311,.037,-.074,-.037,.007),(.351,.044,-.088,-.030,.008),
        (.427,.043,-.076,-.029,.009),(.468,.032,-.051,-.026,.006)],"rubber",.004)
    for side in (-1,1):
        shield=plate("Escudo térmico bifurcado "+str(side),[(.212,.052),(.275,.075),(.382,.068),
            (.485,.036),(.482,.009),(.420,-.031),(.248,-.041),(.221,-.021)],side*.071,.021,"ice_alt",.0046)
        for i,y in enumerate((.270,.301,.332,.363,.394,.425)):
            cutter=nb.box(f"Canal termico {side} {i}",(.13,.011,.050),(side*.062,y,.021),rotation=(34,0,0),bevel=.001)
            nb.cut(shield,cutter)
            block(f"Rebaixo escuro {side} {i}",(.005,.009,.040),(side*.062,y,.021),"black",.0013,(34,0,0))
        plate("Orla térmica rubra "+str(side),[(.235,-.034),(.327,-.036),(.373,-.025),(.343,-.017),(.249,-.018)],side*.081,.005,"red",.002)
        for i,y in enumerate((.336,.362,.387,.413)):
            block("Lâmina radiador "+str(i),(.025,.008,.010),(side*.062,y,.077),"steel",.0016,(-19,0,0))
    # Conjunto dianteiro ficcional: câmaras visualmente separadas e a boca
    # central alinhada com o marcador de efeito, sem componentes funcionais.
    tube("Alavanca anel frontal",(0,.478,.014),.036,.072,.051,"navy",sides=24)
    tube("Aro rebaixado motor",(0,.499,.014),.012,.069,.051,"steel",sides=24)
    for i in range(5):
        a=2*math.pi*i/5 + math.pi/2
        x,z=.038*math.cos(a),.015+.038*math.sin(a)
        pin("Difusor circular "+str(i),.014,.169,(x,.573,z),"steel",sides=14,edge=.0018)
        tube("Câmara longitudinal aberta "+str(i),(x,.670,z),.058,.0155,.0075,"black",sides=16)
        tube("Fenda do difusor "+str(i),(x,.690,z),.005,.017,.015,"steel",sides=16,edge=.0005)
        tube("Anel cerâmico radiador "+str(i),(x,.544,z),.017,.017,.014,"ice_alt",sides=16)
    tube("Anel frontal estrutural",(0,.703,.014),.025,.065,.051,"navy",sides=30,edge=.0021)
    tube("Bisel frontal vermelho",(0,.716,.014),.006,.064,.053,"red",sides=30,edge=.0008)
    tube("Emissor central da torre",(0,.715,.012),.022,.014,.008,"steel",sides=14,edge=.0010)
    for i in range(3):
        a=2*math.pi*i/3
        x,z=.059*math.cos(a),.014+.059*math.sin(a)
        pin("Rebite frontal "+str(i),.0042,.004,(x,.716,z),"black","y",9,.00055)
    optic_shell(True)


def magazine_heavy():
    center=(0,.178,-.110)
    pin("Casco facetado do tambor",.058,.094,center,"navy","x",16,.0055)
    pin("Coroa inferior de amortecimento",.050,.108,(0,.179,-.116),"black","x",18,.0042)
    for side in (-1,1):
        tube("Borda aliviada " + str(side),(side*.052,.178,-.110),.009,.054,.041,"steel","x",sides=24)
        pin("Tampa de tambor cerâmica " + str(side),.042,.009,(side*.056,.178,-.110),"ice_alt","x",18,.0043)
        pin("Centro circular rebaixado " + str(side),.026,.012,(side*.061,.178,-.110),"navy","x",20,.003)
        tube("Retenção rubra " + str(side),(side*.069,.178,-.110),.0023,.025,.018,"red","x",sides=20,edge=.0005)
        for i in range(6):
            a=i*math.pi/3
            y=.178+.034*math.cos(a)
            z=-.110+.034*math.sin(a)
            pin("Parafuso tambor " + str(side) + str(i),.0026,.0018,(side*.061,y,z),"black","x",7,.0003)
    block("Trava externa tambor",(.061,.030,.013),(0,.204,-.053),"red",.0041)


def magazine_rifle():
    outline=[(.126,-.058),(.215,-.054),(.231,-.073),(.210,-.119),
             (.182,-.162),(.132,-.166),(.103,-.146),(.100,-.131)]
    plate("Cartucho curvo de precisão",outline,0,.047,"navy",.0056)
    plate("Sapata borracha ajustada",[(.104,-.140),(.132,-.155),(.192,-.147),(.185,-.162),
                                     (.131,-.174),(.107,-.160)],0,.052,"black",.0048)
    for side in (-1,1):
        plate("Capa lateral cartucho R7 "+str(side),[(.124,-.070),(.203,-.066),(.215,-.080),
            (.177,-.145),(.129,-.152),(.110,-.137)],side*.024,.005,"ice_alt",.0034)
        for y,z in ((.129,-.092),(.140,-.110),(.150,-.129)):
            block("Nervo de pega curva",(.004,.013,.038),(side*.028,y,z),"black",.0015,(21,0,0))
        plate("Trava pintada cartucho R7 "+str(side),[(.116,-.140),(.159,-.142),(.162,-.151),(.117,-.152)],side*.026,.006,"red",.0024)


def prep_normals():
    for obj in STATIC+MAGAZINE:
        nb.apply_modifiers(obj)
        # O programa guarda cada componente como peça separada editável,
        # mas UV rejeita projeção inválida e mantém textura local coerente.
        bpy.ops.object.select_all(action="DESELECT")
        nb.finish(obj,smooth_angle=36)
    nb.delete_cutters()


def export_packed(name, originals, pivot, path):
    duplicates=[]
    for original in originals:
        ob=original.copy()
        ob.data=original.data.copy()
        bpy.context.scene.collection.objects.link(ob)
        duplicates.append(ob)
    joined=nb.join(name, duplicates)
    if pivot:
        bpy.context.scene.cursor.location=pivot
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    joined.location=(0,0,0)
    # Mesmo arquivo de jogo para Android/FPS/TPS. A fonte editável mantém
    # chanfros completos; eliminamos somente densidade excessiva no GLB.
    triangles=nb.triangles(joined)
    budget=12100 if name in ("meridian","caldera") else 2800
    if triangles > budget:
        reduction=joined.modifiers.new("Densidade móvel", "DECIMATE")
        reduction.ratio=float(budget)/triangles
        nb.apply_modifiers(joined)
    path.parent.mkdir(parents=True,exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB",
                              use_selection=True, export_yup=True, export_apply=True)
    report=nb.triangles(joined)
    bpy.data.objects.remove(joined,do_unlink=True)
    return report


def add_light(name, energy, size, pos, tint):
    data=bpy.data.lights.new(name,type="AREA")
    data.energy=energy
    data.shape="DISK"
    data.size=size
    data.color=tint
    ob=bpy.data.objects.new(name,data)
    bpy.context.scene.collection.objects.link(ob)
    ob.location=pos
    ob.rotation_euler=(-Vector(pos)).to_track_quat("-Z","Y").to_euler()


def setup_render(weapon):
    scene=bpy.context.scene
    center=.31 if weapon=="meridian" else .26
    camera=bpy.data.cameras.new("MESMA CÂMERA")
    ob=bpy.data.objects.new("MESMA CÂMERA",camera)
    scene.collection.objects.link(ob)
    ob.location=(1.78,-.97,.78)
    ob.rotation_euler=(Vector((0,center,.00))-ob.location).to_track_quat("-Z","Y").to_euler()
    scene.camera=ob
    camera.type="ORTHO"
    camera.ortho_scale=1.35 if weapon=="meridian" else 1.09
    add_light("grande recorte branco", 360, 1.70, (1.4,.52,1.75), (0.99,0.94,0.86))
    add_light("luz de recorte", 275, 1.14, (-1.15,.07,.80), (0.77,0.87,1.0))
    add_light("rebatedor azulado", 121, 1.18, (.94,-.82,.13), (0.76,0.86,1.0))
    add_light("limite do perfil", 210, 1.28, (.3,.92,-.69), (0.65,0.72,0.91))
    scene.world=bpy.data.worlds.new("Fundo petróleo")
    scene.world.use_nodes=True
    bg=scene.world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value=(.035,.046,.065,1)
    bg.inputs[1].default_value=.42
    scene.render.engine="CYCLES"
    scene.cycles.samples=24
    scene.cycles.use_denoising=False
    scene.render.resolution_x=1200
    scene.render.resolution_y=738
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format="PNG"
    scene.view_settings.view_transform="AgX"
    scene.view_settings.look="AgX - Medium High Contrast"


def render_one(weapon, path, imported, magazine=None, pivot=None):
    nb.reset()
    bpy.ops.import_scene.gltf(filepath=str(imported))
    if magazine and pivot:
        before=set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(magazine))
        for obj in set(bpy.context.scene.objects)-before:
            if obj.parent is None:
                obj.location+=Vector(pivot)
    setup_render(weapon)
    path.parent.mkdir(parents=True,exist_ok=True)
    bpy.context.scene.render.filepath=str(path)
    bpy.ops.render.render(write_still=True)


def build(weapon, options):
    global PARTS
    nb.reset()
    STATIC.clear()
    MAGAZINE.clear()
    materials()
    PARTS=STATIC
    if weapon=="meridian":
        meridian()
        pivot=(0,.175,-.078)
        PARTS=MAGAZINE
        magazine_rifle()
    else:
        caldera()
        pivot=(0,.178,-.107)
        PARTS=MAGAZINE
        magazine_heavy()
    prep_normals()
    if options.source:
        options.source.mkdir(parents=True,exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(options.source/f"nova_{weapon}_editavel.blend"), compress=True)
    body_tri=export_packed(weapon,STATIC,None,options.output/f"{weapon}.glb")
    magazine_tri=export_packed(f"{weapon}_magazine",MAGAZINE,pivot,options.output/f"{weapon}_magazine.glb")
    print(f"NOVA_EXPORT {weapon} body={body_tri} magazine={magazine_tri} pivot={nb.godot_position(pivot)}",flush=True)
    if options.renders:
        render_one(weapon,options.renders/f"{weapon}_depois.png",options.output/f"{weapon}.glb",
                   options.output/f"{weapon}_magazine.glb",pivot)
        if options.compare:
            render_one(weapon,options.renders/f"{weapon}_antes.png",options.compare/f"{weapon}.glb")


if __name__=="__main__":
    args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    parser=argparse.ArgumentParser()
    parser.add_argument("--weapon",choices=["meridian","caldera","both"],default="both")
    parser.add_argument("--output",type=Path,default=ROOT/"assets/models/weapons/aurora")
    parser.add_argument("--source",type=Path)
    parser.add_argument("--compare",type=Path)
    parser.add_argument("--renders",type=Path)
    cfg=parser.parse_args(args)
    for weapon in ("meridian","caldera") if cfg.weapon=="both" else (cfg.weapon,):
        build(weapon,cfg)
