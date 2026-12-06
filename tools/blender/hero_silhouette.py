"""Rebuild NOVA's rigid armor shells in Blender without re-exporting its rig.

Run: blender -b --python-exit-code 1 -P hero_silhouette.py -- base.glb result.glb
The editable parameters below operate in bind-pose game metres (Y up).
"""
import json, math, struct, sys
from pathlib import Path
import bpy
import numpy as np

src,out=map(Path,sys.argv[sys.argv.index("--")+1:])
raw=src.read_bytes()
ln=struct.unpack_from("<I",raw,12)[0]
doc=json.loads(raw[20:20+ln]); buf=bytearray(raw[28+ln:])
names={n["name"]:n for n in doc["nodes"]}
joints={doc["nodes"][v]["name"]:i for i,v in enumerate(doc["skins"][0]["joints"])}
F={5121:"u1",5123:"<u2",5125:"<u4",5126:"<f4"}; N={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}
keys=("POSITION","NORMAL","TEXCOORD_0","COLOR_0","JOINTS_0","WEIGHTS_0")
parts=("Torso","Pauldron_L","Pauldron_R","Arms","Legs","Belt")
banks={n:([],[]) for n in parts}
WHITE=(.85,.86,.88); SILVER=(.54,.575,.62); BLACK=(.099,.112,.134); JOINT=(.205,.216,.222)
RED=(.64,.038,.056); DARK_RED=(.36,.025,.036); STEEL=(.34,.365,.385); BRASS=(.64,.465,.28)
def read(i):
 a=doc["accessors"][i]; v=doc["bufferViews"][a["bufferView"]]; dt=np.dtype(F[a["componentType"]]); n=N[a["type"]]
 return np.ndarray((a["count"],n),dt,buf,v.get("byteOffset",0)+a.get("byteOffset",0),(v.get("byteStride",n*dt.itemsize),dt.itemsize)).copy()
def write(x,old):
 a=dict(doc["accessors"][old]); a.pop("min",None); a.pop("max",None); a.pop("byteOffset",None)
 x=np.asarray(x,dtype=F[a["componentType"]]); z=x.tobytes(); buf.extend(bytes(-len(buf)%4))
 a["count"]=len(x); a["bufferView"]=len(doc["bufferViews"]); view=doc["bufferViews"][doc["accessors"][old]["bufferView"]]
 doc["bufferViews"].append({"buffer":0,"byteLength":len(z),"byteOffset":len(buf),"target":view.get("target",34963 if a["type"]=="SCALAR" else 34962)})
 buf.extend(z)
 if a["type"]=="VEC3" and a["componentType"]==5126:
  a["min"]=x.min(axis=0).tolist(); a["max"]=x.max(axis=0).tolist()
 doc["accessors"].append(a);return len(doc["accessors"])-1
def smooth(x): x=max(0,min(1,x));return x*x*(3-2*x)
def lerp(a,b,t):return (1-t)*a+t*b
def interp(profile,y):
 for a,b in zip(profile,profile[1:]):
  if y<=b[0]:
   t=max(0,min(1,(y-a[0])/(b[0]-a[0]))); return [lerp(c,d,t) for c,d in zip(a[1:],b[1:])]
 return profile[-1][1:]
def triangulate(part,label,positions,faces,colors,bind,s=1):
 # Blender calculates triangulation and smooth vertex normals on each machined shell.
 if s<0: faces=[tuple(reversed(f)) for f in faces]
 p=[(x*s,-z,y) for x,y,z in positions]
 m=bpy.data.meshes.new(label);m.from_pydata(p,[],faces);m.update()
 m.calc_loop_triangles()
 va,ia=banks[part]; off=len(va)
 for i,(x,y,z) in enumerate(positions):
  no=m.vertices[i].normal; weights=bind(y) if callable(bind) else [(bind,1.)]
  ji=[joints[n] for n,w in weights]+[0]*(4-len(weights)); w=[v for n,v in weights]+[0.]*(4-len(weights))
  uv=(x*s*3.68+z*.88,1-y*3.52+z*.30)
  rgb=[round(np.clip(v,0,1)*65535) for v in colors[i]]+[65535]
  va.append(((x*s,y,z),(no.x,no.z,-no.y),uv,rgb,ji,w))
 for t in m.loop_triangles:ia.extend(off+v for v in t.vertices)
 bpy.data.meshes.remove(m)
