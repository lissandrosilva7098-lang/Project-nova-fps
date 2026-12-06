"""Bake original NOVA material atlas on the approved GLB. No position, skin, or index edits.
Usage: python3 hero_finish.py baseline.glb polished.glb textures/
Dependencies: numpy and Pillow; original generated maps, no external image pack.
"""
from pathlib import Path
import json,struct,numpy as np
def parse(p):
 raw=Path(p).read_bytes();ln=struct.unpack_from('<I',raw,12)[0];return json.loads(raw[20:20+ln]),bytearray(raw[28+ln:])
SZ={5121:'u1',5126:'<f4',5123:'<u2',5125:'<u4'}
N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def read(doc,buf,i):
 a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']];dt=np.dtype(SZ[a['componentType']]);n=N[a['type']];return np.ndarray((a['count'],n),dt,buf,v.get('byteOffset',0)+a.get('byteOffset',0),(v.get('byteStride',n*dt.itemsize),dt.itemsize)).copy()
def islands(i,n):
 parent=list(range(n))
 def find(i):
  while parent[i]!=i:
   i,parent[i]=parent[i],parent[parent[i]]
  return i
 for a,b,c in i:
  p=find(a);parent[find(b)]=p;parent[find(c)]=p
 sets={}
 for v in range(n):sets.setdefault(find(v),[]).append(v)
 return sorted(sets.values(),key=lambda x:x[0])
from PIL import Image,ImageDraw
import hashlib,sys
source,out,texdir=map(Path,sys.argv[1:])
doc,buf=parse(source)
assert hashlib.sha256(source.read_bytes()).hexdigest()=="07c3d399475a3cd9181c33c4c761a82c3fce83ba390a3aef1aa27bde8a5fea9a","Expected exact approved NOVA .28 GLB"
PARTS=("Arms","Legs","Belt","Pauldron_L","Pauldron_R","Torso")
S=256; SIDE=4; TEX=S*SIDE; INSET=13
def category(name,j,group,values):
 rgb=np.median(values["COLOR_0"][group,:3]/65535,axis=0)
 r,g,b=rgb
 if name=="Torso" and j==6:return 5 # the outer left breast plate carries the serial stencil
 if name=="Pauldron_L" and j==1:return 10 # asymmetric red squad plate
 if name=="Legs" and j%17==13:return 13
 if name=="Belt":
  if r>.42 and r>g+.08:return 12
  return 11 if r>g+.04 else 1
 if r>g+.12 and r>b+.1:
  return 3 if "Pauldron" in name and j<2 else 14
 if r<.2:
  if (name=="Arms" and (j in (0,7) or j>13)) or (name=="Legs" and j%17 in (0,14)) or (name=="Torso" and j in (0,9,18)):
   return 0
  return 1
 if r>.7:
  return 4 if name=="Torso" and j==2 else 6 if name=="Torso" else 7 if name=="Arms" else 9
 if r>.43:return 8
 return 2

