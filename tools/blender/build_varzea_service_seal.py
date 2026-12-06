"""Original NOVA service-wall module. External Poly Haven CC0 maps are applied in Godot.
Optional studio preview takes the downloaded source directory; project GLB carries only geometry/trim.
Usage: blender -b -t 4 --python this.py -- output.glb source-directory [preview.png]
"""
from pathlib import Path
import math
import sys
import bpy
from mathutils import Vector

raw = sys.argv[sys.argv.index("--") + 1:]
out, source = map(Path, raw[:2])
preview = Path(raw[2]) if len(raw) > 2 else None
bpy.ops.wm.read_factory_settings(use_empty=True)

def material(name, color, rough, metallic=0.0, emission=0.0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metallic
    if emission:
        p.inputs["Emission Color"].default_value = (*color, 1)
        p.inputs["Emission Strength"].default_value = emission
    return m

rim = material("Escura estrutural", (.045, .060, .071), .49, .68)
trim = material("Titânio queimado", (.19, .225, .235), .38, .74)
gasket = material("Isolador denso", (.019, .025, .028), .79)
skin = material("VarzeaSteelSkin", (.19, .28, .30), .61, .41)
amber = material("Led âmbar restrito", (.85, .34, .065), .38, 0., 1.55)
cyan = material("Led ciano restrito", (.032, .51, .47), .42, 0., 1.2)

def bevel(obj, width=.018):
    if width:
        m=obj.modifiers.new("Perfil usinado","BEVEL")
        m.width=width
        m.segments=2
        m.limit_method="ANGLE"
        m.angle_limit=.45
        m.affect="EDGES"
        m.harden_normals=True
    obj.modifiers.new("Normais ponderadas","WEIGHTED_NORMAL")
    bpy.context.view_layer.objects.active=obj

def panel(name, shape, front, depth, front_mat, side_mat, width=.018):
    """Describe shape in X/Z; face with smaller Y faces corridor."""
    n=len(shape)
    v=[(x,y,z) for y in (front, front+depth) for x,z in shape]
    f=[tuple(range(n)),tuple(reversed(range(n,n*2)))]
    f.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(v,[],f);mesh.update()
    o=bpy.data.objects.new(name,mesh);bpy.context.scene.collection.objects.link(o)
    mesh.materials.append(front_mat)
    if side_mat != front_mat:
        mesh.materials.append(side_mat)
    uv=mesh.uv_layers.new(name="UV 2m por textura")
    for p in mesh.polygons:
        if p.index and side_mat != front_mat: p.material_index=1
        for i in p.loop_indices:
            c=mesh.vertices[mesh.loops[i].vertex_index].co
            uv.data[i].uv=((c.x+1.13)*.5,(c.z+.12)*.5)
    bevel(o,width)
    return o

def cube(name, x,y,z, w,d,h, ma, width=.012):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x,y,z))
    o=bpy.context.object;o.name=name
    o.dimensions=(w,d,h);bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(ma);bevel(o,width)
    return o

def octagon(x0,x1,z0,z1,c):
    return [(x0+c,z0),(x1-c,z0),(x1,z0+c),(x1,z1-c),(x1-c,z1),(x0+c,z1),(x0,z1-c),(x0,z0+c)]

panel("Perfil externo 2.26m",octagon(-1.13,1.13,0,2.72,.17),-.165,.355,rim,rim,.035)
panel("Junta de compressão",octagon(-.925,.925,.15,2.56,.105),-.192,.042,gasket,gasket,.016)
panel("Chapa curva E", [(-.82,.25),(-.075,.25),(.10,.40),(.10,1.22),(-.065,1.38),(-.065,2.45),(-.73,2.45),(-.82,2.32)],-.225,.045,skin,trim,.021)
panel("Chapa curva D", [(.105,.25),(.735,.25),(.82,.36),(.82,2.27),(.66,2.45),(.052,2.45),(.052,1.48),(.235,1.27),(.235,.49)],-.227,.048,skin,trim,.021)
panel("Bolso do leitor",octagon(-.31,.37,.98,1.43,.08),-.288,.12,rim,trim,.025)
panel("Placa do leitor",octagon(-.21,.20,1.07,1.34,.04),-.324,.057,gasket,trim,.018)
for k,x in enumerate([-.134,-.037,.06]): cube(f"Estado {k+1}",x,-.359,1.221,.043,.023,.012,cyan if k==0 else amber,.005)
for side in [-1,1]:
    for n,z in enumerate([.49,2.18]):
        x=side*.984
        cube(f"Grampo {side:+} {n}",x,-.216,z,.138,.155,.15,trim,.025)
