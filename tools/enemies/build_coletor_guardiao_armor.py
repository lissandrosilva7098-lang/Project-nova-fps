"""Original NOVA armor. Run with Blender 4.3+ in repository root."""
import bpy
import math
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
out = Path("enemies/terra_coletor_guardiao/coletor_armor.glb")
out.parent.mkdir(parents=True, exist_ok=True)

def mat(name, rgb, metal, rough, emission=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*rgb, 1)
    bs.inputs["Metallic"].default_value = metal
    bs.inputs["Roughness"].default_value = rough
    bs.inputs["Emission Color"].default_value = (*rgb, 1)
    bs.inputs["Emission Strength"].default_value = emission
    m.diffuse_color = (*rgb, 1)
    return m

iron = mat("Basalto acetinado", (0.065, .10, .115), .72, .38)
ceramic = mat("Cerâmica de sinalização âmbar", (.45,.20,.052), .32, .38)
silver = mat("Carbeto fosco", (.25,.33,.36), .68, .31)
light = mat("Célula de sobrecarga", (.48,.18,.033), .22, .26, 1.6)
groups = {m:[] for m in (iron, ceramic, silver, light)}

def panel(label, xy, bottom, top, material, bevel=.025):
    n=len(xy)
    vertices=[(x,y,z) for z in (bottom,top) for x,y in xy]
    faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh=bpy.data.meshes.new(label); mesh.from_pydata(vertices,[],faces); mesh.update()
    obj=bpy.data.objects.new(label,mesh); bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)
    bpy.context.view_layer.objects.active=obj
    b=obj.modifiers.new("Machined shoulder edges","BEVEL"); b.width=bevel; b.segments=2
    bpy.ops.object.modifier_apply(modifier=b.name)
    groups[material].append(obj)

# Blender Y forward is negative here, exported as Godot +Z for the source rig.
for sign in (-1, 1):
    def mirrored(points): return [(x*sign,y) for x,y in (points if sign==1 else list(reversed(points)))]
    panel("Mandíbula frontal",mirrored([(.20,-.78),(.57,-.92),(.79,-.60),(.70,-.25),(.39,-.13),(.20,-.38)]),1.00,1.25,iron)
    panel("Placa de carapaça",mirrored([(.15,-.68),(.50,-.82),(.73,-.49),(.69,.27),(.47,.47),(.23,.22)]),1.23,1.48,ceramic,.043)
    panel("Chapa de impacto",mirrored([(.39,-.75),(.50,-.79),(.68,-.49),(.61,-.31),(.54,-.32)]),1.47,1.51,silver,.012)
    panel("Barra externa de carga",mirrored([(.46,-.25),(.60,-.26),(.57,.30),(.46,.33)]),1.458,1.505,light,.015)
    for k in range(4):
        y=.02+k*.091
        panel("Ribete de dissipação",mirrored([(.28,y),(.42,y),(.42,y+.046),(.28,y+.046)]),1.47,1.55,iron,.009)
    panel("Aleta posterior",mirrored([(.28,.30),(.59,.45),(.64,.67),(.44,.70),(.25,.56)]),1.25,1.57,iron,.029)
    panel("Capa de aleta",mirrored([(.38,.43),(.55,.48),(.60,.65),(.46,.67)]),1.56,1.62,silver,.018)
panel("Núcleo em escudo",[(0,-.63),(.23,-.45),(.19,.46),(0,.70),(-.19,.46),(-.23,-.45)],1.38,1.58,iron,.041)
panel("Espinha dorsal elevada",[(0,-.47),(.11,-.32),(.085,.38),(0,.55),(-.085,.38),(-.11,-.32)],1.55,1.69,silver,.023)
panel("Lente de núcleo",[(0,-.32),(.07,-.20),(.055,.28),(0,.39),(-.055,.28),(-.07,-.20)],1.68,1.71,light,.012)
for material, parts in groups.items():
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts: obj.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]; bpy.ops.object.join()
    parts[0].name=material.name
bpy.ops.export_scene.gltf(filepath=str(out.resolve()), export_format="GLB", export_apply=True)
