import json,struct,numpy as np
from pathlib import Path
ROOT = Path(__file__).resolve().parents[3]
s=ROOT.joinpath('assets/models/characters/nova_r217_fps.glb').read_bytes()
length=struct.unpack_from('<I',s,12)[0]; D=json.loads(s[20:20+length]); B=s[28+length:]
def acc(i):
 a=D['accessors'][i]; v=D['bufferViews'][a['bufferView']]; dt={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]; n={'VEC2':2,'VEC3':3,'VEC4':4,'SCALAR':1,'MAT4':16}[a['type']]
 return np.ndarray((a['count'],n),dtype=dt,buffer=B,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',np.dtype(dt).itemsize*n),np.dtype(dt).itemsize))
J=D['skins'][0]['joints']; ib=acc(0).reshape(-1,4,4).transpose(0,2,1); T=np.linalg.inv(ib)
P=D['meshes'][0]['primitives']
def primitive(k):
 p=P[k]; a=p['attributes']; return [acc(a[key]) for key in ['POSITION','JOINTS_0','WEIGHTS_0']]
def loc(points,j):
 return np.c_[points,np.ones(len(points))]@ib[j].T[:,:3]
if __name__=='__main__':
 for k,p in enumerate(P):
  v,j,w=primitive(k); print(k,D['materials'][p['material']]['name'],len(v),acc(p['indices']).size//3)
  for n in ['forearm.R','hand.R','forearm.L','hand.L','index.01.R']:
   i=next(i for i,x in enumerate(J) if D['nodes'][x]['name']==n)
   d=np.take_along_axis(j,w.argmax(1)[:,None],1).ravel()
   q=loc(v[d==i],i)
   if len(q): print(n, len(q),np.round(np.quantile(q,[0,.05,.5,.95,1],axis=0),3).tolist())
