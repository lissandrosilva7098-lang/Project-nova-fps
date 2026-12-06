"""Build the reinforced body in Blender, without replacing existing rig/animations.

blender -b --python-exit-code 1 -P tools/blender/refine_hero_body.py -- INPUT.glb OUTPUT.glb
The accepted input is 97a8090's torso layout. Helmet module is separate. This
script retains legacy skin/animation buffer offsets and replaces only body meshes.
"""
import json
import math
import struct
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

src, dst = map(Path, sys.argv[sys.argv.index("--")+1:])
raw = src.read_bytes()
prefix, version, total, jsize, jtag = struct.unpack_from("<4sIIII",raw)
assert (prefix,version,total,jtag)==(b"glTF",2,len(raw),0x4E4F534A)
g=json.loads(raw[20:20+jsize]); assert len(g["buffers"])==1
start=28+jsize
b=bytearray(raw[start:])
F={5121:"u1",5123:"<u2",5125:"<u4",5126:"<f4"}
D={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}
nodes={n["name"]:n for n in g["nodes"]}
J={g["nodes"][v]["name"]:i for i,v in enumerate(g["skins"][0]["joints"])}
original_meshes={n:g["meshes"][m["mesh"]] for n,m in nodes.items() if "mesh" in m}
# Previous corrective plates were fused into these primitives, but their original
# data still exists in the model. Drop the earlier overlay, not the old rig.
for n,i in {"Pauldron_L":57,"Pauldron_R":64,"Torso":71}.items():
    p=original_meshes[n]["primitives"][0]; assert g["accessors"][i]["count"] < 2600
    p["attributes"]={k:i+c for c,k in enumerate(("POSITION","NORMAL","TEXCOORD_0","COLOR_0","JOINTS_0","WEIGHTS_0"))}
    p["indices"]=i+6

def arr(i):
    a=g["accessors"][i]; v=g["bufferViews"][a["bufferView"]]
    return np.frombuffer(b,dtype=F[a["componentType"]],offset=v.get("byteOffset",0)+a.get("byteOffset",0),count=a["count"]*D[a["type"]]).copy().reshape((-1,D[a["type"]]))

def save(x,comp,layout,bounds=False,indice=False):
    x=np.asarray(x,dtype=F[comp]); b.extend(bytes(-len(b)%4))
    by=x.tobytes(); view=len(g["bufferViews"]); g["bufferViews"].append({"buffer":0,"byteLength":len(by),"byteOffset":len(b),"target":34963 if indice else 34962})
    a={"bufferView":view,"componentType":comp,"count":len(x),"type":layout}
    if bounds:a["min"],a["max"]=x.min(0).tolist(),x.max(0).tolist()
    i=len(g["accessors"]);g["accessors"].append(a); b.extend(by)
    return i

native=lambda v:(v[0],-v[2],v[1])
game=lambda v:(v[0],v[2],-v[1])
surfaces={}
for n in ("Torso","Arms","Legs","Belt","Pauldron_L","Pauldron_R","Undersuit","Core"):
    p=original_meshes[n]["primitives"][0]
    surfaces[n]=BVHTree.FromPolygons([Vector(v) for v in arr(p["attributes"]["POSITION"])],arr(p["indices"]).reshape(-1,3).tolist(),all_triangles=True)

def hit(parts,x,y,z):
    hits=[]
    for part in parts:
        loc,*_=surfaces[part].ray_cast(Vector((x,y,-1)),Vector((0,0,1)),1.2)
        if loc is not None:hits.append(loc.z)
    return min(hits+[z])

METAL=(.84,.86,.90)
BRIGHT=(.94,.94,.98)
SHADOW=(.20,.22,.28)
TITAN=(.32,.36,.43)
BLACK=(.11,.13,.17)
RAVEN=(.16,.17,.20)
SEALS=(.10,.12,.16)
RED=(.71,.066,.087)
VIVID=(.85,.092,.105)
GULCH=(.35,.052,.059)
DARKBURG=(.267,.064,.075)
RIVETS=(.31,.31,.34)
BRASS=(.50,.35,.26)
STRAP=(.16,.148,.147)
WORN_LEATHER=(.21,.181,.173)
FANG=(.81,.20,.16)
bank={}
palette={}

