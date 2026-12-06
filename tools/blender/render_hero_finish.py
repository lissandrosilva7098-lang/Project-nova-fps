"""Render actual composed NOVA GLB in Blender. No concept image is composited."""
import re
import sys
from pathlib import Path
import bpy
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).parent))
from verify_atelier_poses import pose

args=sys.argv[sys.argv.index("--")+1:]
asset, base, custom, target=map(Path,args[:4])
target.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(asset))
s=bpy.context.scene
arm=None
for o in bpy.data.objects:
    if o.type=='ARMATURE':
        arm=o
        o.data.pose_position='REST'
    if o.name in ("Helmet","Hair"):
        o.hide_render=True

def map_tex(mat,p,non=False):
    node=mat.node_tree.nodes.new("ShaderNodeTexImage")
    node.image=bpy.data.images.load(str(p),check_existing=True)
    if non:node.image.colorspace_settings.name="Non-Color"
    return node

for m in bpy.data.materials:
    if not m.use_nodes or "visor" in m.name or m.name.startswith("nova_helmet_"):
        continue
    bs=m.node_tree.nodes.get('Principled BSDF')
    if not bs: continue
    n=m.node_tree.nodes.new('ShaderNodeVertexColor')
    n.layer_name='Color'
    gamma=m.node_tree.nodes.new('ShaderNodeGamma')
    gamma.inputs[1].default_value=2.2
    m.node_tree.links.new(n.outputs['Color'],gamma.inputs[0])
    links=m.node_tree.links
    charted="--finish" in args[4:] and (m.name.startswith("protagonist_hero_") or m.name.startswith("hero_"))
    rough_mult=1.
    normal_strength=.78
    if m.name.startswith("protagonist_hero_") or m.name.startswith("hero_"):
        runtime=(base/"assets/materials"/(m.name+".tres")).read_text()
        get=lambda field:float(re.search(r"^"+field+r" = ([0-9.]+)$",runtime,re.M).group(1))
        normal_strength=get("normal_scale")
        rough_mult=get("roughness")
        textures=base/"assets/textures/protagonist/hero"
        prefix="plate"
        orm_metal=get('metallic')
        if charted:
            textures=custom
            prefix="atelier_finish"
            orm_metal=.84
            rough_mult=1.0
            normal_strength=.68
    else:
        textures=base/"assets/textures/protagonist"
        prefix="cape" if m.name.endswith("cape") else "fabric" if m.name.endswith("undersuit") else "cloth" if m.name.endswith("hood") else "armor"
        orm_metal=.15 if "helmet" in m.name or prefix=="armor" else 0.
    if m.name.endswith("core"):
        links.new(gamma.outputs[0],bs.inputs["Base Color"])
        links.new(gamma.outputs[0],bs.inputs["Emission Color"])
        bs.inputs["Emission Strength"].default_value=1.4
        continue
    diffuse=map_tex(m,textures/f"{prefix}_albedo.png")
    weaving=custom/"assets/textures/protagonist/hero/atelier_cape_normal.png"
    normal=map_tex(m,weaving if prefix=="cape" and weaving.is_file() and "--baseline" not in args[4:] else textures/f"{prefix}_normal.png",True)
    packed=map_tex(m,textures/f"{prefix}_orm.png",True)
    texcoord=m.node_tree.nodes.new("ShaderNodeTexCoord")
    tile=m.node_tree.nodes.new("ShaderNodeVectorMath");tile.operation="SCALE"
    tile.inputs["Scale"].default_value=1.0 if charted else 2.0 if "hero_" in m.name else 1.0 if prefix=="cape" else 3.0
    links.new(texcoord.outputs["UV"],tile.inputs[0])
    for v in (diffuse,normal,packed):links.new(tile.outputs[0],v.inputs["Vector"])
    sep=m.node_tree.nodes.new("ShaderNodeSeparateColor");links.new(packed.outputs[0],sep.inputs[0])
    mix=m.node_tree.nodes.new("ShaderNodeMixRGB");mix.blend_type="MULTIPLY";mix.inputs[0].default_value=1
    links.new(gamma.outputs[0],mix.inputs[1]);links.new(diffuse.outputs["Color"],mix.inputs[2])
    oc=m.node_tree.nodes.new("ShaderNodeMixRGB");oc.blend_type="MULTIPLY";oc.inputs[0].default_value=.45
    links.new(mix.outputs[0],oc.inputs[1]);links.new(sep.outputs["Red"],oc.inputs[2])
    links.new(oc.outputs[0],bs.inputs["Base Color"])
    nc=m.node_tree.nodes.new("ShaderNodeNormalMap");nc.inputs["Strength"].default_value=normal_strength
    links.new(normal.outputs["Color"],nc.inputs["Color"]);links.new(nc.outputs["Normal"],bs.inputs["Normal"])
    mult=m.node_tree.nodes.new("ShaderNodeMath");mult.operation="MULTIPLY";mult.inputs[1].default_value=rough_mult
    links.new(sep.outputs["Green"],mult.inputs[0]);links.new(mult.outputs[0],bs.inputs["Roughness"])
    mx=m.node_tree.nodes.new("ShaderNodeMath");mx.operation="MULTIPLY";mx.inputs[1].default_value=orm_metal
    links.new(sep.outputs["Blue"],mx.inputs[0]);links.new(mx.outputs[0],bs.inputs["Metallic"])
    if prefix=="cape":
        links.new(diffuse.outputs["Alpha"],bs.inputs["Alpha"])

