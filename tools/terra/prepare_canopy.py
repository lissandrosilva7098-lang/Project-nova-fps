"""Export one low-detail Poly Haven Tree Small 02 variant from the supplied .blend."""
import bpy
import sys
from pathlib import Path
target=Path(sys.argv[-1]).resolve()
objects=[o for o in bpy.context.scene.objects if o.type=='MESH' and not o.hide_render]
print('Tree objects:',[(o.name,len(o.data.polygons)) for o in objects])
candidates=[o for o in objects if 'tree_small_02' in o.name.lower()] or objects
# Each LOD is a complete tree object in this asset.
tree=min(candidates,key=lambda o:len(o.data.polygons))
bpy.ops.object.select_all(action='DESELECT')
tree.hide_set(False);tree.select_set(True);bpy.context.view_layer.objects.active=tree
for i in bpy.data.images:
    if i.source != 'FILE':continue
    i.filepath=str(Path(bpy.data.filepath).parent/'textures'/Path(i.filepath).name)
    if Path(i.filepath).is_file():
        i.reload()
        if max(i.size)>1024:i.scale(1024,1024)
        i.pack()
if len(tree.data.polygons)>4500:
    mod=tree.modifiers.new('LOD móvel','DECIMATE')
    mod.ratio=min(1,4500/len(tree.data.polygons))
tree.location.x=0;tree.location.y=0
bpy.ops.export_scene.gltf(filepath=str(target),use_selection=True,export_apply=True,export_animations=False)
