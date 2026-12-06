"""Head seating and moving-collar triangle clearance using the actual packed GLB skin.

Blender is used headless for BVH polygon intersections. For every submitted helmet
deform each armor/hood triangle from the actual body GLB animations, then test the
helmet rigidly attached to the body's head joint. Additional ±28° yaw and ±14°
pitch check real fit outside the animation-only set. Accessors are not rewritten.
"""
import json,math,struct,sys
from pathlib import Path
import numpy as np
from mathutils import Matrix,Quaternion,Vector
from mathutils.bvhtree import BVHTree

class SceneGLB:
    def __init__(self,path):
        data=Path(path).read_bytes()
        size=struct.unpack_from("<I",data,12)[0]
        self.doc=json.loads(data[20:20+size]);self.bin=data[28+size:]
        self.nodes=self.doc["nodes"]
        self.map={n["name"]:i for i,n in enumerate(self.nodes)}
        self.inv={k:i for i,n in enumerate(self.nodes) for k in n.get("children",[])}
    def get(self,i):
        a=self.doc["accessors"][i];v=self.doc["bufferViews"][a["bufferView"]]
        t={5121:"u1",5123:"<u2",5125:"<u4",5126:"<f4"}[a["componentType"]]
        n={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]]
        z=np.dtype(t).itemsize
        return np.ndarray((a["count"],n),dtype=t,buffer=self.bin,offset=a.get("byteOffset",0)+v.get("byteOffset",0),
            strides=(v.get("byteStride",z*n),z)).copy()
    def model(self,index,bound=None):
        mesh=self.doc["meshes"][index]
        vv=[];ff=[];jc=[];ww=[];count=0
        for p in mesh["primitives"]:
            a=p["attributes"]; v=self.get(a["POSITION"]); f=self.get(p["indices"]).reshape(-1,3)
            if bound is not None: f=f[np.max(v[f,1],axis=1)>bound]
            if not len(f): continue
            use,reduced=np.unique(f,return_inverse=True)
            vv.append(v[use]);ff.append(reduced.reshape(-1,3)+count)
            if "JOINTS_0" in a: jc.append(self.get(a["JOINTS_0"])[use]); w=self.get(a["WEIGHTS_0"])[use].astype(float);ww.append(w / np.sum(w,axis=1,keepdims=True))
            count += len(use)
        return np.concatenate(vv),np.concatenate(ff),np.concatenate(jc) if jc else None,np.concatenate(ww) if ww else None

def local(n,mod):
    if "matrix" in n and not mod:return np.asarray(n["matrix"],dtype=float).reshape((4,4)).T
    x,y,z,w=mod.get("rotation",n.get("rotation",[0,0,0,1])); q=Quaternion((w,x,y,z)).normalized()
    t=mod.get("translation",n.get("translation",[0,0,0]))
    s=mod.get("scale",n.get("scale",[1,1,1]))
    m=np.eye(4);m[:3,:3]=np.array(q.to_matrix())*np.asarray(s,float)[None];m[:3,3]=t
    return m

def poses(body):
    wanted={"idle_lobby","walk","run","aim","shoot","reload"}
    def make(override, name, turn=0,pitch=0):
        global_pose={}
        for i in range(len(body.nodes)):
            def get(i):
                if i not in global_pose:
                    m=local(body.nodes[i],override.get(i,{}))
                    parent=body.inv.get(i)
                    global_pose[i]=get(parent)@m if parent is not None else m
                return global_pose[i]
            get(i)
        head=body.map["head"]
        if turn or pitch:
            global_pose[head]=global_pose[head]@np.array(Matrix.Rotation(math.radians(turn),4,'Y') @ Matrix.Rotation(math.radians(pitch),4,'X'))
        joint_nodes=body.doc["skins"][0]["joints"]
        ibm=body.get(body.doc["skins"][0]["inverseBindMatrices"]).reshape((-1,4,4)).transpose((0,2,1))
        return name,np.stack([global_pose[i] for i in joint_nodes])@ibm,joint_nodes.index(head)
    yield make({},"rest")
    for n in (-28,0,28):
        for h in (-14,14):yield make({},f"rest_yaw={n:+d}_pitch={h:+d}",n,h)
    for anim in body.doc["animations"]:
        if anim["name"] not in wanted:continue
        times=[]; prepared=[]
        for ch in anim["channels"]:
            sm=anim["samplers"][ch["sampler"]];t=body.get(sm["input"]).reshape(-1);v=body.get(sm["output"])
            if sm.get("interpolation")=="CUBICSPLINE":v=v[1::3]
            times.append(t[-1]);prepared.append((ch["target"]["node"],ch["target"]["path"],t,v))
        for f,at in enumerate(np.linspace(0,max(times),11)):
            ov={}
            for idx,kind,t,v in prepared:
                right=int(np.searchsorted(t,at,side="right"))
                if right==0:v0=v[0]
                elif right>=len(t):v0=v[-1]
                else:
                    left=right-1; a=float((at-t[left])/(t[right]-t[left])); a0=v[left];a1=v[right]
                    if kind=="rotation":
                        q0=Quaternion((a0[3],*a0[:3]));q1=Quaternion((a1[3],*a1[:3]))
                        q=q0.slerp(q1,a);v0=(q.x,q.y,q.z,q.w)
                    else:v0=(1-a)*a0+a*a1
                ov.setdefault(idx,{})[kind]=v0
            yield make(ov,f"{anim['name']}.{f:02d}")

def homo(v):
    return np.column_stack((v,np.ones(len(v))))
def skin(v,j,w,bones):
    h=0
    for col in range(j.shape[1]): h=h+np.einsum("nij,nj->ni",bones[j[:,col]],v)*w[:,col,None]
    return h[:,:3]
def tree(v,f):
    return BVHTree.FromPolygons(v.tolist(),f.tolist(),all_triangles=True,epsilon=0)

arg=sys.argv[sys.argv.index("--")+1:]
b=SceneGLB(arg[0])
m0={n:b.model(b.nodes[b.map[n]]["mesh"],1.40) for n in ("Hood","Torso","Pauldron_L","Pauldron_R")}
models={str(Path(p).parent.name):(SceneGLB(p).model(0),p) for p in arg[1:]}
all_samples={}
for shot,bones,hidx in poses(b):
    ct={name:tree(skin(homo(v),j,w,bones),f) for name,(v,f,j,w) in m0.items()}
    for name,((v,f,_,_),_) in models.items():
        coords=(homo(v)@bones[hidx].T)[:,:3]
        helm=tree(coords,f)
        details={}
        for bodypart,mt in ct.items():
            contacts=helm.overlap(mt)
            local_centers=[v[f[i]].mean(0) for i,_ in contacts]
            metrics=[(mt.find_nearest(p.tolist()) or (None,None,None,10))[3] for p in coords[::8]]
            details[bodypart]={"intersecting_triangles":len(set(i for i,_ in contacts)),"nearest_sample_mm":1000*min((v for v in metrics if v is not None),default=10),
                "lowest_contact":np.min(local_centers,axis=0).tolist() if local_centers else None,
                "highest_contact":np.max(local_centers,axis=0).tolist() if local_centers else None}
        all_samples.setdefault(name,{})[shot]=details
for m,v in all_samples.items():
    tot={k:sum(p[k]["intersecting_triangles"] for p in v.values()) for k in m0}
    worst=max(v,key=lambda k:sum(x["intersecting_triangles"] for x in v[k].values()))
    print(m,len(v),"poses","total",tot,"worst",worst,v[worst])
print("HELMET_CLEARANCE_JSON",json.dumps(all_samples))
