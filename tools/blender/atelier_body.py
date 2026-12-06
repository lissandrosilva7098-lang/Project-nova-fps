"""Three incremental art passes on the in-game NOVA skinned body.

blender -b --python-exit-code 1 -P tools/blender/atelier_body.py -- 3 BASE.glb PASS3.glb
Repeat with 4 and 5, passing the previous artifact as input. This will never edit
a skeleton, shared animation buffer, face, helmet, or first-person GLB.
"""
import json
from pathlib import Path
import struct
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

step,source,destination=sys.argv[sys.argv.index("--")+1:]
step=int(step); source=Path(source); destination=Path(destination)
assert step in (3,4,5)
raw=source.read_bytes();magic,version,total,length,tag=struct.unpack_from("<4sIIII",raw)
assert (magic,version,total,tag)==(b"glTF",2,len(raw),0x4E4F534A)
doc=json.loads(raw[20:20+length]); data=bytearray(raw[28+length:])
if step>3: assert doc["asset"]["extras"]["nova_body_atelier"]==step-1
elif doc["asset"].get("extras"): assert "nova_body_atelier" not in doc["asset"]["extras"]
doc["asset"].setdefault("extras",{})["nova_body_atelier"]=step
names={n["name"]:n for n in doc["nodes"]}
joints={doc["nodes"][v]["name"]:i for i,v in enumerate(doc["skins"][0]["joints"])}
F={5121:"u1",5123:"<u2",5125:"<u4",5126:"<f4"}
D={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}
PARTS={"Torso":2250,"Pauldron_L":1012,"Pauldron_R":1012,"Arms":3167,"Legs":3842,"Belt":1436,"Cape":321}

def read(i):
    a=doc["accessors"][i];v=doc["bufferViews"][a["bufferView"]]
    dt=np.dtype(F[a["componentType"]]); n=D[a["type"]]
    return np.ndarray(shape=(a["count"],n),dtype=dt,buffer=data,
                      offset=v.get("byteOffset",0)+a.get("byteOffset",0),
                      strides=(v.get("byteStride",n*dt.itemsize),dt.itemsize)).copy()

def put(x,source,index=False,position=False):
    a=dict(doc["accessors"][source]); a.pop("min",None);a.pop("max",None);a.pop("byteOffset",None)
    data.extend(bytes(-len(data)%4))
    a["count"]=len(x);a["bufferView"]=len(doc["bufferViews"])
    b=np.asarray(x,dtype=F[a["componentType"]]).tobytes()
    doc["bufferViews"].append({"buffer":0,"byteLength":len(b),"byteOffset":len(data),"target":34963 if index else 34962})
    data.extend(b)
    if position:a["min"],a["max"]=x.min(0).tolist(),x.max(0).tolist()
    doc["accessors"].append(a)
    return len(doc["accessors"])-1

native=lambda p:(p[0],-p[2],p[1])
gltf=lambda p:(p[0],p[2],-p[1])
prims={n:doc["meshes"][names[n]["mesh"]]["primitives"][0] for n in PARTS}
old_geo={n:{k:read(i) for k,i in p["attributes"].items()} for n,p in prims.items()}
tris={n:read(p["indices"]).reshape((-1,3)) for n,p in prims.items()}
tree={}
for n in PARTS:
    tree[n]=BVHTree.FromPolygons([Vector(v) for v in old_geo[n]["POSITION"]],tris[n].tolist(),all_triangles=True)

def smooth(a,b,x):
    u=np.clip((x-a)/(b-a),0.,1.)
    return u*u*(3-2*u)

def gate(a,b,c,d,x):
    return smooth(a,b,x)*(1-smooth(c,d,x))