def adaptive_joint(low,high,start,end):
 def w(y):
  t=smooth((y-start)/(end-start)); return [(low,1.-t),(high,t)]
 return w
def wrap(part,name,profile,lo,hi,a0,a1,color,bone,*,s=1,n=14,v=11,th=.007,sh=.7,arc=0.,offset=0.,ridge=0.):
 # A single two-direction curved plate, with swept rounded outline, crowned centre,
 # and a dark returning lip. Angular limits are radians: zero is front.
 n=max(6,round(n*.73));v=max(5,round(v*.78))
 p=[];f=[];c=[]
 rows=[0.,.033]+[j/(v-1) for j in range(1,v-1)]+[.967,1.]
 cols=[0.,.023]+[i/(n-1) for i in range(1,n-1)]+[.977,1.]
 nc=len(cols);nv=len(rows)
 for jj,t in enumerate(rows):
  for ii,u in enumerate(cols):
   uu=2*u-1; tt=2*t-1
   k=.47+.53*max(0,1-abs(tt)**4)**.60 if sh else 1.
   aa=(a0+a1)*.5+(a1-a0)*uu*.5*lerp(1,k,sh)+arc*(t-.5)
   y=lerp(lo,hi,t)+sh*(hi-lo)*(.145*uu**2*(1-2*t)+.115*uu)
   cx,cz,rx,rz=interp(profile,y)
   e=min(ii,nc-1-ii,jj,nv-1-jj); edge=[-.007,-.001][e] if e<2 else 0.
   # Eased bevel around a flatter sintered plate, with a subtle longitudinal
   # facet break instead of a spherical bulge.
   footprint=min(smooth(t*7),smooth((1-t)*7),smooth(u*8),smooth((1-u)*8))
   feature=(1-min(1,abs(uu+.10+.22*tt)))*ridge
   dome=(th*.46+feature)*footprint
   r=offset+edge+dome
   xx=cx+(rx+r)*math.sin(aa); zz=cz-(rz+r)*math.cos(aa)
   p.append((xx,y,zz))
   grain=.985+.012*math.sin(xxh(xx,y,zz,31,11,13))*math.sin(xxh(xx,y,zz,83,53,31))
   c.append(tuple(grain*val for val in color) if e else tuple(val*.70 for val in color))
 for j in range(nv-1):
  for i in range(nc-1):
   a=j*nc+i; f.append((a,a+nc,a+nc+1,a+1))
 triangulate(part,name,p,f,c,bone,s)
def xxh(x,y,z,a,b,c):return x*a+y*b+z*c
def lamina(part,name,profile,outline,color,bone,s=1,depth=.016,raised=.011,bevel=.11):
 """Form a beveled compound-curvature panel from a deliberate machined outline.

 Outline tuples are (anatomical azimuth, bind height); depth is millimetre-scale.
 Two subdivisions per segment retain angled corners without a hexagonal low-poly
 appearance, and the separate crest runs along the panel's actual centreline.
 """
 a0=sum(a for a,y in outline)/len(outline)
 y0=sum(y for a,y in outline)/len(outline)
 boundary=[]
 for (a,y),(b,z) in zip(outline,outline[1:]+outline[:1]):
  boundary.extend(((a,y),((a+b)*.5,(y+z)*.5)))
 if sum(a*z-y*b for (a,y),(b,z) in zip(boundary,boundary[1:]+boundary[:1]))>0:boundary.reverse()
 p=[]; cs=[]; fs=[]; n=len(boundary)
 for u,r in [(1.,depth-.005),(1.-bevel,depth+.001),(.61,depth+raised*.69)]:
  for a,y in boundary:
   a=lerp(a0,a,u); y=lerp(y0,y,u)
   cx,cz,rx,rz=interp(profile,y)
   p.append((cx+(rx+r)*math.sin(a),y,cz-(rz+r)*math.cos(a)))
   z=(.88 if u==1. else .96 if u==(1.-bevel) else 1.)*(.99+.01*math.sin(a*42+y*27))
   cs.append(tuple(c*z for c in color))
 cx,cz,rx,rz=interp(profile,y0); r=depth+raised
 p.append((cx+(rx+r)*math.sin(a0),y0,cz-(rz+r)*math.cos(a0)));cs.append(color)
 for q in range(n):
  j=(q+1)%n
  fs.extend(((q,j,j+n,q+n),(q+n,j+n,j+2*n,q+2*n),(q+2*n,j+2*n,3*n)))
 triangulate(part,name,p,fs,cs,bone,s)