def register(part, label, vertices, faces, colors, bone):
    """Actual Blender corner normals, triangulation, contact-tone color, and UV."""
    m=bpy.data.meshes.new(label)
    m.from_pydata([native(v) for v in vertices],[],faces)
    m.update(); m.calc_loop_triangles()
    va,ids=bank.setdefault(part,([],[]))
    for tri in m.loop_triangles:
        poly=m.polygons[tri.polygon_index]; norm=game(tri.normal)
        color=colors[tri.polygon_index]
        for i in tri.vertices:
            x,y,z=vertices[i]
            # Tile scale chosen for fingernail-size dings rather than generic grid lines.
            uv=(x*3.65+z*.44, 1-y*3.65+z*.33)
            tone=max(0.87,min(1.025, 1+math.sin(x*815+y*511+z*327)*.025))
            shade=tuple(round(min(1,max(0,c*tone))*65535) for c in color)+(65535,)
            va.append(((x,y,z),norm,uv,shade,(J[bone],0,0,0),(1,0,0,0)))
            ids.append(len(va)-1)
    bpy.data.meshes.remove(m)

def armor(part,name,points,bone,base,edge,a=.12,depth=.012,ridge=.006,s=1,fit=()):
    """Multi-level solid bevel with an actual contoured face (not decal paint)."""
    pts=[(x*s,y,hit(fit,x*s,y,z) if fit else z) for x,y,z in points]
    cx=sum(p[0] for p in pts)/len(pts);cy=sum(p[1] for p in pts)/len(pts)
    cz=sum(p[2] for p in pts)/len(pts);count=len(pts)
    # Front seen from -Z; choose orientation once. Other faces wind outward.
    area=sum(x*y1-x1*y for (x,y,_),(x1,y1,_) in zip(pts,pts[1:]+pts[:1]))
    if area>0:pts.reverse()
    flange=[(x,y,z+.003) for x,y,z in pts]
    crown=[(cx+(x-cx)*(1-a),cy+(y-cy)*(1-a),z-depth) for x,y,z in pts]
    center=(cx,cy+.003,cz-depth-ridge)
    faces=[];colors=[]
    for i in range(count):
        j=(i+1)%count
        faces.append((i,j,j+count,i+count))
        # Narrow gray/copper exposed bevels contrast with dark recessed breaks.
        conduct = .69+max(0,(pts[i][1]+pts[j][1])/2-cy)*2.6
        colors.append(tuple(c*min(1,conduct) for c in edge))
        faces.append((i+count,j+count,count*2))
        lift=1.03 if pts[i][1]>cy and pts[j][1]>cy else .92 if pts[i][1]<cy and pts[j][1]<cy else .98
        colors.append(tuple(min(1,c*lift) for c in base))
    # These are mounted overlays: the flange meet the existing closed suit and
    # has no visible rear face. No alpha cards or additional draw call.
    register(part,name,flange+crown+[center],faces,colors,bone)

def ring(part,name,x,y,z,rx,ry,bone,base=RIVETS,s=1,n=6):
    p=[(x+rx*math.cos(i*math.tau/n),y+ry*math.sin(i*math.tau/n),z) for i in range(n)]
    armor(part,name,p,bone,base,SHADOW,a=.1,depth=.002,ridge=.001,s=s)

def strap(part,name,path,width,bone,tone,s=1):
    left=[];right=[]
    for i,(x,y,z) in enumerate(path):
        prev=path[max(0,i-1)];nxt=path[min(len(path)-1,i+1)]
        dx,dy=nxt[0]-prev[0],nxt[1]-prev[1]
        le=math.hypot(dx,dy); nx,ny=-dy/le*width/2,dx/le*width/2
        left.append((x+nx,y+ny,z));right.append((x-nx,y-ny,z))
    armor(part,name,left+right[::-1],bone,tone,RAVEN,a=.075,depth=.004,ridge=.001,s=s)