offsets={}
def shift(n,p,weights,jj):
    X,Y,Z=p.T; ax=np.abs(X); sign=np.sign(X); d=np.zeros_like(p)
    if step==3:
        # Controlled local displacements in neutral game metres. Joint centres
        # retain the original location and existing skin blends.
        if n=="Torso":
            px=gate(1.274,1.350,1.47,1.525,Y)*smooth(.048,.142,ax)
            d[:,0]=sign*.009*px
            d[:,1]=.006*px
            d[:,2]=-.005*gate(1.269,1.365,1.454,1.490,Y)*(1-smooth(-.12,-.035,Z))
        elif n.startswith("Pauldron"):
            shell=gate(1.35,1.43,1.57,1.623,Y)
            d[:,0]=sign*.014*shell*smooth(.16,.29,ax)
            d[:,1]=.011*shell*smooth(.18,.270,ax)
            d[:,2]=.007*shell*smooth(.228,.33,ax)
            lower=gate(1.34,1.381,1.429,1.472,Y)
            d[:,0]-=sign*.007*lower
        elif n=="Arms":
            d[:,0]=sign*(.004*gate(1.23,1.294,1.362,1.413,Y)-.006*gate(1.145,1.167,1.205,1.229,Y))
            d[:,2]=.008*gate(1.14,1.17,1.20,1.235,Y)*(1-smooth(-.12,-.045,Z))-.004*gate(.96,1.009,1.105,1.15,Y)
        elif n=="Legs":
            thigh=gate(.655,.727,.858,.951,Y)
            d[:,0]=sign*thigh*(.007*smooth(.09,.177,ax))
            knee=gate(.442,.490,.585,.624,Y)
            d[:,2]=.006*knee*(1-smooth(-.13,-.075,Z))
            # Toe box narrows towards the nose without lifting the contact sole.
            toe=gate(.03,.062,.102,.163,Y)*(1-smooth(-.181,-.106,Z))
            d[:,0]-=sign*.009*toe*smooth(.135,.183,ax)
            d[:,2]=np.maximum(d[:,2],.008*toe)
        elif n=="Belt":
            d[:,0]=sign*.004*smooth(.061,.162,ax)*gate(.944,.983,1.032,1.067,Y)
    elif step==4 and n=="Cape":
        # Physical deeper S pleats, not an albedo edit. Keep x/z adjustment
        # zero at anchors, zero at the spine, and continuity through folds.
        drop=np.clip((1.455-Y)/1.41,0,1)
        side=np.clip(ax/.42,0,1)
        d[:,0]=X*.033*drop**1.24
        d[:,2]=drop**1.12*(.014*np.sin(X*39.+drop*1.9)+.011*np.sin(X*22.-drop*2.2))
        d[:,2]+=.013*drop*side
        d[:,1]=.009*np.sin(X*33)*drop**2
    elif step==5:
        # Move only skinned overlays around the hinge axes, from actual
        # poses checked in verify_atelier_poses.py. Preserve glove, face,
        # garment and animation transforms. Small bevel seating, not scale.
        idx=np.arange(len(p)); added=idx>=PARTS[n]
        dom=jj[idx,np.argmax(weights,axis=1)]
        masked=lambda stem: np.isin(dom,[joints[stem+".L"],joints[stem+".R"]])
        if n=="Arms":
            pocket=gate(1.100,1.150,1.224,1.269,Y)*added*masked("forearm")
            d[:,0]=sign*.005*pocket
            d[:,1]=-.013*pocket
            d[:,2]=-.002*pocket
        if n=="Legs":
            top=gate(.515,.547,.610,.654,Y)*added*masked("shin")
            d[:,1]=-.006*top
            d[:,2]=-.004*top
            ankle=gate(.108,.135,.181,.245,Y)
            # The collision probe showed adjacent cuffs compressing in crouch.
            # Move the rigid shin lip up, and the topmost boot lip down.
            d[:,1]+=.017*ankle*masked("shin")-.006*ankle*masked("foot")
            d[:,2]+=-.002*ankle*masked("shin")
        if n.startswith("Pauldron"):
            inner=gate(1.424,1.455,1.570,1.640,Y)*(1-smooth(.197,.258,ax))
            d[:,1]=.005*inner*added
            d[:,0]=sign*.008*inner
    return d

