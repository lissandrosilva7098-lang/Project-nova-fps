"""Bake lightweight maker marks onto the fixed exterior of the seven fictional NOVA assets.

blender -b -P build_weapon_maker_marks.py -- --source . --out assets/models/weapons/atelier_marks [--probe]
Coordinates, animation pivots and original mesh resources are unchanged. The only
geometric output is a paint carrier 0.45 mm above the exterior receiving panel.
"""
import argparse
import math
from pathlib import Path
import struct,json,sys
import numpy as np
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

ap=argparse.ArgumentParser();ap.add_argument('--source',type=Path,required=True);ap.add_argument('--out',type=Path,required=True);ap.add_argument('--probe',action='store_true')
args=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
OUT=args.out; OUT.mkdir(parents=True,exist_ok=True)
ROOT=args.source/"assets/models/weapons"
MODELS={
  "caldera":"caldera.glb","lumen":"lumen.glb","meridian":"meridian.glb",
  "relay":"relay_atelier.glb","vesper":"vesper.glb","zephyr":"zephyr_atelier.glb",
  "nemesis":("nemesis_body.obj","nemesis_frame.obj","nemesis_stock.obj")
}

def glb(filename):
    d=filename.read_bytes(); count=struct.unpack_from('<I',d,12)[0]; doc=json.loads(d[20:20+count]); buf=d[28+count:]
    nodes=doc["nodes"]; parents={c:i for i,n in enumerate(nodes) for c in n.get("children",[])}
    def acc(idx):
        row=doc["accessors"][idx]; v=doc["bufferViews"][row["bufferView"]]; typ=np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[row["componentType"]]); width={"SCALAR":1,"VEC3":3}[row["type"]]
        return np.ndarray((row["count"],width),dtype=typ,buffer=buf,offset=v.get("byteOffset",0)+row.get("byteOffset",0),strides=(v.get("byteStride",width*typ.itemsize),typ.itemsize))
    mats={}
    def world(i):
        if i not in mats:
            n=nodes[i]; m=np.eye(4)
            if "matrix" in n:m=np.asarray(n["matrix"]).reshape(4,4).T
            else:
                x,y,z,w=n.get("rotation",[0,0,0,1])
                m[:3,:3]=np.array(Quaternion((w,x,y,z)).to_matrix())*np.array(n.get("scale",[1,1,1]))[None,:]
                m[:3,3]=n.get("translation",[0,0,0])
            mats[i]=(world(parents[i])@m) if i in parents else m
        return mats[i]
    vs=[];fs=[];names=[]
    for i,n in enumerate(nodes):
        if "mesh" not in n:continue
        for p in doc["meshes"][n["mesh"]]["primitives"]:
            vv=acc(p["attributes"]["POSITION"]); ff=acc(p["indices"]).reshape((-1,3)); mm=world(i); vv=vv@mm[:3,:3].T+mm[:3,3]
            if np.linalg.det(mm[:3,:3])<0:ff=ff[:,[0,2,1]]
            fs.extend((ff+len(vs)).tolist());vs.extend(vv.tolist())
            name=doc["materials"][p["material"]].get("name","") if "material" in p else ""
            names.extend([name]*len(ff))
    return vs,fs,names

def obj(files):
    vs=[];fs=[];names=[]
    for p in files:
        base=len(vs)
        for line in p.read_text().splitlines():
            v=line.split()
            if not v:continue
            if v[0]=="v": vs.append(tuple(map(float,v[1:4])))
            if v[0]=="f":
                face=[int(x.split("/")[0])-1+base for x in v[1:]]
                for i in range(1,len(face)-1): fs.append([face[0],face[i],face[i+1]]);names.append(p.stem)
    return vs,fs,names

def info(name,filename):
    return glb(ROOT/"aurora"/filename) if isinstance(filename,str) else obj(ROOT/x for x in filename)

def ray(tree,side,z,y):
    return tree.ray_cast(Vector((side*2,y,z)),Vector((-side,0,0)),2.4)

def probe():
    for name,fn in MODELS.items():
        v,f,k=info(name,fn); tree=BVHTree.FromPolygons(v,f,all_triangles=True); print("\n",name,np.min(v,0),np.max(v,0),set(k))
        zs=np.arange(-.72,.32,.021)
        print("z0",zs[0],"zstep",round(zs[1]-zs[0],3))
        for y in reversed(np.arange(-.11,.12,.015)):
            out=""
            for z in zs:
                x,n,idx,_=ray(tree,1,z,y)
                if x is None or abs(n.x)<.45:out+=" ";continue
                tag=k[idx].lower()
                out+= "W" if ("tit" in tag or "cer" in tag or "body" in tag) else "B" if ("gra" in tag or "frame" in tag) else "x"
            print(f"y={y:+.3f}",out)