# Thorax: open black gaps make the central breastplate distinct from the
# two slewed pectoral wings, lower hinged abdominal plates and offset straps.
armor("Torso","Sternum / chromed ceramics",
    [(-.061,1.479,-.172),(-.019,1.470,-.182),(.019,1.470,-.182),(.061,1.479,-.172),
     (.066,1.448,-.187),(.039,1.411,-.194),(.027,1.386,-.196),(-.027,1.386,-.196),(-.039,1.411,-.194),(-.066,1.448,-.187)],
    "chest",BRIGHT,TITAN,a=.085,depth=.014,ridge=.009)
armor("Torso","Black seal around red emitter",
    [(-.055,1.385,-.200),(.055,1.385,-.200),(.067,1.355,-.195),(.044,1.329,-.195),
     (-.044,1.329,-.195),(-.067,1.355,-.195)],"chest",BLACK,TITAN,depth=.006)
armor("Core","Central red seam",
    [(-.040,1.371,-.212),(.040,1.371,-.212),(.033,1.363,-.214),(-.033,1.363,-.214)],
    "chest",(1,.16,.14),FANG,depth=.003,ridge=.001)
# Original asymmetric compass mark, concentrated in a single black inset mesh.
p=[(0,1.458,-.207),(.004,1.445,-.211),(.016,1.441,-.211),(.005,1.437,-.212),(0,1.421,-.210),
   (-.005,1.437,-.212),(-.016,1.441,-.211),(-.004,1.445,-.211)]