BANK={}
def plate(part,name,p,bone,color,edge,depth=.004,inset=.06,s=1,fit=False,base_plane=None):
    pts=[(x*s,y,z) for x,y,z in p]; n=len(pts)
    if fit:
        projected = []
        for x,y,z in pts:
            hit=tree[part].ray_cast(Vector((x,y,-1)),Vector((0,0,1)),1.2)[0]
            projected.append((x,y,min(z,hit.z) if hit is not None else z))
        pts=projected
    area=sum(x*y2-x2*y for (x,y,_),(x2,y2,_) in zip(pts,pts[1:]+pts[:1]))
    if area>0:pts.reverse()
    cx=sum(v[0] for v in pts)/n;cy=sum(v[1] for v in pts)/n;cz=sum(v[2] for v in pts)/n
    contour=pts+[(cx+(x-cx)*(1-inset),cy+(y-cy)*(1-inset),z-depth) for x,y,z in pts]+[(cx,cy,cz-depth-.002)]
    faces=[]
    for k in range(n):
        j=(k+1)%n
        faces.extend(((k,j,j+n,k+n),(k+n,j+n,2*n)))
    m=bpy.data.meshes.new(name);m.from_pydata([native(v) for v in contour],[],faces);m.update();m.calc_loop_triangles()
    va,ia=BANK.setdefault(part,([],[]))
    for t in m.loop_triangles:
        normal=gltf(t.normal); c=edge if t.polygon_index%2==0 else color
        for vi in t.vertices:
            x,y,z=contour[vi]
            uv=(x*3.55+z*.36,1-y*3.55+z*.31)
            rgb=tuple(round(np.clip(k,0,1)*65535) for k in c)+(65535,)
            va.append(((x,y,z),normal,uv,rgb,(joints[bone],0,0,0),(1.,0.,0.,0.)))
            ia.append(len(va)-1)
    bpy.data.meshes.remove(m)

def seal(part,name,x,y,z,rx,ry,bone,c,s=1):
    from math import tau,sin,cos
    p=[(x+rx*cos(i*tau/6),y+ry*sin(i*tau/6),z) for i in range(6)]
    plate(part,name,p,bone,c,(.075,.082,.101),depth=.002,s=s)

DARK=(.106,.117,.14)
CARBON=(.17,.193,.227)
PEWTER=(.43,.45,.49)
RIFT=(.24,.267,.313)
SILVER=(.78,.80,.84)
BOUND=(.43,.085,.102)
CRIMSON=(.67,.05,.078)
BRASS=(.57,.43,.329)
if step==4:
    for s in (-1,1):
        side="R" if s>0 else "L"
        shoulder=f"shoulder.{side}"; arm=f"upper_arm.{side}"; fore=f"forearm.{side}"
        thigh=f"thigh.{side}"; shin=f"shin.{side}"; foot=f"foot.{side}"; pauldron=f"Pauldron_{side}"
        # Slotted alloy locks and lower shoulder hinge plate back to the support.
        plate(pauldron,"Pauldron edge cap",[(.204,1.581,-.156),(.249,1.581,-.136),(.274,1.566,-.125),(.261,1.56,-.136),(.229,1.563,-.149),(.201,1.568,-.167)],
            shoulder,PEWTER,DARK,s=s,fit=True)
        plate(pauldron,"Retainer claw",[(.293,1.468,-.156),(.330,1.463,-.128),(.335,1.444,-.121),(.311,1.430,-.129),(.289,1.436,-.148)],
            shoulder,BOUND,CARBON,s=s,fit=True)
        for i in range(2):
            seal(pauldron,"Hinge axis plug",.307+i*.012,1.451-i*.015,-.149+i*.009,.004,.005,shoulder,PEWTER,s)
        # Thorax tie and pauldron leading seam intentionally read in silhouette.
        plate("Torso","Clavicle harness eyelet",[(.120,1.484,-.184),(.137,1.482,-.176),(.152,1.469,-.171),
             (.149,1.453,-.178),(.133,1.451,-.184),(.117,1.466,-.192)],"chest",RIFT,DARK,s=s,fit=True)
        seal("Torso","Harness plated pin",.135,1.469,-.199,.008,.006,"chest",BRASS,s)
        for i in range(3):
            y=1.31-i*.052;x=.093-i*.010
            plate("Torso","Breastplate offset seam",[(x-.005,y+.002,-.17),(x+.018,y+.012,-.155),(x+.014,y+.004,-.157),(x-.008,y-.005,-.169)],
                "chest" if i==0 else "spine",CARBON,DARK,s=s,fit=True)
        # Fittings recessed within articulated, black elbow and wrist.
        plate("Arms","Elbow solid bushing",[(.294,1.239,-.104),(.317,1.223,-.099),(.319,1.204,-.093),
             (.299,1.194,-.099),(.284,1.211,-.113)],
            fore,RIFT,DARK,s=s,fit=True)
        seal("Arms","Elbow pin",.304,1.214,-.118,.008,.009,fore,PEWTER,s)
        for i in range(3):
            y=1.137-i*.021; x=.271+i*.001
            plate("Arms","Three forearm cooling slots",[(x-.009,y+.002,-.151),(x+.009,y+.006,-.145),(x+.008,y+.002,-.146),(x-.009,y-.004,-.153)],
                fore,CARBON,DARK,s=s,fit=True,depth=.0018)
        # Thigh latch into combat weave, knee cap exchange tracks, and heel guard.
        plate("Legs","Suspension hip link",[(.154,.938,-.105),(.180,.930,-.116),(.195,.906,-.108),(.182,.882,-.131),(.149,.888,-.141)],
            thigh,RIFT,DARK,s=s,fit=True)
        seal("Legs","Hip hinge disc",.175,.913,-.140,.008,.009,thigh,PEWTER,s)
        seal("Legs","Knee pivot on side",.167,.563,-.135,.008,.009,shin,PEWTER,s)
        plate("Legs","Upper ankle cuff",[(.095,.184,-.097),(.129,.195,-.109),(.165,.187,-.098),(.180,.165,-.091),
             (.161,.149,-.102),(.119,.156,-.112),(.090,.161,-.104)],
            shin,RIFT,DARK,s=s,fit=True)
        for i in range(2):
            y=.091-i*.018
            plate("Legs","Boot flexible toe seam",[(.100,y,-.201),(.151,y+.006,-.199),(.174,y,-.194),(.171,y-.004,-.195),(.120,y-.007,-.201)],
                foot,CARBON,DARK,s=s,fit=True,depth=.0019)
        for x,y,z in [(.082,1.018,-.180),(.127,1.012,-.159),(.164,1.008,-.142)]:
            seal("Belt","Recessed closure press-stud",x,y,z,.003,.004,"hips",BRASS,s)