def wrap360(part,name,profile,color,bone,s=1,n=24):
 p=[]; f=[]; col=[]
 for j,(y,cx,cz,rx,rz) in enumerate(profile):
  for i in range(n):
   a=math.tau*i/n
   p.append((cx+rx*math.sin(a),y,cz-rz*math.cos(a)))
   col.append(tuple(q*(.94+.06*math.cos(a)**2) for q in color))
 for j in range(len(profile)-1):
  for i in range(n):
   a=j*n+i; b=j*n+(i+1)%n; f.append((a,a+n,b+n,b))
 f.append(tuple(range(n)));f.append(tuple(reversed(range(len(p)-n,len(p)))))
 triangulate(part,name,p,f,col,bone,s)
# Shoe polymer sole and low stable ankle. Cross sections move through length,
# lifting into a true toe spring while keeping the unchanged floor contact.
def shoe(s,side):
 part="Legs"; bone="foot."+side;n=16
 rows=[(-.203,.119,.011,.046,.055),(-.192,.119,.031,.017,.067),(-.177,.120,.047,.005,.081),
       (-.151,.122,.051,.005,.101),(-.121,.124,.051,.001,.119),(-.082,.126,.046,.001,.136),
       (-.026,.129,.043,.001,.153),(.020,.129,.042,.001,.149),(.056,.130,.039,.002,.139),(.079,.130,.022,.006,.116),(.087,.130,.008,.028,.085)]
 p=[];f=[];c=[]
 for z,cx,rx,b,t in rows:
  for i in range(n):
   a=math.tau*i/n; sy=math.sin(a); y=lerp(b,t,(sy+1)/2);x=cx+rx*math.cos(a)
   if sy<-.6 and -.180<z<.060:y=b+min(y-b,.010)
   p.append((x,y,z))
   base=BLACK if i>=n//2 or y<.038 else STEEL if z<-.157 or z>-.032 else SILVER if z<-.095 else DARK_RED if z<-.07 else WHITE
   c.append(base)
 for j in range(len(rows)-1):
  for i in range(n):
   a=j*n+i;b=j*n+(i+1)%n;f.append((a,b,b+n,a+n))
 f.extend([tuple(reversed(range(n))),tuple(range(len(p)-n,len(p)))])
 triangulate(part,"Anatomical toe spring and heel cup",p,f,c,bone,s)
# Core silhouette follows ribs and a narrow waist, instead of flat stacked blocks.
TORSO=[(1.024,0,-.009,.116,.113),(1.112,0,-.015,.119,.115),(1.20,0,-.018,.129,.122),
       (1.285,0,-.016,.147,.125),(1.35,0,-.013,.164,.141),(1.417,0,-.013,.174,.151),
       (1.48,0,-.011,.162,.143),(1.532,0,-.005,.119,.104)]