armor("Torso","NOVA compass engraving",p,"chest",BLACK,BLACK,a=.1,depth=.001,ridge=.001)
for s in (-1,1):
    side="R" if s>0 else "L"
    pm=f"Pauldron_{side}"
    arm=f"upper_arm.{side}"; fore=f"forearm.{side}"; sh=f"shoulder.{side}"
    thigh=f"thigh.{side}";shin=f"shin.{side}";foot=f"foot.{side}"
    # Silver wing, offset silver breaker and recessed bolt head positions.
    armor("Torso","Pectoral plate",
      [(.050,1.472,-.183),(.081,1.476,-.173),(.128,1.453,-.159),(.157,1.416,-.143),
       (.136,1.393,-.163),(.114,1.382,-.178),(.088,1.343,-.182),(.067,1.368,-.190),(.048,1.409,-.200)],
      "chest",METAL,SHADOW,a=.11,depth=.013,ridge=.010,s=s,fit=("Torso",))
    armor("Torso","Pectoral hinge below main plate",
      [(.088,1.348,-.170),(.112,1.381,-.177),(.137,1.383,-.166),(.150,1.355,-.147),
       (.122,1.325,-.153),(.108,1.321,-.162)],"chest",TITAN,BLACK,depth=.011,s=s)
    for x,y,z in [(.105,1.450,-.190),(.137,1.419,-.183),(.086,1.383,-.204)]:
        ring("Torso","Recessed thorax screw",x,y,z,.0035,.0035,"chest",SHADOW,s)
    # Structural straps run outside the light chest plates, as on the concept.
    strap("Torso","Shoulder harness",[(.128,1.490,-.160),(.154,1.450,-.158),(.163,1.398,-.145),(.173,1.352,-.125)],
          .019,"chest",STRAP,s)
    strap("Torso","Diagonal chest harness",[(.157,1.348,-.142),(.130,1.286,-.149),(.101,1.225,-.157),(.084,1.176,-.156)],
          .022,"spine",STRAP,s)
    for i in range(4):
        y=1.320-i*.047;x=.150-i*.019;z=-.163
        armor("Torso","Brushed webbing clasp",[(x-.012,y+.007,z),(x+.013,y+.004,z),(x+.010,y-.006,z),(x-.014,y-.003,z)],
           "spine",WORN_LEATHER,BRASS,a=.16,depth=.006,ridge=.002,s=s)
    for i,y in enumerate((1.300,1.242,1.183,1.125)):
        d=float(i)*.009; Z=-.172+float(i)*.005
        armor("Torso","Floating abdominal lamella",
          [(.009,y+.014,Z-.005),(.036,y+.019,Z),(.071-d*.34,y+.032,Z+.009),(.096-d*.65,y+.015,Z+.017),
           (.084-d*.62,y-.019,Z+.017),(.039,y-.032,Z),(.008,y-.024,Z-.007)],
          "chest" if i==0 else "spine", (.44,.47,.54) if i<2 else TITAN, BLACK,depth=.008,ridge=.007,s=s,fit=("Torso",))
        armor("Torso","Red joint mark",
          [(.057,y-.014,Z-.009),(.082-d*.6,y-.007,Z+.001),(.076-d*.6,y-.018,Z-.001),(.054,y-.024,Z-.011)],
          "chest" if i==0 else "spine",GULCH,BLACK,a=.14,depth=.004,ridge=.001,s=s)

    # The red guard breaks into front blade, upper ridge and slotted side
    # segments rather than one flat shoulder color.
    armor(pm,"Graphite shoulder sill",
     [(.161,1.538,-.169),(.212,1.595,-.132),(.262,1.582,-.111),(.300,1.535,-.092),
      (.332,1.486,-.098),(.316,1.441,-.123),(.258,1.455,-.148),(.207,1.471,-.156)],
     sh,BLACK,SHADOW,a=.08,depth=.012,ridge=.009,s=s,fit=(pm,))
    armor(pm,"Red primary pauldron blade",
     [(.181,1.550,-.180),(.207,1.576,-.157),(.249,1.575,-.130),(.281,1.545,-.119),
      (.287,1.515,-.132),(.268,1.492,-.154),(.230,1.493,-.172),(.196,1.516,-.181)],
     sh,RED,GULCH,a=.09,depth=.018,ridge=.009,s=s)
    armor(pm,"Outer red lateral shield",
     [(.278,1.551,-.115),(.311,1.531,-.107),(.335,1.486,-.102),(.334,1.446,-.104),
      (.309,1.441,-.124),(.294,1.478,-.137),(.276,1.494,-.152)],
     sh,RED,BLACK,a=.09,depth=.013,ridge=.006,s=s)
    armor(pm,"Dark gap through outer cap",
     [(.29,1.531,-.136),(.311,1.521,-.124),(.319,1.507,-.116),(.301,1.513,-.128)],
     sh,GULCH,SHADOW,depth=.003,ridge=.002,s=s)
    for x,y,z in [(.208,1.543,-.200),(.258,1.524,-.184),(.310,1.474,-.149)]:
        ring(pm,"Shoulder cap bolt",x,y,z,.0045,.005,sh,SHADOW,s)
    # Separate biceps and outer forearm follow upper-arm and forearm bind poses;
    # the visible dark elbow band stays flexible.
    armor("Arms","Segmented bicep plate",
     [(.186,1.378,-.107),(.231,1.394,-.103),(.265,1.367,-.075),(.276,1.314,-.08),
      (.255,1.275,-.095),(.226,1.262,-.109),(.205,1.286,-.101),(.193,1.33,-.095)],
     arm,METAL,BLACK,depth=.012,ridge=.011,s=s,fit=("Arms",))
    armor("Arms","Biceps graphite overlap",
     [(.229,1.352,-.113),(.271,1.353,-.122),(.303,1.314,-.086),(.295,1.285,-.077),(.262,1.293,-.092)],
     arm,TITAN,BLACK,depth=.010,ridge=.006,s=s)
    armor("Arms","Elbow articulated fin",
     [(.261,1.233,-.102),(.300,1.239,-.088),(.328,1.211,-.064),(.318,1.190,-.081),
      (.282,1.187,-.091)],fore,BLACK,TITAN,depth=.011,s=s)
    armor("Arms","Forearm graphite carrier",
     [(.229,1.158,-.104),(.276,1.188,-.101),(.320,1.156,-.088),(.325,1.095,-.094),
      (.313,1.010,-.098),(.29,.951,-.115),(.244,.970,-.121),(.219,1.06,-.116)],
     fore,BLACK,SHADOW,depth=.010,ridge=.008,s=s,fit=("Arms",))
    armor("Arms","Forearm carved arch",
     [(.242,1.158,-.114),(.272,1.171,-.110),(.294,1.145,-.104),(.298,1.089,-.105),
      (.286,1.056,-.118),(.274,1.001,-.132),(.250,1.015,-.137),(.237,1.071,-.134),(.233,1.119,-.122)],
     fore,BRIGHT,SHADOW,depth=.014,ridge=.012,s=s)
    armor("Arms","Forearm outward fin",
     [(.293,1.130,-.101),(.322,1.114,-.092),(.326,1.068,-.088),(.307,1.012,-.101),(.284,1.001,-.125)],
     fore,METAL,TITAN,depth=.012,ridge=.009,s=s)
    armor("Arms","Red wrist stop",
     [(.246,.988,-.132),(.276,1.000,-.138),(.303,.975,-.111),(.287,.956,-.118),(.254,.958,-.123)],
     fore,RED,BLACK,depth=.010,ridge=.006,s=s)
    for x,y,z in [(.259,1.125,-.151),(.271,1.079,-.154),(.300,1.049,-.128)]:
        ring("Arms","Forearm screw opening",x,y,z,.0032,.0045,fore,RIVETS,s)

    # Long split thigh shield: exterior blue-silver bone plate, exposed black
    # fabric on the inner thigh, and sloped knee form breaking the leg silhouette.
    armor("Legs","Outer thigh carrier",
     [(.126,.881,-.135),(.177,.881,-.133),(.208,.826,-.093),(.201,.743,-.079),
      (.182,.710,-.099),(.174,.644,-.111),(.129,.626,-.109),(.100,.665,-.111),(.102,.782,-.104)],
     thigh,BLACK,TITAN,depth=.014,ridge=.008,s=s,fit=("Legs",))
    armor("Legs","Silver thigh ridge",
     [(.135,.873,-.146),(.171,.862,-.148),(.202,.820,-.121),(.194,.761,-.102),
      (.165,.728,-.114),(.153,.654,-.130),(.117,.646,-.132),(.110,.690,-.124),(.122,.755,-.121)],
     thigh,METAL,SHADOW,depth=.013,ridge=.014,s=s)
    armor("Legs","Thigh plated ridge lip",
     [(.149,.856,-.157),(.175,.839,-.155),(.186,.804,-.143),(.169,.773,-.136),(.151,.782,-.147),(.145,.829,-.157)],
     thigh,BRIGHT,TITAN,depth=.007,ridge=.004,s=s)
    armor("Legs","Thigh keyed red insert",
     [(.164,.810,-.161),(.173,.803,-.154),(.167,.776,-.146),(.159,.785,-.151)],
     thigh,RED,BLACK,depth=.004,ridge=.002,s=s)
    armor("Legs","Knee shock mount",
     [(.085,.601,-.115),(.135,.619,-.113),(.179,.588,-.105),(.182,.507,-.101),
      (.157,.477,-.098),(.104,.482,-.100),(.079,.513,-.094)],
     shin,BLACK,SHADOW,depth=.013,ridge=.008,s=s)
    armor("Legs","Sculptured knee ceramic cover",
     [(.096,.582,-.133),(.128,.599,-.135),(.159,.589,-.126),(.172,.556,-.121),
      (.153,.510,-.116),(.111,.499,-.116),(.091,.532,-.110)],
     shin,METAL,BLACK,depth=.012,ridge=.013,s=s)
    armor("Legs","Shin red fork / suspension",
     [(.089,.480,-.098),(.104,.506,-.116),(.126,.438,-.103),(.146,.433,-.101),(.182,.484,-.097),
      (.196,.449,-.084),(.174,.405,-.091),(.139,.382,-.101),(.107,.412,-.102)],
     shin,RED,BLACK,depth=.014,ridge=.005,s=s)
    armor("Legs","Shin front silver spear",
     [(.093,.405,-.093),(.114,.391,-.102),(.126,.357,-.098),(.118,.309,-.101),(.109,.240,-.093),
      (.118,.179,-.091),(.091,.169,-.086),(.078,.205,-.079),(.079,.293,-.086)],
     shin,METAL,SHADOW,depth=.017,ridge=.010,s=s)
    armor("Legs","Shin side silver spear",
     [(.154,.372,-.099),(.182,.419,-.087),(.199,.384,-.062),(.200,.319,-.052),
      (.177,.252,-.067),(.163,.207,-.083),(.165,.169,-.091),(.139,.177,-.099),
      (.144,.233,-.100),(.155,.309,-.098)],
     shin,METAL,SHADOW,depth=.015,ridge=.012,s=s)
    armor("Legs","Instep composite guard",
     [(.102,.175,-.118),(.143,.174,-.129),(.171,.146,-.132),(.174,.108,-.159),
      (.163,.081,-.180),(.108,.082,-.185),(.089,.117,-.167)],
     foot,TITAN,BLACK,depth=.008,ridge=.007,s=s)
    armor("Legs","Silver toe bumper",
     [(.089,.075,-.187),(.112,.086,-.188),(.156,.081,-.184),(.181,.060,-.183),(.181,.043,-.181),
      (.154,.033,-.192),(.106,.039,-.194),(.083,.048,-.191)],
     foot,METAL,BLACK,depth=.009,ridge=.005,s=s)
    for x,y,z,bone in [(.162,.846,-.173,thigh),(.134,.706,-.149,thigh),(.127,.552,-.154,shin),(.103,.288,-.121,shin)]:
        ring("Legs","Armor retention bolt",x,y,z,.004,.004,bone,SHADOW,s)

    # Belt hardware overlaps original pouches. No single tan block.
    for i,(x,z) in enumerate(((.061,-.164),(.105,-.151),(.149,-.127))):
        armor("Belt","Ballistic webbing closed flap",
          [(x-.018,1.042,z),(x+.018,1.039,z+.003),(x+.019,1.008,z),(x+.007,.996,z-.005),
           (x-.011,.997,z-.006),(x-.018,1.010,z-.003)],"hips",WORN_LEATHER,BLACK,depth=.008,ridge=.004,s=s)
        ring("Belt","Bronzed pouch stud",x,1.013,z-.013,.0045,.0045,"hips",BRASS,s)
