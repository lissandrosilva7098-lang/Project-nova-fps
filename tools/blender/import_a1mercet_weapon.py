"""Run Blender with --factory-startup --disable-autoexec on an A1MERCet file."""
import json, math, sys, os
from pathlib import Path
import bpy
from mathutils import Matrix, Vector

model, target, dump = sys.argv[sys.argv.index("--")+1:]
out=Path(target)
temp=Path(dump)
temp.mkdir(parents=True,exist_ok=True)
# Source measuring points: forward is toward the low length coordinate.
params = {
 'challenger': ('X', .034, (5.8, 0, 9.15), ('ammo',), (-10.13,0,11.43), (-3.4,-.33,9.95), (2.2,0,13.80), (0,0,7.06)),
 'hitpoints': ('X+', .050, (7.86,0,-1.91), ('ammoModel',), (14.51,0,-1.73), (12.52,.46,-3.47), (9.10,0,.26), (0,0,-3.68)),
 'point': ('Y', .017, (0,6.0,.8), ('Cube.006',), (0,-4.05,6.34), (.44,1.2,-2.82), (0,-0.8,10.46), (0,0,-3.45)),
 'codreanu': ('Y', .026, (0,22.6,-.45), ('ammo',), (0,-10.73,2.32), (.44,0.0,-2.0), (0,15.2,6.46), (0,0,-3.57)),
}
axis,scale,source_origin,mags,tip,support,sight,dominant=params[model]
origin=Vector(source_origin)
rotation=Matrix.Rotation(-math.pi/2 if axis=='X' else (math.pi/2 if axis=='X+' else math.pi),3,'Z')
def bvec(p):return scale*(rotation@(Vector(p)-origin))
def gp(p):
 v=bvec(p);return [round(v.x,5),round(v.z,5),round(-v.y,5)]
if axis.startswith('X'): dominant=(source_origin[0],0,dominant[2])
else: dominant=(0,source_origin[1],dominant[2])

src=[]
dg=bpy.context.evaluated_depsgraph_get()
for o in list(bpy.context.scene.objects):
 if o.type!='MESH' or max(o.dimensions)>180 or not any(s.material and s.material.name.startswith(model) for s in o.material_slots):
  continue
 for mod in list(o.modifiers):
  if mod.type=='SOLIDIFY':o.modifiers.remove(mod)
bpy.context.view_layer.update()
dg=bpy.context.evaluated_depsgraph_get()
for o in list(bpy.context.scene.objects):
 if o.type!='MESH' or max(o.dimensions)>180 or not any(s.material and s.material.name.startswith(model) for s in o.material_slots):
  continue
 e=o.evaluated_get(dg)
 mesh=bpy.data.meshes.new_from_object(e,preserve_all_data_layers=True,depsgraph=dg)
 # The evaluated source matrix must survive removal of its studio parents.
 matrix=e.matrix_world.copy()
 mesh.transform(Matrix.Scale(scale,4) @ rotation.to_4x4() @ Matrix.Translation(-origin) @ matrix)
 # Snapshot each primitive's authored use of the separate light material.
 lights={i for i,m in enumerate(mesh.materials) if m and m.name.endswith('_light')}
 src.append((o.name,mesh,lights))

for o in list(bpy.context.scene.objects):
 bpy.data.objects.remove(o,do_unlink=True)

def source_image(key):
 candidates=[i for i in bpy.data.images if key in i.name.lower() and i.packed_file and i.size[0]>0]
 if not candidates:raise ValueError(key)
 return candidates[0]

def working_image(img, label, target_size, colorspace):
 # Work on a standalone copy; never overwrite the source .blend.
 img=img.copy()
 img.colorspace_settings.name=colorspace
 img.scale(target_size,target_size)
 img.filepath_raw=str(temp/(label+'.png'))
 img.file_format='PNG'
 img.save()
 return bpy.data.images.load(img.filepath_raw,check_existing=False)

mat=bpy.data.materials.new(model+' paint / original maps');mat.use_nodes=True
nodes=mat.node_tree.nodes;links=mat.node_tree.links
shader=nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value=.48
for key,label,size,colorspace,port in (
 ('base_color','base',1536,'sRGB','Base Color'),
 ('roughness','rough',768,'Non-Color','Roughness'),
 ('metallic','metal',768,'Non-Color','Metallic'),
 ('normal','normal',1024,'Non-Color','Normal')):
 tex=nodes.new('ShaderNodeTexImage')
 tex.image=working_image(source_image(key),label,size,colorspace)
 tex.image.colorspace_settings.name=colorspace
 if key=='normal':
  normal=nodes.new('ShaderNodeNormalMap');normal.inputs["Strength"].default_value=.72
  links.new(tex.outputs["Color"],normal.inputs["Color"]);links.new(normal.outputs["Normal"],shader.inputs[port])
 else:links.new(tex.outputs["Color"],shader.inputs[port])

light=bpy.data.materials.new(model+' original light inserts')
light.use_nodes=True
ls=light.node_tree.nodes.get('Principled BSDF')
lc=(.50,.81,1.0,1.0) if model=='point' else (.88,.52,.16,1.0)
ls.inputs['Base Color'].default_value=lc
ls.inputs['Emission Color'].default_value=lc
ls.inputs['Emission Strength'].default_value=.65

groups={False:[],True:[]}
for name,m,l in src:
 indices=[p.material_index in l for p in m.polygons]
 m.materials.clear()
 m.materials.append(mat)
 if any(indices):m.materials.append(light)
 for p,em in zip(m.polygons,indices):p.material_index=int(em)
 obj=bpy.data.objects.new(name,m)
 bpy.context.collection.objects.link(obj)
 groups[name in mags].append(obj)

tris=0
for is_mag,objects in groups.items():
 if not objects: raise ValueError('Missing source magazine or receiver')
 bpy.ops.object.select_all(action='DESELECT')
 for o in objects:o.select_set(True)
 bpy.context.view_layer.objects.active=objects[0]
 if len(objects)>1:bpy.ops.object.join()
 ob=bpy.context.object;ob.name="Magazine" if is_mag else "Receiver"
 if model == "codreanu":
  mod=ob.modifiers.new('Omit coplanar interior edges','DECIMATE')
  mod.decimate_type='DISSOLVE';mod.angle_limit=math.radians(.85)
  mod.delimit={'NORMAL','MATERIAL','SEAM','UV'}
  bpy.ops.object.modifier_apply(modifier=mod.name)
 ob.data.calc_loop_triangles();tris+=len(ob.data.loop_triangles)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(out/(model+'.glb')),export_format='GLB',
 export_image_format='JPEG',export_image_quality=92,export_materials='EXPORT',
 use_selection=True,export_tangents=True,export_animations=False,export_cameras=False,export_lights=False)
print('NOVA_MODEL',json.dumps(dict(id=model, tris=tris, muzzle=gp(tip), grip_left=gp(support), sight=gp(sight), grip_right=gp(dominant))))
