import bpy, math
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath='/tmp/Wolf.fbx')
parts=[o for o in bpy.context.scene.objects if o.type=='MESH']
vertices=sum(len(o.data.vertices) for o in parts)
faces=sum(len(o.data.polygons) for o in parts)
print("WOLF SOURCE:",vertices,faces,"VERTICES/POLYGONS",len(parts),"components",flush=True)
palette=[]
for name,rgb,metal,rough in [('Titanium',(.21,.24,.27),.71,.42),('Graphite',(.09,.105,.12),.62,.39),('Steel',(.34,.32,.29),.78,.35)]:
 m=bpy.data.materials.new(name);m.diffuse_color=(*rgb,1);m.metallic=metal;m.roughness=rough;palette.append(m)
for i,o in enumerate(parts):
 bpy.context.view_layer.objects.active=o
 if len(o.data.vertices)>100:
  d=o.modifiers.new('Mobile LOD','DECIMATE');d.ratio=min(1,14000/max(vertices,1));bpy.ops.object.modifier_apply(modifier=d.name)
 o.data.materials.clear();o.data.materials.append(palette[i%3])
 world=o.matrix_world.copy();o.parent=None;o.matrix_world=world
bpy.ops.object.select_all(action='DESELECT')
for o in parts:o.select_set(True)
bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join()
o=bpy.context.object;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
coords=[v.co.copy() for v in o.data.vertices]
lo=[min(v[i] for v in coords) for i in range(3)];hi=[max(v[i] for v in coords) for i in range(3)]
center=Vector(((hi[0]+lo[0])/2,(hi[1]+lo[1])/2,lo[2]))
for v in o.data.vertices:v.co=(v.co-center)*(1.9/max(.01,hi[2]-lo[2]))
o.name='Lobo Ceifador';print("WOLF MOBILE:",len(coords),len(o.data.polygons),lo,hi,flush=True)
bpy.ops.export_scene.gltf(filepath='assets/models/enemies/aurora/wolf.glb',export_format='GLB',use_selection=True,export_cameras=False,export_lights=False)