armor("Belt","Dark center buckle",
    [(-.039,1.034,-.163),(.039,1.034,-.163),(.045,1.012,-.169),(.031,.981,-.172),
     (-.031,.981,-.172),(-.045,1.012,-.169)],"hips",RAVEN,TITAN,depth=.008,ridge=.004)
armor("Belt","Bolt-in central silver tasset",
    [(-.045,.961,-.147),(.045,.961,-.147),(.042,.934,-.156),(.023,.900,-.154),
      (-.023,.900,-.154),(-.042,.934,-.156)],"hips",METAL,SHADOW,depth=.010,ridge=.008)

# Existing torso/arm/leg plates are maintained as the articulated shell under
# the new facets, with darker cloth gaps and lower saturation in backer plates.
changed_materials={}
def material_for(part,old):
    original=g["materials"][old]["name"]
    if part in ("Core","Cape","Undersuit"):
        return old
    if original not in changed_materials:
        name=f"protagonist_hero_{original.split('protagonist_',1)[-1]}"
        mat=dict(g["materials"][old])
        mat["name"]=name
        changed_materials[original]=len(g["materials"])
        g["materials"].append(mat)
    return changed_materials[original]

def palette_body(part,x,pos):
    c=x.astype(np.float32)/65535
    white=np.min(c[:,:3],axis=1)>.61
    red=(c[:,0]>c[:,1]*1.8)&(c[:,0]>c[:,2]*1.55)
    dark=np.max(c[:,:3],axis=1)<.34
    if part in ("Torso","Arms","Legs"):
        # Keep old plate area intact, but old backers lose beige highlights.
        c[white,:3]*=[.97,.99,1.025]
        if part!="Torso":
            c[red,:3]*=[.73,.61,.68]
        c[dark,:3]*=[.78,.86,.94]
        x=np.abs(pos[:,0]); y=pos[:,1]; z=pos[:,2]
        if part=="Legs":
            # Inset old broad panels behind the sculpted outer thigh tracks.
            inner=white & (y>.65) & (y<.94) & (x<.142) & (z<.014)
            c[inner,:3]*=[.44,.47,.54]
            toes=white & (y<.135) & (z<-.065)
            c[toes,:3]*=[.60,.65,.73]
        elif part=="Arms":
            sleeve=red & (y>1.12)
            c[sleeve,:3]*=[.40,.57,.70]
            front=white & (y>1.08) & (z<-.072)
            c[front,:3]*=[.59,.65,.76]
    elif part.startswith("Pauldron"):
        c[red,:3]*=[1.015,.76,.85]
        # Graphite gasket under the main red shell, not a red sleeve extension.
        lower=red & (pos[:,1]<1.22)
        c[lower,:3]*=[.83,.70,.79]
    elif part=="Belt":
        c[:,:3]*=[.74,.80,.88]
    elif part=="Undersuit":
        c[:,:3]*=[.91,.92,.95]
    elif part=="Cape":
        c[:,:3]*=[.93,.94,1.0]
    return np.rint(c.clip(0,1)*65535).astype(np.uint16)