def mend_rigid_weights(part, vals):
    """Remove unrelated limb ownership seen in evaluated production poses.

    A forearm weight on thigh plate made a 5 mm edge over 50 cm in aim. Cap the
    animation authority to anatomically related joints. No bones or clips move.
    """
    js=vals["JOINTS_0"]; ws=vals["WEIGHTS_0"]; pts=vals["POSITION"]
    fixed=0
    for k,(x,y,z) in enumerate(pts):
        side="L" if x<0 else "R"
        if part=="Belt":
            allowed={"hips"}
            fallback="hips"
        elif part=="Legs":
            allowed={"hips",f"thigh.{side}",f"shin.{side}",f"foot.{side}"}
            fallback=f"thigh.{side}" if y>.59 else f"shin.{side}" if y>.155 else f"foot.{side}"
        elif part=="Torso":
            allowed={"hips","spine","chest"}
            fallback="chest" if y>=1.29 else "spine"
        elif part=="Arms":
            allowed={f"{name}.{side}" for name in ("shoulder","upper_arm","forearm","hand")}
            fallback=f"upper_arm.{side}" if y>=1.235 else f"forearm.{side}"
        else:
            continue
        # Old carrier mesh around knees/elbows needs a continuous blend, not
        # a hard skin boundary. New armor plates are already rigid per bone.
        if k<PARTS[part] and part=="Legs" and .46<y<.64:
            blend=float(smooth(.46,.64,y))
            js[k,:]=[joints[f"thigh.{side}"],joints[f"shin.{side}"],0,0]
            ws[k,:]=[blend,1-blend,0,0]
            fixed+=1
            continue
        if k<PARTS[part] and part=="Arms" and 1.14<y<1.25:
            blend=float(smooth(1.14,1.25,y))
            js[k,:]=[joints[f"upper_arm.{side}"],joints[f"forearm.{side}"],0,0]
            ws[k,:]=[blend,1-blend,0,0]
            fixed+=1
            continue
        if k<PARTS[part] and part=="Torso" and y>1.22:
            blend=float(smooth(1.22,1.37,y))
            js[k,:]=[joints["chest"],joints["spine"],0,0]
            ws[k,:]=[blend,1-blend,0,0]
            fixed+=1
            continue
        ok={joints[name] for name in allowed}
        bind={}; replaced=False
        for joint,weight in zip(js[k],ws[k]):
            if weight<=1e-8:continue
            j=int(joint)
            if j not in ok:
                j=joints[fallback];replaced=True
            bind[j]=bind.get(j,0)+float(weight)
        if not replaced:continue
        avg=sum(bind.values())
        if avg<1e-7:continue
        js[k,:]=0;ws[k,:]=0
        for i,(j,weight) in enumerate(sorted(bind.items(),key=lambda q:-q[1])):
            js[k,i]=j;ws[k,i]=weight/avg
        fixed+=1
    if fixed: print(part,"corrected invalid cross-limb skin influences:",fixed)
    return fixed>0