wrap360("Torso","Flexible rib and waist backing",TORSO,BLACK,adaptive_joint("spine","chest",1.225,1.365))
wrap("Torso","Bridged sternum chassis",TORSO,1.247,1.478,-.43,.43,STEEL,"chest",n=12,v=11,th=.012,offset=.009,ridge=.008)
lamina("Torso","Single NOVA ceramic clavicle bridge",TORSO,[(-.73,1.496),(-.39,1.505),(-.24,1.483),(.24,1.483),(.39,1.505),(.73,1.496),(.43,1.417),(.24,1.390),(-.24,1.390),(-.43,1.417)],WHITE,"chest",depth=.030,raised=.007)
lamina("Torso","Central NOVA sword spine",TORSO,[(-.024,1.487),(.024,1.487),(.023,1.422),(0,1.413),(-.023,1.422)],BLACK,"chest",depth=.039,raised=.001)
lamina("Torso","Central NOVA crossed wings",TORSO,[(-.115,1.463),(-.043,1.448),(.043,1.448),(.115,1.463),(.073,1.443),(0,1.434),(-.073,1.443)],BLACK,"chest",depth=.040,raised=.001)
lamina("Torso","Angled sternum light slot gasket",TORSO,[(-.31,1.382),(.31,1.382),(.247,1.339),(-.247,1.339)],BLACK,"chest",depth=.031,raised=.003)
for s in (-1,1):
 side="L" if s<0 else "R"
 lamina("Torso","Swept compound ceramic breast plate",TORSO,[(.22,1.405),(.34,1.460),(.59,1.499),(.88,1.499),(1.26,1.461),(1.33,1.404),(1.23,1.341),(.91,1.310),(.62,1.283),(.46,1.313),(.55,1.354)],WHITE,"chest",s=s,depth=.017,raised=.018)
 lamina("Torso","Dark diagonal breastplate slots",TORSO,[(.83,1.389),(1.08,1.412),(1.19,1.397),(1.14,1.378),(.93,1.364),(.84,1.371)],BLACK,"chest",s=s,depth=.038,raised=.001)
 lamina("Torso","Low chest ventilation liner",TORSO,[(.48,1.316),(.67,1.289),(1.03,1.32),(1.21,1.355),(1.06,1.279),(.70,1.248)],STEEL,"chest",s=s,depth=.022,raised=.006)
 wrap("Torso","Posterior wing",TORSO,1.283,1.493,1.60,2.96,BLACK,"chest",s=s,sh=.8)
 for i in range(3):
  y=1.103+.056*i
  lim=1.38-.19*(2-i)
  lamina("Torso","Interlocking graphite abdominal tasset",TORSO,[(.053,y+.043),(.46,y+.037),(.77,y+.042),(lim,y+.053),(lim-.08,y+.019),(.65,y+.006),(.23,y-.002),(.054,y+.007)],(.305,.330,.370) if i==2 else STEEL,"spine",s=s,depth=.014,raised=.005,bevel=.15)
 lamina("Torso","Recessed NOVA red ventilation bars",TORSO,[(.79,1.357),(.95,1.363),(1.03,1.356),(.95,1.346),(.82,1.342)],RED,"chest",s=s,depth=.042,raised=.001)
 wrap("Torso","Ceramic clavicle trim",TORSO,1.443,1.492,.41,1.04,SILVER,"chest",s=s,n=10,v=5,th=.006,offset=.024,arc=-.36,sh=.51)
 arm="upper_arm."+side;fore="forearm."+side;shoulder="shoulder."+side
 thigh="thigh."+side;shin="shin."+side;foot="foot."+side;part="Pauldron_"+side
 SHOULDER=[(1.337,.242,-.012,.055,.073),(1.383,.246,-.014,.080,.109),
           (1.437,.247,-.015,.084,.119),(1.491,.243,-.017,.086,.123),(1.535,.235,-.018,.076,.115),
           (1.569,.223,-.015,.052,.081),(1.593,.213,-.009,.028,.054),(1.609,.209,-.007,.011,.023)]
 SHOULDER=[(y,cx+.018,cz,rx*.94,rz) for y,cx,cz,rx,rz in SHOULDER]
 wrap360(part,"Rounded tapering pauldron base",SHOULDER,(.61,.031,.054),shoulder,s)
 wrap(part,"Swept crimson deltoid shell",SHOULDER,1.366,1.607,-.59,2.21,RED,shoulder,s=s,n=18,v=16,th=.014,arc=.63,offset=.005,sh=.61,ridge=.012)
 wrap(part,"Silver keyset on red ceramic shoulder",SHOULDER,1.500,1.572,-.39,.67,SILVER,shoulder,s=s,n=10,v=7,th=.007,arc=.72,offset=.020,sh=.67,ridge=.003)
 lamina(part,"Machined near-horizontal shoulder gasket",SHOULDER,[(-.45,1.446),(.05,1.435),(1.14,1.446),(1.96,1.458),(1.84,1.435),(1.12,1.423),(.12,1.408),(-.39,1.427)],BLACK,shoulder,s=s,depth=.032,raised=.001)
 lamina(part,"Crimson shoulder edge shoe",SHOULDER,[(-.19,1.418),(.53,1.413),(1.49,1.433),(1.72,1.410),(1.51,1.382),(.68,1.358),(.03,1.373)],DARK_RED,shoulder,s=s,depth=.022,raised=.008)
 lamina(part,"Shoulder outer alloy hook",SHOULDER,[(1.20,1.534),(1.52,1.545),(1.77,1.526),(1.93,1.461),(1.66,1.475),(1.57,1.505)],STEEL,shoulder,s=s,depth=.033,raised=.007)
 if side=="L":
  lamina(part,"Asymmetric alloy comms clevis",SHOULDER,[(.70,1.558),(1.07,1.557),(1.22,1.543),(1.18,1.513),(.97,1.523),(.84,1.530),(.69,1.516),(.53,1.530)],SILVER,shoulder,s=s,depth=.028,raised=.006)
  lamina(part,"Comms clevis isolation strip",SHOULDER,[(.81,1.552),(1.02,1.551),(1.09,1.540),(.99,1.535),(.80,1.540)],BLACK,shoulder,s=s,depth=.035,raised=.001)
 ARM=[(.927,.266,-.061,.034,.041),(.986,.264,-.061,.037,.045),(1.045,.264,-.060,.042,.055),
      (1.123,.257,-.049,.049,.063),(1.18,.25,-.035,.044,.063),(1.225,.248,-.028,.042,.060),
      (1.283,.234,-.034,.043,.070),(1.333,.229,-.027,.051,.071),(1.38,.220,-.026,.047,.064),(1.44,.219,-.02,.035,.045)]
 wrap360("Arms","Shoulder-to-wrist articulated sleeve",ARM,BLACK,adaptive_joint(fore,arm,1.15,1.255),s)
 lamina("Arms","Articulated sintered forearm shield",ARM,[(-.35,1.149),(.16,1.160),(.69,1.146),(1.19,1.132),(1.45,1.093),(1.35,1.010),(.80,.964),(.38,.968),(.24,.995),(-.30,1.032),(-.48,1.103)],WHITE,fore,s=s,depth=.016,raised=.016)
 lamina("Arms","Open graphite forearm rail detail",ARM,[(.07,1.142),(.26,1.154),(.41,1.134),(.32,1.101),(.22,1.065),(.034,1.072)],STEEL,fore,s=s,depth=.033,raised=.003)
 wrap("Arms","Short gauntlet lock",ARM,.94,1.002,-.90,1.78,RED,fore,s=s,n=10,v=7,th=.011,arc=.43,offset=.008)
 wrap("Arms","Tapered biceps splint",ARM,1.262,1.401,-.41,1.65,SILVER,arm,s=s,n=13,v=10,th=.011,arc=.41,offset=.009)
 wrap("Arms","Flexible vented elbow hollow",ARM,1.170,1.211,.74,2.4,JOINT,fore,s=s,n=9,v=5,th=.008,offset=.005)
 LEG=[(.132,.127,.014,.044,.061),(.166,.132,.012,.046,.069),(.233,.132,.003,.052,.079),
      (.31,.134,-.002,.057,.083),(.392,.135,-.007,.059,.084),(.479,.128,-.018,.057,.085),
      (.535,.123,-.016,.056,.084),(.576,.121,-.017,.060,.081),(.625,.12,-.023,.061,.081),
      (.685,.118,-.030,.068,.094),(.748,.117,-.033,.073,.102),(.822,.112,-.040,.079,.103),
      (.888,.113,-.030,.079,.103),(.947,.116,-.026,.076,.096),(.984,.120,-.020,.074,.082)]
 def leg_weight(y):
  if y<.25:return [(shin,1.)]  # Isolated ankle gaiter below already follows foot.
  return adaptive_joint(shin,thigh,.441,.661)(y)
 # Only the internal lower boot sleeve stops higher; the physical shin plates
 # retain their fitted profiles. Separate small taper keeps the nested gaiter
 # clear instead of trying to stretch rigid ceramic between the foot/shin.
 undersuit=[(.176,.131,.013,.033,.040),(.197,.132,.008,.039,.054)]+LEG[2:]
 wrap360("Legs","Calf and thigh laminated undersuit",undersuit,BLACK,leg_weight,s)
 lamina("Legs","Swept structural thigh ceramic",LEG,[(.48,.938),(.99,.954),(1.51,.930),(1.71,.865),(1.36,.798),(1.34,.744),(.91,.699),(.48,.666),(.08,.683),(-.13,.734),(-.07,.815),(.15,.851)],WHITE,thigh,s=s,depth=.018,raised=.022)
 lamina("Legs","Thigh graphite weight relief slot",LEG,[(.66,.880),(.90,.901),(1.08,.879),(.91,.837),(.77,.811),(.63,.838)],STEEL,thigh,s=s,depth=.044,raised=.002)
 lamina("Legs","Thigh red inset marker",LEG,[(.72,.875),(.79,.882),(.82,.873),(.76,.844),(.69,.842)],RED,thigh,s=s,depth=.046,raised=.001)
 wrap("Legs","Rear/lateral hip harness",LEG,.788,.962,1.47,2.93,STEEL,thigh,s=s,n=12,v=10,th=.011,arc=.21)
 lamina("Legs","Ceramic shaped patella",LEG,[(-.87,.550),(-.61,.576),(.52,.583),(.93,.572),(1.04,.541),(.67,.490),(.22,.473),(-.48,.493),(-.98,.522)],SILVER,shin,s=s,depth=.018,raised=.019)
 lamina("Legs","Knee shallow cooling insert",LEG,[(-.30,.567),(.64,.570),(.54,.548),(-.28,.544)],STEEL,shin,s=s,depth=.040,raised=.002)
 wrap("Legs","Crimson shock collar",LEG,.393,.498,-1.28,1.35,DARK_RED,shin,s=s,n=12,v=7,th=.010,arc=.20,offset=.007)
 lamina("Legs","Twisted anterior greave",LEG,[(.22,.455),(.74,.465),(1.27,.442),(1.54,.393),(1.17,.346),(.94,.268),(.72,.209),(.06,.179),(-.42,.201),(-.61,.273),(-.86,.310),(-.67,.361),(-.23,.397)],WHITE,shin,s=s,depth=.020,raised=.018)
 lamina("Legs","Graphite center of split greave",LEG,[(-.18,.387),(.23,.416),(.35,.380),(.20,.327),(.12,.266),(-.25,.225),(-.42,.250),(-.30,.310)],STEEL,shin,s=s,depth=.042,raised=.001)
 wrap("Legs","Posterolateral calf brace",LEG,.197,.423,1.60,2.96,STEEL,shin,s=s,n=11,v=12,th=.010,arc=.26)
 # Distinct outboard rails, gunmetal cuff with wrapped silver foot collar.
 wrap("Arms","Outer forearm alloy rail",ARM,.994,1.144,1.18,1.89,STEEL,fore,s=s,n=8,v=9,th=.007,arc=-.39,offset=.022,sh=.69)
 wrap("Legs","Split outboard thigh flank",LEG,.734,.918,1.07,1.68,SILVER,thigh,s=s,n=8,v=10,th=.004,arc=.45,offset=.033,sh=.70)
 wrap("Legs","Anterolateral greave seam",LEG,.248,.415,.93,1.44,SILVER,shin,s=s,n=8,v=10,th=.006,arc=.42,offset=.026,sh=.61)
 shoe(s,side)
 ANKLE=[(.088,.126,.008,.047,.057),(.108,.127,.012,.046,.064),(.129,.128,.011,.044,.067),(.159,.130,.010,.037,.048),(.172,.131,.011,.025,.033)]
 wrap360("Legs","Boot fabric under articulation",ANKLE,BLACK,foot,s,n=16)
 lamina("Legs","Contoured ankle instep cage",ANKLE,[(-.75,.100),(-.80,.134),(-.48,.156),(.39,.155),(.80,.146),(1.29,.121),(1.20,.103),(.25,.111),(-.23,.095)],STEEL,foot,s=s,depth=.015,raised=.011)
 lamina("Legs","Boot instep red retention strap",ANKLE,[(-.79,.123),(-.49,.143),(.40,.143),(.93,.135),(.69,.122),(.34,.128),(-.44,.128)],RED,foot,s=s,depth=.028,raised=.002)