for name in ("Torso","Pauldron_L","Pauldron_R","Arms","Legs","Belt","Core","Undersuit","Cape"):
    node=original_meshes[name]; old=node["primitives"][0]
    nold=g["accessors"][old["attributes"]["POSITION"]]["count"]
    vals,idx=bank.get(name,([],[]))
    new={"attributes":{},"material":material_for(name,old["material"])}
    pos=arr(old["attributes"]["POSITION"])
    for k,key in enumerate(("POSITION","NORMAL","TEXCOORD_0","COLOR_0","JOINTS_0","WEIGHTS_0")):
        a=g["accessors"][old["attributes"][key]];x=arr(old["attributes"][key])
        if key=="COLOR_0":x=palette_body(name,x,pos)
        if key=="POSITION" and name=="Cape":
            # Long, broad triangular silhouette. Existing 12 cape bones still
            # animate all vertices with unchanged weights.
            span=np.clip((1.36-x[:,1])/1.28,0,1)
            x[:,0]*=(1+span**1.25*.17)
            x[:,2]+=np.sin(x[:,0]*22+span*.7)*(.013*span)
        if vals:x=np.concatenate((x,np.asarray([v[k] for v in vals],dtype=x.dtype)))
        aid=save(x,a["componentType"],a["type"],bounds=key=="POSITION")
        if a.get("normalized"):g["accessors"][aid]["normalized"]=True
        new["attributes"][key]=aid
    ia=arr(old["indices"])
    if idx:ia=np.concatenate((ia,np.asarray(idx,dtype=np.uint16).reshape(-1,1)+nold))
    new["indices"]=save(ia,5123,"SCALAR",indice=True);node["primitives"]=[new]
    print(f"{name}: {len(ia)//3} triangles ({len(idx)//3} original sculpt additions)")

triangles=sum(g["accessors"][p["indices"]]["count"]//3 for m in g["meshes"] for p in m["primitives"])
assert triangles<=24000, triangles
g["buffers"][0]["byteLength"]=len(b)
encoded=json.dumps(g,separators=(",",":")).encode();encoded+=b" "*(-len(encoded)%4);b.extend(bytes(-len(b)%4))
dst.parent.mkdir(parents=True,exist_ok=True)
dst.write_bytes(struct.pack("<4sIIII",b"glTF",2,28+len(encoded)+len(b),len(encoded),0x4E4F534A)+encoded+struct.pack("<II",len(b),0x004E4942)+b)
print(f"BODY MERGE: {triangles} triangles including existing helmet, 32 joints and {len(g['animations'])} original clips")
