"""Generate fit profiles from pack's NOVA R217 bind surface. No edits to source suit."""
from read_bind import *
import base64,gzip,math
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter
from scipy.interpolate import RegularGridInterpolator
from collections import defaultdict
names={D['nodes'][x]['name']:i for i,x in enumerate(J)}
groups=defaultdict(list)
allv=np.concatenate([primitive(i)[0] for i in range(5)])
matidx=np.concatenate([np.full(len(primitive(i)[0]),i) for i in range(5)])

def skinned(name,i,p,n):
    world=(T[i]@np.r_[p,1])[:3]
    normal=T[i,:3,:3]@n
    groups[name].append((world,normal/norm(normal),i))

def norm(v): return np.linalg.norm(v)

def plate(name,i,shape,surface,lift=0.007,base=0.001, bevel=.11, mirror=1):
    # The outward direction is defined by the bend-following offset, not the winding.
    poly=np.asarray(shape); center=poly.mean(0)
    rings=[(poly,base),(poly,base+lift*.61),(center+(poly-center)*(1-bevel),base+lift)]
    rr=np.array([[surface(y,a,d) for y,a in ring] for ring,d in rings])
    def tri(a,b,c,expect, smooth=False):
        n=np.cross(b-a,c-a)
        if norm(n)<1e-9:return
        if n@expect<0:b,c,n=c,b,-n
        for p in a,b,c: skinned(name,i,p, (n/norm(n)*.16+expect/norm(expect)*.84) if smooth else n)
    n=len(poly)
    for k in range(n):
        h=(k+1)%n
        for j in range(2):
            a,b,c,d=rr[j,k],rr[j,h],rr[j+1,h],rr[j+1,k]
            x=(a+b+c+d)/4
            e=x-surface(*center,rings[j][1])
            e[1]=(poly[k,0]+poly[h,0])/2-center[0]
            k2=name if j==0 else 'bevel'
            old=name; name=k2
            tri(a,b,c,e);tri(a,c,d,e)
            name=old
        e=surface(*center,1)-surface(*center,0)
        tri(rr[2,k],rr[2,h],surface(*center,base+lift),e,True)
        tri(rr[0,k],rr[0,h],surface(*center,base),-e)

def fitted(i,cut,mask):
    pts=loc(allv,i); pts=pts[cut(pts) & np.isin(matidx,mask)]
    return pts

