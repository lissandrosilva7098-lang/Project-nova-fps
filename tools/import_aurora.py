import bpy, re, math
from pathlib import Path
from zipfile import ZipFile
from mathutils import Vector
from functools import reduce
# Extract only the dependency closure of the vendor's mesh material.
with ZipFile('/tmp/803040861') as z:
    seen=set()
    def include(path):
        if path in seen: return
        seen.add(path)
        data=z.read(path)
        out=Path(path); out.parent.mkdir(parents=True, exist_ok=True); out.write_bytes(data)
        if out.suffix in {'.tres','.gdshader','.gdshaderinc'}:
            for ref in re.findall(r'"(res://[^"]+)"',data.decode()):
                include(ref[6:])
            for ref in re.findall(r'#include\s+"([^":]+)"',data.decode()):
                include(str(out.parent / ref))
    include("Vefects/Invisible VFX/VFX/Materials/M_VFX_Invisible_01_Mesh.tres")
    include("Vefects/Invisible VFX/LICENSE.txt")
    print("Vefects",sorted(seen))
with ZipFile('/tmp/803038478') as z:
    for alien,height in [('Cyclop',1.85),('Scolitex',1.55)]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        f=next(x for x in z.namelist() if x.endswith('/FBX/Aliens/Alien_'+alien+'.fbx'))
        p=Path('/tmp')/(alien+'.fbx');p.write_bytes(z.read(f))
        bpy.ops.import_scene.fbx(filepath=str(p))
        objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
        pts=[o.matrix_world @ Vector(v) for o in objs for v in o.bound_box]
        lo=[min(v[i] for v in pts) for i in range(3)];hi=[max(v[i] for v in pts) for i in range(3)]
        root=bpy.data.objects.new("Alien_"+alien,None);bpy.context.collection.objects.link(root)
        for o in list(bpy.context.scene.objects):
            if o!=root and not o.parent:o.parent=root
        scale=height/max(0.01,hi[2]-lo[2]);root.scale=(scale,)*3;root.location=tuple(-v*scale for v in [(lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2]])
        for m in bpy.data.materials:
            color= (0.34,0.23,0.16,1) if alien=='Cyclop' else (0.21,0.29,0.26,1)
            m.use_nodes=False;m.diffuse_color=color;m.metallic=0.36;m.roughness=0.43
        dst=Path("assets/models/enemies/aurora");dst.mkdir(parents=True,exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=str(dst/(alien.lower()+'.glb')),export_format="GLB")
        print(alien,len(objs),lo,hi)
