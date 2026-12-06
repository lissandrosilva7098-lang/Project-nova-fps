"""Convert two CC0 Poly Haven rock meshes to ground-origin mobile GLBs."""
import sys
from pathlib import Path
import bpy
from mathutils import Vector
s,d=map(Path,sys.argv[sys.argv.index("--")+1:])
for suffix,selector in [('a','rock02'),('b','rock05')]:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(s.resolve()))
 keeper=next(o for o in bpy.context.scene.objects if o.type=='MESH' and o.name.endswith(selector))
 for o in list(bpy.context.scene.objects):
  if o!=keeper:bpy.data.objects.remove(o,do_unlink=True)
 keeper.data.transform(keeper.matrix_world)
 keeper.matrix_world.identity()
 bpy.context.view_layer.objects.active=keeper
 keeper.select_set(True)
 keeper.data.calc_loop_triangles()
 orig=len(keeper.data.loop_triangles)
 if orig>2100:
  modifier=keeper.modifiers.new('Mobile triangulation','DECIMATE')
  modifier.ratio=2100/orig
  bpy.ops.object.modifier_apply(modifier=modifier.name)
 keeper.data.calc_loop_triangles()
 lo,hi=([op(v.co[i] for v in keeper.data.vertices) for i in range(3)] for op in (min,max))
 for v in keeper.data.vertices:v.co-=Vector(((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2]))
 keeper.name='MossRock_'+suffix.upper()
 print(keeper.name,orig,'->',len(keeper.data.loop_triangles),'dimensions',list(keeper.dimensions))
 bpy.ops.export_scene.gltf(filepath=str((d/f'moss_rock_{suffix}.glb').resolve()),export_format='GLB',export_image_format='JPEG',export_jpeg_quality=83,use_selection=True)