for side,sign in [('R',1),('L',-1)]:
    i=names['forearm.'+side]
    p=fitted(i, lambda p: (p[:,1]>.047)&(p[:,1]<.312)&(abs(p[:,0])<.08)&(abs(p[:,2])<.081),[4])
    # Smooth envelope: radial reach over angular/length neighborhoods.
    cx=.006*sign; cz=.006
    px,pz=p[:,0]-cx,p[:,2]-cz
    a=np.arctan2(px*sign,pz); r=np.hypot(px,pz)
    tree=cKDTree(np.c_[p[:,1]*33,np.cos(a)*2.15,np.sin(a)*2.15])
    ys=np.linspace(.055,.312,36); angles=np.linspace(-math.pi,math.pi,96,endpoint=False)
    grid=np.array([[np.quantile(r[tree.query([y*33,math.cos(t)*2.15,math.sin(t)*2.15],k=62)[1]],.93) for t in angles] for y in ys])
    grid=gaussian_filter(grid,(1.6,2.25),mode=('nearest','wrap'))
    sampler=RegularGridInterpolator((ys,np.r_[angles,math.pi]),np.c_[grid,grid[:,0]])
    def cuff(y,t,d):
        reach=float(sampler((y,((t+math.pi)%(2*math.pi))-math.pi)))+d
        # Preserve wall depth against the sleeve bulge at wrist flexion. The
        # small offset is on the forearm only; never on the gripped surfaces.
        reach+=.004*max(0,min(1,(y-.172)/.026))*max(0,min(1,(.27-y)/.025))
        return np.array([cx+sign*math.sin(t)*reach,y,cz+math.cos(t)*reach])
    # Formed shell, center channel and swept side wings, discontinuous behind elbow.
    for mid,span in [(0,1.08),(1.27,1.05),(-1.31,.94),(2.67,.92),(-2.46,.92)]:
        if mid==0:
            for yy,ee,ss in [(.087,.167,span),(.177,.266,span*.92)]:
                poly=[(yy,mid-ss*.31),(yy+.014,mid-ss*.5),(ee-.016,mid-ss*.45),(ee,mid-ss*.19),
                  (ee,mid+ss*.23),(ee-.011,mid+ss*.5),(yy+.016,mid+ss*.5),(yy,mid+ss*.21)]
                plate('shell',i,poly,cuff,lift=.012,base=-.003)
        else:
            yy=.127;ee=.263
            poly=[(yy,mid-ss*.21) for ss in [span]]+[(yy+.019,mid-span*.5),(ee-.019,mid-span*.5),(ee,mid-span*.27),
                  (ee-.007,mid+span*.32),(ee-.023,mid+span*.5),(yy+.03,mid+span*.42),(yy+.010,mid+span*.18)]
            plate('shell',i,poly,cuff,lift=.008,base=-.0025)
        if abs(mid)<2:
            poly=[(.198,mid-.117),(.251,mid-.117),(.256,mid+.036),(.246,mid+.142),(.198,mid+.142)]
            plate('bevel',i,poly,cuff,lift=.002,base=.0095,bevel=.14)
    # Split wrist bearing sits on the forearm only, away from thumb and gripping hand.
    for mid in [0,1.04,2.08,3.12,-2.12,-1.07]:
        poly=[(.269,mid-.30),(.272,mid-.47),(.288,mid-.45),(.294,mid-.29),
              (.294,mid+.27),(.29,mid+.44),(.273,mid+.44),(.269,mid+.30)]
        plate('shell',i,poly,cuff,lift=.004,base=.0007)
    # Reinforce the existing hand dorsal plates, without changing the palm or fingertip volumes.
    i=names['hand.'+side]
    p=fitted(i,lambda p:(p[:,1]>.014)&(p[:,1]<.095)&(abs(p[:,0])<.040)&(p[:,2]>.001)&(p[:,2]<.035),[0,1,3,4])
    tree=cKDTree(p[:,:2])
    def back(y,x,d):
        x*=sign
        _,ix=tree.query([x,y],k=17)
        return np.array([x,y,np.quantile(p[ix,2],.96)+d])
    plate('shell',i,[(.027,.008),(.029,.022),(.046,.028),(.073,.028),(.085,.023),(.084,.010),(.067,.005),(.043,.004)],back,lift=.003,base=.0009)
    plate('bevel',i,[(.037,.010),(.041,.016),(.072,.019),(.075,.016),(.070,.011),(.048,.008)],back,lift=.0014,base=.0038)
    for digit in ['index','middle','ring','pinky','thumb']:
        i=names[digit+'.01.'+side]
        v,j,w=primitive(3); k=np.take_along_axis(j,w.argmax(1)[:,None],1).ravel(); p=loc(v[k==i],i)
        p=p[(p[:,1]>.001)&(p[:,1]<.016)&(p[:,2]>.002)]
        if len(p)<8:continue
        xc=float(np.median(p[:,0])); rz=float(np.quantile(p[:,2],.8))
        def dorsal(y,x,d):return np.array([x,y,rz+d-.18*abs(x-xc)])
        plate('shell',i,[(.004,xc-.004),(.007,xc-.006),(.013,xc-.004),(.014,xc+.003),(.011,xc+.006),(.005,xc+.004)],dorsal,lift=.0028,base=-.001)

def encode(xs):
    data=b''.join(np.array([*p,*n,j],dtype='<f4').tobytes() for p,n,j in xs)
    return str(len(data)),base64.b64encode(gzip.compress(data,mtime=0)).decode()
dest=ROOT/'characters/fps'
dest.mkdir(exist_ok=True)
print({k:len(v)//3 for k,v in groups.items()})
code='extends RefCounted\n## Fitted NOVA R218 armor; original R217 grip, skin, and animation are not replaced.\n\n'
code+='const JOINTS := '+json.dumps([D['nodes'][x]['name'] for x in J])+'\n'
for label,g in sorted(groups.items()):
    sz,txt=encode(g)
    code+=f'const {label.upper()}_BYTES := {sz}\nconst {label.upper()} := (\n' + ' +\n'.join('\t"'+txt[x:x+115]+'"' for x in range(0,len(txt),115))+'\n)\n'
dest.joinpath('r218_armor_data.gd').write_text(code)
