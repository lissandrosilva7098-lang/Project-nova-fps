import bpy, numpy as np
from pathlib import Path
from PIL import Image, ImageDraw
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath='/tmp/Wolf.fbx')
xyz=[]; total=0; polys=0
for o in bpy.context.scene.objects:
 if o.type!='MESH':continue
 nv=len(o.data.vertices);total+=nv;polys+=len(o.data.polygons)
 arr=np.empty(nv*3,dtype=np.float32);o.data.vertices.foreach_get('co',arr)
 mat=np.array(o.matrix_world)
 xyz.append(arr.reshape(-1,3)[::max(1,nv//5000)] @ mat[:3,:3].T+mat[:3,3])
points=np.vstack(xyz)
out=Image.new('RGB',(850,720),(25,26,33));raw=np.asarray(out).copy()
for row,(i,j,k) in enumerate([(0,2,1),(0,1,2),(1,2,0)]):
 p=points[:,[i,j,k]]
 scale=min(820/max(.001,np.ptp(p[:,0])),205/max(.001,np.ptp(p[:,1])))
 x=(15+(p[:,0]-p[:,0].min())*scale).astype(int)
 y=(row*240+220-(p[:,1]-p[:,1].min())*scale).astype(int)
 intensity=(85+165*(p[:,2]-p[:,2].min())/max(.001,np.ptp(p[:,2]))).astype(np.uint8)
 order=np.argsort(intensity);raw[y[order],x[order]]=intensity[order,None]
print('MESH COUNTS',total,polys,'SHAPES',len(xyz),flush=True)
print('FBX metadata',Path('/tmp/Wolf.fbx').read_bytes()[:5400].decode('ascii','ignore').replace(chr(0),' ')[:4900],flush=True)
Path('docs/auditoria').mkdir(parents=True,exist_ok=True)
Image.fromarray(raw).save('docs/auditoria/ww.jpg',quality=85)