def look(o,p):
    o.rotation_euler=(Vector(p)-o.location).to_track_quat("-Z","Y").to_euler()
camera=bpy.data.cameras.new("Portrait");camera.type="ORTHO";camera.ortho_scale=1.99
cam=bpy.data.objects.new("Portrait",camera);s.collection.objects.link(cam);s.camera=cam
for i,(pos,color,power,size) in enumerate([((1.62,2.4,3.65),(.82,.92,1),390,1.96),
        ((-2.7,1.8,2.14),(1,.76,.61),245,2.3),((.30,-1.65,2.97),(.50,.67,1),370,1.5),((-.6,.4,4.3),(1,.92,.79),155,1.5)]):
    l=bpy.data.lights.new("Studio "+str(i),"AREA");l.energy=power;l.color=color;l.shape="DISK";l.size=size
    o=bpy.data.objects.new("Studio "+str(i),l);s.collection.objects.link(o);o.location=pos
    look(o,(0,0,1.29))
s.world=bpy.data.worlds.new("Studio background");s.world.use_nodes=True
s.world.node_tree.nodes.get("Background").inputs[0].default_value=(.017,.022,.034,1)
s.world.node_tree.nodes.get("Background").inputs[1].default_value=.32
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.015))
floor=bpy.context.object
f=bpy.data.materials.new("Studio slate");f.diffuse_color=(.034,.040,.053,1);f.use_nodes=True
f.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=(.023,.030,.043,1)
f.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value=.39
floor.data.materials.append(f)
s.render.engine="CYCLES";s.cycles.samples=25;s.cycles.use_denoising=False
s.render.resolution_x=768;s.render.resolution_y=960;s.render.resolution_percentage=100
s.view_settings.view_transform="AgX"
try:s.view_settings.look="AgX - Medium High Contrast"
except TypeError:pass
s.view_settings.exposure=.15

s.cycles.samples=22
s.render.resolution_x=770;s.render.resolution_y=880
# Exact fixed camera/exposure for both revisions (legacy/final).
for name,where,target_z,scale in (
    ("close",(-.95,3.45,1.64),1.43,.715),
    ("full",(-1.72,3.65,1.30),.94,2.01),
    ("run",(-2.05,3.18,1.51),.88,2.06),
):
    arm.data.pose_position="POSE" if name=="run" else "REST"
    if name=="run":pose(arm,"run",.31)
    cam.location=where;cam.data.ortho_scale=scale;look(cam,(0,0,target_z))
    s.render.filepath=str(target/f"{name}.png")
    bpy.ops.render.render(write_still=True)