for k in range(6):
    cube(f"Aleta superior {k+1}",-.37+k*.15,-.242,2.601,.104,.105,.028,trim,.011)
for side in [-1,1]:
    cube(f"Canal lateral {side:+}",side*1.022,-.174,1.32,.037,.062,1.25,gasket,.012)
for k in range(3):
    cube(f"Barra de serviço {k+1}",.54,-.250,.58+k*.102,.29,.04,.03,rim,.012)
for ob in bpy.context.scene.objects:
    if ob.type == "MESH":
        for face in ob.data.polygons: face.use_smooth=False

# One immutable mesh, batched by palette rather than one draw per accent.
parts=[o for o in bpy.context.scene.objects if o.type=="MESH"]
for ob in parts:
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active=ob
    for mod in tuple(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.ops.object.select_all(action="DESELECT")
for ob in parts: ob.select_set(True)
bpy.context.view_layer.objects.active=parts[0]
bpy.ops.object.join()
bpy.context.object.name="ModuloManutencaoVarzea"
bpy.context.view_layer.update()
out.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(out.resolve()),export_format="GLB",
                        export_apply=True,export_texcoords=True,export_normals=True)

if preview and all((source/(n+".jpg")).exists() for n in ("albedo","normal","orm")):
    nodes=skin.node_tree.nodes;links=skin.node_tree.links;p=nodes.get("Principled BSDF")
    def image(name,color_space):
        t=nodes.new("ShaderNodeTexImage")
        t.image=bpy.data.images.load(str((source/(name+".jpg")).resolve()))
        t.image.colorspace_settings.name=color_space
        t.extension="REPEAT"
        return t.outputs["Color"]
    maps=nodes.new("ShaderNodeSeparateColor");links.new(image("orm","Non-Color"),maps.inputs["Color"])
    links.new(maps.outputs["Green"],p.inputs["Roughness"])
    links.new(maps.outputs["Blue"],p.inputs["Metallic"])
    n=nodes.new("ShaderNodeNormalMap");n.inputs["Strength"].default_value=.75
    links.new(image("normal","Non-Color"),n.inputs["Color"]);links.new(n.outputs["Normal"],p.inputs["Normal"])
    tint=nodes.new("ShaderNodeMixRGB");tint.blend_type="MULTIPLY";tint.inputs[0].default_value=1.0
    tint.inputs[2].default_value=(.74,.86,.90,1)
    links.new(image("albedo","sRGB"),tint.inputs[1])
    links.new(tint.outputs["Color"],p.inputs["Base Color"])
    stage=material("Piso de prova",(.028,.036,.043),.67)
    bpy.ops.mesh.primitive_plane_add(size=200)
    bpy.context.object.location.z=-.019
    bpy.context.object.data.materials.append(stage)
    def point(o,target): o.rotation_euler=(Vector(target)-o.location).to_track_quat("-Z","Y").to_euler()
    bpy.ops.object.camera_add(location=(3.9,-6.8,3.22))
    cam=bpy.context.object;point(cam,(0,-.13,1.34))
    cam.data.type="ORTHO";cam.data.ortho_scale=3.6
    sc=bpy.context.scene;sc.camera=cam;sc.render.engine="CYCLES";sc.cycles.samples=40;sc.cycles.use_denoising=False
    sc.render.resolution_x=840;sc.render.resolution_y=940;sc.render.resolution_percentage=100
    sc.world=bpy.data.worlds.new("NOVA Studio");sc.world.use_nodes=True
    sc.world.node_tree.nodes.get("Background").inputs[0].default_value=(.070,.093,.124,1)
    sc.world.node_tree.nodes.get("Background").inputs[1].default_value=.42
    for loc, power, color, size in [((2,-3,4.5),380,(.84,.92,1),3.0),((-3,-1,2.4),245,(.68,.89,1),2.6),((2,2.2,3.5),338,(1,.82,.6),2.1)]:
        bpy.ops.object.light_add(type="AREA",location=loc)
        ob=bpy.context.object;point(ob,(0,0,1.37))
        ob.data.energy=power;ob.data.color=color;ob.data.shape="DISK";ob.data.size=size
    sc.render.filepath=str(preview.resolve())
    bpy.ops.render.render(write_still=True)
