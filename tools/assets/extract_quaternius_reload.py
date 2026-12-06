import json, struct, sys, numpy as np
from scipy.spatial.transform import Rotation, Slerp
path = sys.argv[1]
raw = open(path,'rb').read()
size, tag = struct.unpack_from('<II', raw,12)
assert tag==0x4E4F534A
doc=json.loads(raw[20:20+size])
start=20+size+8
nodes=doc['nodes']
parents={ch:i for i,n in enumerate(nodes) for ch in n.get('children',[])}
names={n['name']:i for i,n in enumerate(nodes)}
anim=next(a for a in doc['animations'] if a['name']=='Pistol_Reload')
curves={}
def accessor(i):
 a=doc['accessors'][i]; v=doc['bufferViews'][a['bufferView']]
 assert a['componentType']==5126
 width={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']]
 offset=start+v.get('byteOffset',0)+a.get('byteOffset',0)
 return np.ndarray((a['count'],width),dtype='<f4',buffer=raw,offset=offset,strides=(v.get('byteStride',width*4),4))
for c in anim['channels']:
 ref=c['target']; sample=anim['samplers'][c['sampler']]
 assert sample.get('interpolation','LINEAR')=='LINEAR'
 t=accessor(sample['input']).flatten()
 values=accessor(sample['output'])
 curves[(ref['node'],ref['path'])]=(t,values)
duration=max(c[0][-1] for c in curves.values())
def rot(i,t,limit):
 q=nodes[i].get('rotation',[0,0,0,1])
 if (i,'rotation') in curves:
  times,values=curves[(i,'rotation')]
  q=(Slerp(times,Rotation.from_quat(values))(np.clip(t,times[0],times[-1])).as_quat()
     if len(times)>1 else values[0])
 r=Rotation.from_quat(q)
 return rot(parents[i],t,limit)*r if i in parents and i!=limit else r
samples=np.linspace(0,duration,25)
limit=names['DEF-spine.003']
st=rot(names['DEF-hand.R'],samples[0],limit)
for t in samples:
 d=rot(names['DEF-hand.R'],t,limit)*st.inv()
 a=d.as_rotvec(degrees=True)
 print(f'{t/duration:.3f} {a[0]:9.2f} {a[1]:9.2f} {a[2]:9.2f}')