BELT=[(.943,0,-.008,.130,.115),(.956,0,-.007,.147,.119),(.987,0,-.007,.151,.121),
      (1.015,0,-.008,.147,.121),(1.039,0,-.009,.132,.112)]
wrap360("Belt","Swept utility webbing",BELT,(.25,.18,.128),"hips")
wrap("Belt","Central polished crescent clasp",BELT,.951,1.026,-.36,.36,STEEL,"hips",n=10,v=9,th=.015,offset=.006)
for s in (-1,1):
 for i in range(2):
  f=.39+.47*i
  lamina("Belt","Harness pouches with rolled edges",BELT,[(f,.969),(f+.05,1.019),(f+.39,1.022),(f+.45,.988),(f+.37,.942),(f+.09,.944)],(.30,.228,.177),"hips",s=s,depth=.018,raised=.006)
  lamina("Belt","Harness retention tongue",BELT,[(f+.16,1.008),(f+.29,1.009),(f+.32,.983),(f+.22,.967),(f+.16,.984)],BRASS,"hips",s=s,depth=.030,raised=.002)
 wrap("Belt","Flank safety webbing",BELT,.962,1.004,1.19,2.33,BRASS,"hips",s=s,n=10,v=6,th=.007,offset=.007)
for name,(vs,is_) in banks.items():
 p=doc["meshes"][names[name]["mesh"]]["primitives"][0]
 orig={k:read(i) for k,i in p["attributes"].items()}; ix=read(p["indices"]).reshape(-1,3)
 if name=="Arms":
  # Lock exact original gloves with their existing skin; replace only armor above cuff.
  keep=ix[np.max(orig["POSITION"][ix,1],axis=1)<.967]
  uniq,back=np.unique(keep, return_inverse=True)
  attrs=[np.concatenate([np.array([v[i] for v in vs]),orig[k][uniq]]) for i,k in enumerate(keys)]
  is_=np.concatenate([is_,back.reshape(-1)+len(vs)])
 else: attrs=[np.array([v[i] for v in vs]) for i,k in enumerate(keys)]
 p["attributes"]={k:write(x,p["attributes"][k]) for k,x in zip(keys,attrs)}
 p["indices"]=write(np.asarray(is_),p["indices"])
 print(name, "triangles",len(is_)//3)
# Trim only unreachable source buffers; referenced animation/bind data copied exactly.
def all_accessors():
 refs=[]
 for m in doc["meshes"]:
  for p in m["primitives"]:
   refs.extend((p["attributes"],k) for k in p["attributes"]);refs.append((p,"indices"))
   for t in p.get("targets",[]):refs.extend((t,k) for k in t)
 for a in doc["animations"]:
  for t in a["samplers"]:refs.extend((t,k) for k in ("input","output"))
 for s in doc["skins"]:refs.append((s,"inverseBindMatrices"))
 return refs
refs=all_accessors(); accessed=sorted(set(a[k] for a,k in refs)); index={x:i for i,x in enumerate(accessed)}
doc["accessors"]=[doc["accessors"][x] for x in accessed]
for a,k in refs:a[k]=index[a[k]]
refs=[a for a in doc["accessors"]+doc.get("images",[]) if "bufferView" in a]
views=[]; compact=bytearray()
for i in sorted(set(a["bufferView"] for a in refs)):
 v=dict(doc["bufferViews"][i]); off=v.get("byteOffset",0)
 compact.extend(bytes(-len(compact)%4)); v["byteOffset"]=len(compact);compact.extend(buf[off:off+v["byteLength"]])
 for a in refs:
  if a["bufferView"]==i:a["_compact_index"]=len(views)
 views.append(v)
for a in refs:a["bufferView"]=a.pop("_compact_index")
doc["bufferViews"]=views;buf=compact
doc["asset"].setdefault("extras",{})["nova_silhouette"]="curved_armor_v2"
buf.extend(bytes(-len(buf)%4));doc["buffers"][0]["byteLength"]=len(buf)
j=json.dumps(doc,separators=(",",":")).encode();j+=b" "*(-len(j)%4)
out.write_bytes(struct.pack("<4sIIII",b"glTF",2,28+len(j)+len(buf),len(j),0x4e4f534a)+j+struct.pack("<II",len(buf),0x004e4942)+buf)
print(len(doc["animations"]),"animations /",len(joints),"bones /",sum(doc["accessors"][p["indices"]]["count"]//3 for m in doc["meshes"] for p in m["primitives"]),"triangles")