def map_group(positions,group,idx):
 p=positions[group].astype(np.float64); w=p[:,[0,2]]
 centered=w-w.mean(axis=0)
 # Fit horizontal tangent to projected parts, consistent rightward for stencils.
 _,axes=np.linalg.eigh(centered.T@centered)
 axis=axes[:,-1]
 if axis[0]<0:axis=-axis
 if abs(axis[0])<.1 and axis[1]<0:axis=-axis
 if idx in (4,5,6,10):axis=np.array([-1.,0.]) # the hero faces -Z: negative X reads screen-right
 u=centered@axis; v=-p[:,1]
 a=np.stack((u,v),axis=1)
 lo=a.min(axis=0); hi=a.max(axis=0)
 normalized=(a-lo)/np.maximum(hi-lo,1e-6)
 return ((normalized*(S-INSET*2)+INSET)+np.array([(idx%SIDE)*S,(idx//SIDE)*S]))/TEX

for node in doc["nodes"]:
 name=node["name"]
 if name not in PARTS:continue
 primitive=doc["meshes"][node["mesh"]]["primitives"][0]
 vals={k:read(doc,buf,i) for k,i in primitive["attributes"].items()}
 index=read(doc,buf,primitive["indices"]).reshape(-1,3)
 geo=islands(index,len(vals["POSITION"])); uv=np.empty_like(vals["TEXCOORD_0"])
 glove_uv = [v for g in geo[14:] for v in g] if name=="Arms" else []
 if glove_uv: uv[glove_uv]=map_group(vals["POSITION"],glove_uv,1)
 for j,group in enumerate(geo):
  if glove_uv and j>=14:continue
  idx=category(name,j,group,vals)
  uv[group]=map_group(vals["POSITION"],group,idx)
 ai=primitive["attributes"]["TEXCOORD_0"]; a=doc["accessors"][ai];v=doc["bufferViews"][a["bufferView"]]
 assert a["componentType"]==5126 and a["type"]=="VEC2" and v.get("byteStride",8)==8
 assert uv.nbytes==v["byteLength"] and np.isfinite(uv).all() and uv.min()>0 and uv.max()<1
 off=v.get("byteOffset",0);buf[off:off+uv.nbytes]=uv.astype("<f4").tobytes()

NEW="atelier_finish"
doc["asset"].setdefault("extras",{})["nova_material_finish"]=NEW
j=json.dumps(doc,separators=(",",":")).encode();j+=b" "*(-len(j)%4)
out.write_bytes(struct.pack("<4sIIII",b"glTF",2,28+len(j)+len(buf),len(j),0x4e4f534a)+j+struct.pack("<II",len(buf),0x004e4942)+buf)

rng=np.random.default_rng(322328)
y,x=np.mgrid[0:S,0:S]; U=x/(S-1);V=y/(S-1)
def grayscale(a):return Image.fromarray(np.uint8(np.clip(a,0,255)),"L")
def glyph(draw,xy,text,size,weight):
 # Pixel hand-lettered station font, for fully reproducible printing without external fonts.
 patterns={
 'N':('1001','1101','1011','1001','1001'),'O':('0110','1001','1001','1001','0110'),
 'V':('1001','1001','1001','1001','0110'),'A':('0110','1001','1111','1001','1001'),
 'R':('1110','1001','1110','1010','1001'),'I':('111','010','010','010','111'),
 '0':('0110','1001','1001','1001','0110'),'7':('1111','0001','0010','0100','0100'),
 '2':('1110','0001','0110','1000','1111'),'8':('0110','1001','0110','1001','0110'),
 '-':('000','000','111','000','000'),' ':('00',)*5}
 x,y=xy
 for char in text:
  rows=patterns[char]
  for j,row in enumerate(rows):
   for i,b in enumerate(row):
    if b=='1':draw.rectangle((x+i*size,y+j*size,x+(i+1)*size-1,y+(j+1)*size-1),fill=weight)
  x+=(len(rows[0])+1)*size
def paint(idx):
 cloth=idx==0; leather=idx==11; crimson=idx in (3,10,14); ceramic=idx in (4,5,6,7,8,9); metal=idx in (2,12,13)
 gentle=rng.normal(0,1,(S,S))
 height=np.zeros_like(U)
 coat=np.zeros_like(U)+(.955 if ceramic else .96 if crimson else .92 if cloth or leather else .89)
 warm=np.zeros_like(U)
 rough=np.zeros_like(U)+(.455 if ceramic else .43 if crimson else .79 if cloth else .63 if idx==1 else .58 if leather else .46)
 metallic=np.zeros_like(U)+(.08 if ceramic else .16 if crimson else .01 if leather or cloth else .27 if idx==1 else .65)
 ao=np.zeros_like(U)+.97
 # Low-amplitude manufactured grain (stronger relief only in cloth).
 if cloth:
  thread_a=np.sin(2*np.pi*(16*U+V*.3))
  thread_b=np.cos(2*np.pi*(26*V-U*.25))
  spin=(.5+.5*np.sin(2*np.pi*(2*U+2*V)))
  height=.65*(thread_a*(.7-.26*thread_b)+thread_b*(.62-.30*thread_a))*(.72+.28*spin)
  coat-=.072*height
  ao-=np.maximum(height,0)*.018
 elif leather:
  height=.17*np.cos(2*np.pi*(10*U+3*V))*np.sin(2*np.pi*(12*V+U))+gentle*.04
  stitch=np.asarray(grayscale(np.zeros_like(U)))
  m=Image.fromarray(stitch.copy());d=ImageDraw.Draw(m)
  for p in range(20,236,13):
   d.line((21,p,21,p+6),fill=72,width=1);d.line((234,p,234,p+6),fill=72,width=1)
  s=np.asarray(m)/255;coat+=s*.09;height+=s*.7
 else:
  height=.055*gentle+(.10 if metal else .045)*np.cos(2*np.pi*(V*28+U*.22))
  coat+=.007*np.sin(2*np.pi*(V*29+U*4))+.005*gentle
 # Abrasion is restricted to leading/contact lanes in the local chart.
 if ceramic or crimson or metal:
  scratches=Image.new("L",(S,S)); note=ImageDraw.Draw(scratches)
  group_centres={3:[(48,142),(191,77)],10:[(47,139),(193,78)],4:[(38,157),(218,147)],5:[(184,151),(60,117)],6:[(182,156),(58,97)],7:[(47,185),(167,55)],8:[(49,166),(180,148)],9:[(45,177),(186,58)],13:[(60,165),(176,136)]}
  for bx,by in group_centres.get(idx,[(47,147),(195,89)]):
   for k in range(6 if ceramic else 5):
    px=int(bx+rng.normal(0,8));py=int(by+rng.normal(0,14));ll=int(rng.integers(3,15))
    note.line((px,py,px+ll,py-int(ll*.44)),fill=int(rng.integers(35,155)),width=1 if k<5 else 2)
  ss=np.asarray(scratches)/255
  # Scuffs roughen ceramic paint in the direction of contact rather than dirty it.
  coat-=ss*(.27 if ceramic else .35)
  rough+=ss*.21;metallic+=ss*.21;height-=ss*.34
  pocket=np.exp(-(((U-.12)/.095)**2+((V-.64)/.25)**2)) + np.exp(-(((U-.88)/.095)**2+((V-.54)/.25)**2))
  ao-=.04*pocket; coat-=.075*pocket; warm+=.018*pocket
 if idx in (5,10):
  m=Image.new("L",(S,S)); draw=ImageDraw.Draw(m)
  if idx==5:
   draw.line((112,148,173,148),fill=80,width=1)
   glyph(draw,(116,152),"N-07",3,166)
   for z in (113,120,124):draw.line((z,143,z+2,146),fill=145)
  else:
   glyph(draw,(91,119),"NOVA",4,163)
   draw.line((89,142,171,142),fill=145,width=1)
   glyph(draw,(95,147),"ORION",2,129)
   draw.polygon([(127,87),(112,99),(124,96),(127,103),(130,96),(142,99)],fill=155)
  m=np.asarray(m)/255
  coat-=m*.50;rough+=m*.07;height+=m*.10
 scale=.43
 dy,dx=np.gradient(height*scale)
 nv=np.stack((-dx,-dy,np.ones_like(dx)),axis=2);nv/=np.linalg.norm(nv,axis=2)[:,:,None]
 norm=np.uint8(np.clip(np.rint((nv*.5+.5)*255),0,255))
 lighting=np.stack((coat+warm,coat+warm*.34,coat-warm*.32),axis=2)
 albedo=np.uint8(np.clip(np.rint(lighting*255),0,255))
 orm=np.uint8(np.clip(np.rint(np.stack((ao,rough,metallic),axis=2)*255),0,255))
 return albedo,norm,orm

texdir.mkdir(parents=True,exist_ok=True)
atlas={k:Image.new("RGB",(TEX,TEX)) for k in ("albedo","normal","orm")}
for ix in range(SIDE*SIDE):
 pas=(ix%SIDE*S,ix//SIDE*S)
 for k,raster in zip(atlas,paint(ix)):
  atlas[k].paste(Image.fromarray(raster,"RGB"),pas)
for k,img in atlas.items():
 img.save(texdir/f"{NEW}_{k}.png",optimize=True)
print(f"Recharted six existing parts, 3 shared texture lookups + AO; geometry and vertices untouched. Atlas {TEX}×{TEX}.")