if args.probe:
    probe();sys.exit()

# Design coordinates biased to the rear-middle of each fixed housing rather
# than the barrel, operating pieces, sockets, or moving animation parts.
STYLE={
 "lumen":(-.103,.035,.064,.014,"LUMEN 1","L1","orb","#8FBED3"),
 "vesper":(-.138,-.027,.075,.018,"VESPER S9","S9","chevron","#D58B44"),
 "caldera":(-.109,.027,.105,.027,"CALDEIRA M6","M6","prism","#B9553F"),
 "meridian":(-.104,.027,.105,.023,"MERIDIAN 7","M7","orbital","#5E9D86"),
 "relay":(-.135,.035,.092,.024,"RELAY 03","R3","signal","#56ABB9"),
 "zephyr":(-.048,.058,.096,.022,"ZEFIRO P2","Z2","air","#4978AA"),
 "nemesis":(-.030,.028,.092,.023,"NEMESIS VX","VX","vortex","#9577C8"),
}

def locate(tree,names,side,params):
    z0,y0,width,height,*_=params
    winners=[]
    for scale in (1,.90,.80,.70,.60,.52):
        w=width*scale; h=height*scale*.87
        for dz in np.linspace(-.148,.126,43):
            for dy in np.linspace(-.031,.036,23):
                z=z0+dz;y=y0+dy
                samples=[ray(tree,side,z+(i/7-.5)*w,y+(j/4-.5)*h) for i in range(8) for j in range(5)]
                if any(p is None or abs(n.x)<.68 for p,n,_,_ in samples):continue
                depth=[p.x for p,_,_,_ in samples]
                delta=max(depth)-min(depth)
                if delta>.0072:continue
                faces=[names[i] for _,_,i,_ in samples]; name=max(set(faces),key=faces.count)
                bad=sum(("indi" in f.lower() or " luz" in f.lower() or "core" in f.lower() or "guia" in f.lower() or "inscr" in f.lower()) for f in faces)
                if bad>3:continue
                spread=float(np.std(depth))
                quality=(faces.count(name)/len(faces))*1.4+sum(abs(n.x) for _,n,_,_ in samples)/len(samples)-180*spread
                quality-=5*abs(dz)+6*abs(dy)+(1-scale)*1.45+bad*.18
                winners.append((quality,z,y,w,h,name,delta))
        if winners and max(w[0] for w in winners)>1.78:break
    if not winners: raise RuntimeError(f"No sufficiently even receiving panel: {params}, side {side}")
    return max(winners)

FONT={
 "A":"01110100011000111111100011000110001","B":"11110100011000111110100011000111110","C":"01111100001000010000100001000001111",
 "D":"11110100011000110001100011000111110","E":"11111100001000011110100001000011111","F":"11111100001000011110100001000010000",
 "I":"11111001000010000100001000010011111","L":"10000100001000010000100001000011111","M":"10001110111010110101100011000110001",
 "N":"10001110011010110011100011000110001","O":"01110100011000110001100011000101110","P":"11110100011000111110100001000010000",
 "R":"11110100011000111110101001001010001","S":"01111100001000001110000010000111110","U":"10001100011000110001100011000101110",
 "V":"10001100011000110001100010101000100","X":"10001100010101000100010101000110001","Y":"10001100010101000100001000010000100",
 "Z":"11111000010001000100010001000011111","0":"01110100011001110101110011000101110","1":"00100011000010000100001000010001110",
 "2":"01110100010000100010001000100011111","3":"11110000010000101110000010000111110","6":"01110100001000011110100011000101110",
 "7":"11111000010001000100010000100001000","9":"01110100011000101111000010000101110"
}
SIGILS={
 "orb":"M28 22 C13 25 12 49 30 51 C23 45 20 33 28 22 M35 29 L38 35 L43 37 L38 39 L35 45 L33 39 L27 37 L33 35 Z",
 "chevron":"M12 27H21L31 39L21 50H12L22 39Z M26 27H34L45 39L34 50H26L37 39Z",
 "prism":"M15 52L30 21L45 52H38L30 34L22 52Z M27 44H33V50H27Z",
 "orbital":"M29 21A17 17 0 1 0 29 55A17 17 0 1 0 29 21 M29 26A12 12 0 1 1 29 50A12 12 0 1 1 29 26 M8 36H24V40H8Z M34 36H50V40H34Z",
 "signal":"M11 43H18L24 31L30 46L36 33L41 40H48V44H39L36 40L30 53L24 40L21 47H11Z",
 "air":"M10 31H27L38 24H46L30 35H10Z M9 39H30L42 32H49L34 43H9Z M14 48H32L43 41H50L36 52H14Z",
 "vortex":"M12 35L22 23H39L26 39H16L26 29H23L16 39H12Z M45 38L35 51H18L31 35H41L31 45H34L41 35H45Z",
}
def lettering(word,x,y,step,color,row_height=None):
    height=row_height or step
    commands=[]
    for letter in word:
        if letter in FONT:
            for j,pixel in enumerate(FONT[letter]):
                if pixel=="1":
                    commands.append(f"M{x+(j%5)*step:.2f} {y+(j//5)*height:.2f}h{step+.13:.2f}v{height+.12:.2f}h-{step:.2f}z")
        x+=6*step
    return '<path d="'+"".join(commands)+'" fill="'+color+'"/>'


