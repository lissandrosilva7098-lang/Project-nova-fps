import bpy, math
from pathlib import Path
from mathutils import Vector
for id,src in [('knighty','803037590'),('ww','803034580')]:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 p=Path('/tmp/'+id+'.fbx');p.write_bytes(Path('/tmp/'+src).read_bytes())
 bpy.ops.import_scene.fbx(filepath=str(p))
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 print('IDENTITY',id,p.stat().st_size,[(o.name,len(o.data.vertices)) for o in objs][:40], [m.name for m in bpy.data.materials][:40])
 if id=='ww':continue
 verts=sum(len(o.data.vertices) for o in objs)
 pts=[o.matrix_world @ Vector(v) for o in objs for v in o.bound_box]
 lo=[min(v[i] for v in pts) for i in range(3)];hi=[max(v[i] for v in pts) for i in range(3)]
 for o in objs:
  bpy.context.view_layer.objects.active=o
  if len(o.data.vertices)>300:
   m=o.modifiers.new('LOD Android','DECIMATE');m.ratio=min(1,10500/max(verts,1));bpy.ops.object.modifier_apply(modifier=m.name)
  for m in o.data.materials:
   if m:m.use_nodes=False;m.diffuse_color=(0.29,0.32,0.36,1);m.metallic=.68;m.roughness=.42
 root=bpy.data.objects.new('Knight',None);bpy.context.collection.objects.link(root)
 for o in list(bpy.context.scene.objects):
  if o!=root and not o.parent:o.parent=root
 scale=1.92/(hi[2]-lo[2]);root.scale=(scale,)*3;root.location=tuple(-v*scale for v in [(lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2]])
 bpy.ops.export_scene.gltf(filepath='assets/models/enemies/aurora/knighty.glb',export_format='GLB',export_cameras=False,export_lights=False)
