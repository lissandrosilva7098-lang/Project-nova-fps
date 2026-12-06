import sys,json
from pathlib import Path
import bpy
import numpy as np
sys.path.insert(0,str(Path(__file__).parent))
from verify_atelier_poses import pose
p=Path(sys.argv[-1]);bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(p))
arm=next(o for o in bpy.data.objects if o.type=="ARMATURE")
objs={}
for o in bpy.data.objects:
    if o.name not in ("Arms","Legs","Torso","Pauldron_L","Pauldron_R","Belt","Undersuit","Cape"):continue
    pnts=np.array([tuple(v.co) for v in o.data.vertices])
    o.data.calc_loop_triangles()
    tri=np.array([tuple(t.vertices) for t in o.data.loop_triangles])
    opts=np.array([[0,1],[1,2],[2,0]],dtype=int)
    ends=tri[:,opts]
    lens=np.linalg.norm(pnts[ends[:, :,0]]-pnts[ends[:,:,1]],axis=2)
    gnames={g.index:g.name for g in o.vertex_groups}
    pick=[[gnames[x.group] for x in v.groups if x.weight>.15] for v in o.data.vertices]
    objs[o.name]=(o,pnts,tri,ends,lens,pick)
for key,f in (("walk",.36),("run",.31),("aim",.53),("reload",.46),("crouch",.5)):
 pose(arm,key,f);d=bpy.context.evaluated_depsgraph_get()
 for n,(ob,pnts,tri,ends,lens,pick) in objs.items():
  cur=np.array([tuple(v.co) for v in ob.evaluated_get(d).data.vertices])
  now=np.linalg.norm(cur[ends[:,:,0]]-cur[ends[:,:,1]],axis=2)
  ratio=now/np.maximum(.002,lens);mask=(now-lens>.043)&(ratio>1.6); count=mask.sum()
  if count:
   worst=np.unravel_index(np.argmax(np.where(mask,now-lens,0)),mask.shape)
   indices=ends[worst]; print('STRETCH',key,n,int(count),round(ratio[worst],3),round((now-lens)[worst],3),pnts[indices].tolist(),[pick[i] for i in indices])