def dark_ink(label,name):
    s=label.lower()
    if name=="nemesis":return "body" in s
    return ("cer" in s and any(word in s for word in ("gelo","polar","porcelana"))) or ("tit" in s and "claro" in s)

def decal_markup(i,side,params,bg,name):
    *_,word,index,sigil,accent=params
    col=i%4;row=i//4
    offset=(col*256,row*110)
    dark=dark_ink(bg,name)
    glyph="#182C39" if dark else "#B8CED6"
    second="#344B54" if dark else "#829DAE"
    darkaccent={"lumen":"#326285","nemesis":"#536288","caldera":"#7F403B","meridian":"#356C5C","zephyr":"#345F88"}.get(name,accent) if dark else accent
    out=[f'<g transform="translate({offset[0]} {offset[1]})">',f'<path d="{SIGILS[sigil]}" fill="{darkaccent}" fill-rule="evenodd"/>',
        f'<path d="M60 20H244V22H60Z M62 73H174V75H62Z M10 61H48V63H10Z" fill="{darkaccent}"/>',
        lettering(word,64,23,2.50,glyph,4.15),lettering("NOVA "+index,64,56,1.45,second,1.93),
        f'<path d="M224 52H227V62H224Z M230 49H233V62H230Z M236 53H239V62H236Z M242 47H244V62H242Z" fill="{second}"/>',
        '</g>']
    return ''.join(out),offset

out=['<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="256" viewBox="0 0 1024 256">']
for i,(weapon,filename) in enumerate(MODELS.items()):
    verts,faces,names=info(weapon,filename); tree=BVHTree.FromPolygons(verts,faces,all_triangles=True)
    template=STYLE[weapon]; obj_rows=["# NOVA atelier cosmetic surface; no gameplay geometry",f"o {weapon}_maker_marks"]
    n_index=0
    source_ink=None
    for side in (1,-1):
        _,z,y,w,h,bg,delta=locate(tree,names,side,template)
        if source_ink is None:
            markup,offset=decal_markup(i,side,template,bg,weapon);out.append(markup);source_ink=bg
        elif dark_ink(source_ink,weapon)!=dark_ink(bg,weapon):
            raise RuntimeError(f"{weapon} panel polarity mismatch across sides")
        cols,rows=9,5
        ids={}
        for j in range(rows):
            for k in range(cols):
                u=float(k)/(cols-1);v=float(j)/(rows-1)
                z0=z+(0.5-u)*w*side;y0=y+(v-0.5)*h
                pos,normal,_,_=ray(tree,side,z0,y0)
                if pos is None:raise RuntimeError("selected mesh patch is discontinuous")
                # This 0.45 mm paint stand-off is well inside the silhouette.
                n_index+=1;ids[(j,k)]=n_index
                obj_rows.append(f"v {pos.x+side*.00045:.7f} {pos.y:.7f} {pos.z:.7f}")
                tu=(offset[0]+u*254.0+1.0)/1024.0;tv=1.0-(offset[1]+(1-v)*86.0+4.0)/256.0
                obj_rows.append(f"vt {tu:.7f} {tv:.7f}")
        for j in range(rows-1):
            for k in range(cols-1):
                a,b,c,d=(ids[q] for q in ((j,k),(j,k+1),(j+1,k+1),(j+1,k)))
                for triplet in ((a,b,c),(a,c,d)):
                    obj_rows.append("f "+" ".join(f"{v}/{v}" for v in triplet))
        print(weapon,side,[round(float(t),4) for t in (z,y,w,h,delta)],bg)
    (OUT/(weapon+"_mark.obj")).write_text('\n'.join(obj_rows)+'\n',encoding='utf-8')

(OUT/'marcas.svg').write_text('\n'.join(out+['</svg>'])+'\n',encoding='utf-8')