for n,prim in prims.items():
    vals=old_geo[n]
    before=vals["POSITION"]; d=shift(n,before,vals["WEIGHTS_0"],vals["JOINTS_0"])
    added, ix=BANK.get(n,([],[])); original_len=len(before)
    vals["POSITION"]=before+d
    reweighted=step==5 and mend_rigid_weights(n,vals)
    if step==4:
        recolor=vals["COLOR_0"].astype(np.float64)/65535
        if n!="Cape":
            pos=vals["POSITION"];x,y,z=pos.T
            contact=(.934+.066*np.cos(x*91+y*37)**2)*(.97+.03*np.sin(y*29-z*26)**2)
            neutral=(recolor[:,:3].max(axis=1)-recolor[:,:3].min(axis=1)<.10)
            contact[neutral]=np.maximum(.988,contact[neutral])
            recolor[:,:3]*=contact[:,None]
        vals["COLOR_0"]=np.rint(np.clip(recolor,0,1)*65535).astype("<u2")
    # Build actual decoupled structural polygon additions; original texture and
    # animation data is retained even when indices change.
    for k,nm in enumerate(("POSITION","NORMAL","TEXCOORD_0","COLOR_0","JOINTS_0","WEIGHTS_0")):
        if added:
            vals[nm]=np.concatenate((vals[nm],np.asarray([v[k] for v in added],dtype=vals[nm].dtype)))
        if nm=="NORMAL" and not np.allclose(d,0):
            # Bake spatial normal change from the local triangle normal delta,
            # preserving authored smoothing across existing seams.
            prev_tri=before[tris[n]]
            now_tri=vals["POSITION"][:original_len][tris[n]]
            old=np.cross(prev_tri[:,1]-prev_tri[:,0],prev_tri[:,2]-prev_tri[:,0])
            new=np.cross(now_tri[:,1]-now_tri[:,0],now_tri[:,2]-now_tri[:,0])
            old_n=np.linalg.norm(old,axis=1)[:,None]; new_n=np.linalg.norm(new,axis=1)[:,None]
            change=(new/np.maximum(1e-9,new_n)-old/np.maximum(1e-9,old_n))*np.minimum(old_n,new_n)
            delta=np.zeros((original_len,3),np.float32); avg=np.zeros((original_len,1),np.float32)
            for corner in range(3):
                np.add.at(delta,tris[n][:,corner],change)
                np.add.at(avg,tris[n][:,corner],np.minimum(old_n,new_n))
            vals[nm][:original_len]+=delta/np.maximum(1e-9,avg)
            vals[nm][:original_len]/=np.maximum(1e-9,np.linalg.norm(vals[nm][:original_len],axis=1)[:,None])
        if added or nm in ("POSITION","NORMAL") and np.any(d) or (step==4 and nm=="COLOR_0") or (reweighted and nm in ("JOINTS_0","WEIGHTS_0")):
            prim["attributes"][nm]=put(vals[nm],prim["attributes"][nm],position=nm=="POSITION")
    if added:
        new=np.concatenate((tris[n].reshape((-1,1)),np.asarray(ix,dtype="<u2").reshape((-1,1))+original_len))
        prim["indices"]=put(new,prim["indices"],index=True)
    print(n, "max displacement mm",round(float(np.linalg.norm(d,axis=1).max()*1000),2), "new tris",len(ix)//3)

T=sum(doc["accessors"][p["indices"]]["count"]//3 for m in doc["meshes"] for p in m["primitives"])
assert 20000<=T<=25000
data.extend(bytes(-len(data)%4));doc["buffers"][0]["byteLength"]=len(data)
j=json.dumps(doc,separators=(",",":")).encode(); j+=b" "*(-len(j)%4)
destination.parent.mkdir(parents=True,exist_ok=True)
destination.write_bytes(struct.pack("<4sIIII",b"glTF",2,28+len(j)+len(data),len(j),0x4E4F534A)+j+struct.pack("<II",len(data),0x004E4942)+data)
print("Ateliê, pass",step,"/ triangles",T,"/ animations",len(doc["animations"]),"/ bones",len(joints))
