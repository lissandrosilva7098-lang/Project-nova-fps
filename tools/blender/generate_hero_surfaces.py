"""Designed material maps for NOVA's reference-study hero armor; no photo textures."""
import math
from pathlib import Path
import numpy as np
from PIL import Image

OUT=Path(__file__).resolve().parents[2]/"assets/textures/protagonist/hero"
N=768
rng=np.random.default_rng(31102026)

def up(tile):
    a=Image.fromarray(np.uint8(np.clip(tile,0,1)*255),"L")
    return np.asarray(a.resize((N,N),Image.Resampling.BICUBIC),dtype=np.float32)/255

def structure(level):
    # Rotating stamps and long arcs work with normal/dirt and do not imply fake
    # oversized square panels in the diffuse texture.
    return up(rng.beta(1.6,2,(level,level)))

def stone():
    Y,X=np.mgrid[0:N,0:N].astype(np.float32)
    fine=rng.normal(0,.014,(N,N)).astype(np.float32)
    broad=structure(21)
    curl=structure(63)
    grime=np.clip((structure(38)*.64+broad*.36-.43)*1.72,0,.72)
    grain=structure(167)
    color=np.full((N,N),.89,np.float32) + .08*(broad-.44) + .10*(grain-.52) + fine
    color-=grime*.25 + np.maximum(curl-.62,0)*.09
    height=structure(142)*.075 + fine*.20 - grime*.027
    for _ in range(470):
        x,y=rng.uniform(0,N,2); ang=rng.uniform(-math.pi,math.pi)
        ca,sa=math.cos(ang),math.sin(ang)
        dx=(X-x+N/2)%N-N/2; dy=(Y-y+N/2)%N-N/2
        dlong=dx*ca+dy*sa; dwide=-dx*sa+dy*ca
        length=rng.uniform(2,14)* (2.0 if rng.random()<.10 else 1.)
        width=rng.uniform(.18,.87)
        mark=np.maximum(1-abs(dlong)/length,0)**1.8*np.exp(-(dwide/width)**2)
        color-=mark*rng.uniform(.027,.15)
        height-=mark*rng.uniform(.035,.11)
        if rng.random()<.33:
            pin=np.exp(-((dx/rng.uniform(.7,2.6))**2+(dy/rng.uniform(.6,1.9))**2))
            color-=pin*.14
            height-=pin*.09
    nx=(np.roll(height,1,axis=1)-np.roll(height,-1,axis=1))*2.1
    ny=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*2.1
    mag=np.sqrt(1+nx*nx+ny*ny)
    norm=np.stack((nx/mag,ny/mag,1/mag),-1)*.5+.5
    # Slight cool reflectance in the clean ceramic, warm dirt trapped in corners.
    albedo=np.stack((color + grime*.012,color+grain*.006,color+(.5-grime)*.033),-1)
    rough=.43+grime*.24+grain*.08
    occl=.97-grime*.22
    metal=.84-grime*.30
    orm=np.stack((occl,rough,metal),-1)
    OUT.mkdir(parents=True,exist_ok=True)
    for name,a in (("plate_albedo",albedo),("plate_normal",norm),("plate_orm",orm)):
        Image.fromarray(np.rint(np.clip(a,0,1)*255).astype(np.uint8),"RGB").save(OUT/f"{name}.png",optimize=True)
    print("NOVA plates PBR 768×768 (albedo, normal GL, packed ORM)")

if __name__=="__main__":
    stone()
